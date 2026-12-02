---
name: audio-assets
description: 窓際族物語の動画・ゲーム用の音素材（セリフ・ナレーションのTTS、BGM、効果音）を作り、生成した音声・動画を確認するワークフロー。規定の声がない役（ゲスト・オリジナル登場人物・名前のあるモブ）のセリフや新キャラの声サンプルをGemini TTSで作るとき、BGMをLyria 3.5で作る・ライブラリ（Lyria生成曲、同僚のSuno曲）から選ぶとき、効果音・環境音をLumina SFXで作るとき、生成されたmp4/wavのセリフ・声を確認するとき（直接聴けるエージェントは自分で聴く。聴けないエージェントは`listen.sh`でGeminiに聴かせる。Whisper等の文字起こしモデルは別に用意しない）に必ず使用する。
---

# 音素材制作ワークフロー（Gemini TTS / Lyria 3.5 / Lumina SFX / 聴いて確認）

**実行主体はClaude Code・Cursor・Codex・Gemini（Gemini CLI / Antigravity）のいずれでもよい**（`.agents/skills/`と`.cursor/skills/`にsymlinkしてある。Gemini CLI・Antigravityは`.agents/skills/`を直接読む）。エージェントごとの違いは「0. エージェント別の前提」だけで、手順は共通。

導入は2026-12-01。同僚（MMU・K9i-0）が先行して使い「どれもいい感じ」と推薦してきた構成で、MMU側の運用（`characters/VOICE_CAST.md`の「規定の声がない役はGemini TTS」、`CLAUDE.md`の「効果音はLumina SFX」）と揃えてある。

## 0. エージェント別の前提（これだけが違う）

| | Gemini系（Gemini CLI / Antigravity） | Claude Code / Codex / Cursor |
|---|---|---|
| 生成したwav・mp4の確認 | **`read_file`で自分で直接聴く・観る**。文字起こしモデル（Whisper等）や`gemini-api transcribe`を間に挟まない（文字にした時点で声・読み・テンションの情報が落ちて精度が下がる） | 音は聴けない。**`listen.sh`でGeminiに聴かせて所見をもらう**（`gemini-api`未設定の端末ではユーザーに聴いてもらう）。Whisper等を新たに入れない |
| 最終判断 | ユーザーの耳。エージェントの聴取は提示前の一次チェック | 同左。`listen.sh`の`PASS`を「聴いた」と報告しない |
| 画像の確認 | `read_file`で直接見る | Read（Claude Code）／画像閲覧（Codex・Cursor）で直接見る |
| 「Readで開く」という指示 | `read_file`で開くと読み替える | そのまま |

どのエージェントでも、**生成した音は数値（`check_voice.py`の相関・ASRの文字一致）だけで合格にしない**。`check_voice.py`は「添付したwavがそのまま鳴っているか」のスクリーニング専用で、声サンプル方式（H3が声を合成する方式）では使えない。

## 1. セットアップ確認（最初に1回）

```
.claude/skills/audio-assets/gemini_setup.sh
```

`gemini-api`（Google公式のGemini API CLI。TTS・音楽・音声/動画の理解を1バイナリで扱える）、`GEMINI_API_KEY`、ffmpeg、Lumina SFXの有無を確認し、無いものは導入手順を表示する。**導入（外部スクリプトの実行）とAPIキーの設定はユーザーに確認してから／ユーザー自身が行う**。エージェントはキーの値を扱わない・表示しない。

課金の目安（2026-12・公式料金表）:

| サービス | 料金 | 目安 |
|---|---|---|
| Gemini TTS `gemini-3.8-flash-tts` | 無料枠あり。有料は音声出力 US$9/100万トークン（25トークン/秒 ≒ 10秒で0.2円強） | 1本の動画のセリフ全部で2〜3円 |
| Lyria 3.5 `lyria-3.5` | 無料枠なし。**1曲 US$0.08** | 何曲か作ってライブラリで使い回す |
| Lumina SFX | 無料（ローカルCPU・APIキー不要） | 効果音・環境音は全部これ |
| `listen.sh`（Gemini入力） | 通常の入力トークン（音声 約32トークン/秒） | 15秒の章で数百トークン |

Google AI Pro の特典クレジット（約US$10）で賄える規模。Lyriaだけは曲数に比例するので、作る前に曲数とUS$0.08×曲数をユーザーに伝えて了承を取る。

## 2. Gemini TTS（規定の声がない役のセリフ・新キャラの声サンプル）

**使う場面**（配役の正典は`02_CHARACTERS/VOICE_CAST.md`。既存メンバーの声は変えない）:

- `VOICE_CAST.md`に配役が無い役: ゲスト、オリジナル登場人物、名前のあるモブ、英語など日本語以外のセリフ。
- 新しいキャラの声サンプル（`02_CHARACTERS/<Name>_voice.wav`、3〜8秒）を作るとき。Irodori-TTSのキャプション指定（参照音声なし）と並ぶ標準の作り方で、**日本語がH3の素の生成ボイスより自然でわざとらしくない**（同僚の実測）。
- 既存メンバーには使わない（本人の声サンプル＝Irodori-TTS、たこさん・とーくん＝VOICEVOXが正典）。

**手順**:

1. **オーディション**: 候補の声を2〜3本選び、短いセリフ1本ずつ作ってユーザーに聴いてもらう。声の一覧は`gemini-api voices list`（プリビルト30声＋拡張ライブラリ）。MMUでの採用実績: 若い女性ヒロイン=`Leda`、劇場予告ナレーター=`Enceladus`。
2. **生成**:

```
.claude/skills/audio-assets/gemini_tts.sh "セリフテキスト" 03_SCRIPTS/<NN>_<slug>/clipN_lineM_<char>.wav <Voice> ["style"]
```

   - 本文は**実際に発話される日本語そのまま**。読み間違いは本文をかなに直して作り直す（台本の表記は変えない。`h3-dialogue-kana-readings`と同じ扱い）。
   - 演技は第4引数の短いstyle（"softly", "whispered urgently"）か、本文中の短いタグ（`[sighs]` `[whispering]` `[excited]`、公式の`<laugh>` `<short pause>`等）だけ。**長いト書きは本文として読み上げられる**ので書かない。強調したい語は大文字（英語）か読点で区切る。
   - 出力は前後無音トリム（先頭0.1秒・末尾0.2秒）・75Hzハイパス・48kHz mono・リミッター済み。`OK:`行の秒数をDialogue audio表に記録する。
3. **確認**: 「0. エージェント別の前提」どおりに聴く（直接、または`listen.sh out.wav --lines lines.txt`）。見るのは冒頭のリップノイズ・読み間違い・アクセント・テンション。NGは本文かstyleを直して作り直す（速度変更などの後加工はしない）。
4. **記録**: Dialogue audio表に`Gemini TTS (gemini-3.8-flash-tts, voice Leda, style "softly")`のようにモデル・声・styleを残す。**同じ入力でも毎回同じ音にはならない**（シード指定なし）ので、採用wavそのものを正典として保管する。
5. **声サンプルとして登録する場合**: ユーザーが採用した3〜8秒のwavを`02_CHARACTERS/<Name>_voice.wav`に置き、`VOICE_CAST.md`とキャラ設定mdの「声ファイル：」行を更新する。以後そのキャラは「Irodori-TTS（参照音声＝そのwav）」でもGemini TTSの同じ声でも作れる。H3の声サンプル方式では、このwavを`<Audio N>`としてそのまま渡す。

クレジット: VOICEVOXのような動画内表記の義務はない（Gemini APIの利用規約に従う。生成音声にはSynthIDの透かしが入る）。

## 3. BGM（Lyria 3.5 とライブラリ）

**原則: 動画生成モデルに劇伴を作らせず（`Music: no background music`が既定）、仕上げで後載せする。曲は`04_GAME_ASSETS/audio/bgm/`のライブラリから選び、無い雰囲気のときだけ作る。**

1. まず`04_GAME_ASSETS/audio/bgm/README.md`の表から用途に合う曲を探す。同僚のSuno曲（本人から使用の了承あり）は`04_GAME_ASSETS/audio/bgm/mmu_suno/`に取り込み済み（動画汎用`video_bgm/` 9曲・ゲーム向けループ`frontier_bgm/` 12曲。取得元コミットは`SOURCE.md`、曲ごとの用途は各セットの`README.md`）。クレジットは「音楽: Suno」。
2. 無ければLyria 3.5で作る。**作る前に曲数×US$0.08を伝えて了承を取る**。

```
.claude/skills/audio-assets/lyria_music.sh "Light ukulele and acoustic guitar, 108 BPM, playful staccato rhythm, warm and quiet, about 90 seconds, loopable ending." 04_GAME_ASSETS/audio/bgm/ukulele_playful_90s.mp3
```

   - プロンプトは英語で、楽器・テンポ(BPM)・リズム・強弱・長さを具体的に（seedanceの`Music:`の書き方と同じ。ムード語だけは禁止）。既定で"Instrumental only, no vocals."を足す（歌はセリフと被る）。
   - 長さはプロンプトでしか指定できない（パラメータ無し）。シード無しで毎回違う曲になるので、良かった曲はファイルとして残す。
   - 作った曲は`04_GAME_ASSETS/audio/bgm/README.md`の表に ファイル名・用途・モデル・プロンプト・日付 を追記する（曲ごとに作り直さず使い回すため）。
3. 後載せの方法: `/no-image-video`の`finish_cinematic.py --music <path>`、`/local-video`ステップ8のffmpeg（`amix`でセリフの下に小さく）、`/seedance`はCapCutのタイムライン。**セリフの下は劇伴を-18〜-22dB程度に下げ、セリフの明瞭さを優先する**。ffmpegで後載せする例（`<END>`は動画の長さ秒）:

```
ffmpeg -y -i final_draft.mp4 -stream_loop -1 -i 04_GAME_ASSETS/audio/bgm/<slug>.mp3 \
  -filter_complex "[1:a]volume=-20dB,afade=t=out:st=<END-2>:d=2[bgm];[0:a][bgm]amix=inputs=2:duration=first:dropout_transition=0:normalize=0[a]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k final.mp4
```
4. Sunoより「しょぼい」が動画用途には十分（同僚評）。Suno曲が合うならそちらを優先してよい。

## 4. 効果音・環境音（Lumina SFX）

動画の後付け効果音・環境音、ゲームのSE・足音・UI音は、手書きのサイン波・ノイズ合成スクリプトを書かず、**グローバルスキル Lumina SFX**（`LuminaBench/lumina-sfx`。CC0実録音ベース・ローカルCPU・無料・APIキー不要）を使う。

- 置き場所: この端末では`tools/lumina-sfx/`に公式リポジトリ（`LuminaBench/lumina-sfx`）のcloneがある（git管理外・2026-11-30取得）。**`tools/lumina-sfx/SKILL.md`をReadで開き、その指示どおりそのディレクトリで`npm`コマンドを実行する**（初回は`npm install`）。無い端末では、ユーザーに確認のうえ`git clone https://github.com/LuminaBench/lumina-sfx tools/lumina-sfx`か、グローバルスキルとして`npx skills add LuminaBench/lumina-sfx -g`（Node.js 22.20以上。各エージェントのスキル一覧に`lumina-sfx`が現れる）。`gemini_setup.sh`がどちらも探す。
- 書き出したwavは必ず聴いて（0章の方法で）採用する: 異物の混入・ループのつなぎ目・音量バランス。数値QAだけで合格にしない。
- ライセンスは Lumina Open Game Audio License 1.0（個人・商用ロイヤリティフリー・クレジット不要）。元サンプル集の再配布はしない。
- 生成モデルに効果音を鳴らさせる場合（`Soundscape:`）と二重にならないよう、後載せするSEは`Soundscape:`に書かない。

## 5. 生成した動画・音声の確認（セリフ監査）

```
# 直接聴けないエージェント: Geminiに聴かせる（声サンプルと期待セリフを添えると精度が上がる）
.claude/skills/audio-assets/listen.sh 03_SCRIPTS/<run>/out/ch3.mp4 --ref 03_SCRIPTS/<run>/Fukuchan_voice.wav --lines 03_SCRIPTS/<run>/ch3_lines.txt
```

- 見る項目は共通: 話者ごとに声が別人になっていないか／サンプルの声に似ているか／セリフが一字一句どおりか（言い間違い・追加の台詞）／読み・アクセント／喋っている人の口だけが動いているか／効果音や劇伴がセリフに被っていないか。
- 結果は章ごとに PASS / CHECK / FAIL で台帳（`script.md`末尾か`REVISIONS.md`）に残す。CHECK以上はユーザーに該当箇所の時刻を伝えて聴いてもらう。
- 14MB超の動画は`listen.sh`が自動でFiles APIにアップロードする（48時間で消える。ユーザーの素材をクラウドに送ることになるので、社外秘の素材は事前に確認）。
- `check_voice.py`（`.claude/skills/no-image-video/`）はセリフwav方式（添付wavをそのまま鳴らす方式）のスクリーニングにだけ使い、0.9未満は上の方法で聴く。

## 完了条件

- [ ] `gemini_setup.sh`がREADY（または未導入の手順をユーザーに案内した）
- [ ] 課金が発生するLyriaは、曲数と金額を伝えて了承を得てから作った
- [ ] 作った音声・曲・効果音はすべて聴いて（直接、`listen.sh`、またはユーザー）採用を決めた。聴いていないものを「確認済み」と書いていない
- [ ] Dialogue audio表・BGMライブラリの表に、モデル・声・style・プロンプトを記録した
- [ ] 既存メンバーの声は`VOICE_CAST.md`どおりで、Gemini TTSは規定の声がない役・新キャラの声サンプルにだけ使った
