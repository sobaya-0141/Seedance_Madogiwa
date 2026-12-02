extends RefCounted
## キャラクター選択。3x3 のマス。VS CPU は 1P のキーで自分 → 相手の順に、ふたりで対戦は各自のキーで同時に選ぶ。
## 隠しキャラ（未解放）のマスは「？」で、カーソルは飛ばして進む。

const D := preload("res://draw.gd")
const F := preload("res://fighters.gd")
const COLS := 3
const P1_COLOR := Color("e5383b")
const P2_COLOR := Color("3a86ff")

var main: Node
var mode: int
var roster: Array
var t := 0
var c1 := 0
var c2 := 1
var lock1 := false
var lock2 := false
var decided_at := -1


func _init(m: Node, md: int, last_p1: int, last_p2: int) -> void:
	main = m
	mode = md
	roster = F.all()
	c1 = last_p1 if available(last_p1) else 0
	c2 = last_p2 if available(last_p2) else 1


func available(i: int) -> bool:
	return main.unlocked or not roster[i].hidden


func _step(c: int, key: String) -> int:
	var row := c / COLS
	var col := c % COLS
	match key:
		"left": return row * COLS + (col + COLS - 1) % COLS
		"right": return row * COLS + (col + 1) % COLS
		"up": return ((row + COLS - 1) % COLS) * COLS + col
		"down": return ((row + 1) % COLS) * COLS + col
	return c


func _move(c: int, key: String) -> int:
	var next := _step(c, key)
	while not available(next) and next != c:
		next = _step(next, key)
	return next


func update() -> void:
	t += 1
	if lock1 and lock2:
		if decided_at < 0:
			decided_at = t
			main.sfx.play("round")
		elif t - decided_at > 66:
			main.go_fight(mode, roster[c1].id, roster[c2].id, c1, c2)


func on_menu(key: String, player: int, raw: Key) -> void:
	if lock1 and lock2:
		return
	var who := (1 if lock1 else 0) if mode == main.Mode.VS_CPU else player
	match key:
		"confirm":
			if who == 0 and not lock1:
				lock1 = true
				main.sfx.play("heavy_hit")
			elif who == 1 and not lock2:
				lock2 = true
				main.sfx.play("heavy_hit")
		"back":
			main.sfx.play("guard")
			if mode == main.Mode.VS_CPU and lock2:
				lock2 = false
			elif mode == main.Mode.VS_CPU and lock1:
				lock1 = false
			elif who == 0 and lock1:
				lock1 = false
			elif who == 1 and lock2:
				lock2 = false
			elif raw == KEY_ESCAPE or who == 0:
				main.go_title()
		_:
			if who == 0 and not lock1:
				c1 = _move(c1, key)
				main.sfx.play("whiff")
			if who == 1 and not lock2:
				c2 = _move(c2, key)
				main.sfx.play("whiff")


func draw_world(ci: CanvasItem) -> void:
	D.vgrad(ci, Rect2(0, 0, D.W, D.H), [Color("1b1f3b"), Color("41244a"), Color("7a2e3a")])
	for i in range(-4, 20):
		var x := i * 90.0 + t % 90
		ci.draw_line(Vector2(x, 0), Vector2(x - 300, D.H), Color(1, 1, 1, 0.08), 30.0)
	var header := "キャラクターをえらんでください"
	if lock1 and lock2:
		header = "対戦カード決定！"
	elif mode == main.Mode.VS_CPU and lock1:
		header = "対戦相手（CPU）をえらんでください"
	D.text(ci, header, D.W / 2.0, 18, 38, Color("ffe066"), Color("1b1b24"), 6)
	D.text(ci, "ひとりで対戦（VS CPU）" if mode == main.Mode.VS_CPU else "ふたりで対戦", D.W / 2.0, 70, 22)

	var card := 150.0
	var gap := 14.0
	var gx := (D.W - (card * COLS + gap * (COLS - 1))) / 2.0
	var gy := 116.0
	for i in roster.size():
		var d: Dictionary = roster[i]
		var x := gx + (i % COLS) * (card + gap)
		var y := gy + (i / COLS) * (card + gap)
		if not available(i):
			D.rrect(ci, Rect2(x, y, card, card), Color("15151c"), 14)
			D.rrect(ci, Rect2(x, y, card, card), Color(1, 1, 1, 0.33), 14, false, 3)
			D.text(ci, "？", x + card / 2.0, y + 10, 100, Color(1, 1, 1, 0.33), Color.TRANSPARENT, 0)
			continue
		D.vgrad(ci, Rect2(x, y, card, card), [Color(d.color, 0.9), Color("15151c")])
		D.portrait(ci, d, Rect2(x + 6, y + 6, card - 12, card - 40))
		ci.draw_rect(Rect2(x + 6, y + card - 36, card - 12, 30), Color(0, 0, 0, 0.8))
		D.text(ci, d.name, x + card / 2.0, y + card - 35, 20, Color.WHITE, Color.TRANSPARENT, 0)
		if d.hidden:
			D.rrect(ci, Rect2(x + 6, y + 6, 56, 24), Color("ff3b3b"), 6)
			D.text(ci, "隠し", x + 34, y + 7, 16, Color.WHITE, Color.TRANSPARENT, 0)
	var p2_label := "CPU" if mode == main.Mode.VS_CPU else "2P"
	if mode == main.Mode.VS_PLAYER or lock1:
		_cursor(ci, gx, gy, card, gap, c2, P2_COLOR, p2_label, lock2, card - 50)
	_cursor(ci, gx, gy, card, gap, c1, P1_COLOR, "1P", lock1, 4)
	_preview(ci, roster[c1], 20, P1_COLOR, "1P", lock1, false)
	if mode == main.Mode.VS_PLAYER or lock1:
		_preview(ci, roster[c2], 900, P2_COLOR, p2_label, lock2, true)
	else:
		D.rrect(ci, Rect2(900, 116, 360, 478), Color(0, 0, 0, 0.33), 20)
		D.text(ci, "？", 1080, 260, 140, Color(1, 1, 1, 0.4), Color.TRANSPARENT, 0)
	var hint := "WASD でえらんで J / Enter で決定 ・ K / Esc でもどる" if mode == main.Mode.VS_CPU \
		else "1P: WASD + J ／ 2P: ↑↓←→ + ,（カンマ） ・ Esc でもどる"
	D.text(ci, hint, D.W / 2.0, 640, 22, Color("fff4d6"))
	if lock1 and lock2:
		ci.draw_rect(Rect2(0, 300, D.W, 120), Color(0, 0, 0, 0.53))
		D.text(ci, "%s  VS  %s" % [roster[c1].name, roster[c2].name], D.W / 2.0, 318, 64, Color("ffe066"), Color("b3202a"), 10)


func _cursor(ci: CanvasItem, gx: float, gy: float, card: float, gap: float, index: int, color: Color, label: String, locked: bool, offset: float) -> void:
	var x := gx + (index % COLS) * (card + gap)
	var y := gy + (index / COLS) * (card + gap)
	var pulse := 0.0 if locked else (sin(t * 0.2) + 1.0) * 2.0
	D.rrect(ci, Rect2(x - 4 - pulse, y - 4 - pulse, card + 8 + pulse * 2, card + 8 + pulse * 2), color, 16, false, 9 if locked else 6)
	D.rrect(ci, Rect2(x + offset, y - 16, 46, 28), color, 8)
	D.text(ci, label, x + offset + 23, y - 15, 20, Color.WHITE, Color.TRANSPARENT, 0)


func _preview(ci: CanvasItem, d: Dictionary, x: float, color: Color, label: String, locked: bool, face_left: bool) -> void:
	var w := 360.0
	D.rrect(ci, Rect2(x, 116, w, 478), Color(0, 0, 0, 0.53), 20)
	D.rrect(ci, Rect2(x, 116, w, 478), color, 20, false, 4)
	var h := clampf(minf(d.height * 0.78, 280.0), 150.0, 280.0)
	var bob := 0.0 if locked else sin(t * 0.09) * 4.0
	D.ellipse(ci, Vector2(x + w / 2.0, 420), 70, 10, Color(0, 0, 0, 0.4))
	D.standing(ci, d, x + w / 2.0, 420.0 - bob - d.hover * 0.5, h, face_left)
	D.text(ci, label, x + 30, 126, 26, color, Color.WHITE, 4)
	if locked:
		D.text(ci, "OK!", x + w - 50, 126, 26, Color("ffe066"), Color("1b1b24"), 4)
	D.text(ci, d.name, x + w / 2.0, 424, 34, Color.WHITE, color, 6)
	D.text(ci, d.title, x + w / 2.0, 468, 18, Color("ffe9b0"), Color.TRANSPARENT, 0)
	D.text(ci, "必殺: " + d.special_name, x + w / 2.0, 494, 18, Color.WHITE, Color.TRANSPARENT, 0)
	var stats := [
		["体力", (d.max_hp - 80) / 40.0], ["攻撃", (d.power - 0.8) / 0.5],
		["速さ", (d.walk - 3.2) / 2.2], ["リーチ", (d.reach - 0.8) / 0.8],
	]
	for i in stats.size():
		var sx := x + 24 + (i % 2) * 168
		var sy := 528.0 + (i / 2) * 28
		D.text(ci, stats[i][0], sx, sy, 16, Color("dddddd"), Color.TRANSPARENT, 0, 0)
		D.rrect(ci, Rect2(sx + 54, sy + 6, 96, 10), Color(1, 1, 1, 0.33), 5)
		D.rrect(ci, Rect2(sx + 54, sy + 6, 96 * clampf(stats[i][1], 0.08, 1.0), 10), color, 5)


func draw_hud(_ci: CanvasItem) -> void:
	pass
