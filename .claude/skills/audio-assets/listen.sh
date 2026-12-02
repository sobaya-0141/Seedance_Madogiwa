#!/bin/bash
# 音を直接聴けないエージェント（Claude Code / Codex / Cursor）が、生成した動画・音声を Gemini に聴いてもらうための橋渡し。
# Whisper 等の文字起こしモデルを別に用意する代わりに使う（文字起こし経由より「声・読み・テンション」の判定が正確）。
# Gemini 系のエージェント（Gemini CLI / Antigravity）はこのスクリプトを使わず、read_file で自分の耳で直接聴く。
#
# usage: .claude/skills/audio-assets/listen.sh <clip.mp4|audio.wav> [--ref <voice_sample.wav>] [--lines <expected_lines.txt>] ["追加の質問"]
#   --ref   声サンプル（02_CHARACTERS/<Name>_voice.wav 等）を一緒に渡して「同じ声か」を比べさせる
#   --lines 台本どおりのセリフ（1行1セリフ、話者名: セリフ）。一字一句の照合に使う
#   質問を省くと、セリフ監査の既定チェックリスト（別人声・言い間違い・追加セリフ・読み・口パク・効果音被り）で報告させる
# 14MB を超えるファイルは Files API に一度アップロードしてから渡す（48時間で消える）。
# 課金: Gemini の通常の入力トークン（音声は約32トークン/秒）。15秒の章なら数百トークン。
# 出力: Gemini の所見（Markdown）。最終判断は人間の耳（ユーザー）で、ここでの合格を「聴いた」と報告しない。
set -euo pipefail

[ $# -ge 1 ] || { sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
MEDIA="$1"; shift
REF=""; LINES=""; Q=""
while [ $# -gt 0 ]; do
  case "$1" in
    --ref) REF="$2"; shift 2 ;;
    --lines) LINES="$2"; shift 2 ;;
    *) Q="$1"; shift ;;
  esac
done
[ -f "$MEDIA" ] || { echo "ERROR: $MEDIA が無い" >&2; exit 1; }

GAPI="${GEMINI_API_BIN:-}"
if [ -z "$GAPI" ]; then
  for c in "$(command -v gemini-api 2>/dev/null || true)" "$HOME/.local/bin/gemini-api" "$HOME/go/bin/gemini-api"; do
    if [ -n "$c" ] && [ -x "$c" ]; then GAPI="$c"; break; fi
  done
fi
[ -n "$GAPI" ] || { echo "ERROR: gemini-api が見つからない。先に gemini_setup.sh を実行する。無い環境ではユーザーに聴いてもらう" >&2; exit 1; }

input_arg() {  # 大きいファイルは Files API 経由
  local f="$1" size
  size=$(stat -f%z "$f" 2>/dev/null || stat -c%s "$f")
  if [ "$size" -gt 14000000 ]; then
    "$GAPI" files upload "$f" --wait --output-format json --jq '.name'
  else
    printf '%s' "$f"
  fi
}
MEDIA_IN=$(input_arg "$MEDIA")
args=(analyze --input "$MEDIA_IN")
if [ -n "$REF" ]; then args+=(--input "$(input_arg "$REF")"); fi

if [ -z "$Q" ]; then
  Q="あなたは日本語ドラマの音声監督です。1つ目のファイルが生成された動画（または音声）です。"
  [ -n "$REF" ] && Q="$Q 2つ目のファイルはそのキャラの正典の声サンプルです。"
  Q="$Q 音声を注意深く聴いて、次を日本語で報告してください。
1. 発話の書き起こし（話者ごと・時刻付き。聞き取れない箇所は［不明瞭］と書く）
2. 期待されるセリフとの差分（言い間違い・抜け・追加された台詞・読み間違い）"
  [ -n "$LINES" ] && Q="$Q
   期待されるセリフ:
$(cat "$LINES")"
  [ -n "$REF" ] && Q="$Q
3. 声サンプルと同じ人物の声に聞こえるか（高さ・声質・話し方。別人に聞こえる箇所は時刻付きで）"
  Q="$Q
4. 不自然さ: 不自然なアクセント・噛み・テンション違い・二重の声・セリフに被る効果音や音楽・途中で声が変わる箇所
5. 動画の場合: 口が動いている人と声が一致しているか、無言のはずの人の口が動いていないか
6. 総合判定: PASS / CHECK（人が聴くべき）/ FAIL と、その理由を1行"
fi
exec "$GAPI" "${args[@]}" "$Q"
