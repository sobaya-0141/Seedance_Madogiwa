# VoxCPM2（openbmb/VoxCPM2, Apache-2.0）でボイスクローン合成するワーカー。
# 参照音声を prompt（続き生成）と reference（話者分離）の両方に渡す「ultimate clone」モード。
from common import pick_device, run_jobs
from voxcpm import VoxCPM

model = VoxCPM.from_pretrained("openbmb/VoxCPM2", load_denoiser=False, device=pick_device())
run_jobs(
    lambda j: model.generate(text=j["text"], prompt_wav_path=j["ref_wav"], prompt_text=j["ref_text"],
                             reference_wav_path=j["ref_wav"]),
    model.tts_model.sample_rate,
)
