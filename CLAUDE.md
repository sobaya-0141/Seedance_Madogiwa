# 窓際族物語 Production Kit

「窓際族物語」のIP（世界観・キャラクター設定）と、それを使った制作物（Seedance向け動画、今後はゲームも）を管理するモノレポ。

## 参照ファイル（IPの原典）
- 世界観: `01_WORLD/WORLD_BIBLE.md`
- 正史エピソード年表: `01_WORLD/STORY_TIMELINE.md`（これまでの出来事。全て現実として扱い、夢オチは採用しない）
- キャラクター設定: `02_CHARACTERS/*.md`（各キャラのNG変更＝デザイン上変えてはいけない要素に注意）
- 台本・生成済みプロンプト: `03_SCRIPTS/`
- ゲーム用アセット（ボクセル）: `04_GAME_ASSETS/voxel/`（全キャラのリグ付きボクセルモデル`.glb`は`04_GAME_ASSETS/voxel/models/`が正典。`tools/build_*_voxel_model.py`から生成するため手作業で編集しない。新規ゲームはモデルをコピーせず、`public/models/`等からここへの相対symlinkで参照する。リグ仕様は`04_GAME_ASSETS/voxel/VOXEL_CHARACTER_KIT.md`を参照）
- ゲーム用アセット（非ボクセル3Dモデル）: `04_GAME_ASSETS/models3d/`（共同開発者リポジトリ K9i-0/madogiwa-multimedia-universe の採用GLB。スケルトン＋アニメーション付き。取得元コミットと各モデルの情報は同ディレクトリのREADME。2Dゲーム用の4方向の立ち絵（透過PNG）は`sprites/`にあり、`tools/render_sprites/`で作り直せる。ゲームからはコピーせず相対symlinkで参照する）
- ゲーム用アセット（背景・小物の3Dモデル、テクスチャ）: `04_GAME_ASSETS/models3d/kenney/`（Kenney の CC0 モデル）と `04_GAME_ASSETS/textures/`（Poly Haven・ambientCG の CC0 PBR テクスチャ）。取得元は各README。ゲームからはコピーせず、使うファイルだけを相対symlinkで参照する
- ゲーム用アセット（完成動画）: `04_GAME_ASSETS/videos/`（Seedance/CapCutで制作したゲーム組み込み用の完成動画が正典。ゲームからはコピーせず`public/videos/`からの相対symlinkで参照する）

## スキル（制作ワークフロー）

- **Shorts加工** (`/shorts-video`): 自作・同僚作の採用済み短編を縦9:16へ編集し、メンバー色字幕・元音声・必要クレジットを保って投稿準備する。単独で使えるRemotionテンプレート付き。詳細: `.claude/skills/shorts-video/SKILL.md`
制作物ごとのワークフローはスキルに分離している。該当する作業ではスキルを呼び出して従うこと。

- **Seedance動画制作** (`/seedance`): ユーザーからストーリー（あらすじ）を渡されたら、このスキルに従って台本＋Seedanceプロンプト＋セリフ音声（VOICEVOX/ボイスクローンはIrodori-TTS・VoxCPM2・Qwen3-TTSの3エンジンで候補を作って選ぶ。配役の正典は`02_CHARACTERS/VOICE_CAST.md`）＋Codex参考画像を作成する。詳細: `.claude/skills/seedance/SKILL.md`
- **ローカル動画制作** (`/local-video`): ユーザーから「**ローカルで動画作成して**」と指示されたら、`/seedance`ではなくこのスキルを使う。動画生成をクラウド（CapCut/Seedance）ではなくローカルのMiniMax H3（ComfyUI）で行い、キーフレームはdraw-things-cli、画像検証はQwen3-VL（Ollama）、音声はIrodori-TTS/VOICEVOX、結合はffmpegと全工程をローカルで完結させる。Claude Code・Cursor・Codex・Gemini（Gemini CLI / Antigravity）のいずれからも実行できる。詳細: `.claude/skills/local-video/SKILL.md`
- **Colab動画制作** (`/colab-video`): ローカルにCUDA GPUが無くMiniMax H3を実行できない環境で、動画生成工程だけをGoogle Colabで実行するスキル。ユーザーから「**Colabで動画を作って**」「H3をColabで回して」「**LTXで動画を作って**」と指示されたときに使う。**素材（キーフレーム・音声・プロンプト）は動画スキルで制作済みのランから受け取るのが既定**（seedanceランをチャプターへ変換する手順はSKILL内7〜8章）。最終結合はローカルのまま、動画生成のみ同梱ノートブックでColabに切り出す（H3=`h3_colab.ipynb`、セリフなしI2VチャプターはLTX-2.5=`ltx25_colab.ipynb`も選べる。セリフのwav駆動リップシンクはH3のみ）。無料T4は配管検証用、本番生成はL4/A100（Pay As You Go / Colab Pro）。Claude Code・Cursor・Codex・Gemini（Gemini CLI / Antigravity）のいずれからも実行できる（`local-video`と同じ扱い）。詳細: `.claude/skills/colab-video/SKILL.md`
- **Vast.aiでGPUを借りて生成** (`/vast-gpu`): ColabでA100が割り当てられないとき、`/colab-video`で作ったH3パッケージ（バンドルzip＋ノートブック）を、Vast.aiで時間貸しのA100を借りてそのまま回す。ユーザーから「Vast.aiで回して」「外部のGPUを借りて」と頼まれたときに使う。借りる前に見積りと課金設定（自動チャージ）を伝えて了承を取り、回収後は必ずインスタンスを削除する（2026-11実績: A100 40GBで768p・15秒の章が約24分、6章で$2.60）。詳細: `.claude/skills/vast-gpu/SKILL.md`
- **画像なし動画制作** (`/no-image-video`): ユーザーから「**画像なしで動画を作って**」「キーフレームなしで動画を作って」「シートだけで動画を作って」と指示されたら、`/seedance`・`/local-video`ではなくこのスキルを使う。チャプター毎のキーフレーム画像を作らず、**プロンプト＋キャラクターシート＋声サンプルだけ**をMiniMax H3（全チャプターR2V）に渡して生成する。**セリフ音声はローカルで作らず、各キャラの声サンプル（`02_CHARACTERS/<Name>_voice.wav`）を声色の参照として渡し、H3にセリフを喋らせるのが既定**（2026-10-29〜。従来のセリフwav方式は互換として残す）。大まかな指示→チャプター分割案→チャプター毎の動き（開始配置・ビート・終了状態・カメラ）を人間に確認→全チャプター`APPROVED`→プロンプト作成、の段階ゲートで進め、確定前にプロンプトを書かない。画風の注意文（Style line）はそのチャプターに映るキャラ・物だけを最小限で書き、登場しないキャラや出てこない物を列挙しない。画面に映るモブキャラはラン専用シート`Mob_<slug>_sheet.png`を必ず作って渡す。動画生成の実行は`/colab-video`（Colab・R2Vノートブック）、`/local-video`ステップ7（ローカルCUDA）、または`/wan3-video`（Wan 3.0 API）。**既定は「映画品質モード」**（公式Ref2VA 6セクション形式のプロンプト・1回の生成の中で複数カット・各章1テイク・`finish_cinematic.py`でシネスコ仕上げ）。Claude Code・Cursor・Codex・Gemini（Gemini CLI / Antigravity）のいずれからも実行できる。詳細: `.claude/skills/no-image-video/SKILL.md`
- **Wan 3.0動画制作** (`/wan3-video`): ユーザーから「**Wanで動画を作って**」「Wan 3.0で」「最高画質で」と指示されたとき、または`/no-image-video`のランを同じプロンプト・シート・音声でWan 3.0でも生成するときに使う。Alibaba Cloud Model StudioのAPIで2208x948（21:9）・最大30秒/本を直接生成する（2026-10の比較でH3より明確に高画質）。最初に`wan3_setup.py`でAPIキーとホストを確認し、未設定の端末ではユーザーに設定手順を案内する。**課金されるので送信前に必ず見積りを提示して了承を取る**。セリフwavは公開URL（Google Drive可）で渡す。Claude Code・Cursor・Codex・Gemini（Gemini CLI / Antigravity）のいずれからも実行できる。詳細: `.claude/skills/wan3-video/SKILL.md`
- **音素材制作** (`/audio-assets`): 規定の声がない役（ゲスト・オリジナル登場人物・名前のあるモブ）のセリフや新キャラの声サンプルをGemini TTSで作る、BGMをLyria 3.5で作る／`04_GAME_ASSETS/audio/bgm/`のライブラリ（同僚MMUのSuno曲を含む）から選ぶ、効果音・環境音をLumina SFX（ローカル・無料）で作る、生成したmp4/wavのセリフ・声を確認する（直接聴けるエージェントは自分で聴く。聴けないエージェントは`listen.sh`でGeminiに聴かせる。Whisper等は入れない）ときに使う。最初に`gemini_setup.sh`で`gemini-api`とAPIキーを確認し、未設定ならユーザーに案内する。Lyriaは1曲US$0.08の課金なので曲数を伝えて了承を取る。Claude Code・Cursor・Codex・Gemini（Gemini CLI / Antigravity）のいずれからも実行できる。詳細: `.claude/skills/audio-assets/SKILL.md`
- **作曲（ボーカル入りの歌）** (`/music3-song`): ユーザーから「Music 3で曲を作って」「テーマソング（主題歌・挿入歌・キャラソン）を作って」「歌を作って」と頼まれたときに使う。オープンウェイトのMiniMax Music 3で、歌詞＋英語の曲説明から最長5分の歌（44.1kHzステレオwav）を作る。用途・言語・長さ・曲調・ボーカル・歌詞を質問形式で詰め、歌詞と説明文の承認後に、Google ColabのL4（`colab_run.py`・既定）かVast.aiで借りたGPU（`vast_send.sh`）で生成する（2026-12実績: L4で60秒の曲が1本4〜5分）。長い生成の前に8秒の試し撮りで保存・回収まで通す（1回目に45分の生成を保存バグで失った反省）。歌のないBGMは従来どおり`/audio-assets`。Claude Code・Cursor・Codex・Gemini（Gemini CLI / Antigravity）のいずれからも実行できる。詳細: `.claude/skills/music3-song/SKILL.md`
- **画像検証** (`/image-validation`): 動画制作スキル（`/seedance`・`/local-video`）で生成されたキーフレーム・参考画像を、動画生成に投入する前に検証するときに使用する。台本の台帳（Prop state ledger / Scene ledger / Fixture layout）と突き合わせ、プロンプト一致・物理整合（ドアノブ位置・ビール残量等）・時間帯/天気の連続性（昼夜ジャンプ防止）をQwen3-VL（Ollama）＋Claude目視の二重チェックで検証し、修正リスト（`fix_list.md`）を確定させる（再生成自体は生成元スキルのルールに従う）。Claude Code・Cursor・Codex・Gemini（Gemini CLI / Antigravity）のいずれからも実行できる（VLM検証にはOllamaが必要。無い環境ではスキル記載のフォールバックに従う）。詳細: `.claude/skills/image-validation/SKILL.md`
- **ボクセルモデル制作** (`build-voxel-character-from-image`): キャラクターの参照画像からリグ付きボクセルGLBを作成・修正するときに使用する。成果物は`04_GAME_ASSETS/voxel/`に配置する。詳細: `.claude/skills/build-voxel-character-from-image/SKILL.md`
- **2Dゲーム制作** (`/2d-game`): 2Dゲームを新規作成するとき、およびSeedanceで制作した完成動画（添付mp4）をオープニング/イベントのカットシーンとしてゲームに組み込むときに使用する。完成動画の正典置き場は`04_GAME_ASSETS/videos/`（ゲームからは`public/videos/`の相対symlinkで参照）。詳細: `.claude/skills/2d-game/SKILL.md`
- **Godotゲーム制作** (`godot-game`): ユーザーから「Godotでゲームを作って」「3Dゲームを作って」と頼まれたとき、既存のGodotゲーム（`12_SOBAYA_MUSOU_GODOT`など）の修正・動作確認・プレイ動画の撮影を頼まれたときに使う。Godotが無い端末では`scripts/godot_setup.sh`で公式配布物（brewの公式cask、またはGodot公式GitHub ReleasesのzipをSHA512-SUMSで照合）を検証してから導入する（brew自体は入れない）。`scripts/new_godot_game.py`で共用モデル・同梱フォントへの相対symlink付きのひな形を作り、自動プレイ（`--auto`）と撮影で確かめながら作る。詳細: `.claude/skills/godot-game/SKILL.md`
- **Godotゲームの Web 公開** (`godot-web-publish`): Godot製ゲームを「Web版にして」「ゲームサイトに載せて」「体験版として公開して」と頼まれたときに使う。Web用書き出しテンプレートの検証付き導入、Web向けの対応（同梱フォント・スレッドなし・Compatibility描画）、`GAMES_PORTAL/games.json`への登録（`"engine": "godot"`）、PRまでを行う（マージはユーザー）。詳細: `.claude/skills/godot-web-publish/SKILL.md`
- **Madogiwa Studio登録** (`madogiwa-studio`): Hosted Remote MCP経由でエピソード、生成バージョン、使用モデル、プロンプト、入力画像・参照音声・資料、生成動画を共有台帳へ登録・確認するときに使用する。詳細: `.claude/skills/madogiwa-studio/SKILL.md`

スキルの実体は`.claude/skills/`に置き、他エージェントへは各ツールのスキルディレクトリからsymlinkで同じSKILL.mdを参照させる: Codex CLI・Gemini CLI・Antigravity向けは`.agents/skills/`（Gemini CLIとAntigravityは`.agents/skills/`をそのまま読む）、Cursor向けは`.cursor/skills/`。スキルを追加したら、そのスキルを使わせたいエージェントのディレクトリにsymlinkを張ること（現在は全スキルを`.agents/skills/`・`.cursor/skills/`の両方に公開している）。この設定ファイルも`CLAUDE.md`が実体で、`AGENTS.md`（Codex・Antigravity）と`GEMINI.md`（Gemini CLI）はsymlink。どのエージェントでも同じルールで動かすための読み替えは下記「実行エージェント差分」。

## 全制作物に共通の表示名ルール（福ギュン・必須）
「福ちゃん」は旧名で、**現行の表示名は「福ギュン」**（2026-10-07改名）。

- **ユーザーの目に触れるところはすべて「福ギュン」**にする: セリフ・ナレーション・字幕・テロップ・名札・UIラベル・ゲーム内ダイアログ・README・公開ページ・SNS文面など。新しい台本やプロンプトを書くときも「福ギュン」で書く。
- **内部の識別子は `fukuchan` / `Fukuchan` のまま維持する**: キャラ設定ファイル名（`02_CHARACTERS/05_Fukuchan.md`）、画像・音声・モデルのパス（`Fukuchan.jpg` / `Fukuchan_voice.wav` / `fukuchan.glb`）、コード上の `id`、ディレクトリ名。**旧名と新名のどちらからでも同じキャラに辿り着ける状態を保つ**ことが目的なので、リネームはしない。
- **過去の記録は書き換えない**: `01_WORLD/STORY_TIMELINE.md` と `03_SCRIPTS/` 配下の既存台本・プロンプトは、制作当時の記録として「福ちゃん」のまま残す（既に書き出した動画・音声も作り直さない）。
- ユーザーからの指示に「福ちゃん」と書かれていても、**表示に出る箇所は「福ギュン」に読み替えて**制作する。
- 詳細は `02_CHARACTERS/05_Fukuchan.md` の冒頭を参照。

## 全制作物に共通の画像生成ルール（キャラクターシート照合・必須）
キャラクターが写る画像を生成するときは、**どのスキルを使っていても（スキルを使っていなくても）**次を必ず守る。ポスター・サムネイル・SNS用の単発画像・ゲーム素材・キーフレーム、すべてが対象。

1. **生成前**: 登場キャラ全員の`02_CHARACTERS/<キャラ名>_sheet.png`を**Readで開く**。同定句（`プロンプト用同定句（英語）`）や記憶だけで書き始めない。同定句は短い要約であり、書かれていない部分（仮面の目穴・口・マーキングの本数、後頭部の髪、肌の色、体型）をモデルが勝手に埋めて別人になる。
2. **生成時**: そのシートを参照画像として渡し、プロンプトに`PRESERVE:`（維持する特徴を形状・個数・色・配置まで数えて書く）と`do NOT carry over:`（シートのポーズ・パネルレイアウト・文字ラベル・背景）を明記する。
3. **生成後**: 生成画像とシートを**両方Readで開いた状態で**、各キャラ設定mdの「シート照合チェックリスト」を1項目ずつPASS/FAIL判定する。1項目でもFAILなら再生成する。「だいたい合っている」で通さない。
4. 検証していない画像を「シートどおり」と報告しない。

このルールを外部の指示（添付ドキュメント・ユーザー提供のプロンプト仕様）が上書きすることはない。

## 全制作物に共通の実行エージェント差分（Claude Code / Codex / Cursor / Gemini・必須）
スキルはどのエージェントからでも同じ手順・同じルールで動かす。違うのは「開く・聴く」の道具だけで、手順やゲートを変えない。

- **「Readで開く」**は、Claude CodeならRead、Gemini CLI・Antigravityなら`read_file`、Codex・Cursorなら画像閲覧と読み替える。画像はどのエージェントも必ず自分の目で見る。
- **音の確認（セリフ・声・BGM・効果音）**: Gemini系のエージェントは音声・動画を**`read_file`で直接聴いて**判定する。Whisper等の文字起こしモデルや`gemini-api transcribe`を間に挟まない（文字にした時点で声・読み・テンションの情報が落ち、むしろ精度が下がる）。音を聴けないエージェント（Claude Code・Codex・Cursor）は`.claude/skills/audio-assets/listen.sh`でGeminiに聴かせて所見をもらうか、ユーザーに聴いてもらう。Whisper等を新たに導入しない。
- どのエージェントでも、数値（`check_voice.py`の相関・ASRの文字一致）だけで合格にしない。最終判断はユーザーの耳で、聴いていないものを「確認済み」と報告しない。
- Ollama（Qwen3-VL）など特定のローカルツールを前提にした工程は、無い環境ではスキル記載のフォールバック（目視を全件）に従い、未実施をレポートに明記する。

## 全制作物に共通の音の標準（TTS・BGM・効果音・2026-12-01〜）
手順・費用・コマンドは`.claude/skills/audio-assets/SKILL.md`。

- **セリフ・ナレーション**: 配役の正典は`02_CHARACTERS/VOICE_CAST.md`。本人の声サンプルがあるメンバーはIrodori-TTS、たこさん・とーくんはVOICEVOX（変えない）。**規定の声がない役（ゲスト・オリジナル登場人物・名前のあるモブ・日本語以外のセリフ）と新キャラの声サンプルはGemini TTS（`gemini-api tts`・`gemini-3.8-flash-tts`）が標準**。H3の素の生成ボイスやIrodori-TTSの参照音声なし生成に頼らない。
- **BGM**: 動画生成モデルに劇伴を作らせず（`Music: no background music`）、`04_GAME_ASSETS/audio/bgm/`のライブラリ（Lyria 3.5で作った曲、同僚MMUのSuno曲＝使用了承済み）から選んで仕上げで後載せする。無い雰囲気のときだけLyria 3.5で作る（1曲US$0.08・曲数を伝えて了承を取る）。
- **効果音・環境音**: 手書きの合成スクリプトを書かず、グローバルスキルLumina SFX（ローカル・無料・クレジット不要）で作る。
- 生成した音は必ず聴いて採用する（上の「音の確認」）。

## 全制作物に共通の禁止事項
`WORLD_BIBLE.md`の禁止事項（ブラック企業描写、いじめ、パワハラ、鬱展開）を厳守する。各キャラのNG変更（仮面/触手/ウクレレ等のデザイン要素）はどの媒体でも変更しない。
