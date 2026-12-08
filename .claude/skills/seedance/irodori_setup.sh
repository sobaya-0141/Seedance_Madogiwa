#!/bin/bash
# irodori_speak.sh が使う Irodori-TTS のコードを2系統セットアップ（または更新）する。
# 使い方: irodori_setup.sh
# 上流のv5コードはv5のチェックポイント専用で、v4.1-Small・v4-Largeを読めないため、コードを分けて置く:
#   IRODORI_TTS_DIR    （既定: ~/irodori_tts）   … 上流main（v5以降）。irodori_speak.sh が実行時に自動更新する
#   IRODORI_TTS_V4_DIR （既定: ~/irodori_tts_v4）… 上流のタグv4に固定（v4.1-Small・v4-Large用）
# v5の依存のsentencepiece 0.1.99はPython 3.12向けのwheelが無くソースからビルドされ、cmakeが要る。
# cmakeが無い端末では、PyPIのcmake（Kitware公式）を一時venvに入れてビルドの間だけPATHに足す（端末には残さない）。
# モデル本体は初回の合成時にHugging Faceから自動ダウンロードされる（v5-Small 約5GB）。
set -eu

MAIN_DIR="${IRODORI_TTS_DIR:-$HOME/irodori_tts}"
V4_DIR="${IRODORI_TTS_V4_DIR:-$HOME/irodori_tts_v4}"
REPO_URL="https://github.com/Aratako/Irodori-TTS.git"
EXTRA="${IRODORI_TTS_SYNC_EXTRA:-cpu}"
command -v uv >/dev/null || { echo "ERROR: uvが必要です（brew install uv）" >&2; exit 1; }

TMP=""
trap '[ -n "$TMP" ] && rm -rf "$TMP"' EXIT
if ! command -v cmake >/dev/null; then
  TMP=$(mktemp -d)
  uv venv -q "$TMP/venv" && uv pip install -q --python "$TMP/venv/bin/python" cmake
  command -v nproc >/dev/null || printf '#!/bin/sh\nsysctl -n hw.ncpu\n' > "$TMP/venv/bin/nproc"
  chmod +x "$TMP/venv/bin/"* 2>/dev/null || true
  export PATH="$TMP/venv/bin:$PATH"
fi
# cmake 4系はsentencepiece 0.1.99の古いcmake_minimum_requiredを拒否するため
export CMAKE_POLICY_VERSION_MINIMUM=3.5

# v4系（タグv4に固定）
if [ ! -f "$V4_DIR/infer.py" ]; then
  echo "INFO: $V4_DIR にタグv4のコードを設置します…" >&2
  git -c advice.detachedHead=false clone -q --branch v4 "$REPO_URL" "$V4_DIR"
fi
(cd "$V4_DIR" && uv sync -q --extra "$EXTRA")
echo "OK: ${V4_DIR}（$(git -C "$V4_DIR" describe --tags 2>/dev/null)・v4.1-Small / v4-Large用）"

# v5以降（main）
if [ ! -f "$MAIN_DIR/infer.py" ]; then
  echo "INFO: $MAIN_DIR に最新版を設置します…" >&2
  git clone -q "$REPO_URL" "$MAIN_DIR"
elif [ -e "$MAIN_DIR/.git" ]; then
  git -C "$MAIN_DIR" fetch -q origin main
  git -C "$MAIN_DIR" merge -q --ff-only origin/main \
    || { echo "ERROR: $MAIN_DIR を最新版に更新できません（未コミットの変更？）" >&2; exit 1; }
fi
(cd "$MAIN_DIR" && uv sync -q --extra "$EXTRA")
echo "OK: ${MAIN_DIR}（$(git -C "$MAIN_DIR" log -1 --format='%h %s')・v5以降用）"
