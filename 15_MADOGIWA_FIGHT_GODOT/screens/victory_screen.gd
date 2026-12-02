extends RefCounted
## 勝利画面。勝者が大きく跳ね、相手も笑顔でたたえる。賞品は窓際族経済圏の通貨（ビール）。

const D := preload("res://draw.gd")
const F := preload("res://fighters.gd")

var main: Node
var mode: int
var result: Dictionary
var t := 0
var cursor := 0
var items := ["もう一回", "キャラクター選択", "タイトルへ"]


func _init(m: Node, md: int, r: Dictionary) -> void:
	main = m
	mode = md
	result = r


func update() -> void:
	t += 1


func on_menu(key: String, _player: int, _raw: Key) -> void:
	match key:
		"up", "left":
			cursor = (cursor + items.size() - 1) % items.size()
			main.sfx.play("whiff")
		"down", "right":
			cursor = (cursor + 1) % items.size()
			main.sfx.play("whiff")
		"confirm":
			main.sfx.play("round")
			match cursor:
				0: main.go_fight(mode, result.p1, result.p2, -1, -1)
				1: main.go_select(mode)
				_: main.go_title()
		"back":
			main.go_title()


func draw_world(ci: CanvasItem) -> void:
	var winner := F.by_id(result.winner)
	var loser := F.by_id(result.loser)
	var tag := "CPU" if mode == main.Mode.VS_CPU and result.winner_side == 1 else ("1P" if result.winner_side == 0 else "2P")
	D.office(ci, t, 0.25, false)
	# 後光
	for i in 12:
		var a0 := deg_to_rad(i * 30.0 + t * 0.3)
		var a1 := deg_to_rad(i * 30.0 + 14.0 + t * 0.3)
		var c := Vector2(420, 400)
		ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * 900.0, c + Vector2(cos(a1), sin(a1)) * 900.0]), Color(1, 0.88, 0.4, 0.2))
	# 紙吹雪
	var colors := [Color("e63946"), Color("ffd23f"), Color("2a9d8f"), Color("3a86ff"), Color("e85c9a")]
	for i in 70:
		var x := fmod(i * 97.0 + t * (0.6 + i % 5 * 0.2), D.W)
		var y := fmod(i * 53.0 + t * (1.4 + i % 3 * 0.5), D.H)
		ci.draw_set_transform(Vector2(x, y), deg_to_rad(t * 3.0 + i * 40.0))
		ci.draw_rect(Rect2(-6, -3, 12, 6), colors[i % colors.size()])
	ci.draw_set_transform(Vector2.ZERO)
	# 勝者（大きく跳ねる）。ポーズ画像があるキャラは勝利の絵
	var hop := absf(sin(t * 0.09)) * 24.0
	var win_h := clampf(winner.height * 1.25, 240.0, 460.0)
	D.ellipse(ci, Vector2(420, 675), 120, 15, Color(0, 0, 0, 0.4))
	if winner.poses != "":
		D.pose(ci, winner.poses, "win", 420, 676 - hop, win_h)
	else:
		D.standing(ci, winner, 420, 676.0 - hop - winner.hover * 0.8, win_h)
	# 対戦相手も笑顔でたたえる（小さめ）
	var lose_h := clampf(loser.height * 0.75, 110.0, 260.0)
	D.ellipse(ci, Vector2(1170, 674), 70, 10, Color(0, 0, 0, 0.33))
	D.standing(ci, loser, 1170, 674.0 - loser.hover * 0.6 - absf(sin(t * 0.12 + 1.0)) * 8.0, lose_h, true)
	D.text(ci, "おつかれさまでした！", 1150, 684, 20)
	# 見出し
	D.text(ci, "WINNER", 900, 40, 84, Color("ffe066"), Color("b3202a"), 12)
	D.rrect(ci, Rect2(700, 150, 70, 40), winner.color, 10)
	D.text(ci, tag, 735, 153, 26, Color.WHITE, Color.TRANSPARENT, 0)
	D.text(ci, winner.name + " 優勝！", 1000, 142, 48, Color.WHITE, winner.color, 8)
	D.text(ci, "ラウンド %d - %d" % [result.winner_rounds, result.loser_rounds], 900, 206, 26, Color("fff4d6"))
	# ふきだし（勝利のひとこと）
	D.rrect(ci, Rect2(660, 252, 580, 110), Color(1, 1, 1, 0.95), 24)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(680, 330), Vector2(600, 360), Vector2(700, 350)]), Color(1, 1, 1, 0.95))
	D.text(ci, "「" + winner.win_quote + "」", 950, 270, 24, Color("2b2b33"), Color.TRANSPARENT, 0, 1, 1.0, 540)
	D.rrect(ci, Rect2(700, 380, 500, 46), Color("ffc030"), 23)
	D.text(ci, "優勝賞品: ビール永久無料キャンペーン", 950, 387, 24, Color("5a3a00"), Color.TRANSPARENT, 0)
	for i in items.size():
		var y := 450.0 + i * 52.0
		var selected := i == cursor
		D.rrect(ci, Rect2(730, y, 340, 44), Color(0.70, 0.13, 0.16, 0.93) if selected else Color(0, 0, 0, 0.6), 22)
		if selected:
			D.rrect(ci, Rect2(730, y, 340, 44), Color("ffe066"), 22, false, 3)
		D.text(ci, items[i], 900, y + 4, 28)


func draw_hud(_ci: CanvasItem) -> void:
	pass
