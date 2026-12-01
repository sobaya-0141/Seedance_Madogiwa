#!/bin/bash
# 音素材スキル（/audio-assets）の導入状態チェック。未導入のものは導入手順を表示する。
#
# usage: .claude/skills/audio-assets/gemini_setup.sh
#
# 確認するもの:
#   1. gemini-api（Google公式 Gemini API CLI）… Gemini TTS / Lyria 3.5 / 「Geminiに聴かせる」橋渡しに使う
#   2. GEMINI_API_KEY（環境変数・シェルrc・gemini-api configure のいずれか）
#   3. ffmpeg / ffprobe … 生成音声の無音トリム・48kHz化・尺の計測
#   4. Lumina SFX（効果音。ローカル・無料）… Node.js 22.20+ と グローバルスキルの有無
# 終了コード: 0=TTS/BGMが使える, 1=gemini-api未導入またはキー未設定
set -uo pipefail

ok=0
say() { printf '%s\n' "$*"; }

say "== 1. gemini-api CLI =="
GAPI="${GEMINI_API_BIN:-}"
if [ -z "$GAPI" ]; then
  for c in "$(command -v gemini-api 2>/dev/null || true)" "$HOME/.local/bin/gemini-api" "$HOME/go/bin/gemini-api"; do
    if [ -n "$c" ] && [ -x "$c" ]; then GAPI="$c"; break; fi
  done
fi
if [ -n "$GAPI" ]; then
  say "  OK: $GAPI ($("$GAPI" version 2>/dev/null | head -1))"
else
  ok=1
  say "  NOT INSTALLED. 公式の導入手順（https://github.com/google-gemini/gemini-api-cli）:"
  say "    curl -fsSL https://raw.githubusercontent.com/google-gemini/gemini-api-cli/main/scripts/install.sh | bash"
  say "    （または go install github.com/google-gemini/gemini-api-cli/cmd/gemini-api@latest、"
  say "      または GitHub Releases の macOS 用アーカイブを PATH に置く。~/.local/bin に入ることが多い）"
  say "  導入は外部スクリプトの実行を伴うので、ユーザーに確認してから行う。"
fi

say "== 2. GEMINI_API_KEY =="
key_src=""
if [ -n "${GEMINI_API_KEY:-}" ]; then key_src="environment"; fi
if [ -z "$key_src" ]; then
  for rc in .zshrc .zprofile .zshenv .bashrc .bash_profile .profile; do
    if [ -f "$HOME/$rc" ] && grep -Eq '^\s*export\s+GEMINI_API_KEY=' "$HOME/$rc"; then key_src="$HOME/$rc"; break; fi
  done
fi
if [ -z "$key_src" ] && [ -n "$GAPI" ] && "$GAPI" whoami >/dev/null 2>&1; then key_src="gemini-api configure (keychain/config.yaml)"; fi
if [ -n "$key_src" ]; then
  say "  OK: key found via $key_src（値は表示しない）"
else
  ok=1
  say "  NOT SET. Google AI Studio（https://aistudio.google.com/）でAPIキーを作り、次のどちらかで設定する:"
  say "    export GEMINI_API_KEY=\"...\"   # ~/.zshrc などに追記（エージェントのシェルは非対話のことが多いので rc への追記が確実）"
  say "    gemini-api configure --api-key \"...\"   # OSキーチェーンに保存（gemini-api whoami で確認）"
  say "  キーの入力はユーザー自身が行う（エージェントはキーの値を扱わない）。"
  say "  課金: Gemini TTS は無料枠あり・有料でも1本の動画のセリフ全部で数円。Lyria 3.5 は無料枠なし・1曲 US\$0.08。"
fi

say "== 3. ffmpeg / ffprobe =="
if command -v ffmpeg >/dev/null && command -v ffprobe >/dev/null; then
  say "  OK: $(ffmpeg -version | head -1 | cut -d' ' -f1-3)"
else
  ok=1; say "  NOT INSTALLED: brew install ffmpeg"
fi

say "== 4. Lumina SFX（効果音・ローカル・無料） =="
node_ok=0
if command -v node >/dev/null; then
  v=$(node --version | sed 's/^v//'); maj=${v%%.*}; rest=${v#*.}; min=${rest%%.*}
  if [ "$maj" -gt 22 ] || { [ "$maj" -eq 22 ] && [ "$min" -ge 20 ]; }; then node_ok=1; say "  node v$v OK"; else say "  node v$v は古い（Lumina SFXは Node.js 22.20 以上）"; fi
else
  say "  node が無い（Lumina SFXは Node.js 22.20 以上が必要）"
fi
lum=""
REPO_ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
for d in "$REPO_ROOT/tools/lumina-sfx" "$HOME/.claude/skills/lumina-sfx" "$HOME/.agents/skills/lumina-sfx" "$HOME/.codex/skills/lumina-sfx" "$HOME/.gemini/skills/lumina-sfx" "$HOME/.cursor/skills/lumina-sfx"; do
  if [ -f "$d/SKILL.md" ]; then lum="$d"; break; fi
done
if [ -n "$lum" ]; then
  say "  OK: Lumina SFX at $lum（SKILL.md を読んで、その指示どおりそのディレクトリで npm コマンドを実行する）"
  [ -d "$lum/node_modules" ] || say "  note: node_modules が無い。初回は (cd $lum && npm install) が必要"
else
  say "  NOT INSTALLED（任意・効果音を作るときだけ必要）。グローバルスキルとして導入する（ユーザーに確認してから）:"
  say "    npx skills add LuminaBench/lumina-sfx -g"
  say "  導入後は各エージェントのスキル一覧に lumina-sfx が出る。APIキー不要・CPUだけで動く。"
fi

say
if [ "$ok" -eq 0 ]; then say "READY: Gemini TTS / Lyria 3.5 / listen.sh が使える"; else say "NOT READY: 上の手順に従って導入・設定してから使う（Lumina SFX は任意）"; fi
exit "$ok"
