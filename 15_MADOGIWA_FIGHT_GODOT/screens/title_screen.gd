extends RefCounted
## オープニング画面。キャラクターが並んで跳ね、メニューから対戦モードを選ぶ。

const D := preload("res://draw.gd")
const F := preload("res://fighters.gd")

var main: Node
var t := 0
var cursor := 0
var show_help := false
var items := ["ひとりで対戦（VS CPU）", "ふたりで対戦", "あそびかた", "おわる"]


func _init(m: Node) -> void:
	main = m


func update() -> void:
	t += 1


func on_menu(key: String, _player: int, _raw: Key) -> void:
	if show_help:
		if key == "confirm" or key == "back":
			show_help = false
		return
	match key:
		"up":
			cursor = (cursor + items.size() - 1) % items.size()
			main.sfx.play("whiff")
		"down":
			cursor = (cursor + 1) % items.size()
			main.sfx.play("whiff")
		"confirm":
			main.sfx.play("round")
			match cursor:
				0: main.go_select(main.Mode.VS_CPU)
				1: main.go_select(main.Mode.VS_PLAYER)
				2: show_help = true
				_: main.get_tree().quit()


func draw_world(ci: CanvasItem) -> void:
	D.office(ci, t, 0.35)
	# キャラクターが並んで跳ねる（隠しキャラは解放するまで並ばない）
	var lineup := ["sobaya", "okayaman", "yotan", "fukuchan", "iisan", "tokun", "yametaro", "takosan", "yumemin"].filter(
		func(id: String) -> bool: return main.unlocked or not F.by_id(id).hidden)
	var slot := D.W / lineup.size()
	for i in lineup.size():
		var d := F.by_id(lineup[i])
		var enter := minf(maxf(t - i * 8, 0) / 30.0, 1.0)
		var hop := absf(sin((t + i * 11) * 0.07)) * 14.0
		var h: float = d.height * 0.72
		var cx := slot * i + slot / 2.0
		var feet: float = 700.0 - d.hover * 0.72 - hop + (1.0 - enter) * 300.0
		D.ellipse(ci, Vector2(cx, 699), 50, 9, Color(0, 0, 0, 0.33))
		D.standing(ci, d, cx, feet, h, false, sin((t + i * 13) * 0.05) * 3.0)
	# タイトルロゴ
	var pulse := 1.0 + sin(t * 0.08) * 0.02
	D.rrect(ci, Rect2(250, 120, 780, 200), Color(0.106, 0.122, 0.231, 0.93), 28)
	D.rrect(ci, Rect2(250, 120, 780, 200), Color("ffd23f"), 28, false, 6)
	D.text(ci, "窓際ファイト！", D.W / 2.0, 132, 108 * pulse, Color("ffe066"), Color("b3202a"), 16)
	D.text(ci, "〜第1回 窓際杯・社内レクリエーション格闘大会〜", D.W / 2.0, 270, 28, Color.WHITE, Color("1b1b24"), 5)
	for i in items.size():
		var y := 342.0 + i * 46.0
		var selected := i == cursor
		if selected:
			D.rrect(ci, Rect2(440, y - 4, 400, 42), Color(0.70, 0.13, 0.16, 0.8), 21)
			D.text(ci, "▶", 462, y - 2, 28, Color("ffe066"))
		D.text(ci, items[i], D.W / 2.0, y, 28, Color.WHITE if selected else Color("ddd6c8"))
	if (t / 30) % 2 == 0:
		D.text(ci, "W/S・↑/↓ でえらんで Enter で決定", D.W / 2.0, 530, 20, Color("fff4d6"))
	if main.unlocked:
		var since: int = t - main.unlocked_at if main.unlocked_at >= 0 else 9999
		if since < 180:
			var pop := 1.0 + maxf(0.0, 1.0 - since / 12.0) * 0.4
			ci.draw_rect(Rect2(0, 560, D.W, 90), Color(0, 0, 0, 0.8))
			D.text(ci, "隠しキャラ「おかやまん」が参戦！", D.W / 2.0, 572, 44 * pop, Color("ff5050"), Color.WHITE, 7)
		else:
			D.text(ci, "★ おかやまん 参戦中", 1260, 8, 20, Color("ff8080"), Color("1b1b24"), -1, 2)
	if show_help:
		_draw_help(ci)


func _draw_help(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, D.W, D.H), Color(0, 0, 0, 0.8))
	D.rrect(ci, Rect2(140, 70, 1000, 580), Color("fff8e7"), 24)
	D.text(ci, "あそびかた", D.W / 2.0, 92, 44, Color("b3202a"), Color.WHITE, 6)
	var rows := [
		["", "1P", "2P"],
		["いどう", "A / D", "← / →"],
		["ジャンプ", "W", "↑"],
		["ガード", "S（おしっぱなし）", "↓（おしっぱなし）"],
		["じゃく", "J", ",（テンキー1）"],
		["きょう", "K", ".（テンキー2）"],
		["ひっさつ", "L", "/（テンキー3）"],
	]
	for i in rows.size():
		var y := 170.0 + i * 50.0
		var col := Color("7a0019") if i == 0 else Color("2b2b33")
		D.text(ci, rows[i][0], 330, y, 28, col, Color.TRANSPARENT, 0)
		D.text(ci, rows[i][1], 600, y, 28, col, Color.TRANSPARENT, 0)
		D.text(ci, rows[i][2], 900, y, 28, col, Color.TRANSPARENT, 0)
	D.text(ci, "相手の体力を0にするとラウンド取得。2ラウンド先取で優勝！ 必殺技は使うと少し待つ。", D.W / 2.0, 530, 22, Color("2b2b33"), Color.TRANSPARENT, 0)
	D.text(ci, "Esc でポーズ ／ Enter で閉じる", D.W / 2.0, 580, 22, Color("7a0019"), Color.TRANSPARENT, 0)


func draw_hud(_ci: CanvasItem) -> void:
	pass
