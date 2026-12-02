extends RefCounted
## キャラクターの性能・技名・セリフと、そば屋のポーズ画像の位置合わせ情報。

# 必殺技の種類
enum Special { MULTI_HIT, PROJECTILE, BURST, ESCAPE, OVERHEAD, COUNTER, EYE_BEAM, WINDOW_WARP }
# 弱・強攻撃の出し方
enum Style { NORMAL, PUNCH_MUG, TENTACLE, EYE_LASER }

## 立ち絵は 02_CHARACTERS のキャラクターシートから切り出したもの（tools/cut_sprites.py）。
## portrait はキャラ選択の顔枠に使う範囲（画像サイズに対する割合）。
## mirrorable=false は文字入りで左右反転しない立ち絵（いーさんの襟の「奥田酒店」）。
## native_facing は立ち絵の向き（1=右か正面、-1=左）。height は画面上の高さ（height_lineup.png の身長比）。
const ROSTER := [
	{
		"id": "sobaya", "name": "そば屋", "title": "立ち飲み処の怪力店主", "catch": "どんな待遇も「快適です！」",
		"height": 360.0, "max_hp": 120, "walk": 3.4, "jump": 15.5, "power": 1.25, "reach": 1.05,
		"special": Special.WINDOW_WARP, "special_name": "窓際送り", "shout": "一流は窓際を作り出す",
		"color": Color(0.70, 0.13, 0.16), "win_quote": "いい汗かきました！ 勝利のビールはメリットでもあります！",
		"portrait": Rect2(0.12, 0.0, 0.76, 0.34), "style": Style.PUNCH_MUG,
		"once_per_round": true, "voice": "res://audio/sobaya_special.wav", "poses": "sobaya",
	},
	{
		"id": "takosan", "name": "たこさん", "title": "謎のフードの来訪者", "catch": "……（無言）",
		"height": 150.0, "max_hp": 85, "walk": 4.2, "jump": 16.0, "power": 0.8, "reach": 1.8,
		"special": Special.MULTI_HIT, "special_name": "六本触手ラッシュ", "shout": "ニュルニュルニュル",
		"color": Color(0.23, 0.23, 0.27), "win_quote": "……（触手を六本とも振っている）",
		"portrait": Rect2(0.0, 0.0, 1.0, 0.78), "style": Style.TENTACLE,
	},
	{
		"id": "tokun", "name": "とーくん", "title": "ハワイ好きの社長", "catch": "騒動の最中でもウクレレ演奏",
		"height": 318.0, "max_hp": 105, "walk": 3.9, "power": 1.1,
		"special": Special.PROJECTILE, "special_name": "アロハ音符弾", "shout": "アロ〜ハ〜♪",
		"color": Color(0.16, 0.72, 0.66), "win_quote": "勝利のBGMもぼくが弾きますね〜♪",
		"portrait": Rect2(0.12, 0.0, 0.83, 0.36),
	},
	{
		"id": "yotan", "name": "よーたん", "title": "ロックが人生のCTO", "catch": "目ざとさと優しさを併せ持つ",
		"height": 336.0, "max_hp": 100, "walk": 4.6, "power": 1.1,
		"special": Special.PROJECTILE, "special_name": "パワーコード衝撃波", "shout": "ギュイーン！",
		"color": Color(0.54, 0.37, 0.75), "win_quote": "ロックンロール！ 差し入れ持ってくから待ってて！",
		"portrait": Rect2(0.12, 0.0, 0.66, 0.34),
	},
	{
		"id": "fukuchan", "name": "福ギュン", "title": "マイペースな常連第一号", "catch": "瓦礫の前でも自撮りで楽しむ",
		"height": 330.0, "max_hp": 100, "walk": 4.5, "power": 1.1,
		"special": Special.BURST, "special_name": "ギュンギュンフラッシュ", "shout": "ギュンギュン！",
		"color": Color(0.91, 0.36, 0.60), "win_quote": "勝利の記念に自撮りしときますね〜！",
		"portrait": Rect2(0.3, 0.0, 0.48, 0.3),
	},
	{
		"id": "yametaro", "name": "やめ太郎", "title": "賞金2億の社内指名手配犯", "catch": "どうせワイなんて",
		"height": 170.0, "max_hp": 95, "walk": 5.2, "jump": 17.5, "power": 1.0, "reach": 1.15,
		"special": Special.ESCAPE, "special_name": "脱走ダッシュ", "shout": "どうせワイなんて〜！",
		"color": Color(0.56, 0.53, 0.91), "win_quote": "どうせワイなんて……え、勝ってもうた？",
		"portrait": Rect2(0.06, 0.2, 0.88, 0.58),
	},
	{
		# 隠しキャラ（キーボードで mado と打つと参戦）。チート級に強い
		"id": "okayaman", "name": "おかやまん", "title": "窓際王（リモート出演）", "catch": "大変驚いております",
		"height": 220.0, "max_hp": 150, "walk": 4.2, "jump": 15.0, "power": 1.3, "reach": 1.1,
		"special": Special.EYE_BEAM, "special_name": "窓際王アイビーム", "shout": "おかやまん。大変驚いております",
		"color": Color(0.18, 0.23, 0.31), "win_quote": "おかやまん。勝ってしまって、大変驚いております",
		"portrait": Rect2(0.18, 0.04, 0.64, 0.58), "style": Style.EYE_LASER,
		"special_cd": 50, "beam_level": 0.71, "hidden": true,
	},
	{
		"id": "yumemin", "name": "ゆめみん", "title": "木槌を持った空飛ぶバク", "catch": "居眠り社員をBONK!",
		"height": 128.0, "hover": 70.0, "max_hp": 80, "walk": 4.8, "jump": 18.0, "power": 0.95, "reach": 1.3,
		"special": Special.OVERHEAD, "special_name": "目覚ましBONK!", "shout": "BONK!",
		"color": Color(0.25, 0.66, 0.91), "win_quote": "みんな目が覚めたかな？ BONK!",
		"portrait": Rect2(0.36, 0.0, 0.64, 1.0), "native_facing": -1,
	},
	{
		"id": "iisan", "name": "いーさん", "title": "競謝の不動の王者", "catch": "頭を下げて、数字を上げる男",
		"height": 326.0, "max_hp": 100, "walk": 4.0, "power": 0.95,
		"special": Special.COUNTER, "special_name": "高速土下座", "shout": "申し訳ございません！",
		"color": Color(0.12, 0.23, 0.54), "win_quote": "勝たせていただき、誠に申し訳ございません！",
		"portrait": Rect2(0.12, 0.0, 0.76, 0.34), "mirrorable": false,
	},
]

const DEFAULTS := {
	"hover": 0.0, "max_hp": 100, "walk": 4.2, "jump": 17.0, "power": 1.0, "reach": 1.0,
	"style": Style.NORMAL, "special_cd": 80, "beam_level": 0.8, "hidden": false, "once_per_round": false,
	"voice": "", "poses": "", "mirrorable": true, "native_facing": 1,
}

## ポーズ画像（1024x1536・透過・右向き）。art_prompts/sobaya_motion_prompts.md で生成し、
## 02_CHARACTERS/01_Sobaya.md のシート照合チェックリスト8項目をPASSした絵だけを使う。
## 値は [足元のy, 腰の中心のx, 手の先のx, 手の先のy]（画像のピクセル）。足元と腰をキャラの位置に合わせ、
## 立ちの絵の高さ（body）を基準に全コマ同じ縮尺で描く。
const POSES := {
	"sobaya": {
		"body": 1420.0,
		"frames": {
			"idle": [1500, 488, 852, 519],
			"idle_2": [1507, 505, 842, 576],
			"walk_1": [1486, 436, 837, 539],
			"walk_2": [1475, 488, 818, 529],
			"walk_3": [1486, 433, 850, 468],
			"walk_4": [1478, 498, 817, 530],
			"jump": [1348, 516, 888, 664],
			"guard": [1483, 528, 877, 521],
			"light_windup": [1470, 515, 884, 454],
			"light": [1460, 407, 1010, 386],
			"heavy_windup": [1520, 479, 964, 538],
			"heavy": [1439, 452, 993, 567],
			"heavy_followthrough": [1498, 494, 854, 733],
			"special_windup": [1484, 444, 991, 297],
			"special": [1504, 469, 1003, 181],
			"special_finish": [1510, 548, 808, 695],
			"hit": [1476, 582, 977, 504],
			"ko": [1499, 427, 730, 840],
			"win": [1507, 524, 828, 627],
		},
	},
}


static func all() -> Array:
	var out := []
	for d in ROSTER:
		var full: Dictionary = DEFAULTS.duplicate()
		full.merge(d, true)
		out.append(full)
	return out


static func by_id(id: String) -> Dictionary:
	for d in all():
		if d.id == id:
			return d
	push_error("unknown fighter " + id)
	return {}
