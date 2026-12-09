#!/bin/bash
# tts_candidates.py が使う追加ボイスクローンエンジン（VoxCPM2 / Qwen3-TTS）をセットアップする。
# 使い方: tts_engines_setup.sh
# 設置先は TTS_ENGINES_DIR（既定: ~/tts_engines）。エンジンごとに独立したvenvを作る（依存のtransformers版が衝突するため）。
#   ~/tts_engines/voxcpm2  … voxcpm（openbmb/VoxCPM2, Apache-2.0）
#   ~/tts_engines/qwen3    … qwen-tts（Qwen/Qwen3-TTS-12Hz-1.7B-Base, Apache-2.0）＋候補チェック用（Whisper large-v3・CAM++話者埋め込み）
# モデル本体は初回の合成時にHugging Faceから自動ダウンロードされる（VoxCPM2 約5GB / Qwen3-TTS 約4GB / Whisper large-v3 約3GB）。
# Irodori-TTSは irodori_setup.sh（~/irodori_tts と ~/irodori_tts_v4。irodori_speak.sh参照）。
set -eu

DIR="${TTS_ENGINES_DIR:-$HOME/tts_engines}"
command -v uv >/dev/null || { echo "ERROR: uvが必要です（brew install uv）" >&2; exit 1; }
mkdir -p "$DIR"

# 2026-10-30に動作確認したバージョンに固定する
setup() {
  local name="$1"; shift
  if [ -x "$DIR/$name/.venv/bin/python" ]; then
    echo "OK: $DIR/$name（設置済み）"; return
  fi
  echo "INFO: $DIR/$name をセットアップします…" >&2
  mkdir -p "$DIR/$name"
  (cd "$DIR/$name" && uv venv -q -p 3.12 && uv pip install -q "$@")
  echo "OK: $DIR/$name"
}

setup voxcpm2 voxcpm==2.0.3 soundfile==0.14.0
setup qwen3 qwen-tts==0.1.1 transformers==4.57.3 accelerate==1.12.0 soundfile==0.14.0 librosa onnxruntime==1.31.1
