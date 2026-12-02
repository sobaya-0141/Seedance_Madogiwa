extends RefCounted
## 戦闘画面。ロジックは battle.gd、ここは描画とポーズメニューだけ。

const D := preload("res://draw.gd")
const F := preload("res://fighters.gd")
const Battle := preload("res://battle.gd")

const FLOOR := Battle.FLOOR
const SKIN := Color("a9a9a9")
const SKIN_DARK := Color("6e6e6e")

var main: Node
var mode: int
var p1: String
var p2: String
var battle: RefCounted
var paused := false
var pause_cursor := 0
var finished_at := -1
var pause_items := ["つづける", "キャラクター選択へ", "タイトルへ"]


func _init(m: Node, md: int, a: String, b: String, cpu_sides: Array, seed_value: int) -> void:
	main = m
	mode = md
	p1 = a
	p2 = b
	battle = Battle.new(F.by_id(a), F.by_id(b), cpu_sides, seed_value)


func update() -> void:
	if paused:
		return
	battle.step([main.player_input(0), main.player_input(1)])
	for s in battle.sfx:
		main.sfx.play(s)
	battle.sfx.clear()
	for v in battle.voices:
		main.sfx.play_voice(v)
	battle.voices.clear()
	if battle.phase == Battle.Phase.MATCH_END and battle.phase_frame > 150 and finished_at < 0:
		finished_at = battle.frame_count
		var w: int = battle.match_winner()
		main.go_victory(mode, battle.fighters[w].def.id, battle.fighters[1 - w].def.id, w,
			battle.fighters[w].rounds_won, battle.fighters[1 - w].rounds_won, p1, p2)


func on_menu(key: String, _player: int, raw: Key) -> void:
	if paused:
		match key:
			"up": pause_cursor = (pause_cursor + pause_items.size() - 1) % pause_items.size()
			"down": pause_cursor = (pause_cursor + 1) % pause_items.size()
			"confirm":
				match pause_cursor:
					0: paused = false
					1: main.go_select(mode)
					_: main.go_title()
			"back":
				if raw == KEY_ESCAPE:
					paused = false
	elif raw == KEY_ESCAPE:
		paused = true
		pause_cursor = 0


## 画面の揺れ（world ノードの位置に使う）
func shake_offset() -> Vector2:
	if battle.shake <= 0:
		return Vector2.ZERO
	return Vector2(sin(battle.frame_count * 2.1) * battle.shake, cos(battle.frame_count * 1.7) * battle.shake * 0.5)


func draw_world(ci: CanvasItem) -> void:
	D.office(ci, battle.frame_count, 0.0, false)
	if battle.warp_window != null:
		_warp_inside(ci, battle.warp_window)
	# 攻撃中の方を手前に。それ以外は背の低いキャラを手前にして隠れないようにする
	var order: Array = battle.fighters.duplicate()
	order.sort_custom(func(a, b) -> bool:
		var aa := 1 if a.state == Battle.St.ATTACK else 0
		var bb := 1 if b.state == Battle.St.ATTACK else 0
		return aa < bb if aa != bb else a.def.height > b.def.height)
	# 窓の外へ落ちたキャラはそのラウンドの間は描かない
	for f in order:
		if not f.warped_out and f.state != Battle.St.WARPED:
			var w: float = f.half_width() * 2.2 * (1.0 - minf(f.y, 300.0) / 600.0)
			D.ellipse(ci, Vector2(f.x, FLOOR), w / 2.0, 10, Color(0, 0, 0, 0.33))
	for f in order:
		if not f.warped_out:
			_draw_fighter(ci, f)


## 窓の中だけに描く層（main の clip ノード。clip_rect() の範囲で切り取られる）。origin はその左上。
func clip_rect() -> Rect2:
	var win = battle.warp_window
	if win == null or not win.captured():
		return Rect2()
	return _warp_rect(win).grow(-8)


func draw_clip(ci: CanvasItem, origin: Vector2) -> void:
	var win = battle.warp_window
	if win == null:
		return
	for f in battle.fighters:
		if f.state == Battle.St.WARPED:
			_warped_fighter(ci, f, win, origin)


## 窓枠・飛び道具・火花・文字（キャラより手前の層）
func draw_fx(ci: CanvasItem) -> void:
	if battle.warp_window != null:
		_warp_frame(ci, battle.warp_window)
	for p in battle.projectiles:
		_draw_projectile(ci, p)
	for s in battle.sparks:
		_draw_spark(ci, s)
	for p in battle.popups:
		var a := minf(p.life / 20.0, 1.0)
		D.text(ci, p.text, p.x, FLOOR - p.y, 44 if p.big else 28, p.color, Color("1b1b24"), -1, 1, a)


func draw_hud(ci: CanvasItem) -> void:
	_draw_hud(ci)
	var text: String = battle.announce()
	if battle.phase != Battle.Phase.FIGHT and text != "":
		ci.draw_rect(Rect2(0, 270, D.W, 130), Color(0, 0, 0, 0.47))
		var pop := 1.0 + maxf(0.0, 1.0 - (battle.phase_frame % 70) / 12.0) * 0.3
		D.text(ci, text, D.W / 2.0, 290, 76 * pop, Color("ffe066"), Color("b3202a"), 12)
	if paused:
		ci.draw_rect(Rect2(0, 0, D.W, D.H), Color(0, 0, 0, 0.67))
		D.text(ci, "ポーズ", D.W / 2.0, 200, 64, Color("ffe066"), Color("1b1b24"), 8)
		for i in pause_items.size():
			var y := 320.0 + i * 60.0
			if i == pause_cursor:
				D.rrect(ci, Rect2(440, y - 6, 400, 50), Color(0.70, 0.13, 0.16, 0.8), 25)
			D.text(ci, pause_items[i], D.W / 2.0, y, 32)


# ---- キャラクター ----

## ポーズ画像のうち、今の状態・技のフレームに合うもの（poses があるキャラだけ）。
func _pose_for(f: RefCounted) -> String:
	var a = f.attack
	match f.state:
		Battle.St.IDLE:
			return "idle_2" if (battle.frame_count / 36) % 2 == 1 else "idle"
		Battle.St.WALK:
			# 後ろ歩きは逆回し
			var step: int = (f.frame / 8) % 4
			if signf(f.vx) != f.facing:
				step = 3 - step
			return "walk_%d" % (step + 1)
		Battle.St.JUMP:
			return "jump"
		Battle.St.GUARD, Battle.St.BLOCKSTUN:
			return "guard"
		Battle.St.HITSTUN:
			return "hit"
		Battle.St.KO:
			return "ko"
		Battle.St.WIN:
			return "win"
		Battle.St.ATTACK:
			if a == null:
				return "idle"
			var end: int = a.startup + a.active
			match a.move:
				Battle.Move.LIGHT:
					if f.frame < a.startup:
						return "light_windup"
					return "light" if f.frame < end + a.recovery / 2 else "idle"
				Battle.Move.HEAVY:
					if f.frame < a.startup:
						return "heavy_windup"
					return "heavy" if f.frame < end else "heavy_followthrough"
				Battle.Move.SPECIAL:
					if f.frame < 12:
						return "special_windup"
					return "special" if f.frame < end else "special_finish"
	return "idle"


func _draw_fighter(ci: CanvasItem, f: RefCounted) -> void:
	var d: Dictionary = f.def
	var t: int = battle.frame_count
	var feet: float = FLOOR - f.bottom()
	var rot := 0.0
	var off_x := 0.0
	var off_y := 0.0
	var sx := 1.0
	var sy := 1.0
	var fr: int = f.frame
	var a = f.attack
	var has_poses: bool = d.poses != ""
	match f.state:
		Battle.St.IDLE:
			if not has_poses:
				var b := sin(t * 0.08 + f.side) * 0.015
				sy = 1.0 + b
				sx = 1.0 - b * 0.5
			if d.hover > 0.0:
				off_y = sin(t * 0.06) * 6.0
		Battle.St.WALK:
			off_y = absf(sin(fr * 0.25)) * (3.0 if has_poses else 7.0)
			if not has_poses:
				rot = sin(fr * 0.25) * 3.0
		Battle.St.JUMP:
			if not has_poses:
				rot = -f.facing * 6.0
				sy = 1.05 if f.vy > 0 else 0.98
		Battle.St.GUARD:
			if not has_poses:
				rot = -f.facing * 5.0
				sy = 0.95
		Battle.St.ATTACK:
			if a != null:
				var end: int = a.startup + a.active
				var strength := 1.0 if a.move == Battle.Move.LIGHT else (1.5 if a.move == Battle.Move.HEAVY else 1.7)
				if has_poses:
					# 絵そのものが攻撃の姿勢なので、体を傾けず少し踏み込むだけにする
					off_x = f.facing * 10.0 if fr >= a.startup and fr < end else 0.0
				elif a.beam:
					# レーザーは体を動かさず、撃っている間だけ少し震える
					off_x = sin(fr * 3.0) * 2.0 if fr >= a.startup and fr < end else 0.0
				elif fr < a.startup:
					rot = -f.facing * 6.0 * strength
					off_x = -f.facing * 8.0
				elif fr < end:
					rot = f.facing * 9.0 * strength
					off_x = f.facing * 20.0 * strength
				else:
					var k := 1.0 - float(fr - end) / maxi(1, a.recovery)
					rot = f.facing * 9.0 * strength * k
					off_x = f.facing * 20.0 * strength * k
				if a.move == Battle.Move.SPECIAL and d.special == F.Special.BURST and fr >= a.startup and fr < end:
					sx = 1.06
					sy = 1.06
		Battle.St.HITSTUN:
			off_x = sin(fr * 2.5) * 4.0
			if not has_poses:
				rot = f.facing * -12.0
		Battle.St.BLOCKSTUN:
			off_x = sin(fr * 3.0) * 2.0
		Battle.St.KO:
			if not has_poses:
				rot = -f.facing * 14.0
				sy = 0.9
		Battle.St.WIN:
			off_y = absf(sin(fr * 0.15)) * 26.0
		Battle.St.WARPED:
			return  # 窓の中の層（draw_clip）で描く
	var counter: bool = f.counter_stance or (d.special == F.Special.COUNTER and f.state == Battle.St.ATTACK \
		and a != null and a.move == Battle.Move.SPECIAL and fr < a.startup + a.active)
	var h: float = 128.0 if counter else d.height
	var flash: float = f.flash / 8.0 * 0.5 if f.flash > 0 else 0.0
	var ghost: bool = f.invincible > 0 and f.state == Battle.St.ATTACK and d.special == F.Special.ESCAPE
	var tex: Texture2D = D.dogeza if counter else D.sprites[d.id]
	var mirror: bool = not counter and d.mirrorable and f.facing != d.native_facing

	if f.state == Battle.St.ATTACK and a != null and a.move == Battle.Move.SPECIAL:
		_special_behind(ci, f, h)
	if ghost:
		for i in range(1, 4):
			D.sprite(ci, tex, f.x - f.facing * 34.0 * i, feet - off_y, h, mirror, rot, 1, 1, 0.25 / i, 0.0, Color(d.color, 0.6))
	if has_poses and not counter:
		D.pose(ci, d.poses, _pose_for(f), f.x + off_x, feet - off_y, h, f.facing < 0, rot, sx, sy, flash)
	else:
		D.sprite(ci, tex, f.x + off_x, feet - off_y, h, mirror, rot, sx, sy, 0.75 if ghost else 1.0, flash)
	if (f.state == Battle.St.GUARD or f.state == Battle.St.BLOCKSTUN) and not has_poses:
		var cx: float = f.x + f.facing * f.half_width()
		var cy := feet - h * 0.5
		ci.draw_set_transform(Vector2(cx, cy), 0.0, Vector2(0.35, 0.5))
		var start := deg_to_rad(-70.0 if f.facing > 0 else 110.0)
		ci.draw_arc(Vector2.ZERO, h, start, start + deg_to_rad(140.0), 24, Color(0.5, 0.83, 1, 0.6), 24.0)
		ci.draw_set_transform(Vector2.ZERO)
	if f.state == Battle.St.ATTACK and a != null:
		if d.special == F.Special.WINDOW_WARP and a.move == Battle.Move.SPECIAL:
			_warp_cast(ci, f, a, feet, off_x)
		elif a.beam:
			_eye_laser(ci, f, a, feet - off_y, h)
		elif d.style == F.Style.TENTACLE and a.move != Battle.Move.SPECIAL:
			_tentacle_jab(ci, f, a, feet)
		elif not has_poses:
			_swing(ci, f, a)
	if f.state == Battle.St.HITSTUN and f.crushed > 0:
		# 崩されてよろけている: 頭の上で青い星が回る
		for i in 3:
			var ang := t * 0.18 + i * 2.1
			D.star(ci, f.x + cos(ang) * 34.0, feet - h - 16.0 + sin(ang) * 8.0, 12, 5, 5, Color("9ad0ff"))
	if f.state == Battle.St.KO:
		var top := feet - h - 20.0
		if has_poses:
			top = feet - h * 0.75
		for i in 3:
			var ang := t * 0.12 + i * 2.1
			D.star(ci, f.x + cos(ang) * 40.0, top + sin(ang) * 10.0, 14, 6, 5, Color("ffe066"))


## 技の伸び具合（出始めで伸び、判定中は伸び切り、硬直で縮む）。
func _extension(fr: int, a: RefCounted) -> float:
	var end: int = a.startup + a.active
	if fr < a.startup:
		return (fr + 1.0) / (a.startup + 1.0)
	if fr < end:
		return 1.0
	return maxf(0.0, 1.0 - float(fr - end) / maxi(1, a.recovery))


## 通常技の振りの軌跡（ポーズ画像の無いキャラ用）。
func _swing(ci: CanvasItem, f: RefCounted, a: RefCounted) -> void:
	var box: Array = battle.hitbox_of(f)
	if box.is_empty():
		return
	if a.move == Battle.Move.SPECIAL and f.def.special != F.Special.OVERHEAD:
		return
	var cx: float = (box[0] + box[1]) / 2.0
	var cy: float = FLOOR - (box[2] + box[3]) / 2.0
	var r: float = (box[1] - box[0]) / 2.0 + 10.0
	var color := Color(1, 1, 1, 0.8) if a.move == Battle.Move.LIGHT else (Color(1, 0.55, 0.26, 0.87) if a.move == Battle.Move.HEAVY else Color(1, 0.88, 0.4, 0.87))
	var start := -60.0 if f.facing > 0 else 120.0
	ci.draw_set_transform(Vector2(cx, cy), 0.0, Vector2(1.0, 0.8))
	ci.draw_arc(Vector2.ZERO, r, deg_to_rad(start), deg_to_rad(start + 120.0), 24, color, 8.0 if a.move == Battle.Move.LIGHT else 14.0)
	ci.draw_set_transform(Vector2.ZERO)


## 吸盤付きのタコの触手を from から to へ伸ばす。根元が太く、先が細い。
func _tentacle(ci: CanvasItem, from: Vector2, to: Vector2, thick: float, phase: float) -> void:
	var n := 16
	var pts: Array[Vector2] = []
	for i in n + 1:
		var tt := float(i) / n
		pts.append(from.lerp(to, tt) + Vector2(0, sin(tt * 7.0 + phase) * 10.0 * tt))
	for i in n:
		var w := thick * (1.0 - float(i) / n * 0.75)
		ci.draw_line(pts[i], pts[i + 1], Color("26232c"), w)
		ci.draw_circle(pts[i + 1], w / 2.0, Color("26232c"))
	for i in range(2, n, 2):
		var w := thick * (1.0 - float(i) / n * 0.75)
		ci.draw_circle(pts[i] + Vector2(0, w * 0.35), w * 0.22, Color("b9a89a"))


func _tentacle_jab(ci: CanvasItem, f: RefCounted, a: RefCounted, feet: float) -> void:
	var reach: float = (f.half_width() + a.reach) * _extension(f.frame, a)
	var h: float = f.def.height
	var y0 := feet - h * 0.22
	var target_y: float = feet - h * (a.low + a.high) / 2.0
	var heavy: bool = a.move == Battle.Move.HEAVY
	_tentacle(ci, Vector2(f.x + f.facing * 10.0, y0), Vector2(f.x + f.facing * reach, target_y), 22.0 if heavy else 15.0, f.frame * 0.5)
	if heavy:
		_tentacle(ci, Vector2(f.x, y0 + 10), Vector2(f.x + f.facing * reach * 0.85, target_y + 24), 16.0, f.frame * 0.5 + 2.0)


## おかやまんの目からレーザー。両目から1本ずつ（必殺技は太い1本にまとまる）。撃つ前は両目が光ってためる。
func _eye_laser(ci: CanvasItem, f: RefCounted, a: RefCounted, feet: float, h: float) -> void:
	var eye_y: float = feet - h * f.def.beam_level
	var img := h * 490.0 / 495.0
	var eyes := [f.x - img * 0.08, f.x + img * 0.08]
	var fr: int = f.frame
	if fr < a.startup:
		var k: float = (fr + 1.0) / a.startup
		for ex in eyes:
			ci.draw_circle(Vector2(ex, eye_y), 6.0 + k * (26.0 if a.move == Battle.Move.SPECIAL else 12.0), Color(1, 0.16, 0.16, 0.53))
			ci.draw_circle(Vector2(ex, eye_y), 3.0 + k * 4.0, Color.WHITE)
		return
	var beam: Array = battle.beam_of(f)
	if beam.is_empty():
		return
	var length: float = beam[2] - beam[0]
	var dy: float = -(beam[3] - beam[1])
	var flicker := 1.0 + sin(battle.frame_count * 1.3) * 0.12
	var width: float = beam[4] * flicker
	var core := Color("fff4f4")
	if a.move == Battle.Move.SPECIAL:
		var start := Vector2((eyes[0] + eyes[1]) / 2.0, eye_y)
		var end := start + Vector2(length, dy)
		ci.draw_line(start, end, Color(1, 0.16, 0.16, 0.33), width * 1.6)
		ci.draw_line(start, end, Color(1, 0.23, 0.23, 0.8), width)
		ci.draw_line(start, end, core, width * 0.45)
		for i in 6:
			var tt := fmod(battle.frame_count * 0.05 + i / 6.0, 1.0)
			ci.draw_arc(start + Vector2(length * tt, dy * tt), width * 0.25, 0, TAU, 20, Color(1, 1, 1, 0.67), 4.0)
		for ex in eyes:
			ci.draw_circle(Vector2(ex, eye_y), 22.0 * flicker, Color("ff5050"))
	else:
		for ex in eyes:
			var s := Vector2(ex, eye_y)
			var e := s + Vector2(length, dy)
			ci.draw_line(s, e, Color(1, 0.16, 0.16, 0.4), width)
			ci.draw_line(s, e, core, width * 0.35)
			ci.draw_circle(s, 9.0, Color("ff5050"))


func _special_behind(ci: CanvasItem, f: RefCounted, h: float) -> void:
	var a = f.attack
	var fr: int = f.frame
	var active: bool = fr >= a.startup and fr < a.startup + a.active
	var feet: float = FLOOR - f.bottom()
	match f.def.special:
		F.Special.MULTI_HIT:
			if fr < a.total():
				# 触手を3本、波打たせながら伸ばし続ける
				var reach: float = (f.half_width() + a.reach) * _extension(fr, a)
				for k in 3:
					var y0 := feet - 24.0 - k * 18.0
					_tentacle(ci, Vector2(f.x, y0), Vector2(f.x + f.facing * reach, y0 - 30.0 + k * 22.0), 18.0 - k * 3.0, fr * 0.6 + k * 2.0)
		F.Special.BURST:
			if fr >= a.startup - 4:
				var k := clampf((fr - a.startup + 4) / 14.0, 0.0, 1.0)
				var r: float = 40.0 + k * a.reach
				ci.draw_arc(Vector2(f.x, feet - h * 0.5), r, 0, TAU, 48, Color(0.91, 0.36, 0.6, 0.55 * (1.0 - k)), 14.0)
				for i in 8:
					var ang := i * PI / 4.0 + fr * 0.05
					D.star(ci, f.x + cos(ang) * r, feet - h * 0.5 + sin(ang) * r * 0.7, 14, 6, 4, Color("ffc2dd"))
		F.Special.OVERHEAD:
			if active and f.vy <= 0.0:
				ci.draw_circle(Vector2(f.x + f.facing * 70.0, feet - 20.0), 70.0, Color(1, 0.88, 0.4, 0.33))
		F.Special.COUNTER:
			if f.counter_stance:
				for i in 10:
					var ang := i * PI / 5.0 + fr * 0.08
					ci.draw_line(Vector2(f.x + cos(ang) * 90.0, feet - 60.0 + sin(ang) * 50.0),
						Vector2(f.x + cos(ang) * 150.0, feet - 60.0 + sin(ang) * 80.0), Color(1, 0.82, 0.25, 0.6), 5.0)


# ---- そば屋の窓際送り ----

## 窓の今の大きさ（出現時に広がる）。画面座標の Rect2。
func _warp_rect(win: RefCounted) -> Rect2:
	var g := minf(win.age / 10.0, 1.0)
	var grow := 1.0 - (1.0 - g) * (1.0 - g)
	var w: float = win.w * grow
	var h: float = win.h * grow
	var bottom_y: float = FLOOR - win.bottom
	return Rect2(win.x - w / 2.0, bottom_y - h, w, h)


## 窓がどれだけ開いているか（0=閉じたガラス、1=全開）。
func _warp_open(win: RefCounted) -> float:
	var o := Battle.WarpWindow.OPEN_FRAMES
	var close_at: int = win.captured_at + Battle.WarpWindow.FALL_FRAMES + 10 if win.captured() else o + 14
	if win.age < o - 10:
		return 0.0
	if win.age < o:
		return (win.age - (o - 10)) / 10.0
	if win.age < close_at:
		return 1.0
	return maxf(0.0, 1.0 - (win.age - close_at) / 10.0)


## 窓の向こう側（ステージの外）。高いビルの窓から見下ろした夕方の空と、はるか下の街。
func _warp_inside(ci: CanvasItem, win: RefCounted) -> void:
	var r := _warp_rect(win)
	if r.size.x < 4.0:
		return
	D.vgrad(ci, r, [Color("6a5aa8"), Color("f08aa0"), Color("ffc27a")])
	var x := r.position.x
	var i := 0
	while x < r.end.x:
		var bw := 14.0 + (i * 7 % 11)
		var bh := 18.0 + (i * 13 % 26)
		ci.draw_rect(Rect2(x, r.end.y - bh, minf(bw, r.end.x - x), bh), Color("3c3556"))
		x += bw + 3.0
		i += 1
	D.ellipse(ci, Vector2(r.position.x + r.size.x * 0.32, r.position.y + r.size.y * 0.2 + 7), r.size.x * 0.17, 7, Color(1, 1, 1, 0.53))


## 吸い込まれた相手。くるくる回りながら小さくなって、窓の外を下へ落ちていく。
func _warped_fighter(ci: CanvasItem, f: RefCounted, win: RefCounted, origin: Vector2) -> void:
	var r := _warp_rect(win).grow(-8)
	var k := clampf(f.frame / float(Battle.WarpWindow.FALL_FRAMES), 0.0, 1.0)
	var d: Dictionary = f.def
	var size: float = d.height * (1.0 - 0.75 * k)
	var feet_y: float = (FLOOR - win.bottom - 20.0) + k * k * (r.size.y + 260.0)
	var center := Vector2(win.x, feet_y - size / 2.0) - origin
	var spin := deg_to_rad(k * 300.0 * f.facing)
	if d.poses != "":
		# ポーズ画像のキャラはやられの絵で落ちる（腰を中心に回す）
		var info: Array = F.POSES[d.poses].frames["hit"]
		var tex: Texture2D = D.poses[d.poses + "_hit"]
		var kk: float = size / F.POSES[d.poses].body
		ci.draw_set_transform(center, spin, Vector2(-1 if f.facing < 0 else 1, 1))
		ci.draw_texture_rect(tex, Rect2(-info[1] * kk, -info[0] * kk + size / 2.0, tex.get_width() * kk, tex.get_height() * kk), false)
	else:
		var tex2: Texture2D = D.sprites[d.id]
		var w := size * tex2.get_width() / tex2.get_height()
		var mirror: bool = d.mirrorable and f.facing != d.native_facing
		ci.draw_set_transform(center, spin, Vector2(-1 if mirror else 1, 1))
		ci.draw_texture_rect(tex2, Rect2(-w / 2.0, -size / 2.0, w, size), false)
	ci.draw_set_transform(Vector2.ZERO)


## 窓枠（白い枠と十字の桟）と、開く前のガラス・左右に開く窓。
func _warp_frame(ci: CanvasItem, win: RefCounted) -> void:
	var r := _warp_rect(win)
	if r.size.x < 4.0:
		return
	var l := r.position.x
	var top := r.position.y
	var w := r.size.x
	var h := r.size.y
	var open := _warp_open(win)
	var pane_w := w / 2.0 * (1.0 - open)
	var frame_col := Color("f7f3ea")
	if pane_w > 1.0:
		var glass_a := Color(0.75, 0.9, 1.0, 0.93)
		var glass_b := Color(0.5, 0.78, 0.94, 0.93)
		for px in [l, l + w - pane_w]:
			ci.draw_polygon(PackedVector2Array([Vector2(px, top), Vector2(px + pane_w, top), Vector2(px + pane_w, top + h), Vector2(px, top + h)]),
				PackedColorArray([glass_a, glass_b, glass_b, glass_a]))
		for k in 2:
			var sx := l + pane_w * (0.25 + k * 0.35)
			ci.draw_line(Vector2(sx, top + h * 0.15), Vector2(sx + pane_w * 0.2, top + h * 0.05), Color(1, 1, 1, 0.6), 6.0)
		ci.draw_line(Vector2(l + pane_w, top), Vector2(l + pane_w, top + h), frame_col, 8.0)
		ci.draw_line(Vector2(l + w - pane_w, top), Vector2(l + w - pane_w, top + h), frame_col, 8.0)
		if open == 0.0:
			ci.draw_line(Vector2(l + w / 2.0, top), Vector2(l + w / 2.0, top + h), frame_col, 8.0)
			ci.draw_line(Vector2(l, top + h * 0.45), Vector2(l + w, top + h * 0.45), frame_col, 8.0)
	ci.draw_rect(Rect2(l - 10, top - 10, w + 20, h + 20), Color("b9b2a4"), false, 6.0)
	ci.draw_rect(Rect2(l - 6, top - 6, w + 12, h + 12), frame_col, false, 12.0)
	# 開く直前は枠のまわりがきらめく
	if not win.captured() and win.age < Battle.WarpWindow.OPEN_FRAMES:
		for i in 8:
			var ang: float = i * PI / 4.0 + battle.frame_count * 0.08
			D.star(ci, l + w / 2.0 + cos(ang) * (w / 2.0 + 18.0), top + h / 2.0 + sin(ang) * (h / 2.0 + 18.0), 12, 5, 4, Color("ffe9a0"), battle.frame_count * 0.1)


## 窓を作り出しているそば屋。手のひらから窓へ光の筋が伸びる。
func _warp_cast(ci: CanvasItem, f: RefCounted, a: RefCounted, feet: float, off_x: float) -> void:
	var win = battle.warp_window
	if win == null or f.frame >= a.startup + 6:
		return
	var r := _warp_rect(win)
	var center := r.get_center()
	var hand: Vector2
	if f.def.poses != "":
		hand = D.pose_hand(f.def.poses, _pose_for(f), f.x + off_x, feet, f.def.height, f.facing)
	else:
		hand = Vector2(f.x + f.facing * 110.0, feet - f.def.height * 0.72)
	var dir := (center - hand).normalized()
	ci.draw_circle(hand, 30.0 + sin(battle.frame_count * 0.5) * 4.0, Color(1, 0.91, 0.63, 0.53))
	var dist := (center - hand).length()
	var dd := 30.0 + float(battle.frame_count * 6 % 40)
	while dd < dist - 20.0:
		ci.draw_circle(hand + dir * dd, 5.0, Color(1, 0.91, 0.63, 0.8))
		dd += 40.0


func _draw_projectile(ci: CanvasItem, p: RefCounted) -> void:
	var y: float = FLOOR - p.y
	match p.kind:
		"note":
			ci.draw_circle(Vector2(p.x, y), 34.0, Color(0.16, 0.72, 0.66, 0.33))
			D.text(ci, "♪" if (p.age / 10) % 2 == 0 else "♫", p.x, y - 34, 52, Color("29b8a8"), Color.WHITE, 6)
		_:
			for i in 3:
				var r := 40.0 + i * 12.0
				var start := -80.0 if p.vx > 0 else 100.0
				ci.draw_set_transform(Vector2(p.x, y), 0.0, Vector2(1.0, 1.4))
				ci.draw_arc(Vector2.ZERO, r, deg_to_rad(start), deg_to_rad(start + 160.0), 24, Color(0.54, 0.37, 0.75, 0.9 - i * 0.25), 7.0)
				ci.draw_set_transform(Vector2.ZERO)


func _draw_spark(ci: CanvasItem, s: RefCounted) -> void:
	var y: float = FLOOR - s.y
	var k: float = s.life / 14.0
	if s.guard:
		ci.draw_arc(Vector2(s.x, y), 20.0 + (1.0 - k) * 30.0, 0, TAU, 32, Color(0.6, 0.82, 1, k), 6.0)
	else:
		var outer := (60.0 if s.heavy else 36.0) * (1.2 - k * 0.4)
		D.star(ci, s.x, y, outer, outer * 0.45, 8, Color(1, 0.88, 0.4, k), s.life * 0.1)
		D.star(ci, s.x, y, outer * 0.55, outer * 0.25, 8, Color(1, 1, 1, k))


func _draw_hud(ci: CanvasItem) -> void:
	var bar_w := 500.0
	for f in battle.fighters:
		var left: bool = f.side == 0
		var x := 40.0 if left else D.W - 40.0 - bar_w
		var y := 22.0
		var ratio: float = float(f.hp) / f.def.max_hp
		var shown: float = f.display_hp / f.def.max_hp
		D.rrect(ci, Rect2(x - 4, y - 4, bar_w + 8, 36), Color(0.07, 0.07, 0.09, 0.8), 8)
		var col := Color("52d273") if ratio > 0.5 else (Color("ffc93c") if ratio > 0.25 else Color("ff5c5c"))
		for pair in [[shown, Color.WHITE], [ratio, col]]:
			var w := bar_w * clampf(pair[0], 0.0, 1.0)
			if w > 1.0:
				D.rrect(ci, Rect2(x + bar_w - w if left else x, y, w, 28), pair[1], 6)
		var icon_x := x if left else x + bar_w - 70.0
		D.rrect(ci, Rect2(icon_x, y + 38, 70, 70), f.def.color, 10)
		D.portrait(ci, f.def, Rect2(icon_x + 3, y + 41, 64, 64))
		D.text(ci, f.def.name, x + 82.0 if left else x + bar_w - 82.0, y + 40, 28, Color.WHITE, Color("1b1b24"), -1, 0 if left else 2)
		for i in Battle.WINS_NEEDED:
			var cx := x + bar_w - 20.0 - i * 30.0 if left else x + 20.0 + i * 30.0
			D.star(ci, cx, y + 56, 13, 6, 5, Color("ffd23f") if i < f.rounds_won else Color(1, 1, 1, 0.4))
		var gx := x + 82.0 if left else x + bar_w - 82.0 - 180.0
		var ready: bool = f.special_ready()
		var used: bool = f.def.once_per_round and f.special_used
		var g: float = 1.0 if ready else (0.0 if used else 1.0 - float(f.special_cooldown) / f.def.special_cd)
		D.rrect(ci, Rect2(gx, y + 82, 180, 16), Color(0.07, 0.07, 0.09, 0.6), 8)
		if g > 0.05:
			D.rrect(ci, Rect2(gx, y + 82, 180 * g, 16), Color("ffd23f") if ready else Color("8c7a3a"), 8)
		if ready:
			D.text(ci, "必殺OK", gx + 90, y + 79, 16, Color("1b1b24"), Color.TRANSPARENT, 0)
		elif used:
			D.text(ci, "このラウンドは使用済み", gx + 90, y + 80, 14, Color("bbbbbb"), Color.TRANSPARENT, 0)
	ci.draw_circle(Vector2(D.W / 2.0, 50), 46, Color(0.07, 0.07, 0.09, 0.93))
	ci.draw_arc(Vector2(D.W / 2.0, 50), 46, 0, TAU, 48, Color("ffd23f"), 4.0)
	var sec: int = (battle.timer_frames + 59) / 60
	D.text(ci, str(sec), D.W / 2.0, 22, 44, Color("ff5c5c") if sec <= 10 else Color.WHITE)
	D.text(ci, "ROUND %d" % battle.round_no, D.W / 2.0, 100, 20, Color("ffe066"))
