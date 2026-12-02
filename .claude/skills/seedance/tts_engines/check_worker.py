# 候補wavの自動チェック（Qwen3-TTSのvenvで実行）。
#  - 読み: Whisper large-v3 で書き起こし、セリフとの文字誤り率（CER）を出す
#  - 声: CAM++話者埋め込み（CosyVoice2同梱のcampplus.onnx, Apache-2.0）で参照音声とのコサイン類似度を出す
#    （別人の声になったテイクの検出用。同一話者で約0.6〜0.85、別キャラ同士で約0.25〜0.4。
#     Qwen3-TTSの話者エンコーダは別人でも0.96以上になり判別できなかったため使わない）
# 入力: [{path, text, ref_wav}]  出力: 標準出力に RESULT_JSON [{path, asr, cer, sim}]
import json
import re
import sys

import librosa
import numpy as np
import onnxruntime
import torch
import torchaudio.compliance.kaldi as kaldi
from huggingface_hub import hf_hub_download
from transformers import pipeline

from common import pick_device

device = pick_device()
items = json.load(open(sys.argv[1]))

asr = pipeline("automatic-speech-recognition", model="openai/whisper-large-v3", device=device,
               dtype=torch.float16 if device != "cpu" else torch.float32)

campplus = onnxruntime.InferenceSession(hf_hub_download("FunAudioLLM/CosyVoice2-0.5B", "campplus.onnx"),
                                        providers=["CPUExecutionProvider"])


def embed(path):
    y, _ = librosa.load(path, sr=16000, mono=True)
    feat = kaldi.fbank(torch.from_numpy(y).unsqueeze(0), num_mel_bins=80, dither=0, sample_frequency=16000)
    feat = feat - feat.mean(dim=0, keepdim=True)
    e = campplus.run(None, {"input": feat.unsqueeze(0).numpy()})[0].flatten()
    return e / np.linalg.norm(e)


# 長音・小書き・句読点の揺れ（「うわぁ」→「うわー」等）は誤りに数えない
NORM = re.compile(r"[、。！？!?,.\s「」『』…ー〜~ぁぃぅぇぉっァィゥェォッ]")


def cer(ref, hyp):
    ref, hyp = NORM.sub("", ref), NORM.sub("", hyp)
    d = list(range(len(hyp) + 1))
    for i, a in enumerate(ref, 1):
        prev, d[0] = d[0], i
        for j, b in enumerate(hyp, 1):
            prev, d[j] = d[j], min(d[j] + 1, d[j - 1] + 1, prev + (a != b))
    return d[-1] / max(1, len(ref))


ref_cache = {}
out = []
for it in items:
    text = asr(it["path"], generate_kwargs={"language": "japanese"})["text"].strip()
    if it["ref_wav"] not in ref_cache:
        ref_cache[it["ref_wav"]] = embed(it["ref_wav"])
    sim = float(embed(it["path"]) @ ref_cache[it["ref_wav"]])
    out.append({"path": it["path"], "asr": text, "cer": round(cer(it["text"], text), 3), "sim": round(sim, 3)})
    print(json.dumps(out[-1], ensure_ascii=False), file=sys.stderr, flush=True)
print("RESULT_JSON " + json.dumps(out, ensure_ascii=False))
