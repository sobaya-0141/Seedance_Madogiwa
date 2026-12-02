# Qwen3-TTS 1.7B Base（Qwen/Qwen3-TTS-12Hz-1.7B-Base, Apache-2.0）でボイスクローン合成するワーカー。
# 参照音声＋書き起こしを渡すICLモード。
import torch
from common import pick_device, run_jobs
from qwen_tts import Qwen3TTSModel

model = Qwen3TTSModel.from_pretrained("Qwen/Qwen3-TTS-12Hz-1.7B-Base", device_map=pick_device(), dtype=torch.bfloat16)
prompts = {}


def synth(j):
    key = j["ref_wav"]
    if key not in prompts:
        prompts[key] = model.create_voice_clone_prompt(ref_audio=j["ref_wav"], ref_text=j["ref_text"])
    wavs, _ = model.generate_voice_clone(text=j["text"], language="Japanese", voice_clone_prompt=prompts[key])
    return wavs[0]


run_jobs(synth, 24000)
