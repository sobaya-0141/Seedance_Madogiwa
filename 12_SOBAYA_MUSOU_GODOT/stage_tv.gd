extends "res://stage_base.gd"
## ステージ8: テレビ局 生放送（架空のテレビ局。実在の局名・ロゴ・番組名は出さない）。
## 楽屋の廊下 → 防音扉 → 第1スタジオ（ニュースのセット）→ 赤い幕 → クイズ番組のセット
## （中央の回答席で「正解のビール」を出してゴール）。
## 出演者・キャスター・観覧客・カメラマンは戦いに加わらず、生放送を続ける（騒ぎもバラエティの一部）。

const FLOOR_SHADER := """
shader_type spatial;
//FLOOR_SAMPLERS
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 w = world_pos.xz;
	vec2 uv = w / 3.0;
	vec3 d = texture(a_diff, uv).rgb;
	vec3 arm = texture(a_arm, uv).rgb;
	vec3 nm = texture(a_nor, uv).rgb;
	float lum = dot(d, vec3(0.299, 0.587, 0.114));
	vec3 col;
	vec3 emit = vec3(0.0);
	float rough;
	if (w.y > -30.0) {
		// 楽屋の廊下: 塩ビのタイル（0.6m の市松）。ワックスで少し映り込む
		vec2 c = floor(w / 0.6);
		float chk = mod(c.x + c.y, 2.0);
		col = mix(vec3(0.8, 0.78, 0.72), vec3(0.72, 0.7, 0.64), chk) * (0.8 + lum * 0.4);
		vec2 f = fract(w / 0.6);
		col -= step(0.985, max(f.x, f.y)) * 0.06;
		// 壁際の緑の誘導ライン（搬入の通り道）
		col = mix(col, vec3(0.2, 0.55, 0.35), step(abs(abs(w.x) - 10.6), 0.06));
		nm = mix(nm, vec3(0.5, 0.5, 1.0), 0.6);
		rough = 0.3 + arm.g * 0.15;
	} else if (w.y > -66.0) {
		// 第1スタジオ: 濃い灰色に塗った床（磨いてある）。立ち位置の目印（黄色いバミリ）が4m おき
		col = vec3(0.2, 0.205, 0.22) * (0.7 + lum * 0.6);
		vec2 g = abs(fract(w / 4.0 + 0.5) - 0.5) * 4.0;
		float bami = clamp(step(g.x, 0.16) * step(g.y, 0.025) + step(g.y, 0.16) * step(g.x, 0.025), 0.0, 1.0);
		col = mix(col, vec3(0.95, 0.8, 0.15), bami * 0.9);
		nm = mix(nm, vec3(0.5, 0.5, 1.0), 0.7);
		rough = 0.2 + arm.g * 0.15;
	} else {
		// クイズ番組のセット: つやのある紺の床に、光る格子と、回答席を囲む光の輪
		col = vec3(0.05, 0.06, 0.18) * (0.7 + lum * 0.6);
		vec2 g = abs(fract(w / 2.0) - 0.5);
		float grid = step(0.488, max(g.x, g.y));
		emit += vec3(0.1, 0.55, 1.0) * grid * 0.9;
		float r = length(w - vec2(0.0, -94.0));
		emit += vec3(1.0, 0.2, 0.7) * (1.0 - step(0.08, abs(r - 4.0))) * 1.6;
		emit += vec3(1.0, 0.8, 0.15) * (1.0 - step(0.08, abs(r - 6.5))) * 1.4;
		emit += vec3(1.0, 0.2, 0.7) * (1.0 - step(0.08, abs(r - 9.0))) * 1.2;
		col += emit * 0.25;
		nm = mix(nm, vec3(0.5, 0.5, 1.0), 0.8);
		rough = 0.12;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	AO = arm.r;
	NORMAL_MAP = nm;
	EMISSION = emit;
}
"""

const GATE_Z := [-30.0, -66.0]
const CORRIDOR_H := 6.0     # 楽屋の廊下の天井
const STUDIO_H := 10.0     # スタジオの天井（照明の吊りバトンは 7.6m）
const DOOR_H := 5.0        # スタジオの防音扉
const CURTAIN_H := 5.8     # クイズのセットの幕

## クイズ番組の出演者（架空。02_CHARACTERS/28〜32_Quiz_*.md）。回答席の名札と得点
const PANELISTS := [
	{"x": -9.0, "name": "ルナ", "cfg": "idol_a", "color": Color(1.0, 0.35, 0.7), "score": "120", "anim": "addon/Idle Listening"},
	{"x": -6.0, "name": "ミオ", "cfg": "idol_b", "color": Color(0.3, 0.65, 1.0), "score": "150", "anim": "Idle_FoldArms"},
	{"x": -3.0, "name": "ゴロー", "cfg": "comedian", "color": Color(1.0, 0.75, 0.15), "score": "30", "anim": "Idle_Talking"},
	{"x": 3.0, "name": "押太郎", "cfg": "comedian", "color": Color(0.35, 0.9, 0.4), "score": "-10", "anim": "Idle_Talking"},
	{"x": 6.0, "name": "レン", "cfg": "exec", "color": Color(0.7, 0.45, 1.0), "score": "90", "anim": "addon/Idle_Subtle"},
]

var _blink_mats: Array[ShaderMaterial] = []    # 点滅する「ON AIR」「拍手」のランプ
var _neon_mats: Array[Dictionary] = []        # 明滅するネオン {"m", "base", "phase"}
var _t := 0.0


func _init() -> void:
	stage_title = "テレビ局 生放送"
	stage_tagline = "クイズ番組の生放送中に、そば屋がスタジオへ迷い込んだ。番組ADたちが止めに来る！\n楽屋の廊下からクイズのセットまで進んで、回答席で正解のビールを出せ！"
	half_width = 13.0
	camera_wall_margin = 1.2   # クイズのセットの壁の光るパネルに、カメラがくっつかないようにする
	start_z = 8.0
	end_z = -100.0
	goal_pos = Vector3(0.0, 0.0, -94.0)
	zones = [
		{"name": "楽屋の廊下", "z_far": -30.0, "z_near": 8.0, "mix": {"ad": 0.7, "bldg_guard": 0.3}, "captain": "ad_chief", "captain_at": 15},
		{"name": "ニュースのセット", "z_far": -66.0, "z_near": -30.0, "mix": {"ad": 0.6, "bldg_baton": 0.4}, "captain": "floor_chief", "captain_at": 22},
		{"name": "クイズ番組のセット", "z_far": -100.0, "z_near": -66.0, "mix": {"ad": 0.7, "bldg_guard": 0.3}, "captain": "floor_director", "captain_at": 0},
	]
	start_line = "おじゃまします！ 生放送です！"
	goal_objective = "中央の回答席で正解のビールを出せ！（F 長押し）"
	goal_banner = "フロアディレクター 撃破！"
	goal_line = "答えはビールです！"
	gate_open_text = "スタジオの扉が開いた！ 奥へ進め"
	win_banner = "大正解！ 生放送、大成功！"
	win_result = "クイズ番組 全問正解"
	views = [[Vector3(2.0, 4.0, 6.0), Vector3(0.0, 1.0, -20.0)], [Vector3(4.0, 4.5, -33.0), Vector3(-3.0, 1.5, -54.0)], [Vector3(-2.0, 4.0, -68.0), Vector3(1.0, 2.5, -100.0)],
		[Vector3(-1.0, 2.4, -38.0), Vector3(-11.0, 1.4, -48.0)], [Vector3(0.0, 2.6, -84.0), Vector3(0.0, 1.8, -97.0)], [Vector3(-2.0, 3.0, -72.0), Vector3(11.0, 1.2, -80.0)],
		[Vector3(-6.0, 2.6, -6.0), Vector3(12.0, 1.0, -16.0)]]


func _build_stage() -> void:
	# 窓の無い屋内。日差しは天井で遮られ、照明（数は少なく）と光る材質で明るく派手に見せる
	_build_environment({"top": Color(0.2, 0.22, 0.3), "horizon": Color(0.45, 0.45, 0.5), "clouds": 0.0,
		"sun_rot": Vector3(-60.0, 150.0, 0.0), "sun_color": Color(1.0, 0.95, 0.9), "sun_energy": 0.4, "ambient": 1.1,
		"ambient_color": Color(0.95, 0.93, 1.0), "ssr": true, "exposure": 1.1, "glow": 0.6, "saturation": 1.18})
	_build_floor(FLOOR_SHADER, 1.0, {"a": "concrete_floor_painted"})
	_build_shell()
	_build_corridor()
	_build_news()
	_build_quiz()
	_build_gates()


## 雑魚敵の出入り口: ニュースのセットは右（セットの無い側）、クイズのセットは左（観覧席の無い側）から出てくる
func spawn_point(zone_index: int, z: Dictionary) -> Vector3:
	if zone_index == 1:
		return free_point(Vector3(half_width - 1.4, 0.0, randf_range(z.z_far + 3.0, z.z_near - 3.0)))
	if zone_index == 2:
		return free_point(Vector3(-(half_width - 1.4), 0.0, randf_range(-88.0, z.z_near - 3.0)))
	return super.spawn_point(zone_index, z)


func respawn_point(player_pos: Vector3, z: Dictionary) -> Vector3:
	if player_pos.z < -30.0:
		var side := 1.0 if player_pos.z > -66.0 else -1.0
		return free_point(Vector3(side * (half_width - 1.4), 0.0, clampf(player_pos.z - 4.0, z.z_far + 3.0, z.z_near - 3.0)))
	return super.respawn_point(player_pos, z)


func update(delta: float) -> void:
	_t += delta
	# ON AIR・拍手のランプはゆっくり点滅、ネオンは色ごとにずらして明滅
	var on := 1.0 if fmod(_t, 1.6) < 1.1 else 0.15
	for m: ShaderMaterial in _blink_mats:
		m.set_shader_parameter("emission_energy", 4.0 * on)
	for n: Dictionary in _neon_mats:
		var m: ShaderMaterial = n.m
		var base: float = n.base
		var ph: float = n.phase
		m.set_shader_parameter("emission_energy", base * (0.55 + 0.45 * sin(_t * 3.0 + ph)))


# ---------------------------------------------------------------- 道具

## 光る箱を明滅させる（同じ色・明るさの箱は材質を共有するので、色ごとにまとめて明滅する）
func _neon(size: Vector3, pos: Vector3, color: Color, energy: float, phase: float, parent: Node3D = null) -> MeshInstance3D:
	var b := _box(size, pos, color, color, energy, parent)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := b.material_override as ShaderMaterial
	var known := false
	for n: Dictionary in _neon_mats:
		if n.m == m:
			known = true
	if not known:
		_neon_mats.append({"m": m, "base": energy, "phase": phase})
	return b


## 縦の面（z に垂直）にネオンの四角い枠を描く
func _neon_frame(center: Vector3, w: float, h: float, color: Color, energy: float, phase: float) -> void:
	var t := 0.1
	_neon(Vector3(w, t, t), center + Vector3(0, h * 0.5, 0), color, energy, phase)
	_neon(Vector3(w, t, t), center + Vector3(0, -h * 0.5, 0), color, energy, phase)
	_neon(Vector3(t, h, t), center + Vector3(-w * 0.5, 0, 0), color, energy, phase)
	_neon(Vector3(t, h, t), center + Vector3(w * 0.5, 0, 0), color, energy, phase)


## 横の壁（x に垂直な面）にネオンの四角い枠を描く。w は z 方向の幅
func _neon_frame_x(center: Vector3, w: float, h: float, color: Color, energy: float, phase: float) -> void:
	var t := 0.08
	_neon(Vector3(t, t, w), center + Vector3(0, h * 0.5, 0), color, energy, phase)
	_neon(Vector3(t, t, w), center + Vector3(0, -h * 0.5, 0), color, energy, phase)
	_neon(Vector3(t, h, t), center + Vector3(0, 0, -w * 0.5), color, energy, phase)
	_neon(Vector3(t, h, t), center + Vector3(0, 0, w * 0.5), color, energy, phase)


## 点滅するランプ（ON AIR など）
func _blink_lamp(size: Vector3, pos: Vector3, color: Color, text: String, text_size: int, yaw: float) -> void:
	var b := _box(size, pos, color.darkened(0.3), color, 4.01)
	var m := b.material_override as ShaderMaterial
	if not _blink_mats.has(m):
		_blink_mats.append(m)
	var front := Basis(Vector3.UP, yaw) * Vector3(0, 0, size.z * 0.5 + 0.02)
	if absf(sin(yaw)) > 0.5:
		front = Basis(Vector3.UP, yaw) * Vector3(0, 0, size.x * 0.5 + 0.02)
	_sign(text, pos + front, text_size, Color(1, 1, 1), yaw)


func _omni(pos: Vector3, color: Color, energy: float, rng: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = rng
	lamp.omni_attenuation = 0.7
	lamp.position = pos
	add_child(lamp)


## 床を這うケーブル（つまずかない平たい帯。points を順につなぐ）
func _cable(points: Array, color := Color(0.04, 0.04, 0.05)) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var d := b - a
		var c := _box(Vector3(0.06, 0.03, d.length() + 0.06), (a + b) * 0.5 + Vector3(0, 0.015, 0), color)
		c.rotation.y = atan2(d.x, d.z)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 照明の吊りバトン（左右に渡したパイプ）と灯体の列
func _batten(z: float, y: float, count: int, yaw: float) -> void:
	var bar := _cyl(0.04, half_width * 2.0, Vector3(0, y, z), Color(0.3, 0.3, 0.32), 0.8)
	bar.rotation.z = PI * 0.5
	for side: float in [-1.0, 1.0]:
		var wire := _cyl(0.01, STUDIO_H - y, Vector3(side * 8.0, (STUDIO_H + y) * 0.5, z), Color(0.2, 0.2, 0.2), 0.8)
		wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in count:
		var x := -half_width + 1.5 + k * (half_width * 2.0 - 3.0) / float(count - 1)
		var l := _prop("blender/tv/spot_light", Vector3(x, y - 0.64, z), yaw + randf_range(-0.4, 0.4), 0.0, false)
		for mi: MeshInstance3D in l.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 機材ケース。loose なら殴ると飛ぶ、そうでなければ積んで固定
func _case(p: Vector3, yaw: float, loose_case := true) -> void:
	if loose_case:
		_loose_prop("blender/tv/equipment_case", p, yaw)
	else:
		_prop("blender/tv/equipment_case", p, yaw, 0.0, false)


# ---------------------------------------------------------------- 壁・天井・照明

func _build_shell() -> void:
	# 楽屋の廊下: クリーム色の壁、低い天井に蛍光灯
	var cl := start_z - GATE_Z[0]
	var cm := (start_z + GATE_Z[0]) * 0.5
	surface = "plaster"
	for side: float in [-1.0, 1.0]:
		_box(Vector3(1.0, CORRIDOR_H, cl + 1.0), Vector3(side * (half_width + 0.5), CORRIDOR_H * 0.5, cm), Color(0.9, 0.87, 0.8))
		# 腰壁（ぶつけ傷よけの板）と幅木
		_box(Vector3(0.05, 1.0, cl), Vector3(side * (half_width - 0.02), 0.6, cm), Color(0.55, 0.62, 0.7))
		_box(Vector3(0.06, 0.1, cl), Vector3(side * (half_width - 0.02), 0.05, cm), Color(0.25, 0.27, 0.3))
	surface = ""
	_box(Vector3(half_width * 2.0 + 2.0, 0.3, cl + 1.0), Vector3(0.0, CORRIDOR_H + 0.15, cm), Color(0.9, 0.9, 0.88))
	var z := start_z - 2.0
	while z > GATE_Z[0] + 1.0:
		for x: float in [-5.0, 5.0]:
			var panel := _box(Vector3(0.4, 0.05, 2.8), Vector3(x, CORRIDOR_H - 0.03, z), Color(1, 1, 1), Color(1.0, 0.98, 0.94), 2.0)
			panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		z -= 5.0
	# 入口（後ろ）: 通用口のガラス扉
	_box(Vector3(half_width * 2.0, CORRIDOR_H, 0.2), Vector3(0.0, CORRIDOR_H * 0.5, start_z + 1.0), Color(0.6, 0.75, 0.85, 0.35))
	# スタジオ（ニュース・クイズ）: 黒い暗幕の壁、高い黒い天井
	var sl := GATE_Z[0] - end_z
	var sm := (GATE_Z[0] + end_z) * 0.5
	for side: float in [-1.0, 1.0]:
		_box(Vector3(1.0, STUDIO_H, sl + 1.0), Vector3(side * (half_width + 0.5), STUDIO_H * 0.5, sm), Color(0.06, 0.06, 0.07))
	# 暗幕のひだ（ニュースのセット側の壁）
	for side: float in [-1.0, 1.0]:
		var fz := GATE_Z[0] - 0.5
		while fz > GATE_Z[1] + 0.5:
			_box(Vector3(0.12, STUDIO_H - 0.5, 0.35), Vector3(side * (half_width - 0.02), (STUDIO_H - 0.5) * 0.5, fz), Color(0.09, 0.09, 0.1))
			fz -= 0.7
	_box(Vector3(half_width * 2.0 + 2.0, 0.3, sl + 1.0), Vector3(0.0, STUDIO_H + 0.15, sm), Color(0.05, 0.05, 0.06))
	# 照明（Web版の Compatibility 描画は1つの物体に当たるライトの数に上限があるので、少なく大きく）
	_omni(Vector3(0.0, CORRIDOR_H - 0.6, 0.0), Color(1.0, 0.97, 0.92), 1.4, 15.0)
	_omni(Vector3(0.0, CORRIDOR_H - 0.6, -18.0), Color(1.0, 0.97, 0.92), 1.4, 15.0)
	_omni(Vector3(-4.0, 7.0, -40.0), Color(1.0, 0.95, 0.88), 2.2, 18.0)
	_omni(Vector3(2.0, 7.0, -56.0), Color(0.9, 0.95, 1.0), 2.0, 18.0)
	_omni(Vector3(-3.0, 7.0, -74.0), Color(1.0, 0.85, 0.95), 2.2, 18.0)
	_omni(Vector3(3.0, 7.0, -88.0), Color(0.9, 0.92, 1.0), 2.2, 18.0)


# ---------------------------------------------------------------- エリア1: 楽屋の廊下

## 楽屋の扉（壁に付いた扉・ドアノブ・扉の横の名札の板）。side は壁（-1 左 / +1 右）
func _dressing_door(side: float, dz: float, label: String, noren: Color = Color.BLACK) -> void:
	var x := side * (half_width - 0.04)
	var yaw := -side * PI * 0.5
	_box(Vector3(0.08, 2.3, 1.1), Vector3(x, 1.15, dz), Color(0.62, 0.5, 0.38))                     # 扉
	_box(Vector3(0.1, 2.42, 0.08), Vector3(x, 1.21, dz - 0.59), Color(0.4, 0.38, 0.36))              # 枠
	_box(Vector3(0.1, 2.42, 0.08), Vector3(x, 1.21, dz + 0.59), Color(0.4, 0.38, 0.36))
	_box(Vector3(0.1, 0.08, 1.26), Vector3(x, 2.4, dz), Color(0.4, 0.38, 0.36))
	_cyl(0.035, 0.12, Vector3(x - side * 0.08, 1.0, dz + side * 0.4), Color(0.8, 0.78, 0.7), 1.0).rotation.z = PI * 0.5   # ドアノブ
	# 扉の横の名札の板（白い板に縦書き）
	_box(Vector3(0.04, 1.5, 0.3), Vector3(x - side * 0.02, 1.6, dz - side * 0.95), Color(0.96, 0.95, 0.92))
	var chars := PackedStringArray()
	for c in label:
		chars.append(c)
	var tag := _sign("\n".join(chars), Vector3(x - side * 0.05, 1.6, dz - side * 0.95), 20, Color(0.1, 0.1, 0.1), yaw)
	tag.outline_size = 0
	tag.line_spacing = -6.0
	if noren != Color.BLACK:
		# のれん（扉の前に下がる布。縦の切れ目2本）
		for k in 3:
			var cloth := _box(Vector3(0.02, 0.9, 0.34), Vector3(x - side * 0.14, 1.95, dz - 0.37 + k * 0.37), noren)
			cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cyl(0.015, 1.2, Vector3(x - side * 0.14, 2.42, dz), Color(0.55, 0.42, 0.25)).rotation.x = PI * 0.5


## 衣装のハンガーラック（キャスター付き。色とりどりの衣装が下がっている）。壁と平行に置く
func _costume_rack(p: Vector3, cols: Array) -> void:
	for dz: float in [-0.75, 0.75]:
		_cyl(0.02, 1.7, p + Vector3(0, 0.95, dz), Color(0.75, 0.76, 0.78), 1.0)
		_box(Vector3(0.45, 0.04, 0.05), p + Vector3(0, 0.1, dz), Color(0.75, 0.76, 0.78), Color.BLACK, 0.0, null, 1.0)
	_cyl(0.018, 1.56, p + Vector3(0, 1.78, 0), Color(0.75, 0.76, 0.78), 1.0).rotation.x = PI * 0.5
	for k in cols.size():
		var c: Color = cols[k]
		var z := -0.6 + k * 1.2 / float(maxi(cols.size() - 1, 1))
		_box(Vector3(0.44, 0.04, 0.03), p + Vector3(0, 1.72, z), Color(0.3, 0.3, 0.32))           # ハンガー
		_box(Vector3(0.46, 0.95 + (k % 3) * 0.12, 0.07), p + Vector3(0, 1.22 - (k % 3) * 0.06, z), c)
	_obstacle(Rect2(p.x - 0.3, p.z - 0.85, 0.6, 1.7), 1.8)


## 壁のポスター（架空の番組の告知）。side は壁（-1 左 / +1 右）
func _poster(side: float, pz: float, text: String, bg: Color, fg: Color) -> void:
	var x := side * (half_width - 0.03)
	_box(Vector3(0.03, 1.2, 0.86), Vector3(x, 2.05, pz), bg)
	_box(Vector3(0.035, 0.22, 0.86), Vector3(x, 2.55, pz), bg.darkened(0.4))
	var l := _sign(text, Vector3(x - side * 0.03, 1.95, pz), 30, fg, -side * PI * 0.5)
	l.outline_size = 0
	l.width = 120.0
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY


## 壁掛けのモニター（放送中の番組を映す）
func _wall_monitor(side: float, pz: float) -> void:
	var x := side * (half_width - 0.06)
	_box(Vector3(0.08, 0.75, 1.3), Vector3(x, 3.2, pz), Color(0.05, 0.05, 0.06))
	_box(Vector3(0.02, 0.66, 1.2), Vector3(x - side * 0.05, 3.2, pz), Color(0.4, 0.2, 0.6), Color(0.6, 0.35, 1.0), 1.6)
	_sign("放送中\nひらめき天国", Vector3(x - side * 0.07, 3.2, pz), 34, Color(1.0, 0.95, 0.5), -side * PI * 0.5)


func _build_corridor() -> void:
	# 天井から下がる案内板
	_box(Vector3(6.6, 0.6, 0.08), Vector3(0.0, 4.6, -4.0), Color(0.12, 0.18, 0.3))
	_sign("楽屋　←　第1スタジオ（本番中）→", Vector3(0.0, 4.6, -3.95), 56, Color(1, 1, 1), 0.0)
	_box(Vector3(3.6, 0.6, 0.08), Vector3(0.0, 4.6, -20.0), Color(0.12, 0.18, 0.3))
	_sign("本番中は お静かに", Vector3(0.0, 4.6, -19.95), 60, Color(1.0, 0.9, 0.4), 0.0)
	# 楽屋の扉（左右の壁）。名札は架空の番組・「出演者様」程度
	var doors := [
		[-1.0, 3.0, "ひらめき天国様", Color(0.75, 0.15, 0.4)], [-1.0, -5.0, "ニュース班控室", Color.BLACK],
		[-1.0, -13.0, "スターリーノーツ様", Color(0.2, 0.4, 0.8)], [-1.0, -21.0, "出演者様", Color.BLACK],
		[1.0, 1.0, "笑門ゴロー様", Color(0.9, 0.6, 0.1)], [1.0, -7.0, "出演者様", Color.BLACK],
		[1.0, -15.0, "神谷レン様", Color(0.3, 0.2, 0.5)], [1.0, -25.0, "美術小道具", Color.BLACK],
	]
	for d: Array in doors:
		_dressing_door(d[0], d[1], d[2], d[3])
	# 祝い花のスタンド（楽屋の前。殴ると倒れて飛んでいく）
	for p: Vector3 in [Vector3(-12.2, 0, 1.2), Vector3(-12.2, 0, -11.2), Vector3(12.2, 0, -1.0), Vector3(12.2, 0, -13.0)]:
		_loose_prop("blender/tv/flower_stand", p, randf_range(-0.4, 0.4) + (PI * 0.5 if p.x < 0.0 else -PI * 0.5))
	# ケータリングの台（白い布を掛けた長机。弁当とポット）
	var ct := Vector3(-12.3, 0.0, -9.0)
	_box(Vector3(0.75, 0.05, 3.2), ct + Vector3(0, 0.72, 0), Color(0.97, 0.97, 0.96))
	_box(Vector3(0.78, 0.5, 3.24), ct + Vector3(0, 0.46, 0), Color(0.95, 0.95, 0.94))
	for k in 4:
		_prop("blender/tv/catering_box", ct + Vector3(0, 0.745, -1.15 + k * 0.75), PI * 0.5, 0.0, false)
	_cyl(0.11, 0.38, ct + Vector3(0.1, 0.94, 1.45), Color(0.85, 0.2, 0.15), 0.4)   # 保温ポット
	_box(Vector3(0.04, 0.5, 1.4), ct + Vector3(-0.38, 1.35, 0), Color(0.98, 0.97, 0.9))
	_sign("ケータリング\nご自由にどうぞ", ct + Vector3(-0.35, 1.35, 0), 34, Color(0.6, 0.15, 0.1), PI * 0.5).outline_size = 0
	_obstacle(Rect2(ct.x - 0.45, ct.z - 1.65, 0.9, 3.3), 1.0)
	for p: Vector3 in [Vector3(-11.4, 0, -6.6), Vector3(-11.5, 0, -11.6)]:
		_loose_prop("blender/tv/catering_box", p, randf() * TAU)
	bystanders.append({"pos": Vector3(-11.3, 0, -9.4), "yaw": -PI * 0.5, "anim": "addon/Idle_Subtle", "cfg": "tv_staff"})
	# 機材ケースの山（壁際に積んで固定）と、台車
	for p: Vector3 in [Vector3(12.45, 0, -4.4), Vector3(-12.45, 0, -17.2), Vector3(12.45, 0, -22.0)]:
		_case(p, PI * 0.5, false)
		_case(p + Vector3(0, 0.44, 0.0), PI * 0.5 + 0.1, false)
		_obstacle(Rect2(p.x - 0.3, p.z - 0.4, 0.6, 0.8), 0.9)
	_prop("blender/tv/hand_cart", Vector3(11.9, 0, -10.6), PI, 0.0, true)
	_prop("blender/tv/hand_cart", Vector3(-11.9, 0, -25.6), 0.2, 0.0, true)
	# 殴ると飛ぶ: 機材ケース・パイプ椅子・コーン
	for p: Vector3 in [Vector3(11.6, 0, -5.6), Vector3(-11.4, 0, -18.4), Vector3(11.4, 0, -23.4), Vector3(-11.0, 0, 4.4)]:
		_case(p, randf() * TAU)
	for p: Vector3 in [Vector3(-12.3, 0, -1.8), Vector3(-12.3, 0, -2.6), Vector3(12.3, 0, 4.6), Vector3(-12.3, 0, -19.8), Vector3(-12.3, 0, -23.0)]:
		_loose_prop("blender/tv/folding_chair", p, (PI * 0.5 if p.x < 0.0 else -PI * 0.5) + randf_range(-0.3, 0.3))
	_cones([Vector3(10.8, 0, -27.0), Vector3(-10.8, 0, -27.5), Vector3(9.8, 0, 6.0)])
	# 廊下の人（スタッフ・マネージャー）。騒ぎにも動じず段取りを確認している
	bystanders.append({"pos": Vector3(12.0, 0, -8.4), "yaw": -PI * 0.5, "anim": "Idle_TalkingPhone", "cfg": "tv_staff"})
	bystanders.append({"pos": Vector3(-12.0, 0, -14.2), "yaw": PI * 0.6, "anim": "Idle_Talking", "cfg": "office_b"})
	bystanders.append({"pos": Vector3(-11.4, 0, -13.6), "yaw": -PI * 0.6, "anim": "addon/Idle Listening", "cfg": "office_c"})
	_obstacle(Rect2(-12.5, -14.6, 1.6, 1.4), 1.8)
	_obstacle(Rect2(11.5, -8.9, 1.0, 1.0), 1.8)
	_obstacle(Rect2(-11.8, -9.9, 0.9, 1.0), 1.8)
	# 自販機（壁際）
	var vm := Vector3(12.55, 0, 6.2)
	_box(Vector3(0.75, 1.85, 1.0), vm + Vector3(0, 0.93, 0), Color(0.85, 0.15, 0.15))
	_box(Vector3(0.03, 0.9, 0.85), vm + Vector3(-0.38, 1.25, 0), Color(0.9, 0.95, 1.0), Color(0.8, 0.9, 1.0), 1.4)
	_obstacle(Rect2(vm.x - 0.4, vm.z - 0.5, 0.8, 1.0), 1.85)

	# 番組のポスター（扉の間）と、壁掛けのモニター
	_poster(-1.0, -0.8, "クイズ！ひらめき天国\n毎週土曜よる7時", Color(0.95, 0.35, 0.65), Color(1, 1, 1))
	_poster(-1.0, -24.0, "お昼のニュース\n月〜金 正午", Color(0.15, 0.35, 0.75), Color(1, 1, 1))
	_poster(1.0, -3.0, "新番組\nそば打ち選手権", Color(0.95, 0.75, 0.2), Color(0.2, 0.1, 0.05))
	_poster(1.0, -20.6, "スターリーノーツ\n新曲発売中", Color(0.4, 0.75, 0.95), Color(1, 1, 1))
	_poster(-1.0, -7.4, "楽屋では\nお静かに", Color(0.96, 0.95, 0.9), Color(0.6, 0.1, 0.1))
	_wall_monitor(-1.0, -17.0)
	_wall_monitor(1.0, -11.0)
	# 衣装のハンガーラック
	_costume_rack(Vector3(-12.3, 0, -3.8), [Color(0.95, 0.3, 0.6), Color(1, 1, 1), Color(0.3, 0.6, 1.0), Color(0.95, 0.85, 0.2), Color(0.9, 0.2, 0.3)])
	_costume_rack(Vector3(12.3, 0, -26.8), [Color(0.15, 0.15, 0.2), Color(0.7, 0.45, 1.0), Color(0.95, 0.75, 0.2), Color(0.2, 0.2, 0.25)])
	_costume_rack(Vector3(-12.3, 0, -28.2), [Color(0.3, 0.8, 0.4), Color(1.0, 0.6, 0.2), Color(0.95, 0.95, 0.95)])
	# 廊下のベンチ（出番待ちのスタッフ）
	_prop("blender/azabu/bench", Vector3(12.45, 0, -18.8), -PI * 0.5, 1.8, true)
	bystanders.append({"pos": Vector3(12.2, 0, -18.4), "yaw": -PI * 0.5, "anim": "Sitting_Idle", "cfg": "tv_staff"})
	_prop("blender/azabu/bench", Vector3(-12.45, 0, 6.2), PI * 0.5, 1.8, true)
	bystanders.append({"pos": Vector3(-12.2, 0, 6.6), "yaw": PI * 0.5, "anim": "Sitting_Talking", "cfg": "office_c"})
	# ウォーターサーバーとゴミ箱
	_box(Vector3(0.4, 1.2, 0.4), Vector3(12.65, 0.6, 3.2), Color(0.92, 0.92, 0.94))
	_cyl(0.16, 0.42, Vector3(12.65, 1.42, 3.2), Color(0.5, 0.75, 0.95, 0.6))
	_obstacle(Rect2(12.4, 2.95, 0.5, 0.5), 1.6)
	_loose_prop("furniture-kit/trashcan", Vector3(12.4, 0, 2.4), 0.0, 0.0, 0.6)
	_loose_prop("furniture-kit/trashcan", Vector3(-12.4, 0, -20.0), 0.0, 0.0, 0.6)

# ---------------------------------------------------------------- エリア2: ニュースのセット

func _build_news() -> void:
	# 天井の照明の吊りバトン
	var bz := -33.0
	while bz > -64.0:
		_batten(bz, 7.6, 8, PI if bz > -48.0 else 0.0)
		bz -= 5.0
	# ニュースのセット（左の壁際）: 背景の大きな光るモニター、ニュースデスク、キャスター
	var sx := -12.75
	var sc := -48.0
	_box(Vector3(0.3, 5.4, 14.0), Vector3(sx, 3.2, sc), Color(0.05, 0.05, 0.06))                       # 枠
	_box(Vector3(0.05, 4.8, 13.2), Vector3(sx + 0.16, 3.2, sc), Color(0.1, 0.25, 0.6), Color(0.15, 0.4, 1.0), 1.6)   # 画面
	# 画面の中の街並み（明るい青のビル）と、帯
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var bx := sc - 6.2
	while bx < sc + 6.0:
		var bw := rng.randf_range(0.6, 1.3)
		var bh := rng.randf_range(0.8, 2.6)
		_box(Vector3(0.02, bh, bw), Vector3(sx + 0.2, 0.8 + bh * 0.5, bx + bw * 0.5), Color(0.25, 0.5, 0.95), Color(0.35, 0.65, 1.0), 2.4)
		bx += bw + rng.randf_range(0.05, 0.3)
	_box(Vector3(0.02, 0.5, 13.2), Vector3(sx + 0.21, 1.0, sc), Color(0.9, 0.9, 0.95), Color(1, 1, 1), 1.8)
	_sign("お昼のニュース", Vector3(sx + 0.24, 4.6, sc), 160, Color(1, 1, 1), PI * 0.5)
	_sign("NEWS", Vector3(sx + 0.24, 3.6, sc - 4.2), 120, Color(1.0, 0.9, 0.4), PI * 0.5)
	_sign("そば屋さん、生放送に乱入中", Vector3(sx + 0.24, 1.0, sc + 1.0), 56, Color(0.05, 0.1, 0.3), PI * 0.5).outline_size = 0
	_obstacle(Rect2(sx - 0.25, sc - 7.0, 0.7, 14.0), 5.9)
	# デスクとキャスター（席についたまま原稿を読み続ける）
	var dp := Vector3(-9.6, 0.0, sc)
	_prop("blender/tv/news_desk", dp, PI * 0.5, 0.0, true)
	for dz: float in [-0.75, 0.75]:
		_prop("blender/office/office_chair", dp + Vector3(-1.0, 0, dz), -PI * 0.5, 0.0, false)
		bystanders.append({"pos": dp + Vector3(-1.0, 0, dz), "yaw": PI * 0.5, "anim": "Sitting_Talking" if dz < 0.0 else "Sitting_Idle", "cfg": "office_a" if dz < 0.0 else "office_c"})
	_obstacle(Rect2(dp.x - 1.5, dp.z - 1.4, 1.0, 2.8), 1.3)
	# ON AIR の赤いランプ（セットの上と、入口の上）
	_blink_lamp(Vector3(0.2, 0.6, 2.2), Vector3(sx + 0.1, 6.4, sc), Color(1.0, 0.1, 0.08), "ON AIR", 90, PI * 0.5)
	# スタジオカメラ（三脚の台車付き。セットへ向けて固定）とカメラマン
	for cz: float in [-43.5, -52.5]:
		var cp := Vector3(-4.6, 0.0, cz)
		_prop("blender/tv/studio_camera", cp, -PI * 0.5 + (0.25 if cz > sc else -0.25), 0.0, true)
		bystanders.append({"pos": cp + Vector3(1.0, 0, 0), "yaw": -PI * 0.5, "anim": "addon/Idle_Subtle", "cfg": "tv_staff"})
		_obstacle(Rect2(cp.x + 0.6, cp.z - 0.4, 0.8, 0.8), 1.8)
		_cable([cp, cp + Vector3(2.0, 0, 0.6), cp + Vector3(6.0, 0, -0.4), Vector3(12.9, 0, cz + 1.5)])
	# 照明スタンド（ソフトボックス）
	for p: Vector3 in [Vector3(-7.0, 0, -40.0), Vector3(-7.0, 0, -56.0)]:
		_prop("blender/tv/softbox_light", p, -PI * 0.6 if p.z > sc else -PI * 0.4, 0.0, true)
	# フロアの右側: モニターの台車・カンペ・パイプ椅子・機材ケース・コーン
	var mc := Vector3(11.8, 0.0, -45.0)
	_box(Vector3(1.0, 0.8, 0.6), mc + Vector3(0, 0.4, 0), Color(0.2, 0.2, 0.22))
	for k in 2:
		_box(Vector3(0.06, 0.5, 0.8), mc + Vector3(-0.2, 1.1, -0.45 + k * 0.9), Color(0.05, 0.05, 0.06))
		_box(Vector3(0.02, 0.44, 0.74), mc + Vector3(-0.24, 1.1, -0.45 + k * 0.9), Color(0.2, 0.4, 0.9), Color(0.35, 0.6, 1.0), 1.6)
	_obstacle(Rect2(mc.x - 0.55, mc.z - 1.0, 1.1, 2.0), 1.4)
	bystanders.append({"pos": mc + Vector3(-1.0, 0, 1.6), "yaw": -PI * 0.6, "anim": "Idle_FoldArms", "cfg": "tv_staff"})
	_obstacle(Rect2(mc.x - 1.5, mc.z + 1.1, 1.0, 1.0), 1.8)
	for p: Vector3 in [Vector3(10.6, 0, -38.0), Vector3(9.8, 0, -58.0)]:
		_loose_prop("blender/tv/cue_stand", p, -PI * 0.5 + randf_range(-0.3, 0.3))
	for p: Vector3 in [Vector3(12.2, 0, -34.0), Vector3(12.2, 0, -34.8), Vector3(12.2, 0, -53.0), Vector3(-7.4, 0, -60.5)]:
		_loose_prop("blender/tv/folding_chair", p, -PI * 0.5 + randf_range(-0.4, 0.4))
	for p: Vector3 in [Vector3(12.0, 0, -61.0), Vector3(11.2, 0, -61.6), Vector3(-7.6, 0, -35.0)]:
		_case(p, randf() * TAU)
	_cones([Vector3(6.0, 0, -44.0), Vector3(7.2, 0, -52.0), Vector3(12.0, 0, -49.0)])
	_loose_prop("blender/tv/flower_stand", Vector3(-11.6, 0, -39.0), PI * 0.5)
	_loose_prop("blender/tv/flower_stand", Vector3(-11.6, 0, -57.0), PI * 0.5)


# ---------------------------------------------------------------- エリア3: クイズ番組のセット

## クイズの回答席（台・早押しボタン・名札・色の帯）と、後ろに立つ出演者
func _podium(p: Vector3, name_text: String, color: Color, scale := 1.0) -> Node3D:
	var h := _prop("blender/tv/quiz_podium", p, 0.0, 0.0, false, 1.1 * scale)
	_neon(Vector3(0.94 * scale, 0.08 * scale, 0.04), p + Vector3(0, 0.45 * scale, 0.31 * scale), color, 3.0, p.x * 0.4)
	_neon(Vector3(0.94 * scale, 0.04 * scale, 0.04), p + Vector3(0, 0.16 * scale, 0.31 * scale), color, 3.0, p.x * 0.4)
	_sign(name_text, p + Vector3(0, 0.66 * scale, 0.33 * scale), int(32 * scale), Color(1, 1, 1), 0.0)
	return h


func _build_quiz() -> void:
	var back := end_z + 0.3
	# 奥のセットの壁（紫）と、ネオンの枠・番組名
	_box(Vector3(half_width * 2.0, STUDIO_H, 0.6), Vector3(0, STUDIO_H * 0.5, end_z), Color(0.22, 0.08, 0.35))
	_box(Vector3(14.0, 2.0, 0.1), Vector3(0, 8.2, back + 0.05), Color(0.08, 0.04, 0.14))
	_neon_frame(Vector3(0, 8.2, back + 0.12), 14.2, 2.2, Color(1.0, 0.25, 0.75), 4.0, 0.0)
	_sign("クイズ！ひらめき天国", Vector3(0, 8.2, back + 0.16), 200, Color(1.0, 0.92, 0.35), 0.0)
	# 得点パネル（出演者ごとの光る数字）と中央の大きな「？」
	for pn: Dictionary in PANELISTS:
		var px: float = pn.x
		_box(Vector3(2.4, 1.5, 0.12), Vector3(px, 4.6, back + 0.06), Color(0.03, 0.03, 0.05))
		_neon_frame(Vector3(px, 4.6, back + 0.13), 2.5, 1.6, pn.color, 3.0, px * 0.5)
		_sign(pn.score, Vector3(px, 4.7, back + 0.16), 160, Color(1.0, 0.85, 0.2), 0.0).outline_size = 0
		_sign(pn.name, Vector3(px, 4.05, back + 0.16), 54, Color(1, 1, 1), 0.0)
	_box(Vector3(3.6, 3.2, 0.12), Vector3(0, 4.4, back + 0.06), Color(0.05, 0.03, 0.08))
	_neon_frame(Vector3(0, 4.4, back + 0.13), 3.7, 3.3, Color(1.0, 0.85, 0.2), 4.0, 1.5)
	_sign("？", Vector3(0, 4.6, back + 0.16), 420, Color(1.0, 0.4, 0.75), 0.0)
	# 壁の縦のネオン管
	for x: float in [-11.6, -10.6, 10.6, 11.6]:
		_neon(Vector3(0.1, 6.0, 0.1), Vector3(x, 4.0, back + 0.12), Color(0.2, 0.85, 1.0), 3.5, 0.8)
	# 左右の壁: 色の変わる光るパネルと、ネオンの帯（観覧席の上は高い位置だけ）
	var pcols := [Color(1.0, 0.3, 0.75), Color(0.25, 0.8, 1.0), Color(1.0, 0.8, 0.2), Color(0.6, 0.35, 1.0)]
	for side: float in [-1.0, 1.0]:
		var x := side * (half_width - 0.06)
		var lo := 3.4 if side < 0.0 else 4.6
		var k := 0
		var pz := -69.5
		while pz > -97.0:
			var c: Color = pcols[(k + (1 if side > 0.0 else 0)) % pcols.size()]
			_box(Vector3(0.06, 2.6, 3.6), Vector3(x, lo + 1.5, pz), c.darkened(0.8), c.darkened(0.4), 0.45)
			# パネルの中の光る星（番組のロゴの代わり）
			_sign("★", Vector3(x - side * 0.05, lo + 1.5, pz), 160, c.lightened(0.3), -side * PI * 0.5).outline_size = 0
			_neon_frame_x(Vector3(x - side * 0.05, lo + 1.5, pz), 3.7, 2.7, c, 2.5, float(k))
			pz -= 4.6
			k += 1
		_neon(Vector3(0.1, 0.1, 33.0), Vector3(x - side * 0.04, lo - 0.1, -83.0), Color(0.2, 0.85, 1.0), 3.5, 0.8)
	_box(Vector3(0.1, 0.7, 4.0), Vector3(12.85, 3.95, -84.0), Color(0.1, 0.05, 0.15))
	_sign("観覧席", Vector3(12.78, 3.95, -84.0), 90, Color(1, 1, 1), -PI * 0.5)
	# 回答席の列（出演者は戦わず、回答席で見ている）。中央の回答席がゴール
	for pn: Dictionary in PANELISTS:
		var p := Vector3(pn.x, 0.0, goal_pos.z)
		_podium(p, pn.name, pn.color)
		bystanders.append({"pos": p + Vector3(0, 0, -0.75), "yaw": 0.0, "anim": pn.anim, "cfg": pn.cfg})
	_obstacle(Rect2(-9.6, goal_pos.z - 1.3, 7.2, 1.7), 1.8)
	_obstacle(Rect2(2.4, goal_pos.z - 1.3, 4.2, 1.7), 1.8)
	# ゴール: 金色に光る中央の回答席「正解のビール」（ジョッキの形の光るサイン）
	var g := goal_pos
	_podium(g, "そば屋", Color(1.0, 0.8, 0.2), 1.25)
	_box(Vector3(1.4, 0.04, 0.8), g + Vector3(0, 1.4, 0), Color(0.85, 0.65, 0.2), Color(1.0, 0.75, 0.3), 1.2, null, 0.8)
	_cyl(0.16, 0.36, g + Vector3(0.0, 1.6, 0.05), Color(0.95, 0.6, 0.1), 0.0, 1.5)    # ジョッキのビール
	_cyl(0.17, 0.08, g + Vector3(0.0, 1.82, 0.05), Color(1.0, 0.98, 0.92), 0.0, 0.6)   # 泡
	var arch := Vector3(0, 0, g.z - 1.6)
	for ax: float in [-1.6, 1.6]:
		_neon(Vector3(0.12, 3.0, 0.12), arch + Vector3(ax, 1.5, 0), Color(1.0, 0.8, 0.2), 3.5, 2.0)
	_neon(Vector3(3.3, 0.12, 0.12), arch + Vector3(0, 3.0, 0), Color(1.0, 0.8, 0.2), 3.5, 2.0)
	_box(Vector3(2.8, 0.55, 0.08), arch + Vector3(0, 2.55, 0.1), Color(0.6, 0.08, 0.1))
	_sign("正解のビール", arch + Vector3(0, 2.55, 0.16), 64, Color(1.0, 0.95, 0.7), 0.0)
	_obstacle(Rect2(g.x - 0.8, g.z - 1.7, 1.6, 2.2), 1.5)
	_add_goal_glow(Color(1.0, 0.82, 0.4))
	# 観覧席のひな壇（右の壁際。3段）と、座って見ている観客
	var rz0 := -70.0
	var rz1 := -88.0
	var tiers := [[8.6, 0.4], [9.8, 0.8], [11.0, 1.2]]
	var aud_cfgs := ["commuter_a", "commuter_b", "commuter_c", "traveler_a", "traveler_b", "office_c", "office_b"]
	var arng := RandomNumberGenerator.new()
	arng.seed = 88
	for i in tiers.size():
		var tx: float = tiers[i][0]
		var th: float = tiers[i][1]
		_box(Vector3(13.0 - tx, th, rz0 - rz1), Vector3((tx + 13.0) * 0.5, th * 0.5, (rz0 + rz1) * 0.5), Color(0.18, 0.1, 0.3))
		_neon(Vector3(0.05, 0.05, rz0 - rz1), Vector3(tx - 0.01, th - 0.04, (rz0 + rz1) * 0.5), Color(0.2, 0.85, 1.0), 3.5, 0.8)
		# 長椅子（座面 0.45m）
		_box(Vector3(0.5, 0.45, rz0 - rz1 - 0.4), Vector3(tx + 0.75, th + 0.225, (rz0 + rz1) * 0.5), Color(0.75, 0.15, 0.3))
		var az := rz0 - 0.9
		while az > rz1 + 0.6:
			if arng.randf() < 0.8:
				bystanders.append({"pos": Vector3(tx + 0.7, th, az), "yaw": -PI * 0.5,
					"anim": "Sitting_Talking" if arng.randf() < 0.3 else "Sitting_Idle", "cfg": aud_cfgs[arng.randi() % aud_cfgs.size()]})
			az -= 1.15
	_obstacle(Rect2(8.4, rz1 - 0.2, 4.6, rz0 - rz1 + 0.4), 2.6)
	# 手すりと「拍手」のランプ（観客の上）
	_box(Vector3(0.06, 0.06, rz0 - rz1), Vector3(8.45, 0.95, (rz0 + rz1) * 0.5), Color(0.8, 0.8, 0.85), Color.BLACK, 0.0, null, 1.0)
	for rz: float in [rz0 - 0.2, (rz0 + rz1) * 0.5, rz1 + 0.2]:
		_box(Vector3(0.05, 0.95, 0.05), Vector3(8.45, 0.47, rz), Color(0.8, 0.8, 0.85), Color.BLACK, 0.0, null, 1.0)
	_blink_lamp(Vector3(0.2, 0.7, 2.6), Vector3(12.8, 5.0, -79.0), Color(1.0, 0.15, 0.1), "拍手", 110, -PI * 0.5)
	# 照明: 吊りバトンとミラーボール
	var bz := -69.0
	while bz > -98.0:
		_batten(bz, 7.6, 8, 0.0 if bz > -84.0 else PI)
		bz -= 5.0
	var ball := _cyl(0.02, 1.4, Vector3(0, 9.3, -80.0), Color(0.2, 0.2, 0.2), 0.8)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.6
	sm.height = 1.2
	sm.radial_segments = 16
	sm.rings = 8
	mb.mesh = sm
	var mbm := StandardMaterial3D.new()
	mbm.albedo_color = Color(0.85, 0.85, 0.9)
	mbm.metallic = 1.0
	mbm.roughness = 0.05
	mbm.emission_enabled = true
	mbm.emission = Color(0.6, 0.6, 0.75)
	mbm.emission_energy_multiplier = 0.6
	mb.material_override = mbm
	mb.position = Vector3(0, 8.4, -80.0)
	add_child(mb)
	# 左側: スタジオカメラ・照明スタンド・カンペ・祝い花・パイプ椅子・機材ケース
	for cp: Vector3 in [Vector3(-10.6, 0, -74.0), Vector3(-10.6, 0, -86.0)]:
		_prop("blender/tv/studio_camera", cp, PI * 0.25 if cp.z < -80.0 else PI * 0.15, 0.0, true)
		bystanders.append({"pos": cp + Vector3(-0.7, 0, 0.7), "yaw": PI * 0.2, "anim": "addon/Idle_Subtle", "cfg": "tv_staff"})
		_obstacle(Rect2(cp.x - 1.2, cp.z + 0.2, 0.9, 0.9), 1.8)
		_cable([cp, cp + Vector3(-1.2, 0, 1.4), Vector3(-12.9, 0, cp.z + 2.6)])
	_prop("blender/tv/softbox_light", Vector3(-12.0, 0, -80.0), PI * 0.5, 0.0, true)
	_prop("blender/tv/softbox_light", Vector3(7.8, 0, -97.6), -PI * 0.2, 0.0, true)
	_loose_prop("blender/tv/cue_stand", Vector3(-8.0, 0, -70.0), PI * 0.1)
	_loose_prop("blender/tv/cue_stand", Vector3(-11.0, 0, -91.0), PI * 0.3)
	for p: Vector3 in [Vector3(-12.2, 0, -96.8), Vector3(10.6, 0, -96.6), Vector3(-12.2, 0, -68.0), Vector3(7.6, 0, -68.4)]:
		_loose_prop("blender/tv/flower_stand", p, randf_range(-0.3, 0.3))
	for p: Vector3 in [Vector3(-12.3, 0, -77.0), Vector3(-12.3, 0, -77.8), Vector3(-12.3, 0, -83.0)]:
		_loose_prop("blender/tv/folding_chair", p, PI * 0.5 + randf_range(-0.3, 0.3))
	for p: Vector3 in [Vector3(-11.8, 0, -88.8), Vector3(7.4, 0, -90.0)]:
		_case(p, randf() * TAU)
	_loose_prop("blender/tv/catering_box", Vector3(7.2, 0, -88.6), 0.4)
	_cones([Vector3(-6.5, 0, -88.5), Vector3(6.6, 0, -71.5)])
	# フロアディレクター役のAD（戦わない）がカンペを掲げる場所の目印に立つ
	bystanders.append({"pos": Vector3(-9.0, 0, -69.2), "yaw": PI * 0.85, "anim": "Idle_Talking", "cfg": "tv_staff"})
	_obstacle(Rect2(-9.5, -69.7, 1.0, 1.0), 1.8)


# ---------------------------------------------------------------- ゲート

func _build_gates() -> void:
	# ゲート1（z=-30）: 第1スタジオの防音扉（左右へ開く）。扉の上はスタジオの壁で、ON AIR のランプ
	var gz: float = GATE_Z[0]
	var gate := Node3D.new()
	gate.position = Vector3(0.0, 0.0, gz)
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position = Vector3(side * half_width * 0.5, 0.0, 0.0)
		gate.add_child(half)
		_box(Vector3(half_width, DOOR_H, 0.3), Vector3(0, DOOR_H * 0.5, 0), Color(0.36, 0.37, 0.4), Color.BLACK, 0.0, half, 0.3)
		# 防音扉の鋲打ちのクッション面と、取っ手のバー
		for k in 3:
			_box(Vector3(half_width - 1.2, 1.2, 0.06), Vector3(0, 0.9 + k * 1.45, 0.17), Color(0.28, 0.29, 0.32), Color.BLACK, 0.0, half)
		_box(Vector3(0.08, 1.4, 0.1), Vector3(-side * (half_width * 0.5 - 0.6), 1.3, 0.25), Color(0.8, 0.8, 0.82), Color.BLACK, 0.0, half, 1.0)
		_sign("第1スタジオ", Vector3(0, 3.6, 0.22), 110, Color(1, 1, 1), 0.0, half)
	_add_gate(gate, "slide")
	_box(Vector3(half_width * 2.0, STUDIO_H - DOOR_H, 0.6), Vector3(0.0, DOOR_H + (STUDIO_H - DOOR_H) * 0.5, gz), Color(0.3, 0.3, 0.33))
	_blink_lamp(Vector3(2.4, 0.7, 0.2), Vector3(0.0, 5.55, gz + 0.32), Color(1.0, 0.1, 0.08), "ON AIR", 100, 0.0)
	# ゲート2（z=-66）: クイズのセットの赤い幕（上へ巻き上がる）。幕の上は舞台の額縁（ネオン付き）
	gz = GATE_Z[1]
	var curtain := Node3D.new()
	curtain.position = Vector3(0.0, 0.0, gz)
	_box(Vector3(half_width * 2.0, CURTAIN_H, 0.12), Vector3(0, CURTAIN_H * 0.5, 0), Color(0.62, 0.05, 0.08), Color.BLACK, 0.0, curtain)
	var fx := -half_width + 0.5
	while fx < half_width:
		_box(Vector3(0.3, CURTAIN_H, 0.18), Vector3(fx, CURTAIN_H * 0.5, 0.04), Color(0.5, 0.03, 0.06), Color.BLACK, 0.0, curtain)
		fx += 1.0
	_box(Vector3(half_width * 2.0, 0.3, 0.2), Vector3(0, 0.15, 0.0), Color(0.85, 0.7, 0.25), Color.BLACK, 0.0, curtain, 0.8)
	_sign("この先　クイズ！ひらめき天国", Vector3(0, 3.2, 0.2), 110, Color(1.0, 0.9, 0.4), 0.0, curtain)
	_add_gate(curtain, "up")
	# 額縁（幕が上がると、この中へ隠れる）
	_box(Vector3(half_width * 2.0, STUDIO_H - CURTAIN_H, 0.8), Vector3(0.0, CURTAIN_H + (STUDIO_H - CURTAIN_H) * 0.5, gz), Color(0.12, 0.05, 0.2))
	_neon(Vector3(half_width * 2.0, 0.1, 0.1), Vector3(0, CURTAIN_H + 0.1, gz + 0.42), Color(1.0, 0.25, 0.75), 4.0, 0.0)
	_neon(Vector3(half_width * 2.0, 0.1, 0.1), Vector3(0, CURTAIN_H + 0.1, gz - 0.42), Color(1.0, 0.25, 0.75), 4.0, 0.0)
	_sign("★ クイズ番組のセット ★", Vector3(0.0, 6.6, gz + 0.42), 100, Color(1.0, 0.92, 0.4), 0.0)
