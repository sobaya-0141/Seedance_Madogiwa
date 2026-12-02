#!/bin/bash
# Gemini TTS（gemini-api tts）でセリフ・ナレーションの wav を1本作る。
#
# usage: .claude/skills/audio-assets/gemini_tts.sh "セリフテキスト" <out.wav> <Voice> [style]
#   Voice : Gemini のプリビルト声の名前（Leda / Enceladus / Kore / Puck / Charon / Aoede ...）。
#           一覧は `gemini-api voices list` または公式ドキュメント（speech-generation）。
#   style : 任意。短い演技指示（英語推奨: "softly", "whispered urgently", "cheerful"）。
#           長いト書きは入れない（本文として読まれる）。本文中の演技は `[sighs]` `[whispering]` 等の短い角括弧タグ、
#           または `<laugh>` `<short pause>` 等の公式インラインタグだけを使う。
#
# 出力: 前後の無音をトリム（先頭約0.1秒・末尾約0.2秒だけ残す。Irodori/VOICEVOXのスクリプトと同じ）し、
#       75Hzハイパス・48kHz mono・軽いリミッターをかけた wav。最後に "OK: <path> <秒>s (...)" を1行出す。
#       この行の秒数を Dialogue audio 表に記録する。
# 環境変数:
#   GEMINI_API_BIN    gemini-api のパス（既定: PATH → ~/.local/bin → ~/go/bin）
#   GEMINI_TTS_MODEL  モデルを明示したいときだけ（例: gemini-3.8-flash-lite-tts）。未設定なら CLI の既定（gemini-3.8-flash-tts）
#   GEMINI_TTS_NO_POST=1  ffmpeg の後処理を行わず生の 24kHz wav をそのまま出す
set -euo pipefail

if [ $# -lt 3 ]; then
  sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 2
fi
TEXT="$1"; OUT="$2"; VOICE="$3"; STYLE="${4:-}"

GAPI="${GEMINI_API_BIN:-}"
if [ -z "$GAPI" ]; then
  for c in "$(command -v gemini-api 2>/dev/null || true)" "$HOME/.local/bin/gemini-api" "$HOME/go/bin/gemini-api"; do
    if [ -n "$c" ] && [ -x "$c" ]; then GAPI="$c"; break; fi
  done
fi
if [ -z "$GAPI" ]; then
  echo "ERROR: gemini-api が見つからない。先に .claude/skills/audio-assets/gemini_setup.sh を実行する" >&2; exit 1
fi

mkdir -p "$(dirname "$OUT")"
RAW="${OUT%.wav}_raw.wav"
args=(tts --voice "$VOICE" --out "$RAW")
[ -n "$STYLE" ] && args+=(--style "$STYLE")
[ -n "${GEMINI_TTS_MODEL:-}" ] && args+=(-m "$GEMINI_TTS_MODEL")
"$GAPI" "${args[@]}" "$TEXT" >/dev/null
[ -s "$RAW" ] || { echo "ERROR: $RAW が生成されなかった" >&2; exit 1; }

if [ "${GEMINI_TTS_NO_POST:-0}" = "1" ]; then
  mv "$RAW" "$OUT"
else
  ffmpeg -y -v error -i "$RAW" \
    -af "silenceremove=start_periods=1:start_threshold=-42dB:start_silence=0.10,areverse,silenceremove=start_periods=1:start_threshold=-42dB:start_silence=0.20,areverse,highpass=f=75,aresample=48000,alimiter=limit=0.92" \
    -ar 48000 -ac 1 "$OUT"
  rm -f "$RAW"
fi
DUR=$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$OUT")
printf 'OK: %s %.2fs (Gemini TTS %s, voice %s%s)\n' "$OUT" "$DUR" "${GEMINI_TTS_MODEL:-gemini-3.8-flash-tts}" "$VOICE" "${STYLE:+, style \"$STYLE\"}"
