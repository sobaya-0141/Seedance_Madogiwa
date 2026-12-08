# ボイスキャスト表（配役・正典）

キャラクターのセリフ音声はすべてローカルで生成する。**この表が唯一の正**。動画・ゲームなど媒体を問わず、キャラの声はここで指定したエンジン・設定を使う（勝手に別の声に変えない）。

エンジンは3種類を併用する（ボイスクローンのセリフは下記「3エンジンで候補を作る」のとおりVoxCPM2・Qwen3-TTSの候補も毎回作る）:

- **Irodori-TTS**（ゼロショットボイスクローン）: 本人の声サンプルがあるキャラ。`02_CHARACTERS/<キャラ>_voice.wav` を参照音声として渡し、本人に似た声で合成する。事前学習は不要（合成のたびに参照音声を渡す）。生成方法は `.claude/skills/seedance/irodori_speak.sh` を参照。
- **VOICEVOX**: 下表でVOICEVOXを指定したキャラ（たこさん・とーくん）。生成方法は `.claude/skills/seedance/voicevox_speak.sh` を参照。
- **Gemini TTS**（`gemini-api tts`・`gemini-3.8-flash-tts`）: 下表に配役が無い**規定の声がない役**（ゲスト・オリジナル登場人物・名前のあるモブ・日本語以外のセリフ）と、新キャラの声サンプル作成の標準（2026-12-01〜。同僚MMUの`characters/VOICE_CAST.md`と同じ運用）。H3の素の生成ボイスやIrodori-TTSの参照音声なし生成より日本語が自然で、1本の動画分のセリフで数円。生成方法は `.claude/skills/audio-assets/gemini_tts.sh`、詳細は下記「規定の声がない役」。

### ボイスクローンのセリフは3エンジンで候補を作る（2026-10-30〜・必須）

セリフによって合うエンジンが変わるため、下表で「Irodori-TTS」配役のキャラ（ボイスクローンのキャラ）のセリフwavを作るときは、**毎回Irodori-TTS・VoxCPM2・Qwen3-TTSの3エンジンで候補を作り、ユーザーが聴いて採用テイクを選ぶ**。参照音声（`<キャラ>_voice.wav`）と既定シードは3エンジン共通。VOICEVOXのキャラは従来どおりVOICEVOXだけで作る。

- 生成: `.claude/skills/seedance/tts_candidates.py --line <出力ベース> <キャラ> "<セリフ>"`（`--jobs`でまとめて生成可。使い方はスクリプト冒頭）。候補は`<ベース>_irodori_<話速>x.wav` / `<ベース>_voxcpm2.wav` / `<ベース>_qwen3.wav`。そば屋のmonsterize加工もスクリプトが行う。
- 自動チェック: 各候補をWhisper large-v3で書き起こしたCER（読み間違い・語抜け）、CAM++話者埋め込みでの参照音声との類似度（別人の声になったテイク）、発話途中の長い無音を測り、出力先の`tts_candidates.md`に一覧を書く。フラグ付きの候補はユーザーに出す前にシードを変えて作り直すか、フラグ付きであることを明示して提示する。
- 参照音声の書き起こしは`02_CHARACTERS/voice_refs.json`（VoxCPM2・Qwen3-TTSが参照音声と一緒に使う）。参照音声を差し替えたらここも更新する。`verified: false`のキャラ（やめたろう・おかやまん）は聞き取りに自信がない箇所を含むので、本人に確認できたら直す。
- エンジンの設置: VoxCPM2・Qwen3-TTSは`.claude/skills/seedance/tts_engines_setup.sh`（`~/tts_engines/`にエンジンごとのvenv。初回の生成時にモデル約12GBを自動ダウンロード）。未設置のエンジンは警告を出してスキップされる。
- 2026-10-30の比較（福ギュン・やめたろう・おかやまん×3文）では、読みの正確さはIrodori・Qwen3が9/9、VoxCPM2が5/9。声の近さ（CAM++）はVoxCPM2がIrodoriより高く、Qwen3は3/9で別人の声になった。VoxCPM2・Qwen3はIrodoriより約10倍速い（M4 Maxで1文約3秒）。
- Sarashina2.2-TTSも比較したが、**非商用ライセンス**のため標準の候補から外した（窓際族物語の公開動画は商用利用にあたる可能性がある）。

| エンジン | モデル | ライセンス |
|---|---|---|
| Irodori-TTS | `Aratako/Irodori-TTS-v5-Small`（2026-12-08〜標準。過去テイクの再現は`v4.1-Small`・`v4-Large`） | MIT（v4-Largeのみ＋Gemma Terms of Use。下記クレジット欄参照） |
| VoxCPM2 | `openbmb/VoxCPM2`（voxcpm 2.0.3） | Apache-2.0 |
| Qwen3-TTS | `Qwen/Qwen3-TTS-12Hz-1.7B-Base`（qwen-tts 0.1.1） | Apache-2.0 |

3エンジンとも動画内クレジットは不要（VOICEVOXだけが対象）。本人の声のクローンについてのルール（下記）はどのエンジンでも同じ。

## Irodori-TTSの標準設定（2026-12-08〜・動画／ゲーム共通）

- **モデル**: **全キャラ統一で `Aratako/Irodori-TTS-v5-Small`**（2026-12-07公開・MIT・約1.19B。そば屋も含む）。2026-12-08に福ギュン・やめたろうで v5-Small／v4-Large の比較サンプル（短いことば・普通・長い文章の3パターン、既定シード、タグなし）を作り、ユーザーの試聴で v5-Small を標準に決めた。旧標準の`v4.1-Small`・旧々標準の`v4-Large`は過去作品の再現や明示比較のときだけ`IRODORI_TTS_CHECKPOINT=Aratako/Irodori-TTS-v4.1-Small`のように指定して使う（下記「旧標準（v4.1-Small）の設定」）。
- **速度（M4 Max・CPU版・福ギュン、2026-12-08実測）**: 1本あたりの実行時間（モデル読み込み込み）は v5-Small 約12〜20秒／v4-Large 約26〜28秒。読み込みを除いた合成だけだと v5-Small 1.5〜2.1秒／v4-Large 3.8〜5.5秒で約2.5倍速い。
- **本文CFG・生成尺**: 上流の既定のまま（本文CFG 3・尺は尺予測器が決める。`irodori_speak.sh`は何も渡さない）。旧標準の本文CFG 4.0と文字数別の生成尺倍率はv4.1-Small向けの値なのでv5には掛けない。必要なら`IRODORI_CFG_SCALE_TEXT`・`IRODORI_DURATION_SCALE`・第5引数（話速倍率）・第6引数（尺秒数）で明示する（上流の目安: 読み飛ばし・誤読は本文CFGを少し上げる、遅く丁寧にするなら生成尺倍率1.1〜1.2）。
- **シード**: 下の配役表の既定シード・サブシードをそのまま使う（v4.1-Small時代に選んだ値だが、v5でも福ギュン100・やめたろう7で比較して採用された）。
- **演技の指定（v5の新機能）**: 本文中のタグ（`[cheerful, animated]おはようございます！`、`<whisper>…</whisper>`など。英語の短い演技指示）と、参照音声と併用できるStyle caption（`IRODORI_STYLE_CAPTION="明るく元気な話し方。"`）で演技を指定できる。上流によれば「タグなしだと平板な読みになりやすく、冒頭に1つ付けるだけでも変わる」。通常会話はタグなしから始め、平板なときにタグを1つ足す。v4の絵文字制御・`--caption`は廃止され、参照音声なしの声作りは`--voice-caption`になった。
- **透かし**: v5の出力にはSilentCipherの不可聴透かしが自動で入る（上流の仕様）。
- **上流の評価（モデルカード）**: 漢字の読み正解率 v5-Small 95.1% / v4.1-Small 93.4% / v4-Large 92.8%。短い参照音声1本での話者類似度（JVS CAM++）も v5-Small 0.694 / v4-Large 0.671 と上回る。
- **コードが2系統**: 上流のv5コードはv5のチェックポイント専用で、v4.1-Small・v4-Largeを読めない（v4系のコードは上流のタグ`v4`）。`~/irodori_tts`（上流main・自動更新）をv5用、`~/irodori_tts_v4`（タグ`v4`固定・更新しない）をv4系用に置き、`irodori_speak.sh`がチェックポイント名で使い分ける。設置・更新は`.claude/skills/seedance/irodori_setup.sh`（v5の依存`sentencepiece 0.1.99`はPython 3.12向けのwheelが無くcmakeでビルドされるため、cmakeが無い端末では一時venvのcmakeでビルドする）。
- **後処理**: そば屋は従来どおり`sobaya_monsterize.sh`。その他の話者は、ピークが0.98以上（クリップ寸前）のテイクだけ`ffmpeg -af volume=-2dB`で一定ゲインを下げる。生成後の早送り・カットでの尺合わせは既定にしない。
- **リテイクの順番**: 誤読・語尾の引き伸ばし・バブリング・早口化があれば、かな表記の修正 → サブシードへの切り替え（下表）→ 演技タグ・生成尺倍率の微調整、の順で直す。
- **記録**: モデル・参照音声・シード・タグ/Style caption・本文CFG・生成尺倍率（または話速/尺秒数）・実測長を`script.md`等に残す（`irodori_speak.sh`のOK行にすべて出力される）。

### 旧標準（v4.1-Small）の設定（2026-11-23〜12-07）

共同開発者リポジトリ（K9i-0/madogiwa-multimedia-universe、コミット`3621468a`）で全話者の比較試聴（計86本）を経て確定した設定を取り込んだもの。`irodori_speak.sh`はv4系（`IRODORI_TTS_CHECKPOINT=Aratako/Irodori-TTS-v4.1-Small`等）を指定し、第5・第6引数（話速倍率・尺秒数）を省略するとこの設定で生成する（過去テイクの再現用）。

- **モデル**: **全キャラ統一で `Aratako/Irodori-TTS-v4.1-Small`**（そば屋も含む。`v4-Large`は短文で反復・崩れたバブリングが多く、速度も6〜8倍遅いため標準から外した）。`v4-Large`は過去作品の再現や明示比較のときだけ`IRODORI_TTS_CHECKPOINT=Aratako/Irodori-TTS-v4-Large`で使う。
- **本文CFG**: `4.0`（3.0より明瞭で台本に忠実、5.0より抑揚が自然）。`IRODORI_CFG_SCALE_TEXT`で上書きできる。
- **生成尺倍率（`--duration-scale`）**: 句読点・空白・記号を除いた実発話文字数`n`から自動で選ぶ。`IRODORI_DURATION_SCALE`で直接指定でき、第5引数（話速倍率）を指定するとそちらが優先される。

  | 文字数 | 自動既定 | 話者別の目安（リテイク時） |
  |---|---|---|
  | `n >= 10`（通常〜長文） | `0.85` | 全話者`0.85`（やめ太郎は`n >= 12`から） |
  | `6 <= n <= 9`（短文） | `0.70` | 福ギュン`0.65` / やめ太郎（`6〜11`字）・そば屋`0.70` / おかやまん・よーたん`0.75` |
  | `n <= 5`（極短文） | `0.50` | 福ギュン`0.45` / やめ太郎・そば屋`0.50` / おかやまん・よーたん`0.55` |

- **caption**: 通常会話は付けない（ニュース読みや明示的な演技指定のときだけ短く付ける）。長いcaptionを「余計な発話を防ぐ」目的で重ねない（自動尺予測にも影響するため）。

## 配役

| キャラクター | エンジン | 指定 | 備考 |
|---|---|---|---|
| そば屋 | Irodori-TTS＋モンスター加工 | 参照音声: `Sobaya_voice.wav` / 既定シード: `42`（サブ: `100`） / 加工: `sobaya_monsterize.sh`（必須） | 本人の声サンプル8秒（X @sobaya15 status 2045045283705504143 の動画 0〜8秒、単独発話）。クローン出力にピッチ5半音下げ＋70Hzトレモロのモンスターボイス加工をかけたものが正典の声 |
| 福ギュン | Irodori-TTS | 参照音声: `Fukuchan_voice.wav` / 既定シード: `100`（サブ: `42`） | 本人の声サンプル5.55秒（2026-11-23クリーン化。下記「福ギュン・無職やめたろうの参照音声クリーン化」）。旧名「福ちゃん」。**字幕・話者名の表示は「福ギュン」**、参照音声のファイル名は`Fukuchan_*`のまま |
| 無職やめたろう | Irodori-TTS | 参照音声: `Yametaro_voice.wav` / 既定シード: `7`（サブ: `42`） | 本人の声サンプル6.0秒（2026-11-23クリーン化。下記「福ギュン・無職やめたろうの参照音声クリーン化」） |
| たこさん | Irodori-TTS（H3の声サンプル）／VOICEVOX（従来のセリフwav） | 声サンプル: `Takosan_voice.wav` / VOICEVOX: 中国うさぎ / スタイル61（ノーマル） / 話速1.1 / 音高0 | 2026-11-24、H3に渡す声サンプルをIrodori-TTSで作成（`61_sobaya_ginko_chikoku`。ユーザー指定）。本人の声ではなく、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "小柄で謎めいた不思議な生き物の声。少し高めでやわらかく、感情の起伏が少ない淡々とした抑揚で、落ち着いてなめらかに話す。" --no-ref --seed 100`）で作成した声（7.4秒「たこさんです。今日もお仕事がんばりましょう。みなさん、おつかれさまです。」）。H3では声サンプルとしてそのまま渡す（VOICEVOXクレジット不要）。セリフwavをVOICEVOXで作る従来設定（2026-10-13採用）は下記「たこさんのVOICEVOX設定」 |
| とーくん | VOICEVOX | 白上虎太郎 / スタイル12（ふつう）。差分: 32=わーい, 35=びえーん | 明るく軽い男声 |
| よーたん | Irodori-TTS | 参照音声: `Yotan_voice.wav` / 既定シード: `100` | 声サンプル3.6秒（Madogiwa Studio「窓際スーパーつらい — 地下労働篇」v4完成版動画 15.30〜18.90秒、単独発話「やめたろうくん。今日の働き、見てたよ。ほら」）。**本人の生声ではなくWan 3.0が生成したよーたん声のテイク**（元の本人声サンプル＝X @sobaya15 status 2045045283705504143 の動画27〜32秒はgit履歴に残る）。旧サンプルより声が低く安定（中央値F0 約120Hz / 旧 約170Hz） |
| 窓際王おかやまん | Irodori-TTS | 参照音声: `Okayaman_voice.wav` / 既定シード: `42`（サブ: `100`） | 本人の声サンプル3.5秒（X @sobaya15 status 2045045283705504143 の動画 44.8〜48.3秒、単独発話） |
| ゆめみん | Irodori-TTS | 参照音声: `Yumemin_voice.wav` / 既定シード: `7` | 2026-10-14に「話さない」設定から変更し、普通に話すようになった（話すときは口が動く）。参照音声は本人の声ではなく、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "ふわふわした可愛らしい高い声の、小動物のようなマスコット。にこにこと人懐っこく、柔らかく弾むような話し方。" --no-ref --seed 7`）で作成した声（4.8秒「やめ太郎君も、僕と契約して、魔法少女になろうよ！」、中央値F0 約445Hz）。旧配役はVOICEVOX ずんだもん（鳴き声のみ） |
| いーさん | Irodori-TTS | 参照音声: `Iisan_voice.wav` / 既定シード: `7` | 2026-10-29採用。本人の声ではなく、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "四十代の日本人男性。腰が低く、いつも申し訳なさそうな、人の良い営業マン。少し情けなさのある柔らかい中低音で、丁寧に、やや早口で話す。" --no-ref --seed 7`）で作成した声（6.1秒「本当に申し訳ございません。どうか、私にお仕事をいただけないでしょうか。」、中央値F0 約135Hz）。H3では声サンプルとしてそのまま渡す |
| メカそば屋 | Irodori-TTS＋ロボット加工 | 参照音声: `Mecha_Sobaya_voice.wav` / 既定シード: `7` | 2026-11-19採用（`58_sobaya_vs_mecha_sobaya`）。そば屋の声は使わず、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "感情のない平坦な抑揚で話す、低めの男性型ロボットの合成音声。一定のリズムで、一語一語を区切ってはっきりと発音する。" --no-ref --seed 7`）で作成し、ffmpegでロボット加工（`afftfilt=real='hypot(re,im)':imag='0':win_size=512:overlap=0.75,aeval='val(0)*(0.5+0.5*sin(2*PI*40*t))':c=same,acrusher=bits=8:mode=log:aa=1:samples=2,aecho=0.7:0.5:6:0.4,highpass=f=100,dynaudnorm`＝位相を消した一定ピッチのブザー化＋40Hzの振幅変調＋8bitの粗さ＋短い金属的反響）をかけた声（7.8秒「メカソバヤ、起動。ビールを、確認しました。ごちそうさまです。」）。H3では声サンプルとしてそのまま渡す |
| 総理側近1（首席補佐官） | Irodori-TTS | 参照音声: `PM_Closest_1_voice.wav` / 既定シード: `42` | 2026-11-19採用（`58_sobaya_vs_mecha_sobaya`）。本人の声ではなく、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "40代後半の女性の首席補佐官。落ち着いた低めの知的な声で、簡潔に、冷静に報告する話し方。" --no-ref --seed 42`）で作成した声（7.2秒「総理、最新の状況をご報告します。各国の対応は、すでにまとめてあります。」）。H3では声サンプルとしてそのまま渡す |
| 博士A | Irodori-TTS | 参照音声: `Doctor_Subordinate_1_voice.wav` / 既定シード: `7` | 2026-11-19採用（`58_sobaya_vs_mecha_sobaya`）。本人の声ではなく、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "30代半ばの好奇心旺盛な男性研究者。明るく少し早口で、興奮すると声が弾む話し方。" --no-ref --seed 7`）で作成した声（6.6秒「博士、見てください！数値がどんどん上がっています！これはすごいですよ！」）。H3では声サンプルとしてそのまま渡す |
| 博士B | Irodori-TTS | 参照音声: `Doctor_Subordinate_2_voice.wav` / 既定シード: `42` | 2026-11-19採用（`58_sobaya_vs_mecha_sobaya`）。本人の声ではなく、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "40代前半の冷静な女性研究者。抑揚の少ない落ち着いた声で、淡々と正確に話す。" --no-ref --seed 42`）で作成した声（6.4秒「解析が終わりました。結果は予測どおりです。誤差は、ほとんどありません。」）。H3では声サンプルとしてそのまま渡す |
| 窓（五つの窓・共通） | Irodori-TTS | 参照音声: `Window_voice.wav` / 既定シード: `100` | 2026-11-25採用（`62_sobaya_madogiwa_window_ep1`・ユーザー選定）。本人の声ではなく、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "年齢不詳で、厳かで穏やかな、少し反響する声。ゆっくりと落ち着いて語りかける。" --no-ref --seed 100`）で作成し、無音を詰めて ffmpeg `aecho=0.8:0.6:60\|120:0.35\|0.2,loudnorm=I=-16` で軽い反響をかけた声（13.0秒「わたしは窓。この世界を見守る、五つの窓のひとつ。そなたの来るのを、ずっと待っていた。」）。H3では声サンプルとしてそのまま渡す |
| パチよーたん（窓際会の偽物） | Irodori-TTS | 参照音声: `Pachi_Yotan_voice.wav` / 既定シード: `42` | 2026-11-26採用（`62_sobaya_madogiwa_window_ep1`・ユーザー選定）。本人の声ではなく、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "自信満々でちょっと気取った、低めの30代男性ロッカーの声。余裕たっぷりに、少し鼻にかけて話す。" --no-ref --seed 42`）で作成し、無音を詰めて loudnorm -16 した声（8.0秒「おれはパチよーたん。窓際会のロック担当だ。この窓は、おれたちがいただいていくぜ。」）。正規よーたんの声（`Yotan_voice.wav`）は使わない。H3では声サンプルとしてそのまま渡す |
| パチとーくん（窓際会の偽物） | Irodori-TTS | 参照音声: `Pachi_Tokun_voice.wav` / 既定シード: `7` | 2026-11-26採用（`62_sobaya_madogiwa_window_ep1`・ユーザー選定）。本人の声ではなく、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "陽気で軽く、のんびりした30代男性の声。明るく、ゆったりとした抑揚で楽しそうに話す。" --no-ref --seed 7`）で作成し、無音を詰めて loudnorm -16 した声（9.1秒「パチとーくんだよ。窓際会の社長さ。のんびりいこうよ、アロハ。窓はぜんぶ壊しちゃおう。」）。正規とーくんのVOICEVOX設定は使わない。H3では声サンプルとしてそのまま渡す |
| パチやめ太郎（窓際会の偽物） | Irodori-TTS | 参照音声: `Pachi_Yametaro_voice.wav` / 既定シード: `42` | 2026-11-30採用（`62_sobaya_madogiwa_window_ep1`・ユーザー選定）。本人の声ではなく、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "元気いっぱいで子どもっぽい、少し高めの関西弁の男性の声。勢いよく明るく話す。" --no-ref --seed 42`）で作成し、無音を詰めて loudnorm -16 した声（7.8秒「おれパチやめ太郎や。窓際会の元気担当やで。そやそや、窓なんかいてもうたらええねん。」）。正規やめ太郎の声は使わない。H3では声サンプルとしてそのまま渡す |
| パチ福ギュン（窓際会の偽物） | Irodori-TTS | 参照音声: `Pachi_Fukuchan_voice.wav` / 既定シード: `42` | 2026-11-30採用（`62_sobaya_madogiwa_window_ep1`・ユーザー選定）。本人の声ではなく、Irodori-TTS `v4.1-Small` のキャプション指定・参照音声なし（`--caption "夢見心地でふわふわとした、やわらかく甘い成人男性の声。うっとりとゆっくり話す。" --no-ref --seed 42`）で作成し、無音を詰めて loudnorm -16 した声（7.3秒「パチ福ギュンです。今日もギュンギュンしちゃうわ。窓って、なんだかときめくのよね。」）。正規福ギュンの声は使わない。H3では声サンプルとしてそのまま渡す |
| ナレーション（窓際メンバー以外の発話全般） | Irodori-TTS | 参照音声: `Narrator_voice.wav` / 既定シード: `100` | 声サンプル5秒（X @sobaya15 status 2077985819013578773 の動画 0〜5秒）。ナレーション・モブ等、窓際メンバー以外の発話に使う |

- **MiniMax H3（`/no-image-video`）では、この表の声サンプル（`<キャラ>_voice.wav`）を声色の参照としてそのまま渡し、セリフはH3に喋らせるのが既定**（2026-10-29〜。そば屋は`sobaya_monsterize.sh`をかけたサンプル、VOICEVOXのキャラは表の設定で作った3〜8秒の発話をサンプルにする）。セリフごとのwavをこの表のエンジンで作るのは、互換のセリフwav方式を使うときだけ。
- VOICEVOXのスタイル差分はシーンの感情に合わせて上記の範囲で選んでよいが、**話者（キャラクターの声そのもの）は変更しない**。変更したい場合はこの表を先に更新する。
- Irodori-TTSの**既定シード**は本人らしさが確認できたテイクの値。まずこのシードで生成し、抑揚や間が合わないセリフだけ別シードを試して良いテイクを選ぶ（同じシード＋同じテキストなら毎回同じ音声が出る）。
- 参照音声を差し替える・追加するときは、`02_CHARACTERS/<キャラ>_voice.wav` を置き換え、各キャラ設定ファイル（`0N_<キャラ>.md`）の「声ファイル：」行も更新する。
- 話者一覧の確認（VOICEVOX）: `curl -s http://127.0.0.1:50021/speakers`

## 福ギュン・無職やめたろうの参照音声クリーン化（2026-11-23）

旧参照音声は裏BGM・他人の相槌・語頭欠け・文末の途中切れを含み、Irodori-TTSで語尾の引き伸ばし・文間のBGM残響・自動尺の異常を起こしていた。共同開発者リポジトリ（K9i-0/madogiwa-multimedia-universe、コミット`3621468a`）でクリーン化した版へ差し替えた（同一ファイルをコピー、SHA-256一致を確認）。

| キャラ | 新しい参照音声 | 加工内容 | SHA-256 |
|---|---|---|---|
| 福ギュン | `Fukuchan_voice.wav`（5.550秒、44.1kHz mono） | 自己紹介の元音声から`htdemucs --two-stems=vocals`でBGMを除去し、冒頭の他人の声と末尾をカット（0.30〜5.85秒「ゆめみ執行役員CCOを担当している福太郎、通称福ちゃんです。」）。60Hzハイパス、-16.0 LUFS / TP -1.5 dBFS | `308395479ae36ede3f3c5d344483d908bb230298e95f90ada2263f9e1b94420c` |
| 無職やめたろう | `Yametaro_voice.wav`（6.000秒、44.1kHz mono） | 自己紹介の元音声から同様にBGMを除去し、末尾の「30歳」をカット（0.10〜6.10秒「はい、私はゆめみのフロントエンドエンジニアの無職やめ太郎と申します。」）。60Hzハイパス、-16.4 LUFS / TP -1.5 dBFS | `fb49237d99e01b03e10bd29c4c26da9501f23f1ca3bd8df2810dd2f8471c1524` |

旧版（福ギュン9.0秒 `3b597fdb…`＝YouTube pXtc-nwr-sc 2:21〜2:30、やめたろう7.0秒 `ede825a5…`＝同3:46〜3:53）はgit履歴に残る。参照音声が変わったため、旧版で作ったテイクはシードを指定しても再現できない。

## 規定の声がない役（Gemini TTS標準・2026-12-01〜）

上表に無い役＝ゲスト・オリジナル登場人物・名前のあるモブ・日本語以外のセリフは、**Gemini TTS**で作る（手順は`.claude/skills/audio-assets/SKILL.md` 2章）。

- **既存メンバーの声は変えない**。上表のIrodori-TTS／VOICEVOXが正典で、Gemini TTSに置き換えない。
- **オーディション**: 候補2〜3声で短いセリフを1本ずつ作り、ユーザーが選ぶ。声の一覧は`gemini-api voices list`。MMUの採用実績: 若い女性ヒロイン=`Leda`、劇場予告ナレーター=`Enceladus`。選んだ声・style・モデルはDialogue audio表に記録する（同じ入力でも毎回同じ音にはならないので、採用wavそのものを正典として残す）。
- **演技指定**は短いstyle（"softly", "whispered urgently"）か本文中の短い角括弧タグ（`[sighs]` `[whispering]`）だけ。長いト書きは読み上げられる。読み間違いは本文をかなに直して作り直す。
- **名前のない群衆・モブの掛け声**は従来どおり`Narrator_voice.wav`（H3の声サンプル方式）または生成モデルの素の声でよい。名前があり複数回話す役はGemini TTSで声を分ける。
- **新キャラの声サンプル**: ユーザーが採用した3〜8秒のGemini TTS音声を`02_CHARACTERS/<Name>_voice.wav`に置き、この表に「Gemini TTS（voice <Voice>）で作成。以後はIrodori-TTSの参照音声としても使う」と追記する。
- **クレジット**: VOICEVOXのような動画内表記の義務はない（Gemini APIの利用規約に従う。生成音声にはSynthIDの透かしが入る）。

## 本人の声のクローンについて（重要）

Irodori-TTS対象キャラの参照音声は実在のメンバー本人の声である。**本人の同意の範囲でのみ使用する**こと。新しいメンバーの声を追加するときは必ず本人の了承を得てから配置する。公開範囲が変わる場合（社外公開等）は改めて本人に確認する。

## クレジット表記（公開時必須）

VOICEVOXの利用規約により、VOICEVOX音声を使った動画等を公開する際は使用キャラクターのクレジットを入れる。利用規約上は概要欄でも可だが、**本プロジェクトではVOICEVOX音声を使った動画には必ず動画内（画面内）にクレジットを表示する**（CapCut編集時にエンドカードまたはテキストオーバーレイで追加。手順は`.claude/skills/seedance/SKILL.md`参照）。登場したぶんだけ記載する:

```
VOICEVOX:中国うさぎ / VOICEVOX:白上虎太郎
```

各音源キャラクターには個別の利用規約がある（商用利用可否など）。新しい話者を配役に加えるときはVOICEVOX公式サイトで当該キャラの規約を確認すること。Irodori-TTSのコードはMITライセンス。使用モデルは`Aratako/Irodori-TTS-v5-Small`（2026-12-08〜全キャラ統一。`irodori_speak.sh`の既定値）でMIT（テキスト・キャプションのエンコーダはModernBERTでGemmaを含まない）。出力にはSilentCipherの透かしが入る。2026-11-23〜12-07の既定だった`Aratako/Irodori-TTS-v4.1-Small`もMIT。2026-09-29〜11-22の既定だった`Aratako/Irodori-TTS-v4-Large`はテキストエンコーダにT5Gemma 2を含むため**Gemma Terms of Use**（https://huggingface.co/Aratako/Irodori-TTS-v4-Large の`GEMMA_TERMS_OF_USE.md`・`GEMMA_PROHIBITED_USE_POLICY.md`。なりすまし・誤情報・ディープフェイク用途の禁止）が適用され、過去テイクの再現で使うときはこれに従う。どのモデルでも上記「参照音声の扱い」の本人同意ルールを守る。過去テイクのシード再現は`IRODORI_TTS_CHECKPOINT`で当時のモデルを指定する。

## 音声パラメータの目安（VOICEVOX）

`audio_query` のJSONを編集して調整できる。キャラ固有の恒久調整が決まったらこの表に追記する（たこさんは下記の固有設定を使用）。

| パラメータ | 効果 |
|---|---|
| `speedScale` | 話速（1.0基準。ギャグの畳みかけは1.1〜1.2） |
| `pitchScale` | 音高（±0.05程度まで。大きく変えると破綻） |
| `intonationScale` | 抑揚の強さ |
| `volumeScale` | 音量 |

## たこさんのVOICEVOX設定（2026-10-13採用）

Voidollでは台詞が聞き取りづらい場合があったため、中国うさぎの標準音高・話速1.1倍へ変更する。MMU側の「そば屋の奇行5選」「窓際お嬢様部」で採用した設定を共有する。今後たこさんをVOICEVOXで生成・差し替えするときの既定とし、旧Voidoll（style 89）や比較用の音高−0.04は継承しない。過去の生成音声・台本・クレジットは制作当時の記録として保持する。他エンジンの参照音声や設定へは自動適用しない。

| 項目 | 設定 |
|---|---|
| 話者・スタイル | 中国うさぎ・ノーマル |
| speaker / style ID | `61` |
| speedScale | `1.1` |
| pitchScale | `0`（標準音高） |
| intonationScale / volumeScale | `1.0` / `1.0`（生成後のミックス音量は作品で調整） |
| 出力 | 48,000 Hz・mono |
| 再現確認済み | VOICEVOX Engine 0.25.1、話者バージョン0.16.1 |
| クレジット | `VOICEVOX:中国うさぎ`（本リポジトリでは既存方針どおり動画内に表示） |

前後無音は声質の固定値とせず、会話の間に合わせる。解説の採用例は `prePhonemeLength=.15` / `postPhonemeLength=.55`、お嬢様部の短い発話枠では `.09` / `.12`。速度1.1は合成クエリで指定し、生成後の一律早送りで合わせない。字幕本文と読みを分け、「方（人）」→「かた」、「その間」→「そのあいだ」等は文脈に応じて指定する。全文クエリ・エンジン版・話者ID・音声SHAを制作記録に残す。

既存の `voicevox_speak.sh` を使う場合は、スタイルID `61` と第4引数の話速 `1.1` を明示する。同スクリプトは話速のみ変更し、前後無音のトリムも行うため、上記の全出力設定と無音長まで指定したい場合は以下のように合成クエリを保存して生成する。

```bash
# ローカルのVOICEVOX Engineを起動してから実行する。出力は制作ディレクトリへ保存。
curl --fail --silent --show-error -X POST \
  'http://127.0.0.1:50021/audio_query?speaker=61' \
  --data-urlencode 'text=やめたろうくん、おはよう。' --get > takosan_query_base.json
python3 - <<'PYQUERY'
import json
from pathlib import Path
q = json.loads(Path('takosan_query_base.json').read_text())
q.update(speedScale=1.1, pitchScale=0.0, intonationScale=1.0,
         volumeScale=1.0, outputSamplingRate=48000, outputStereo=False,
         prePhonemeLength=0.15, postPhonemeLength=0.55)
Path('takosan_query.json').write_text(json.dumps(q, ensure_ascii=False, indent=2))
PYQUERY
curl --fail --silent --show-error -X POST \
  'http://127.0.0.1:50021/synthesis?speaker=61' \
  -H 'Content-Type: application/json' --data-binary @takosan_query.json \
  -o takosan.wav
```

読みは生成クエリと試聴で確認し、ASR一致だけで聴感を合格にしない。試聴は、音を直接聴けるエージェント（Gemini CLI / Antigravity）は`read_file`で自分で行い、聴けないエージェント（Claude Code・Codex・Cursor）は`.claude/skills/audio-assets/listen.sh`でGeminiに聴かせるかユーザーに聴いてもらう（Whisper等の文字起こしモデルを別に用意しない。詳細は`CLAUDE.md`「実行エージェント差分」）。
