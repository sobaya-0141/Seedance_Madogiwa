extends Node3D
## ステージ: 夜のビール横丁。奥に飲み屋の並び（のれん・赤ちょうちん・看板）、道に樽や木箱が置いてある。
## 最後はビール泥棒団のアジト（倉庫）。道は x 方向へ続き、z は手前（+）〜奥（-）。

const Z_MIN := -2.6
const Z_MAX := 3.1
const LENGTH := 96.0

# 奥の店の並び: [左端x, 幅, 壁の色, 看板, ちょうちんの字]
const SHOPS := [
	[-12.0, 7.0, Color(0.36, 0.25, 0.18), "立ち飲み そば屋", "生"],
	[-5.0, 6.0, Color(0.55, 0.5, 0.42), "焼き鳥 ぼんじり", "焼鳥"],
	[1.0, 7.0, Color(0.3, 0.2, 0.16), "おでん 窓際", "おでん"],
	[8.0, 6.5, Color(0.42, 0.36, 0.3), "奥田酒店", "酒"],
	[14.5, 6.0, Color(0.5, 0.3, 0.22), "居酒屋 定時", "酒"],
	[20.5, 7.5, Color(0.33, 0.28, 0.26), "もつ焼き 快適", "もつ"],
	[28.0, 6.0, Color(0.56, 0.48, 0.38), "大衆酒場 メリット", "生"],
	[34.0, 7.0, Color(0.32, 0.22, 0.2), "串カツ ついで", "串"],
	[41.0, 6.5, Color(0.47, 0.4, 0.33), "立ち飲み 有給", "生"],
	[47.5, 7.0, Color(0.3, 0.26, 0.24), "炉端 ぎゅん", "炉端"],
	[54.5, 6.0, Color(0.52, 0.34, 0.25), "ホルモン 窓辺", "肉"],
]
const HIDEOUT_X := 60.5

var jp_font: Font
var breakables: Array[Dictionary] = []   # { node, pos, hp, kind }
var wood_mat: StandardMaterial3D
var band_mat: StandardMaterial3D
var crate_mat: StandardMaterial3D
var pbox_mat: StandardMaterial3D
var bottle_mat: StandardMaterial3D


func build(font: Font) -> void:
	jp_font = font
	wood_mat = _mat(Color(0.5, 0.31, 0.15), 0.8)
	band_mat = _mat(Color(0.18, 0.17, 0.16), 0.4, 0.6)
	crate_mat = _mat(Color(0.62, 0.45, 0.25), 0.9)
	pbox_mat = _mat(Color(0.95, 0.72, 0.1), 0.6)
	bottle_mat = _mat(Color(0.35, 0.18, 0.05), 0.2)
	_build_ground()
	for s: Array in SHOPS:
		_build_shop(s[0], s[1], s[2], s[3], s[4])
	_build_hideout()
	_build_lamps()
	_place_breakables()


func _mat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(c: Color, energy := 2.0) -> StandardMaterial3D:
	var m := _mat(c, 0.5)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _label(text: String, pos: Vector3, size: int, color: Color, parent: Node3D = self, outline := Color(0, 0, 0, 0)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = jp_font
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = color
	l.outline_size = 10 if outline.a > 0.0 else 0
	l.outline_modulate = outline
	l.position = pos
	l.double_sided = false
	parent.add_child(l)
	return l


func _build_ground() -> void:
	# 道（アスファルト）・奥の歩道・手前の側溝
	_box(Vector3(LENGTH + 40.0, 0.1, 7.4), Vector3(LENGTH * 0.5, -0.05, 0.5), _mat(Color(0.2, 0.2, 0.22), 0.95))
	_box(Vector3(LENGTH + 40.0, 0.18, 1.6), Vector3(LENGTH * 0.5, -0.01, -3.9), _mat(Color(0.42, 0.4, 0.38), 0.9))
	_box(Vector3(LENGTH + 40.0, 0.14, 3.0), Vector3(LENGTH * 0.5, -0.03, 5.7), _mat(Color(0.3, 0.29, 0.28), 0.9))
	# 道の白線（破線）
	var line := _mat(Color(0.75, 0.72, 0.6), 0.8)
	var x := -14.0
	while x < LENGTH + 10.0:
		_box(Vector3(1.6, 0.012, 0.12), Vector3(x, 0.006, 0.3), line)
		x += 3.4
	# 奥の空（夜のビル影）
	for i in 26:
		var bx := -16.0 + i * 4.6
		var h := 7.0 + float((i * 37) % 9)
		_box(Vector3(4.4, h, 1.0), Vector3(bx, h * 0.5, -12.0), _mat(Color(0.08, 0.09, 0.14), 1.0))
		for wy in range(2, int(h) - 1, 2):
			if (i + wy) % 3 != 0:
				_box(Vector3(0.6, 0.5, 0.05), Vector3(bx - 1.0 + (wy % 4) * 0.5, wy, -11.45), _glow(Color(1.0, 0.85, 0.5), 0.8))


func _build_shop(x0: float, w: float, wall: Color, sign_text: String, lantern_text: String) -> void:
	var cx := x0 + w * 0.5
	var shop := Node3D.new()
	add_child(shop)
	var h := 4.2 + fmod(absf(x0) * 0.37, 1.2)
	_box(Vector3(w - 0.15, h, 2.0), Vector3(cx, h * 0.5, -5.6), _mat(wall, 0.9), shop)
	# 店の明かり（入口）
	_box(Vector3(w * 0.62, 2.1, 0.1), Vector3(cx, 1.05, -4.58), _glow(Color(1.0, 0.72, 0.38), 1.2), shop)
	# のれん（紺の布を5枚）
	var noren := _mat(Color(0.12, 0.16, 0.4), 0.9)
	for i in 5:
		var nx := cx - w * 0.28 + i * w * 0.14
		_box(Vector3(w * 0.13, 0.75, 0.04), Vector3(nx, 1.78, -4.48), noren, shop)
	_label(sign_text.substr(0, 2), Vector3(cx, 1.85, -4.44), 64, Color(0.95, 0.95, 0.92), shop)
	# 軒の看板
	_box(Vector3(w * 0.8, 0.7, 0.14), Vector3(cx, h - 0.9, -4.5), _mat(Color(0.12, 0.08, 0.06), 0.7), shop)
	_label(sign_text, Vector3(cx, h - 0.9, -4.42), 84, Color(1.0, 0.92, 0.75), shop)
	# 屋根のひさし
	_box(Vector3(w, 0.12, 1.0), Vector3(cx, 2.55, -4.2), _mat(Color(0.25, 0.2, 0.2), 0.7), shop)
	# 赤ちょうちん（両側）
	for sx: float in [-1.0, 1.0]:
		var lp := Vector3(cx + sx * w * 0.4, 2.1, -4.2)
		var ch := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28
		sm.height = 0.72
		ch.mesh = sm
		ch.material_override = _glow(Color(0.95, 0.18, 0.1), 2.4)
		ch.position = lp
		shop.add_child(ch)
		var lt := _label(lantern_text if lantern_text.length() <= 2 else lantern_text.substr(0, 2), lp + Vector3(0, 0, 0.29), 48, Color(0.1, 0.03, 0.02), shop)
		lt.pixel_size = 0.0035


func _build_hideout() -> void:
	# ビール泥棒団のアジト（倉庫）。盗まれたビールケースが積んである
	var x0 := HIDEOUT_X
	_box(Vector3(30.0, 7.0, 3.0), Vector3(x0 + 15.0, 3.5, -6.0), _mat(Color(0.3, 0.32, 0.34), 0.6, 0.3))
	_box(Vector3(9.0, 4.2, 0.1), Vector3(x0 + 11.0, 2.1, -4.45), _mat(Color(0.18, 0.18, 0.2), 0.5, 0.5))
	for i in 14:
		_box(Vector3(9.0, 0.05, 0.12), Vector3(x0 + 11.0, 0.3 + i * 0.28, -4.38), _mat(Color(0.25, 0.25, 0.28), 0.5, 0.5))
	_box(Vector3(10.0, 1.0, 0.15), Vector3(x0 + 11.0, 5.6, -4.4), _mat(Color(0.5, 0.08, 0.06), 0.7))
	_label("ビール泥棒団 アジト", Vector3(x0 + 11.0, 5.6, -4.3), 110, Color(1.0, 0.95, 0.85), self, Color(0.2, 0.0, 0.0))
	var pb := _mat(Color(0.95, 0.72, 0.1), 0.6)
	for i in 6:
		for j in 3:
			_box(Vector3(0.9, 0.55, 0.7), Vector3(x0 + 1.5 + i * 0.95 + (j % 2) * 0.4, 0.28 + j * 0.56, -3.8), pb)
	for i in 5:
		for j in 2:
			_box(Vector3(0.9, 0.55, 0.7), Vector3(x0 + 18.0 + i * 0.95, 0.28 + j * 0.56, -3.8), pb)
	# 道の終わりの柵
	_box(Vector3(0.3, 1.4, 7.0), Vector3(x0 + 27.0, 0.7, -0.2), _mat(Color(0.7, 0.6, 0.1), 0.6))


func _build_lamps() -> void:
	# 街灯（光源は少なめに）＋ちょうちんの電線
	for i in 8:
		var x := -6.0 + i * 11.0
		_box(Vector3(0.12, 4.6, 0.12), Vector3(x, 2.3, -3.4), _mat(Color(0.2, 0.2, 0.22), 0.5, 0.5))
		_box(Vector3(0.5, 0.2, 0.5), Vector3(x, 4.6, -3.2), _glow(Color(1.0, 0.88, 0.6), 3.0))
		var omni := OmniLight3D.new()
		omni.position = Vector3(x, 3.8, -2.0)
		omni.light_color = Color(1.0, 0.78, 0.5)
		omni.light_energy = 2.2
		omni.omni_range = 9.0
		add_child(omni)
	var red := _glow(Color(1.0, 0.25, 0.15), 2.0)
	var x2 := -14.0
	while x2 < HIDEOUT_X:
		var ch := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.4
		ch.mesh = sm
		ch.material_override = red if int(x2) % 3 != 0 else _glow(Color(1.0, 0.9, 0.6), 1.8)
		ch.position = Vector3(x2, 3.4 + sin(x2 * 0.6) * 0.12, -3.0)
		add_child(ch)
		x2 += 1.4


# ---------------------------------------------------------------- 壊せるもの

func _place_breakables() -> void:
	# [x, z, 種類]: barrel=樽 / pbox=ビールケース / crate=木箱。何が出るかは main.gd の DROPS
	var layout := [
		[3.5, -1.8, "barrel"], [6.0, 1.6, "crate"], [12.0, -2.0, "pbox"],
		[19.0, 1.8, "barrel"], [24.5, 0.6, "crate"], [29.0, -1.9, "pbox"],
		[35.5, -1.0, "crate"], [40.5, -2.1, "barrel"], [43.0, 1.2, "crate"],
		[48.5, 1.9, "barrel"], [54.0, 1.0, "pbox"], [57.5, -1.2, "crate"],
		[62.0, -2.2, "barrel"], [70.0, -2.2, "pbox"], [76.0, 2.4, "crate"],
	]
	for b: Array in layout:
		add_breakable(Vector3(b[0], 0.0, b[1]), b[2])


func add_breakable(pos: Vector3, kind: String) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var hp := 18.0
	match kind:
		"barrel":
			var c := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.34
			cm.bottom_radius = 0.34
			cm.height = 0.95
			c.mesh = cm
			c.material_override = wood_mat
			c.position.y = 0.475
			n.add_child(c)
			for y: float in [0.15, 0.8]:
				var r := MeshInstance3D.new()
				var rm := CylinderMesh.new()
				rm.top_radius = 0.355
				rm.bottom_radius = 0.355
				rm.height = 0.06
				r.mesh = rm
				r.material_override = band_mat
				r.position.y = y
				n.add_child(r)
			var l := _label("生", Vector3(0, 0.5, 0.35), 80, Color(1.0, 0.95, 0.85), n)
			l.pixel_size = 0.004
			hp = 22.0
		"pbox":
			_box(Vector3(0.7, 0.42, 0.5), Vector3(0, 0.21, 0), pbox_mat, n)
			for i in 3:
				for j in 2:
					var bt := MeshInstance3D.new()
					var bm := CylinderMesh.new()
					bm.top_radius = 0.03
					bm.bottom_radius = 0.07
					bm.height = 0.42
					bt.mesh = bm
					bt.material_override = bottle_mat
					bt.position = Vector3(-0.22 + i * 0.22, 0.55, -0.12 + j * 0.24)
					n.add_child(bt)
			hp = 14.0
		_:
			_box(Vector3(0.75, 0.75, 0.75), Vector3(0, 0.375, 0), crate_mat, n)
			_box(Vector3(0.78, 0.08, 0.78), Vector3(0, 0.7, 0), band_mat, n)
			hp = 14.0
	breakables.append({"node": n, "pos": pos, "hp": hp, "kind": kind})
