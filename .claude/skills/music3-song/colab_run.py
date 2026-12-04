#!/usr/bin/env python3
"""Run MiniMax Music 3 on one Colab L4 through the `colab` CLI and fetch each wav as soon as it is written.

usage: python3 .claude/skills/music3-song/colab_run.py 03_SCRIPTS/<run> [--session NAME] [--gpu L4]
  reads  <run>/music3/jobs.json
  writes <run>/out/<id>.wav, logs to <run>/music3/colab_run.log (+ remote_music3.log)
Run it with the Bash tool's run_in_background (a nohup'd process can die with the tool call).

- gets the GPU (retry every 60 s, 10 tries; the account allows 2 L4s at once and other runs may hold them),
- uploads music3_gen.py + jobs.json and starts generation detached (survives the CLI websocket dropping),
- every minute: keepalive exec (an idle VM is reclaimed ~13 min after launch), pull the log, download finished wavs,
- stops the session when music3.done appears or the session is lost. Re-running reattaches / skips finished jobs.
"""
import argparse
import re
import subprocess
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
ap = argparse.ArgumentParser()
ap.add_argument("run_dir")
ap.add_argument("--session", default=None)
ap.add_argument("--gpu", default="L4")
# GPU allocation retries (user 2026-12-04): every 60 s for the first 10 tries (~10 min), then every 120 s
# until a GPU is granted. --max-wait-min caps the total wait (0 = no cap; stop the task to give up).
ap.add_argument("--retry-sec", type=int, default=60)
ap.add_argument("--retry-tries", type=int, default=10)
ap.add_argument("--retry-sec-after", type=int, default=120)
ap.add_argument("--max-wait-min", type=float, default=0)
a = ap.parse_args()
RUN = Path(a.run_dir).resolve()
WORK = RUN / "music3"
OUT = RUN / "out"
OUT.mkdir(exist_ok=True)
JOBS = WORK / "jobs.json"
S = a.session or ("m3" + re.sub(r"[^0-9a-z]", "", RUN.name.lower())[:14])
NAME_RE = re.compile(r"\b\d\d_[\w-]+?\.(?:wav|npy)\b")

TMP = Path(tempfile.mkdtemp(prefix="music3_"))
(TMP / "launch.py").write_text(
    "import subprocess\n"
    "log = open('/content/music3.log', 'a')\n"
    "p = subprocess.Popen(['python', '-u', '/content/music3_gen.py'], stdout=log, stderr=subprocess.STDOUT,"
    " start_new_session=True)\n"
    "print('LAUNCHED', p.pid)\n")
(TMP / "keepalive.py").write_text("import os\nprint('alive', os.path.exists('/content/music3.log'))\n")


def log(msg):
    line = f"[{time.strftime('%H:%M:%S')}] {msg}"
    print(line, flush=True)
    with open(WORK / "colab_run.log", "a") as f:
        f.write(line + "\n")


def colab(*args, timeout=300):
    try:
        r = subprocess.run(["colab", *args], capture_output=True, text=True, timeout=timeout)
        return r.returncode, r.stdout + r.stderr
    except Exception as e:  # a timed-out/killed CLI call must not kill the supervisor
        return 125, f"colab call failed: {e!r}"


def fetch_new():
    rc, out = colab("ls", "-s", S, "/content/music3_out", timeout=90)
    if rc != 0:
        return
    for name in sorted(set(NAME_RE.findall(out))):
        if (OUT / name).exists():
            continue
        if colab("download", "-s", S, f"/content/music3_out/{name}", str(OUT / name), timeout=600)[0] == 0:
            log(f"downloaded {name}")
        else:  # e.g. the name came from a .part.wav still being written
            (OUT / name).unlink(missing_ok=True)


def main():
    if not JOBS.exists():
        raise SystemExit(f"missing {JOBS}")
    if f"[{S}]" in colab("status", timeout=90)[1]:
        log(f"reattaching to running {S}")
    else:
        t_wait, i = time.time(), 0
        while True:
            rc, out = colab("new", "-s", S, "--gpu", a.gpu, timeout=600)
            if rc == 0:
                log(f"got {a.gpu} after {i + 1} tries ({(time.time() - t_wait) / 60:.0f} min)")
                break
            i += 1
            waited = (time.time() - t_wait) / 60
            if a.max_wait_min and waited >= a.max_wait_min:
                log(f"NO_GPU: could not get an {a.gpu} in {waited:.0f} min ({i} tries); try Vast.ai (SKILL.md)")
                return
            sec = a.retry_sec if i < a.retry_tries else a.retry_sec_after
            if i == a.retry_tries:
                log(f"NO_GPU_YET: {i} refusals in {waited:.0f} min; slowing to one try every {sec}s")
            last = out.strip().splitlines()[-1][:120] if out.strip() else rc
            log(f"new refused ({last}); retry in {sec}s (try {i})")
            time.sleep(sec)
        for src, rem in [(HERE / "music3_gen.py", "/content/music3_gen.py"), (JOBS, "/content/music3_jobs.json")]:
            rc, out = colab("upload", "-s", S, str(src), rem, timeout=300)
            if rc != 0:
                log(f"upload {src.name} failed: {out.strip()[-200:]}")
                colab("stop", "-s", S, timeout=180)
                return
        rc, out = colab("exec", "-s", S, "--timeout", "60", "-f", str(TMP / "launch.py"), timeout=180)
        log(f"launch: {'ok' if 'LAUNCHED' in out else out.strip()[-300:]}")
    fails, seen = 0, 0
    while True:
        time.sleep(60)
        colab("exec", "-s", S, "--timeout", "30", "-f", str(TMP / "keepalive.py"), timeout=90)
        if colab("download", "-s", S, "/content/music3.log", str(WORK / "remote_music3.log"), timeout=120)[0] != 0:
            fails += 1
            log(f"session not reachable ({fails}/4)")
            if fails >= 4:
                log("SESSION_LOST (re-run this script: finished wavs are kept locally and skipped remotely only "
                    "if the VM survived)")
                break
            continue
        fails = 0
        lines = (WORK / "remote_music3.log").read_text(errors="ignore").splitlines()
        for ln in lines[seen:]:
            if re.search(r"saved in|SAVE FAILED|setup done|pipeline loaded|offload mode|ALL DONE|Error|Traceback|"
                         r"Killed", ln):
                log("remote: " + ln.strip()[:220])
        seen = len(lines)
        fetch_new()
        rc, out = colab("ls", "-s", S, "/content", timeout=90)
        if rc == 0 and "music3.done" in out:
            colab("download", "-s", S, "/content/music3.done", str(WORK / "remote_music3.done"), timeout=120)
            log(f"remote finished: {(WORK / 'remote_music3.done').read_text().strip()}")
            fetch_new()
            break
    colab("stop", "-s", S, timeout=180)
    log(f"session {S} stopped; files: {sorted(p.name for p in OUT.glob('*.*'))}")
    print("MUSIC3_COLAB_DONE", flush=True)


main()
