"""MiniMax Music 3 generator. Runs ON the GPU machine (Colab VM or Vast.ai instance), started detached.

Reads  $MUSIC3_ROOT/music3_jobs.json   (MUSIC3_ROOT defaults to /content)
Writes $MUSIC3_ROOT/music3_out/<id>.wav, progress to stdout (redirect to $MUSIC3_ROOT/music3.log),
       and $MUSIC3_ROOT/music3.done = OK | FAIL when it ends.

Lessons baked in (run 67, 2026-12-04):
- The diffusers pipeline returns a numpy array (channels, samples) at pipe.sampling_rate (44.1 kHz), NOT a torch
  tensor at 32 kHz as the model card snippet implies. The first run crashed on `.float()` after a 45-minute
  generation and the take was lost. -> to_numpy() accepts both, a failed save keeps the raw array as .npy, and a
  short smoke take (00_smoke) goes through the same save path before any long job.
- Leaf-level group offloading of the 8B language model (the card's "below ~22 GB" recipe) took ~45 min per 60 s
  song on an L4. With the LM fully on the GPU (auto CPU offload for the rest) it took 4-5 min at 18.2 GiB peak.
  -> start with no group offloading; fall back to block-level, then leaf-level, only on CUDA OOM.
"""
import json
import os
import subprocess
import sys
import time
import traceback

ROOT = os.environ.get("MUSIC3_ROOT", "/content")
OUT = os.path.join(ROOT, "music3_out")
MODEL_DIR = os.path.join(ROOT, "minimax_music3")
# Music 3 is not in upstream diffusers yet (PR #14456): the model card pins this commit
DIFFUSERS = "git+https://github.com/huggingface/diffusers@dafe3733fcfdbf3c48915fe77be3aef65b5d6a2d"
SMOKE_SECONDS = float(os.environ.get("MUSIC3_SMOKE_SECONDS", "8"))  # 0 disables the smoke take


def log(msg):
    print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)


def sh(cmd):
    log("$ " + cmd)
    subprocess.run(cmd, shell=True, check=True)


def main():
    t0 = time.time()
    cfg = json.load(open(os.path.join(ROOT, "music3_jobs.json"), encoding="utf-8"))
    os.makedirs(OUT, exist_ok=True)
    sh(f"{sys.executable} -m pip install -q '{DIFFUSERS}' transformers accelerate soundfile 'huggingface_hub[hf_xet]'")
    if not os.path.exists(os.path.join(MODEL_DIR, "modular_model_index.json")):
        sh(f"hf download MiniMaxAI/MiniMax-Music3 --local-dir {MODEL_DIR}")
    sh(f"du -sh {MODEL_DIR}; free -g; nvidia-smi --query-gpu=name,memory.total --format=csv")
    log(f"setup done in {time.time() - t0:.0f}s")

    import numpy as np
    import soundfile as sf
    import torch
    from diffusers import ComponentsManager, ModularPipeline
    from diffusers.hooks import apply_group_offloading

    t1 = time.time()
    manager = ComponentsManager()
    manager.enable_auto_cpu_offload(device="cuda")
    pipe = ModularPipeline.from_pretrained(MODEL_DIR, components_manager=manager)
    pipe.load_components(dtype=torch.bfloat16)
    log(f"pipeline loaded in {time.time() - t1:.0f}s")
    modes = ["none", "block_level", "leaf_level"]
    state = {"mode": 0}
    log(f"offload mode: {modes[0]}")

    def to_numpy(a):
        if isinstance(a, torch.Tensor):
            a = a.float().cpu().numpy()
        a = np.asarray(a, dtype=np.float32)
        return a.T if a.ndim == 2 and a.shape[0] <= 2 else a  # (channels, samples) -> (samples, channels)

    def generate(jid, prompt, lyrics, seconds, seed):
        """Generate one take and save it. Returns True when the wav was written."""
        path = os.path.join(OUT, jid + ".wav")
        while True:
            t = time.time()
            torch.cuda.reset_peak_memory_stats()
            try:
                audio = pipe(prompt=prompt, lyrics=lyrics, audio_duration=float(seconds),
                             generator=torch.Generator("cuda").manual_seed(int(seed)), output="audios")[0]
                break
            except torch.OutOfMemoryError:
                torch.cuda.empty_cache()
                state["mode"] += 1
                if state["mode"] >= len(modes):
                    raise
                mode = modes[state["mode"]]
                kw = {"num_blocks_per_group": 4} if mode == "block_level" else {}
                apply_group_offloading(pipe.language_model, onload_device=torch.device("cuda"),
                                       offload_type=mode, use_stream=True, **kw)
                log(f"CUDA OOM after {time.time() - t:.0f}s -> offload mode: {mode}")
        try:
            data = to_numpy(audio)
            tmp = path + ".part.wav"
            sf.write(tmp, data, pipe.sampling_rate)
            os.replace(tmp, path)  # the local side only downloads finished files
        except Exception:
            traceback.print_exc()
            np.save(os.path.join(OUT, jid + ".npy"), np.asarray(audio))  # keep the take even if saving fails
            log(f"{jid}: SAVE FAILED, raw array kept as {jid}.npy")
            return False
        peak = torch.cuda.max_memory_allocated() / 2**30
        log(f"{jid}: saved in {time.time() - t:.0f}s (peak VRAM {peak:.1f} GiB, shape {data.shape}, "
            f"sr {pipe.sampling_rate}, offload {modes[state['mode']]})")
        return True

    jobs = cfg["jobs"]
    if SMOKE_SECONDS > 0 and jobs and not os.path.exists(os.path.join(OUT, "00_smoke.wav")):
        j = jobs[0]
        if not generate("00_smoke", cfg["prompts"][j["prompt"]], cfg["lyrics"][j["lyrics"]], SMOKE_SECONDS, j["seed"]):
            raise RuntimeError("smoke take could not be saved; fix the save path before the long jobs")

    failed = []
    for j in jobs:
        if os.path.exists(os.path.join(OUT, j["id"] + ".wav")):
            log(f"{j['id']}: exists, skip")
            continue
        ok = generate(j["id"], cfg["prompts"][j["prompt"]], cfg["lyrics"][j["lyrics"]],
                      j.get("duration", cfg.get("duration", 60.0)), j["seed"])
        if not ok:
            failed.append(j["id"])
    if failed:
        raise RuntimeError(f"save failed for {failed} (raw arrays kept as .npy)")
    log(f"ALL DONE in {time.time() - t0:.0f}s")


if __name__ == "__main__":
    try:
        main()
        status = "OK"
    except Exception:
        traceback.print_exc()
        status = "FAIL"
    open(os.path.join(ROOT, "music3.done"), "w").write(status)
    sys.exit(0 if status == "OK" else 1)
