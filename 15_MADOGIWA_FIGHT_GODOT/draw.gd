extends RefCounted
## 描画の共通部品（文字・立ち絵・ポーズ画像・オフィスの背景）。座標はステージ座標（1280x720）。

const F := preload("res://fighters.gd")

const W := 1280.0
const H := 720.0

static var font: Font = preload("res://fonts/MPLUSRounded1c-ExtraBold.ttf")
static var sprites := {}
static var poses := {}
static var dogeza: Texture2D
static var _boxes := {}


static func load_art() -> void:
	for d in F.all():
		sprites[d.id] = load("res://textures/fighters/%s.png" % d.id)
	dogeza = load("res://textures/fighters/iisan_dogeza.png")
	for set_id in F.POSES:
		for name in F.POSES[set_id].frames:
			poses["%s_%s" % [set_id, name]] = load("res://textures/poses/%s_%s.png" % [set_id, name])


## 縁取り付きの文字。y は文字の上端、align は 0=左端 / 1=中央 / 2=右端。
static func text(ci: CanvasItem, s: String, x: float, y: float, size: float, color := Color.WHITE,
		outline := Color(0.106, 0.106, 0.141), outline_w := -1.0, align := 1, alpha := 1.0, max_width := 0.0) -> void:
	var sz := int(size)
	var ow := size * 0.16 if outline_w < 0.0 else outline_w
	var c := Color(color, color.a * alpha)
	var oc := Color(outline, outline.a * alpha)
	if max_width > 0.0:
		var halign := HORIZONTAL_ALIGNMENT_CENTER if align == 1 else (HORIZONTAL_ALIGNMENT_RIGHT if align == 2 else HORIZONTAL_ALIGNMENT_LEFT)
		var left := x - max_width / 2.0 if align == 1 else (x - max_width if align == 2 else x)
		var pos := Vector2(left, y + font.get_ascent(sz))
		if ow > 0.0 and outline.a > 0.0:
			ci.draw_multiline_string_outline(font, pos, s, halign, max_width, sz, -1, int(ow * 2.0), oc)
		ci.draw_multiline_string(font, pos, s, halign, max_width, sz, -1, c)
		return
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var left2 := x - w / 2.0 if align == 1 else (x - w if align == 2 else x)
	var p := Vector2(left2, y + font.get_ascent(sz))
	if ow > 0.0 and outline.a > 0.0:
		ci.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(ow * 2.0), oc)
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)


## 角丸の四角。border_w > 0 なら枠だけ（fill=false）または塗り＋枠。
static func rrect(ci: CanvasItem, r: Rect2, color: Color, radius := 12.0, fill := true, border_w := 0.0, border := Color.TRANSPARENT) -> void:
	var key := "%s|%s|%s|%s|%s" % [color, radius, fill, border_w, border]
	var sb: StyleBoxFlat = _boxes.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = color if fill else Color.TRANSPARENT
		sb.draw_center = fill
		sb.set_corner_radius_all(int(radius))
		sb.anti_aliasing = true
		if border_w > 0.0:
			sb.set_border_width_all(int(border_w))
			sb.border_color = border if border.a > 0.0 else color
		_boxes[key] = sb
	ci.draw_style_box(sb, r)


## 縦グラデーションの四角（stops は上から下への色）。
static func vgrad(ci: CanvasItem, r: Rect2, stops: Array) -> void:
	var n := stops.size() - 1
	for i in n:
		var y0 := r.position.y + r.size.y * i / n
		var y1 := r.position.y + r.size.y * (i + 1) / n
		ci.draw_polygon(
			PackedVector2Array([Vector2(r.position.x, y0), Vector2(r.end.x, y0), Vector2(r.end.x, y1), Vector2(r.position.x, y1)]),
			PackedColorArray([stops[i], stops[i], stops[i + 1], stops[i + 1]]))


static func ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, color)


static func star(ci: CanvasItem, cx: float, cy: float, outer: float, inner: float, points: int, color: Color, rot := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in points * 2:
		var r := outer if i % 2 == 0 else inner
		var a := rot + i * PI / points - PI / 2.0
		pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	ci.draw_colored_polygon(pts, color)


## 光らせるときは modulate を1より大きくする（白く飛ぶ）。
static func _modulate(flash: float, alpha: float, tint: Color) -> Color:
	if tint.a > 0.0:
		return Color(tint.r, tint.g, tint.b, alpha)
	var k := 1.0 + flash * 0.9
	return Color(k, k, k, alpha)


## 立ち絵を足元基準で描く。cx は体の中心、feet_y は足元の画面 y。
static func sprite(ci: CanvasItem, tex: Texture2D, cx: float, feet_y: float, height: float, mirror := false,
		rotation_deg := 0.0, sx := 1.0, sy := 1.0, alpha := 1.0, flash := 0.0, tint := Color.TRANSPARENT) -> void:
	var w := height * tex.get_width() / tex.get_height()
	ci.draw_set_transform(Vector2(cx, feet_y), deg_to_rad(rotation_deg), Vector2(-sx if mirror else sx, sy))
	ci.draw_texture_rect(tex, Rect2(-w / 2.0, -height, w, height), false, _modulate(flash, alpha, tint))
	ci.draw_set_transform(Vector2.ZERO)


## ポーズ画像を描く。腰の中心を cx、足元を feet_y に合わせ、立ちの絵の高さが height になる縮尺で描く
## （全コマ同じ縮尺なので、コマを切り替えても体の大きさと足元がそろう）。
static func pose(ci: CanvasItem, set_id: String, frame: String, cx: float, feet_y: float, height: float, mirror := false,
		rotation_deg := 0.0, sx := 1.0, sy := 1.0, flash := 0.0) -> void:
	var tex: Texture2D = poses["%s_%s" % [set_id, frame]]
	var info: Array = F.POSES[set_id].frames[frame]
	var k: float = height / F.POSES[set_id].body
	ci.draw_set_transform(Vector2(cx, feet_y), deg_to_rad(rotation_deg), Vector2(-sx if mirror else sx, sy))
	ci.draw_texture_rect(tex, Rect2(-info[1] * k, -info[0] * k, tex.get_width() * k, tex.get_height() * k), false, _modulate(flash, 1.0, Color.TRANSPARENT))
	ci.draw_set_transform(Vector2.ZERO)


## ポーズ画像の手の先の位置（画面座標）。
static func pose_hand(set_id: String, frame: String, cx: float, feet_y: float, height: float, facing: int) -> Vector2:
	var info: Array = F.POSES[set_id].frames[frame]
	var k: float = height / F.POSES[set_id].body
	return Vector2(cx + facing * (info[2] - info[1]) * k, feet_y - (info[0] - info[3]) * k)


## 立っている姿（ポーズ画像があれば立ちの絵）。タイトル・選択・勝利画面用。
static func standing(ci: CanvasItem, d: Dictionary, cx: float, feet_y: float, height: float, face_left := false, rotation_deg := 0.0) -> void:
	if d.poses != "":
		pose(ci, d.poses, "idle", cx, feet_y, height, face_left, rotation_deg)
	else:
		var facing := -1 if face_left else 1
		sprite(ci, sprites[d.id], cx, feet_y, height, d.mirrorable and facing != d.native_facing, rotation_deg)


## 立ち絵の一部（顔まわり）を枠いっぱいに描く。
static func portrait(ci: CanvasItem, d: Dictionary, r: Rect2) -> void:
	var tex: Texture2D = sprites[d.id]
	var c: Rect2 = d.portrait
	var src := Rect2(c.position.x * tex.get_width(), c.position.y * tex.get_height(), c.size.x * tex.get_width(), c.size.y * tex.get_height())
	var target := r.size.x / r.size.y
	if src.size.x / src.size.y > target:
		var nw := src.size.y * target
		src.position.x += (src.size.x - nw) / 2.0
		src.size.x = nw
	else:
		src.size.y = src.size.x / target
	ci.draw_texture_rect_region(tex, r, src)


## 夕暮れの窓際オフィス（社内レクリエーション大会の会場）。t はフレーム数。
static func office(ci: CanvasItem, t: int, dim := 0.0, banner := true) -> void:
	vgrad(ci, Rect2(0, 0, W, 560), [Color("efe4cf"), Color("d8c7a8")])
	var win_top := 70.0
	var win_bottom := 420.0
	vgrad(ci, Rect2(60, win_top, W - 120, win_bottom - win_top), [Color("5b4b8a"), Color("e5759a"), Color("ffb25b"), Color("ffe2a0")])
	ci.draw_circle(Vector2(880, 330), 90, Color(1, 0.945, 0.757, 0.33))
	ci.draw_circle(Vector2(880, 330), 54, Color("fff1c1"))
	var drift := float(t % 4000) / 4000.0 * 300.0
	for i in 4:
		var x := fmod(120.0 + i * 320.0 + drift, W - 60.0) + 40.0
		ellipse(ci, Vector2(x + 80, 135 + (i % 2) * 50), 80, 15, Color(1, 1, 1, 0.53))
		ellipse(ci, Vector2(x + 85, 120 + (i % 2) * 50), 45, 15, Color(1, 1, 1, 0.4))
	var buildings := [[80, 140], [190, 210], [290, 120], [380, 250], [500, 170], [600, 220], [720, 130], [990, 260], [1080, 160], [1150, 200]]
	for i in buildings.size():
		var bx: float = buildings[i][0]
		var bh: float = buildings[i][1]
		var bw := 70.0 + (i % 3) * 20.0
		ci.draw_rect(Rect2(bx, win_bottom - bh, bw, bh), Color("3c3556"))
		for row in int(bh / 26.0):
			for col in int(bw / 22.0):
				if (row * 7 + col * 3 + i) % 4 != 0:
					ci.draw_rect(Rect2(bx + 8 + col * 20, win_bottom - bh + 10 + row * 26, 9, 12), Color("ffd98a"))
	var frame := Color("f7f3ea")
	ci.draw_rect(Rect2(50, win_top - 12, W - 100, 14), frame)
	ci.draw_rect(Rect2(50, win_bottom - 2, W - 100, 18), frame)
	for i in 5:
		ci.draw_rect(Rect2(50 + i * (W - 112) / 4.0, win_top - 12, 12, win_bottom - win_top + 26), frame)
	# 大会の横断幕と万国旗（戦闘中は体力ゲージと重なるので出さない）
	if banner:
		ci.draw_rect(Rect2(260, 18, 760, 56), Color("c8102e"))
		ci.draw_rect(Rect2(266, 24, 748, 44), Color.WHITE, false, 3.0)
		text(ci, "第1回 窓際杯 〜社内レクリエーション格闘大会〜", W / 2.0, 28, 26, Color.WHITE, Color("7a0019"), 4)
		var colors := [Color("e63946"), Color("f1c40f"), Color("2a9d8f"), Color("457b9d")]
		for i in 22:
			var fx := 40.0 + i * 56.0
			var fy := 96.0 + sin(i * 0.9) * 4.0
			ci.draw_colored_polygon(PackedVector2Array([Vector2(fx, fy), Vector2(fx + 40, fy), Vector2(fx + 20, fy + 30)]), colors[i % 4])
		ci.draw_line(Vector2(30, 96), Vector2(W - 30, 96), Color("6b5b4b"), 2.0)
	# 奥の机
	for i in 3:
		var dx := 560.0 + i * 220.0
		ci.draw_rect(Rect2(dx, 470, 180, 16), Color("8c8c96"))
		ci.draw_rect(Rect2(dx + 10, 486, 10, 70), Color("6e6e78"))
		ci.draw_rect(Rect2(dx + 160, 486, 10, 70), Color("6e6e78"))
		ci.draw_rect(Rect2(dx + 60, 412, 76, 50), Color("2b2b33"))
		ci.draw_rect(Rect2(dx + 64, 416, 68, 40), Color("7fd3ff"))
		ci.draw_rect(Rect2(dx + 92, 462, 12, 8), Color("2b2b33"))
	# 立ち飲み処
	ci.draw_rect(Rect2(70, 455, 400, 26), Color("8b5a2b"))
	ci.draw_rect(Rect2(80, 481, 380, 90), Color("6b4220"))
	ci.draw_rect(Rect2(110, 376, 320, 46), Color("1f3a5f"))
	text(ci, "立ち飲み処 窓際", 270, 384, 24, Color.WHITE, Color("0e1e33"), 3)
	for i in 5:
		var mx := 110.0 + i * 70.0
		ci.draw_rect(Rect2(mx, 423, 28, 32), Color(1, 0.71, 0.15, 0.8))
		ci.draw_rect(Rect2(mx - 2, 418, 32, 8), Color.WHITE)
		ci.draw_rect(Rect2(mx + 28, 428, 8, 18), Color(1, 1, 1, 0.6), false, 3.0)
	# 床（タイルカーペット）
	vgrad(ci, Rect2(0, 560, W, H - 560), [Color("8a9ba8"), Color("5e6e7a")])
	for i in range(-10, 21):
		var x0 := W / 2.0 + i * 90.0
		ci.draw_line(Vector2(W / 2.0 + i * 40.0, 560), Vector2(x0 + (x0 - W / 2.0) * 0.8, H), Color(1, 1, 1, 0.2), 2.0)
	for j in 5:
		var y := 560.0 + j * j * 7.0 + j * 14.0
		ci.draw_line(Vector2(0, y), Vector2(W, y), Color(1, 1, 1, 0.2), 2.0)
	if dim > 0.0:
		ci.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, dim))
