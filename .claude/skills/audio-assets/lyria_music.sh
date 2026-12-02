#!/bin/bash
# Lyria 3.5（gemini-api music）で BGM を1曲作る。**1曲 US$0.08 の課金**（無料枠なし）。
# 作る前にユーザーの了承を取り、作った曲は 04_GAME_ASSETS/audio/bgm/ に登録して使い回す（曲ごとに作り直さない）。
#
# usage: .claude/skills/audio-assets/lyria_music.sh "英語のプロンプト" <out.mp3|out.wav|out_dir/> [--vocals]
#   プロンプトは 楽器・テンポ(BPM)・リズム・強弱・長さ("about 90 seconds") を具体的に書く。
#   既定で "Instrumental only, no vocals." を末尾に足す（動画の劇伴はセリフと被るので歌なしが既定）。--vocals で足さない。
#   出力先がディレクトリのときはCLIが付けたファイル名で保存される（標準出力にパスが出る）。
# 環境変数: GEMINI_API_BIN（gemini-api のパス）, LYRIA_MODEL（既定: CLIの既定 lyria-3.5。30秒クリップで試すなら lyria-3-clip-preview）
set -euo pipefail

if [ $# -lt 2 ]; then sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 2; fi
PROMPT="$1"; OUT="$2"; VOCALS=0
[ "${3:-}" = "--vocals" ] && VOCALS=1

GAPI="${GEMINI_API_BIN:-}"
if [ -z "$GAPI" ]; then
  for c in "$(command -v gemini-api 2>/dev/null || true)" "$HOME/.local/bin/gemini-api" "$HOME/go/bin/gemini-api"; do
    if [ -n "$c" ] && [ -x "$c" ]; then GAPI="$c"; break; fi
  done
fi
[ -n "$GAPI" ] || { echo "ERROR: gemini-api が見つからない。先に gemini_setup.sh を実行する" >&2; exit 1; }

if [ "$VOCALS" -eq 0 ] && ! printf '%s' "$PROMPT" | grep -qi "instrumental"; then
  PROMPT="$PROMPT Instrumental only, no vocals."
fi
case "$OUT" in */) mkdir -p "$OUT" ;; *) mkdir -p "$(dirname "$OUT")" ;; esac

echo "Lyria 3.5: 1曲 US\$0.08 が課金される（ユーザーの了承済みであること）" >&2
args=(music --out "$OUT")
[ -n "${LYRIA_MODEL:-}" ] && args+=(-m "$LYRIA_MODEL")
RES=$("$GAPI" "${args[@]}" "$PROMPT")
echo "$RES"
FILE=$(printf '%s\n' "$RES" | grep -Eo '[^[:space:]]+\.(mp3|wav)' | tail -1 || true)
[ -z "$FILE" ] && FILE="$OUT"
if [ -f "$FILE" ]; then
  DUR=$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$FILE" 2>/dev/null || echo "?")
  printf 'OK: %s %ss (Lyria %s)\nprompt: %s\n' "$FILE" "$DUR" "${LYRIA_MODEL:-lyria-3.5}" "$PROMPT"
  echo "→ 04_GAME_ASSETS/audio/bgm/README.md の表に ファイル名・用途・モデル・プロンプト・日付 を追記する"
fi
