# tts_candidates.py から各エンジンのvenvで呼ばれるワーカーの共通処理。
# ジョブJSON（リスト）を読み、1件ずつ合成してwavを書き出し、結果をJSONで標準出力に返す。
import json
import sys
import time

import numpy as np
import soundfile as sf
import torch


def pick_device():
    if torch.cuda.is_available():
        return "cuda"
    if torch.backends.mps.is_available():
        return "mps"
    return "cpu"


def run_jobs(synth, sample_rate):
    """synth(job) -> 1次元波形。job: {text, ref_wav, ref_text, out, seed}"""
    jobs = json.load(open(sys.argv[1]))
    results = []
    for job in jobs:
        torch.manual_seed(job["seed"])
        np.random.seed(job["seed"])
        t0 = time.time()
        try:
            wav = np.asarray(synth(job), dtype=np.float32).squeeze()
            sf.write(job["out"], wav, sample_rate)
            results.append({"out": job["out"], "ok": True, "gen_sec": round(time.time() - t0, 1)})
        except Exception as e:  # 1件の失敗で他の候補を巻き込まない
            results.append({"out": job["out"], "ok": False, "error": repr(e)})
        print(json.dumps(results[-1], ensure_ascii=False), file=sys.stderr, flush=True)
    print("RESULT_JSON " + json.dumps(results, ensure_ascii=False))
