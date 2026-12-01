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
- **ローカル動画制作** (`/local-video`): ユーザーから「**ローカルで動画作成して**」と指示されたら、`/seedance`ではなくこのスキルを使う。動画生成をクラウド（CapCut/Seedance）ではなくローカルのMiniMax H3（ComfyUI）で行い、キーフレームはdraw-things-cli、画像検証はQwen3-VL（Ollama）、音声はIrodori-TTS/VOICEVOX、結合はffmpegと全工程をローカルで完結させる。Claude Code・Cursor・Codexのいずれからも実行できる。詳細: `.claude/skills/local-video/SKILL.md`
- **Colab動画制作** (`/colab-video`): ローカルにCUDA GPUが無くMiniMax H3を実行できない環境で、動画生成工程だけをGoogle Colabで実行するスキル。ユーザーから「**Colabで動画を作って**」「H3をColabで回して」「**LTXで動画を作って**」と指示されたときに使う。**素材（キーフレーム・音声・プロンプト）は動画スキルで制作済みのランから受け取るのが既定**（seedanceランをチャプターへ変換する手順はSKILL内7〜8章）。最終結合はローカルのまま、動画生成のみ同梱ノートブックでColabに切り出す（H3=`h3_colab.ipynb`、セリフなしI2VチャプターはLTX-2.5=`ltx25_colab.ipynb`も選べる。セリフのwav駆動リップシンクはH3のみ）。無料T4は配管検証用、本番生成はL4/A100（Pay As You Go / Colab Pro）。Claude Code・Cursor・Codexのいずれからも実行できる（`local-video`と同じ扱い）。詳細: `.claude/skills/colab-video/SKILL.md`
- **Vast.aiでGPUを借りて生成** (`/vast-gpu`): ColabでA100が割り当てられないとき、`/colab-video`で作ったH3パッケージ（バンドルzip＋ノートブック）を、Vast.aiで時間貸しのA100を借りてそのまま回す。ユーザーから「Vast.aiで回して」「外部のGPUを借りて」と頼まれたときに使う。借りる前に見積りと課金設定（自動チャージ）を伝えて了承を取り、回収後は必ずインスタンスを削除する（2026-11実績: A100 40GBで768p・15秒の章が約24分、6章で$2.60）。詳細: `.claude/skills/vast-gpu/SKILL.md`
- **画像なし動画制作** (`/no-image-video`): ユーザーから「**画像なしで動画を作って**」「キーフレームなしで動画を作って」「シートだけで動画を作って」と指示されたら、`/seedance`・`/local-video`ではなくこのスキルを使う。チャプター毎のキーフレーム画像を作らず、**プロンプト＋キャラクターシート＋声サンプルだけ**をMiniMax H3（全チャプターR2V）に渡して生成する。**セリフ音声はローカルで作らず、各キャラの声サンプル（`02_CHARACTERS/<Name>_voice.wav`）を声色の参照として渡し、H3にセリフを喋らせるのが既定**（2026-10-29〜。従来のセリフwav方式は互換として残す）。大まかな指示→チャプター分割案→チャプター毎の動き（開始配置・ビート・終了状態・カメラ）を人間に確認→全チャプター`APPROVED`→プロンプト作成、の段階ゲートで進め、確定前にプロンプトを書かない。画風の注意文（Style line）はそのチャプターに映るキャラ・物だけを最小限で書き、登場しないキャラや出てこない物を列挙しない。画面に映るモブキャラはラン専用シート`Mob_<slug>_sheet.png`を必ず作って渡す。動画生成の実行は`/colab-video`（Colab・R2Vノートブック）、`/local-video`ステップ7（ローカルCUDA）、または`/wan3-video`（Wan 3.0 API）。**既定は「映画品質モード」**（公式Ref2VA 6セクション形式のプロンプト・1回の生成の中で複数カット・各章1テイク・`finish_cinematic.py`でシネスコ仕上げ）。Claude Code・Cursor・Codexのいずれからも実行できる。詳細: `.claude/skills/no-image-video/SKILL.md`
- **Wan 3.0動画制作** (`/wan3-video`): ユーザーから「**Wanで動画を作って**」「Wan 3.0で」「最高画質で」と指示されたとき、または`/no-image-video`のランを同じプロンプト・シート・音声でWan 3.0でも生成するときに使う。Alibaba Cloud Model StudioのAPIで2208x948（21:9）・最大30秒/本を直接生成する（2026-10の比較でH3より明確に高画質）。最初に`wan3_setup.py`でAPIキーとホストを確認し、未設定の端末ではユーザーに設定手順を案内する。**課金されるので送信前に必ず見積りを提示して了承を取る**。セリフwavは公開URL（Google Drive可）で渡す。Claude Code・Cursor・Codexのいずれからも実行できる。詳細: `.claude/skills/wan3-video/SKILL.md`
- **画像検証** (`/image-validation`): 動画制作スキル（`/seedance`・`/local-video`）で生成されたキーフレーム・参考画像を、動画生成に投入する前に検証するときに使用する。台本の台帳（Prop state ledger / Scene ledger / Fixture layout）と突き合わせ、プロンプト一致・物理整合（ドアノブ位置・ビール残量等）・時間帯/天気の連続性（昼夜ジャンプ防止）をQwen3-VL（Ollama）＋Claude目視の二重チェックで検証し、修正リスト（`fix_list.md`）を確定させる（再生成自体は生成元スキルのルールに従う）。Claude Code・Cursor・Codexのいずれからも実行できる（VLM検証にはOllamaが必要。無い環境ではスキル記載のフォールバックに従う）。詳細: `.claude/skills/image-validation/SKILL.md`
- **ボクセルモデル制作** (`build-voxel-character-from-image`): キャラクターの参照画像からリグ付きボクセルGLBを作成・修正するときに使用する。成果物は`04_GAME_ASSETS/voxel/`に配置する。詳細: `.claude/skills/build-voxel-character-from-image/SKILL.md`
- **2Dゲーム制作** (`/2d-game`): 2Dゲームを新規作成するとき、およびSeedanceで制作した完成動画（添付mp4）をオープニング/イベントのカットシーンとしてゲームに組み込むときに使用する。完成動画の正典置き場は`04_GAME_ASSETS/videos/`（ゲームからは`public/videos/`の相対symlinkで参照）。詳細: `.claude/skills/2d-game/SKILL.md`
- **Godotゲーム制作** (`godot-game`): ユーザーから「Godotでゲームを作って」「3Dゲームを作って」と頼まれたとき、既存のGodotゲーム（`12_SOBAYA_MUSOU_GODOT`など）の修正・動作確認・プレイ動画の撮影を頼まれたときに使う。Godotが無い端末では`scripts/godot_setup.sh`で公式配布物（brewの公式cask、またはGodot公式GitHub ReleasesのzipをSHA512-SUMSで照合）を検証してから導入する（brew自体は入れない）。`scripts/new_godot_game.py`で共用モデル・同梱フォントへの相対symlink付きのひな形を作り、自動プレイ（`--auto`）と撮影で確かめながら作る。詳細: `.claude/skills/godot-game/SKILL.md`
- **Godotゲームの Web 公開** (`godot-web-publish`): Godot製ゲームを「Web版にして」「ゲームサイトに載せて」「体験版として公開して」と頼まれたときに使う。Web用書き出しテンプレートの検証付き導入、Web向けの対応（同梱フォント・スレッドなし・Compatibility描画）、`GAMES_PORTAL/games.json`への登録（`"engine": "godot"`）、PRまでを行う（マージはユーザー）。詳細: `.claude/skills/godot-web-publish/SKILL.md`
- **Madogiwa Studio登録** (`madogiwa-studio`): Hosted Remote MCP経由でエピソード、生成バージョン、使用モデル、プロンプト、入力画像・参照音声・資料、生成動画を共有台帳へ登録・確認するときに使用する。詳細: `.claude/skills/madogiwa-studio/SKILL.md`

スキルの実体は`.claude/skills/`に置き、他エージェントへは各ツールのスキルディレクトリからsymlinkで同じSKILL.mdを参照させる: Codex CLI向けは`.agents/skills/`、Cursor向けは`.cursor/skills/`。スキルを追加したら、そのスキルを使わせたいエージェントのディレクトリにsymlinkを張ること（現在は全スキルを`.agents/skills/`・`.cursor/skills/`の両方に公開している）。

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

## 全制作物に共通の禁止事項
`WORLD_BIBLE.md`の禁止事項（ブラック企業描写、いじめ、パワハラ、鬱展開）を厳守する。各キャラのNG変更（仮面/触手/ウクレレ等のデザイン要素）はどの媒体でも変更しない。
