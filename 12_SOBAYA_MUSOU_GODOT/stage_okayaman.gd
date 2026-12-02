extends "res://stage_base.gd"
## ステージ10: 窓際王の会議室（通常ステージの最後）。年表 第十三話「窓際王おかやまん」。
## 都内某社の高層ビル、夕方。1F 吹き抜けのロビー → 役員フロアの廊下 → 窓際会議室
## （夕焼けの窓の外に東京タワー。長い会議テーブルの奥に、窓際王おかやまんが自立式の大型モニターでリモート出演している）。
## 本社ビル（stage_office.gd）と見分けがつくよう、濃い木（ウォールナット）・金の縁・赤い絨毯・大理石で格式高くまとめる。
## 役員・受付の人は戦いに加わらず、騒ぎを見守る（WORLD_BIBLE: ドタバタのみ）。

const FLOOR_SHADER := """
shader_type spatial;
//FLOOR_SAMPLERS
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 w = world_pos.xz;
	float ax = abs(w.x);
	vec3 col;
	vec3 arm;
	vec3 nm;
	float rough;
	if (w.y > -30.0) {
		// ロビー: 磨いた大理石（a）。クリーム色の大判に金の目地、壁際は黒い大理石の帯、中央に円い紋章
		vec2 uv = w / 7.0;
		// テクスチャの細かいタイル目地は見せず、ぼかした（小さいミップの）濃淡だけを大理石の模様として借りる
		vec3 d = textureLod(a_diff, uv, 5.0).rgb;
		arm = texture(a_arm, uv).rgb;
		nm = mix(texture(a_nor, uv).rgb, vec3(0.5, 0.5, 1.0), 0.9);
		float lum = dot(d, vec3(0.299, 0.587, 0.114));
		vec3 cream = vec3(0.74, 0.68, 0.58) * (0.6 + lum * 0.7);
		vec3 dark = vec3(0.07, 0.075, 0.07) * (0.7 + lum * 0.8);
		vec3 gold = vec3(0.9, 0.68, 0.3);
		col = cream;
		// 2m 角の目地（金）
		vec2 f = fract(w / 2.0);
		float joint = step(0.985, max(f.x, f.y));
		// 壁際の黒い帯と、その内側の金の線
		col = mix(col, dark, step(10.6, ax));
		float line = step(abs(ax - 10.45), 0.06);
		// 中央の紋章（黒い輪・金の細い輪・八方の光）
		vec2 m = w - vec2(0.0, -11.0);
		float r = length(m);
		float a = atan(m.y, m.x);
		col = mix(col, dark, step(3.6, r) * step(r, 4.4));
		float ring = step(abs(r - 3.45), 0.05) + step(abs(r - 4.55), 0.05) + step(abs(r - 1.2), 0.05);
		float star = step(r, 3.3) * step(1.25, r) * step(abs(sin(a * 4.0)) * r, 0.18 + (3.3 - r) * 0.06);
		col = mix(col, dark * 1.6, star);
		col = mix(col, gold * (0.8 + lum * 0.3), clamp(joint * step(ax, 10.4) * step(4.6, r) + line + ring, 0.0, 1.0));
		rough = 0.08 + arm.g * 0.12;
	} else if (w.y > -66.0) {
		// 役員フロアの廊下: 濃い木の床（b）の上に、金の縁取りの赤い絨毯
		vec2 uv = w / 3.0;
		if (ax < 5.0) {
			vec3 c = texture(c_diff, uv).rgb;
			float lum = dot(c, vec3(0.299, 0.587, 0.114));
			col = vec3(0.42, 0.035, 0.04) * (0.55 + lum * 1.1);
			arm = texture(c_arm, uv).rgb;
			nm = texture(c_nor, uv).rgb;
			rough = 0.95;
			float edge = step(abs(ax - 4.6), 0.1);
			col = mix(col, vec3(0.85, 0.62, 0.25) * (0.8 + lum * 0.3), edge);
			rough = mix(rough, 0.6, edge);
		} else {
			col = texture(b_diff, uv).rgb * vec3(0.55, 0.42, 0.34);
			arm = texture(b_arm, uv).rgb;
			nm = texture(b_nor, uv).rgb;
			rough = arm.g * 0.55;
		}
	} else {
		// 窓際会議室: 一面の深紅の絨毯（c）に、壁際の濃い木の縁と金の線
		vec2 uv = w / 3.0;
		vec3 c = texture(c_diff, uv).rgb;
		float lum = dot(c, vec3(0.299, 0.587, 0.114));
		col = vec3(0.34, 0.03, 0.035) * (0.55 + lum * 1.1);
		arm = texture(c_arm, uv).rgb;
		nm = texture(c_nor, uv).rgb;
		rough = 0.95;
		// 菱形の織り柄（少し明るい）
		vec2 dm = abs(fract(vec2(w.x + w.y, w.x - w.y) / 2.4) - 0.5);
		col *= 1.0 + step(max(dm.x, dm.y), 0.06) * 0.35;
		float border = max(step(11.4, ax), step(w.y, -98.2));
		vec3 wood = texture(b_diff, uv).rgb * vec3(0.5, 0.38, 0.3);
		col = mix(col, wood, border);
		rough = mix(rough, 0.4, border);
		float gl = max(step(abs(ax - 11.2), 0.07) * step(-98.0, w.y), step(abs(w.y + 98.0), 0.07) * step(ax, 11.2));
		col = mix(col, vec3(0.88, 0.66, 0.28), gl);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	AO = arm.r;
	NORMAL_MAP = nm;
}
"""

const GATE_Z := [-30.0, -66.0]
const LOBBY_H := 10.0      # 吹き抜けのロビーの天井
const HALL_H := 5.6        # 役員フロアの廊下の天井
const ROOM_H := 6.4        # 窓際会議室の天井
const DOOR_H := 5.0        # ゲート（大扉）の高さ
const MEZZ_Y := 5.7        # ロビーの中2階の床の高さ（カメラ 4.6m より上）

const WALNUT := Color(0.3, 0.17, 0.09)
const WALNUT_DARK := Color(0.17, 0.09, 0.05)
const GOLD := Color(0.92, 0.7, 0.3)
const CREAM := Color(0.9, 0.86, 0.78)


func _init() -> void:
	stage_title = "窓際王の会議室"
	stage_tagline = "都内某社の窓際会議室に、窓際王おかやまんがリモート出演するという。\n黒服のSPをくぐり抜けて、夕焼けの会議室の窓際王にビールを届けろ！"
	half_width = 13.0
	start_z = 8.0
	end_z = -100.0
	goal_pos = Vector3(0.0, 0.0, -94.0)
	zones = [
		{"name": "某社のロビー", "z_far": -30.0, "z_near": 8.0, "mix": {"sp": 0.5, "bldg_guard": 0.5}, "captain": "sp_lead", "captain_at": 15},
		{"name": "役員フロアの廊下", "z_far": -66.0, "z_near": -30.0, "mix": {"sp": 0.8, "bldg_baton": 0.2}, "captain": "floor_chief", "captain_at": 22},
		{"name": "窓際会議室", "z_far": -100.0, "z_near": -66.0, "mix": {"sp": 1.0}, "captain": "sp_chief", "captain_at": 0},
	]
	start_line = "おじゃまします！ 窓際王にお届けものです！"
	goal_objective = "窓際王のモニターにビールを届けろ！（モニターの前で F 長押し）"
	goal_banner = "SP隊長 撃破！"
	goal_line = "窓際王、お待たせしました！ お届けです！"
	gate_open_text = "大扉が開いた！ 奥へ進め"
	win_banner = "窓際王に謁見！"
	win_result = "窓際王おかやまんにビールを献上"
	views = [
		[Vector3(2.0, 4.0, 6.0), Vector3(0.0, 2.0, -20.0)],          # 0: ロビー（入口から）
		[Vector3(0.0, 4.2, -33.0), Vector3(0.0, 1.2, -56.0)],        # 1: 役員フロアの廊下
		[Vector3(-2.0, 3.6, -68.0), Vector3(1.0, 2.0, -100.0)],      # 2: 窓際会議室（入口から窓へ）
		[Vector3(0.0, 2.4, -88.0), Vector3(0.0, 2.2, -95.0)],        # 3: おかやまんのモニター（正面の寄り）
		[Vector3(-9.0, 7.5, -27.0), Vector3(4.0, 3.0, -6.0)],        # 4: ロビーを中2階から見下ろす
		[Vector3(6.0, 2.5, -42.0), Vector3(-11.0, 1.2, -56.0)],      # 5: 廊下のガラスの役員室
		[Vector3(9.0, 3.2, -71.0), Vector3(-3.0, 0.6, -82.0)],       # 6: 会議テーブル
	]


func _build_stage() -> void:
	# 夕方: 奥の窓（と左の窓）から夕日が低く差し込む。室内は暖色の照明。大理石の床には映り込み（SSR）
	_build_environment({"top": Color(0.2, 0.26, 0.55), "horizon": Color(1.0, 0.52, 0.26), "ground": Color(0.3, 0.22, 0.2),
		"clouds": 0.32, "cloud_color": Color(1.0, 0.78, 0.62), "cloud_shade": Color(0.62, 0.46, 0.52),
		"sun_rot": Vector3(-11.0, 205.0, 0.0), "sun_color": Color(1.0, 0.66, 0.38), "sun_energy": 2.4, "sun_size": 1.6,
		"ambient": 0.6, "ambient_color": Color(1.0, 0.88, 0.78), "vol_fog": 0.005, "vol_fog_color": Color(1.0, 0.82, 0.62),
		"ssr": true, "exposure": 1.05, "glow": 0.55})
	_build_floor(FLOOR_SHADER, 1.0, {"a": "marble_tiles", "b": "wood_floor", "c": "carpet006"})
	_build_shell()
	_build_lobby()
	_build_hall()
	_build_room()
	_build_gates()
	_build_view()


## 雑魚の出現位置。廊下（エリア2）は両脇がガラスの役員室なので、役員室の前（廊下の端）から出てくる
func spawn_point(zone_index: int, z: Dictionary) -> Vector3:
	if zone_index == 1:
		var side := -1.0 if randf() < 0.5 else 1.0
		return free_point(Vector3(side * 7.0, 0.0, randf_range(z.z_far + 2.0, z.z_near - 2.0)))
	return super(zone_index, z)


func respawn_point(player_pos: Vector3, z: Dictionary) -> Vector3:
	if z.name == "役員フロアの廊下":
		var side := -1.0 if player_pos.x > 0.0 else 1.0
		return free_point(Vector3(side * 7.0, 0.0, clampf(player_pos.z - 4.0, z.z_far + 2.0, z.z_near - 2.0)))
	return super(player_pos, z)


# ---------------------------------------------------------------- 壁・天井・照明

## 壁の板張り（ウォールナットの腰壁・金の見切り・上はクリーム色の布張り）。side は左右（-1 / 1）
func _panel_wall(side: float, z0: float, z1: float, h: float) -> void:
	var span := z0 - z1
	var mid := (z0 + z1) * 0.5
	var x := side * (half_width + 0.5)
	surface = "plaster"
	_box(Vector3(1.0, h, span), Vector3(x, h * 0.5, mid), CREAM)
	surface = "wood"
	_box(Vector3(0.08, 1.3, span), Vector3(side * (half_width - 0.03), 0.65, mid), WALNUT)
	# 天井際の木の帯
	_box(Vector3(0.1, 0.5, span), Vector3(side * (half_width - 0.04), h - 0.25, mid), WALNUT_DARK)
	surface = ""
	_box(Vector3(0.1, 0.05, span), Vector3(side * (half_width - 0.06), 1.32, mid), GOLD, Color.BLACK, 0.0, null, 1.0)
	_box(Vector3(0.12, 0.05, span), Vector3(side * (half_width - 0.07), h - 0.52, mid), GOLD, Color.BLACK, 0.0, null, 1.0)
	_box(Vector3(0.1, 0.16, span), Vector3(side * (half_width - 0.05), 0.08, mid), WALNUT_DARK)
	# 縦の付け柱（木）を 4m おきに
	surface = "wood"
	var z := z0 - 2.0
	while z > z1 + 1.0:
		_box(Vector3(0.16, h - 0.5, 0.36), Vector3(side * (half_width - 0.08), (h - 0.5) * 0.5, z), WALNUT)
		z -= 4.0
	surface = ""


## 天井（格天井: 木の梁の格子と、金の縁の照明パネル）
func _ceiling(z0: float, z1: float, h: float, beam_step := 4.0) -> void:
	var span := z0 - z1
	var mid := (z0 + z1) * 0.5
	_box(Vector3(half_width * 2.0 + 2.0, 0.3, span), Vector3(0.0, h + 0.15, mid), Color(0.93, 0.9, 0.84))
	surface = "wood"
	var z := z0 - beam_step * 0.5
	while z > z1:
		_box(Vector3(half_width * 2.0, 0.28, 0.3), Vector3(0.0, h - 0.14, z), WALNUT)
		z -= beam_step
	for x: float in [-8.0, -2.7, 2.7, 8.0]:
		_box(Vector3(0.3, 0.28, span), Vector3(x, h - 0.14, mid), WALNUT)
	surface = ""
	# 梁の間の照明パネル
	z = z0 - beam_step
	while z > z1 + 0.5:
		for x: float in [-5.35, 0.0, 5.35]:
			var p := _box(Vector3(2.0, 0.04, beam_step * 0.5), Vector3(x, h - 0.03, z), Color(1, 0.96, 0.88), Color(1.0, 0.86, 0.66), 0.75)
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		z -= beam_step


func _lamp(p: Vector3, energy: float, rng: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.88, 0.7)
	lamp.light_energy = energy
	lamp.omni_range = rng
	lamp.omni_attenuation = 0.7
	lamp.position = p
	add_child(lamp)


func _build_shell() -> void:
	for side: float in [-1.0, 1.0]:
		_panel_wall(side, start_z + 1.0, -30.0, LOBBY_H)
		_panel_wall(side, -30.0, -66.0, HALL_H)
	# 会議室の右の壁は板張り。左の壁は床から天井までの窓（_build_view）
	_panel_wall(1.0, -66.0, end_z - 0.5, ROOM_H)
	_ceiling(start_z + 1.0, -30.0, LOBBY_H, 6.0)
	_ceiling(-30.0, -66.0, HALL_H)
	_ceiling(-66.0, end_z - 0.5, ROOM_H)
	# 入口側（後ろ）: ブロンズの枠のガラスの正面玄関と、回転扉
	_box(Vector3(half_width * 2.0, LOBBY_H, 0.15), Vector3(0.0, LOBBY_H * 0.5, start_z + 1.0), Color(0.55, 0.6, 0.62, 0.3))
	for k in 9:
		_box(Vector3(0.18, LOBBY_H, 0.25), Vector3(-half_width + k * half_width * 2.0 / 8.0, LOBBY_H * 0.5, start_z + 1.0), Color(0.3, 0.22, 0.14), Color.BLACK, 0.0, null, 0.6)
	for y: float in [3.4, 6.8]:
		_box(Vector3(half_width * 2.0, 0.18, 0.25), Vector3(0.0, y, start_z + 1.0), Color(0.3, 0.22, 0.14), Color.BLACK, 0.0, null, 0.6)
	for x: float in [-6.0, 6.0]:
		_cyl(1.3, 3.0, Vector3(x, 1.5, start_z + 1.6), Color(0.6, 0.7, 0.75, 0.25))
		_cyl(1.35, 0.15, Vector3(x, 3.05, start_z + 1.6), Color(0.3, 0.22, 0.14), 0.6)
	# 照明（Web版の Compatibility 描画は1つの物体に当たるライトの数に上限があるので、少なく大きく）
	_lamp(Vector3(0.0, 6.2, 1.0), 1.5, 17.0)
	_lamp(Vector3(0.0, 6.2, -12.0), 1.5, 17.0)
	_lamp(Vector3(0.0, 6.2, -24.0), 1.4, 15.0)
	_lamp(Vector3(0.0, HALL_H - 0.6, -40.0), 1.5, 15.0)
	_lamp(Vector3(0.0, HALL_H - 0.6, -56.0), 1.5, 15.0)
	_lamp(Vector3(2.0, ROOM_H - 0.8, -73.0), 1.4, 16.0)
	_lamp(Vector3(-2.0, ROOM_H - 0.8, -86.0), 1.2, 14.0)


# ---------------------------------------------------------------- エリア1: 某社のロビー

func _build_lobby() -> void:
	# シャンデリア（吹き抜けの天井から吊る。下端はカメラより上）
	for cz: float in [1.0, -11.0, -23.0]:
		_prop("blender/okayaman/chandelier", Vector3(0.0, 6.4, cz), 0.0, 0.0, false, 3.6)
	# 中2階（両側の壁沿い。金の手すりとガラス）と、それを支える黒い大理石の柱
	for side: float in [-1.0, 1.0]:
		var mx := side * (half_width - 1.6)
		_box(Vector3(3.2, 0.4, 16.0), Vector3(mx, MEZZ_Y - 0.2, -20.0), Color(0.93, 0.9, 0.84))
		surface = "wood"
		_box(Vector3(0.12, 0.42, 16.0), Vector3(side * (half_width - 3.2), MEZZ_Y - 0.2, -20.0), WALNUT_DARK)
		surface = ""
		_box(Vector3(0.04, 1.0, 16.0), Vector3(side * (half_width - 3.15), MEZZ_Y + 0.5, -20.0), Color(0.75, 0.85, 0.9, 0.25))
		_box(Vector3(0.1, 0.06, 16.0), Vector3(side * (half_width - 3.15), MEZZ_Y + 1.02, -20.0), GOLD, Color.BLACK, 0.0, null, 1.0)
		for cz: float in [-13.0, -20.5, -27.5]:
			_column(Vector3(side * (half_width - 3.2), 0.0, cz), MEZZ_Y - 0.4)
	# 入口付近の独立柱（2本）
	for x: float in [-8.0, 8.0]:
		_column(Vector3(x, 0.0, 3.0), LOBBY_H)
	# 左: 中2階へ上がるエスカレーター（手前が乗り口、奥へ上る）
	_prop_sized("blender/okayaman/escalator", Vector3(-half_width + 1.3, 0.0, -6.6), 0.0, Vector3(1.72, MEZZ_Y + 0.2, 9.6))
	_sign("2F 役員応接 ↑", Vector3(-half_width + 1.3, 2.9, -1.6), 46, Color(1.0, 0.9, 0.65), 0.0)
	_box(Vector3(1.7, 0.4, 0.06), Vector3(-half_width + 1.3, 2.9, -1.66), Color(0.08, 0.07, 0.06))
	# 右: 受付カウンター（中央を向く）と受付の人。後ろの壁に社名の金の文字
	var rc := Vector3(half_width - 2.4, 0.0, -6.5)
	_prop("blender/okayaman/reception_desk", rc, -PI * 0.5, 0.0, false)
	_obstacle(Rect2(rc.x - 0.6, rc.z - 3.1, 1.6, 6.2), 1.3)
	for dz: float in [-1.4, 1.4]:
		bystanders.append({"pos": rc + Vector3(1.0, 0, dz), "yaw": -PI * 0.5, "anim": "addon/Idle_Subtle", "cfg": "office_c"})
	surface = "wood"
	_box(Vector3(0.1, 3.4, 7.0), Vector3(half_width - 0.1, 2.9, rc.z), WALNUT_DARK)
	surface = ""
	_box(Vector3(0.04, 3.5, 7.1), Vector3(half_width - 0.13, 2.9, rc.z), GOLD, Color.BLACK, 0.0, null, 1.0)
	_sign("株式会社 某社", Vector3(half_width - 0.17, 3.5, rc.z), 110, Color(1.0, 0.82, 0.45), -PI * 0.5).outline_size = 4
	_sign("RECEPTION　受付", Vector3(half_width - 0.17, 2.5, rc.z), 56, Color(1.0, 0.92, 0.75), -PI * 0.5).outline_size = 4
	# 左の中2階の下: 来客用の革のソファ（中央を向く）とコーヒーテーブル。役員が1人座って待っている
	for sz: float in [-16.0, -24.0]:
		var sp := Vector3(-half_width + 1.0, 0.0, sz)
		_prop("blender/okayaman/leather_sofa", sp, PI * 0.5, 0.0, false)
		_prop("blender/office/coffee_table", sp + Vector3(1.3, 0, 0), PI * 0.5, 0.0, false)
		_obstacle(Rect2(sp.x - 0.5, sp.z - 1.25, 2.2, 2.5), 0.9)
	bystanders.append({"pos": Vector3(-half_width + 1.1, 0.0, -24.5), "yaw": PI * 0.5, "anim": "Sitting_Idle", "cfg": "exec"})
	# 右の中2階の下: フロア案内の板と、待合の椅子
	surface = "wood"
	_box(Vector3(0.12, 2.4, 2.6), Vector3(half_width - 0.1, 1.8, -17.0), WALNUT_DARK)
	surface = ""
	_sign("フロア案内\n\n31F　窓際会議室\n30F　役員フロア\n 2F　役員応接\n 1F　ロビー", Vector3(half_width - 0.18, 1.8, -17.0), 36, Color(1.0, 0.88, 0.6), -PI * 0.5).outline_size = 0
	for k in 3:
		_loose_prop("blender/okayaman/exec_chair", Vector3(half_width - 1.0, 0.0, -21.5 - k * 1.0), PI * 0.5)
	# 中2階の上から見下ろす社員（騒ぎを見守る）
	bystanders.append({"pos": Vector3(-half_width + 2.4, MEZZ_Y, -18.0), "yaw": PI * 0.5, "anim": "Idle_FoldArms", "cfg": "office_a"})
	bystanders.append({"pos": Vector3(-half_width + 2.4, MEZZ_Y, -22.5), "yaw": PI * 0.6, "anim": "Idle_Talking", "cfg": "office_b"})
	bystanders.append({"pos": Vector3(half_width - 2.4, MEZZ_Y, -14.5), "yaw": -PI * 0.5, "anim": "addon/Idle Listening", "cfg": "exec"})
	bystanders.append({"pos": Vector3(half_width - 2.4, MEZZ_Y, -25.0), "yaw": -PI * 0.55, "anim": "Idle_TalkingPhone", "cfg": "office_c"})
	# 殴ると飛ぶ: 観葉植物・案内スタンド・行列のポール・書類の箱
	for p: Vector3 in [Vector3(-11.8, 0, 6.0), Vector3(11.8, 0, 6.0), Vector3(-6.2, 0, -28.6), Vector3(6.2, 0, -28.6), Vector3(11.9, 0, -11.2), Vector3(-11.9, 0, -13.0)]:
		_loose_prop("blender/okayaman/lobby_planter", p, randf() * TAU)
	var gs := _loose_prop("blender/okayaman/guide_stand", Vector3(-9.6, 0.0, 0.8), PI + 0.3)
	_sign("本日の会議\n\n窓際会議\n31F 窓際会議室\n\n※ 窓際王 リモート出席", Vector3(0.0, 1.42, 0.03), 22, Color(1.0, 0.9, 0.7), PI, gs).rotation.x = deg_to_rad(12.0)
	var gs2 := _loose_prop("blender/okayaman/guide_stand", Vector3(7.6, 0.0, -2.0), PI - 0.4)
	_sign("ご来客の方は\n受付へ", Vector3(0.0, 1.42, 0.03), 26, Color(1.0, 0.9, 0.7), PI, gs2).rotation.x = deg_to_rad(12.0)
	for p: Vector3 in [Vector3(-4.0, 0, -27.0), Vector3(4.0, 0, -27.0), Vector3(-9.0, 0, -27.0), Vector3(9.0, 0, -27.0), Vector3(7.8, 0, -4.4), Vector3(7.8, 0, -8.6)]:
		_loose_prop("blender/okayaman/stanchion", p, PI * 0.5 if absf(p.z + 6.5) < 3.0 else 0.0)
	for p: Vector3 in [Vector3(11.0, 0, -2.4), Vector3(11.3, 0, -10.8)]:
		_loose_prop("blender/okayaman/document_box", p, randf() * 0.6)


## 黒い大理石の柱（金の柱頭と台座）
func _column(p: Vector3, h: float) -> void:
	_cyl(0.42, h, p + Vector3(0, h * 0.5, 0), Color(0.08, 0.08, 0.085), 0.25)
	for y: float in [0.12, h - 0.15]:
		_cyl(0.52, 0.24, p + Vector3(0, y, 0), GOLD, 1.0)
	_cyl(0.45, 0.06, p + Vector3(0, 1.4, 0), GOLD, 1.0)
	_obstacle(Rect2(p.x - 0.5, p.z - 0.5, 1.0, 1.0), h)


# ---------------------------------------------------------------- エリア2: 役員フロアの廊下

## ガラス張りの役員室。front_x は廊下側のガラスの x、z0〜z1 が奥行き方向の範囲
func _exec_room(side: float, z0: float, z1: float, title: String, occupant: Dictionary) -> void:
	var fx := side * 8.4
	var span := z0 - z1
	var mid := (z0 + z1) * 0.5
	var inner := (fx + side * half_width) * 0.5
	# 廊下側のガラス（金の縦桟）と、両端の仕切り（木）
	_box(Vector3(0.06, HALL_H - 0.3, span), Vector3(fx, (HALL_H - 0.3) * 0.5, mid), Color(0.75, 0.85, 0.9, 0.22))
	var n := int(span / 1.6)
	for k in n + 1:
		_box(Vector3(0.08, HALL_H - 0.3, 0.06), Vector3(fx, (HALL_H - 0.3) * 0.5, z0 - k * span / n), GOLD, Color.BLACK, 0.0, null, 1.0)
	surface = "wood"
	for ez: float in [z0, z1]:
		_box(Vector3(absf(half_width - absf(fx)), HALL_H, 0.2), Vector3(inner, HALL_H * 0.5, ez), WALNUT_DARK)
	surface = ""
	# 室名の札（廊下側）
	_box(Vector3(0.05, 0.36, 1.6), Vector3(fx - side * 0.05, 2.5, mid), WALNUT_DARK)
	_sign(title, Vector3(fx - side * 0.09, 2.5, mid), 48, Color(1.0, 0.85, 0.5), -side * PI * 0.5).outline_size = 0
	# 中: 両袖机と役員の椅子、後ろに飾り棚と抽象画
	var desk := Vector3(inner - side * 0.6, 0.0, mid + 0.8)
	_prop("blender/okayaman/exec_desk", desk, side * PI * 0.5, 0.0, false)
	_prop("blender/okayaman/exec_chair", desk + Vector3(side * 1.05, 0, 0), side * PI * 0.5, 0.0, false)
	_prop("blender/okayaman/credenza", Vector3(side * (half_width - 0.4), 0.0, mid - 1.8), -side * PI * 0.5, 0.0, false)
	_painting(Vector3(side * (half_width - 0.06), 2.6, mid + 0.8), -side * PI * 0.5, Vector2(2.0, 1.4), int(absf(mid)) % 4)
	_loose_prop("blender/okayaman/lobby_planter", Vector3(inner - side * 1.4, 0.0, z1 + 0.8), randf() * TAU, 0.0, 1.6)
	if not occupant.is_empty():
		var op: Vector3 = occupant.pos
		bystanders.append({"pos": op, "yaw": occupant.yaw, "anim": occupant.anim, "cfg": "exec"})
	_obstacle(Rect2(minf(fx, side * half_width), z1, absf(half_width - absf(fx)), span), HALL_H)


## 金の額縁の抽象画（色の面と線を重ねる）。wall の向き yaw で壁に掛ける
func _painting(p: Vector3, yaw: float, size: Vector2, style: int) -> void:
	var h := Node3D.new()
	h.position = p
	h.rotation.y = yaw
	add_child(h)
	_box(Vector3(size.x + 0.2, size.y + 0.2, 0.06), Vector3(0, 0, 0.0), GOLD, Color.BLACK, 0.0, h, 1.0)
	_box(Vector3(size.x, size.y, 0.03), Vector3(0, 0, 0.025), Color(0.94, 0.92, 0.86), Color.BLACK, 0.0, h)
	var palettes := [
		[Color(0.8, 0.12, 0.1), Color(0.1, 0.2, 0.55), Color(0.95, 0.75, 0.15)],
		[Color(0.1, 0.35, 0.3), Color(0.85, 0.5, 0.2), Color(0.15, 0.12, 0.1)],
		[Color(0.2, 0.25, 0.6), Color(0.85, 0.82, 0.75), Color(0.75, 0.2, 0.3)],
		[Color(0.9, 0.55, 0.15), Color(0.3, 0.12, 0.35), Color(0.1, 0.45, 0.65)],
	]
	var pal: Array = palettes[style % palettes.size()]
	var rng := RandomNumberGenerator.new()
	rng.seed = style * 31 + 7
	for i in 5:
		var w := rng.randf_range(0.15, 0.55) * size.x
		var hh := rng.randf_range(0.1, 0.5) * size.y
		var c := Vector3(rng.randf_range(-0.5, 0.5) * (size.x - w), rng.randf_range(-0.5, 0.5) * (size.y - hh), 0.045 + i * 0.004)
		_box(Vector3(w, hh, 0.01), c, pal[i % 3], Color.BLACK, 0.0, h)
	_box(Vector3(size.x * 0.9, 0.025, 0.01), Vector3(0, rng.randf_range(-0.3, 0.3) * size.y, 0.07), Color(0.08, 0.08, 0.08), Color.BLACK, 0.0, h)


func _build_hall() -> void:
	# 入口の上の表示
	_box(Vector3(6.0, 0.7, 0.08), Vector3(0.0, 4.9, -30.4), WALNUT_DARK)
	_sign("30F 役員フロア", Vector3(0.0, 4.9, -30.46), 80, Color(1.0, 0.85, 0.5), PI).outline_size = 0
	# 両側のガラスの役員室
	_exec_room(-1.0, -34.0, -43.0, "常務室", {"pos": Vector3(-12.0, 0, -36.4), "yaw": PI * 0.5, "anim": "Idle_TalkingPhone"})
	_exec_room(-1.0, -51.0, -61.0, "専務室", {"pos": Vector3(-11.15, 0.0, -55.2), "yaw": PI * 0.5, "anim": "Sitting_Idle"})
	_exec_room(1.0, -38.0, -47.0, "副社長室", {})
	_exec_room(1.0, -54.0, -63.0, "会長室", {"pos": Vector3(11.2, 0, -61.5), "yaw": -PI * 0.75, "anim": "Idle_FoldArms"})
	# 役員室の間（壁際）: 胸像の台・抽象画・生け花・役員たち（騒ぎを見守る）
	_painting(Vector3(-half_width + 0.06, 2.6, -47.0), PI * 0.5, Vector2(2.6, 1.6), 1)
	_painting(Vector3(half_width - 0.06, 2.6, -34.0), -PI * 0.5, Vector2(2.4, 1.5), 2)
	_painting(Vector3(half_width - 0.06, 2.6, -50.5), -PI * 0.5, Vector2(2.0, 1.4), 3)
	_painting(Vector3(-half_width + 0.06, 2.6, -63.5), PI * 0.5, Vector2(1.8, 1.3), 0)
	for p: Vector3 in [Vector3(-12.3, 0, -45.0), Vector3(-12.3, 0, -49.0), Vector3(12.3, 0, -49.0), Vector3(12.3, 0, -32.0)]:
		_prop("blender/okayaman/bust_pedestal", p, PI * 0.5 * signf(p.x) * -1.0, 0.0, true)
	for p: Vector3 in [Vector3(-11.6, 0, -32.0), Vector3(11.4, 0, -52.2), Vector3(-11.4, 0, -64.6), Vector3(11.4, 0, -64.6), Vector3(11.6, 0, -36.4)]:
		_loose_prop("blender/okayaman/ikebana_vase", p, randf() * TAU)
	bystanders.append({"pos": Vector3(-10.6, 0, -47.0), "yaw": PI * 0.5, "anim": "Idle_FoldArms", "cfg": "exec"})
	bystanders.append({"pos": Vector3(-10.9, 0, -48.4), "yaw": PI * 0.35, "anim": "Idle_Talking", "cfg": "exec"})
	bystanders.append({"pos": Vector3(10.6, 0, -50.6), "yaw": -PI * 0.5, "anim": "addon/Idle Listening", "cfg": "exec"})
	bystanders.append({"pos": Vector3(10.4, 0, -33.6), "yaw": -PI * 0.6, "anim": "Idle_FoldArms", "cfg": "office_c"})
	_obstacle(Rect2(-11.2, -48.9, 1.0, 2.4), 1.8)
	_obstacle(Rect2(10.1, -51.1, 1.0, 1.0), 1.8)
	_obstacle(Rect2(9.9, -34.1, 1.0, 1.0), 1.8)
	# 殴ると飛ぶ: 廊下の書類の箱と案内スタンド
	for p: Vector3 in [Vector3(-7.6, 0, -44.6), Vector3(-7.9, 0, -45.3), Vector3(7.7, 0, -48.8), Vector3(7.6, 0, -64.5)]:
		_loose_prop("blender/okayaman/document_box", p, randf() * 0.8)
	var gs := _loose_prop("blender/okayaman/guide_stand", Vector3(6.6, 0.0, -64.4), PI - 0.5)
	_sign("31F\n窓際会議室\nこの先", Vector3(0.0, 1.42, 0.03), 28, Color(1.0, 0.9, 0.7), PI, gs).rotation.x = deg_to_rad(12.0)
	# 壁の燭台風の照明（光る箱だけ。ライトは数を抑える）
	for side: float in [-1.0, 1.0]:
		for z: float in [-44.0, -50.0, -64.8, -31.8]:
			var sc := _box(Vector3(0.12, 0.32, 0.2), Vector3(side * (half_width - 0.1), 3.1, z), Color(1.0, 0.9, 0.7), Color(1.0, 0.78, 0.45), 2.5)
			sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- エリア3: 窓際会議室

func _build_room() -> void:
	# 長い会議テーブル（固定）。手前の端から奥へ向かって伸び、その先におかやまんのモニター
	var tc := Vector3(0.0, 0.0, -76.5)
	_prop("blender/okayaman/conference_table", tc, 0.0, 0.0, false)
	_obstacle(Rect2(-1.15, tc.z - 4.55, 2.3, 9.1), 0.8)
	# 椅子: 奥の3脚には役員が座っておかやまんの出演を待つ（固定）。空いている椅子は殴ると飛ぶ
	for i in 6:
		var cz := tc.z - 3.4 + i * 1.36
		for side: float in [-1.0, 1.0]:
			var p := Vector3(side * 1.55, 0.0, cz)
			var face := -side * PI * 0.5
			if i <= 1 and not (i == 1 and side > 0.0):
				_prop("blender/okayaman/exec_chair", p, face + PI, 0.0, false)
				bystanders.append({"pos": p, "yaw": face, "anim": "Sitting_Talking" if i == 0 else "Sitting_Idle", "cfg": "exec"})
				_obstacle(Rect2(p.x - 0.35, p.z - 0.35, 0.7, 0.7), 1.4)
			else:
				_loose_prop("blender/okayaman/exec_chair", p, face + PI)
	_loose_prop("blender/okayaman/exec_chair", tc + Vector3(0.0, 0.0, 5.3), 0.0)
	# 窓際王の席: 自立式の大型モニターに、おかやまんがリモート出演（ゴール）
	_okayaman_monitor()
	# 右の壁際: 飾り棚・抽象画・生け花
	for z: float in [-71.0, -80.0, -89.0]:
		_prop("blender/okayaman/credenza", Vector3(half_width - 0.4, 0.0, z), -PI * 0.5, 0.0, true)
	_painting(Vector3(half_width - 0.06, 3.0, -75.5), -PI * 0.5, Vector2(3.2, 1.8), 0)
	_painting(Vector3(half_width - 0.06, 3.0, -84.5), -PI * 0.5, Vector2(2.4, 1.6), 2)
	# 入口側の壁（ゲートの横）に会議室の名札
	_box(Vector3(3.6, 0.6, 0.06), Vector3(0.0, 5.7, -66.2), WALNUT_DARK)
	_sign("窓際会議室", Vector3(0.0, 5.7, -66.26), 70, Color(1.0, 0.85, 0.5), PI).outline_size = 0
	# 左の窓際: 夕日を見る役員と秘書。窓際の議題ボード
	bystanders.append({"pos": Vector3(-11.6, 0, -90.0), "yaw": -PI * 0.65, "anim": "Idle_FoldArms", "cfg": "exec"})
	bystanders.append({"pos": Vector3(-11.2, 0, -73.0), "yaw": PI * 0.6, "anim": "addon/Idle_Subtle", "cfg": "office_c"})
	_obstacle(Rect2(-12.1, -90.5, 1.0, 1.0), 1.8)
	_obstacle(Rect2(-11.7, -73.5, 1.0, 1.0), 1.8)
	var board := _loose_prop("blender/okayaman/guide_stand", Vector3(-9.2, 0.0, -68.6), PI + 0.4)
	_sign("本日の議題\n\n窓際レギュレーション\n第13条の改定\n\n出席: 窓際王（リモート）", Vector3(0.0, 1.42, 0.03), 20, Color(1.0, 0.9, 0.7), PI, board).rotation.x = deg_to_rad(12.0)
	# 殴ると飛ぶ: 観葉植物・生け花・書類の箱
	for p: Vector3 in [Vector3(-12.0, 0, -97.8), Vector3(12.0, 0, -97.8), Vector3(12.0, 0, -67.6), Vector3(-12.0, 0, -67.6)]:
		_loose_prop("blender/okayaman/lobby_planter", p, randf() * TAU)
	for p: Vector3 in [Vector3(-6.0, 0, -98.4), Vector3(6.0, 0, -98.4), Vector3(11.8, 0, -93.8)]:
		_loose_prop("blender/okayaman/ikebana_vase", p, randf() * TAU)
	for p: Vector3 in [Vector3(11.6, 0, -75.4), Vector3(11.7, 0, -76.0), Vector3(11.5, 0, -84.6), Vector3(-11.6, 0, -82.0), Vector3(-11.8, 0, -82.6), Vector3(-11.7, 0.33, -82.3)]:
		_loose_prop("blender/okayaman/document_box", p, randf() * 0.8)
	# 天井の小さなシャンデリア（テーブルの上）
	for cz: float in [-73.5, -79.5]:
		_prop("blender/okayaman/chandelier", Vector3(0.0, ROOM_H - 1.55, cz), 0.0, 0.0, false, 1.5)


## おかやまん（04_GAME_ASSETS/models3d/okayaman.glb。自立式の大型モニターと、画面に内蔵した正典写真）。
## 写真はCMYKのJPEGで Godot が読めない（画面が黒くなる）ので、sRGB に変換した PNG に材質を差し替える
func _okayaman_monitor() -> void:
	var g := goal_pos
	# 窓際王の台座（低い木の壇。赤い絨毯と金の縁）
	surface = "wood"
	_box(Vector3(4.6, 0.12, 2.6), g + Vector3(0, 0.06, -0.4), WALNUT_DARK)
	surface = ""
	_box(Vector3(4.2, 0.02, 2.2), g + Vector3(0, 0.13, -0.4), Color(0.4, 0.03, 0.04))
	_box(Vector3(4.64, 0.03, 2.64), g + Vector3(0, 0.11, -0.4), GOLD, Color.BLACK, 0.0, null, 1.0)
	var holder := Node3D.new()
	holder.position = g + Vector3(0, 0.14, -0.4)
	add_child(holder)
	var inst: Node3D = (load("res://models/okayaman.glb") as PackedScene).instantiate()
	var box := _model_aabb(inst)
	var sc := 3.4 / box.size.y
	inst.scale = Vector3.ONE * sc
	var center := box.get_center()
	inst.position = Vector3(-center.x, -box.position.y, -center.z) * sc
	holder.add_child(inst)
	var tex: Texture2D = load("res://models/blender/okayaman/okayaman_photo_srgb.png")
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	var photo := inst.find_child("Okayaman canonical photograph", true, false) as MeshInstance3D
	if photo:
		photo.material_override = mat
	else:
		push_warning("おかやまんの写真のノードが見つかりません")
	# 画面の明かり（ほんのり顔の前を照らす）
	var screen := OmniLight3D.new()
	screen.light_color = Color(0.9, 0.95, 1.0)
	screen.light_energy = 0.6
	screen.omni_range = 4.0
	screen.position = g + Vector3(0, 1.8, 0.6)
	add_child(screen)
	# 名札
	_box(Vector3(1.6, 0.34, 0.06), g + Vector3(0, 0.45, 0.85), WALNUT_DARK)
	_sign("窓際王 おかやまん", g + Vector3(0, 0.45, 0.89), 40, Color(1.0, 0.85, 0.5), 0.0).outline_size = 0
	_obstacle(Rect2(g.x - 2.3, g.z - 1.7, 4.6, 2.6), 2.8)
	_add_goal_glow(Color(1.0, 0.82, 0.5))


# ---------------------------------------------------------------- ゲート（大扉）

func _build_gates() -> void:
	for i in GATE_Z.size():
		var gz: float = GATE_Z[i]
		var gate := Node3D.new()
		gate.position = Vector3(0.0, 0.0, gz)
		for side: float in [-1.0, 1.0]:
			var half := Node3D.new()
			half.position = Vector3(side * half_width * 0.5, 0.0, 0.0)
			gate.add_child(half)
			# 両開きの大扉（ウォールナットに金の枠・鏡板）
			surface = "wood"
			_box(Vector3(half_width, DOOR_H, 0.24), Vector3(0, DOOR_H * 0.5, 0), WALNUT_DARK if i == 0 else WALNUT, Color.BLACK, 0.0, half)
			surface = ""
			for k in 3:
				var px := -half_width * 0.5 + half_width / 6.0 * (k * 2 + 1)
				for py: float in [1.3, 3.5]:
					_box(Vector3(half_width / 3.0 - 0.6, 1.6 if py < 2.0 else 2.0, 0.04), Vector3(px, py, 0.13), GOLD, Color.BLACK, 0.0, half, 1.0)
					surface = "wood"
					_box(Vector3(half_width / 3.0 - 0.8, 1.4 if py < 2.0 else 1.8, 0.05), Vector3(px, py, 0.15), WALNUT, Color.BLACK, 0.0, half)
					surface = ""
			# 取っ手（扉の合わせ目の近く）
			_box(Vector3(0.08, 1.2, 0.1), Vector3(-side * (half_width * 0.5 - 0.5), 1.5, 0.2), GOLD, Color.BLACK, 0.0, half, 1.0)
		_add_gate(gate, "slide")
		# 扉の上の壁（両側のエリアの高い方の天井まで）
		var top: float = LOBBY_H if i == 0 else ROOM_H
		surface = "wood"
		_box(Vector3(half_width * 2.0, top - DOOR_H, 0.5), Vector3(0.0, DOOR_H + (top - DOOR_H) * 0.5, gz), WALNUT_DARK)
		surface = ""
		_box(Vector3(half_width * 2.0, 0.1, 0.56), Vector3(0.0, DOOR_H + 0.05, gz), GOLD, Color.BLACK, 0.0, null, 1.0)
		var label: String = ["役員フロア直通 ― 関係者以外立入禁止", "窓際会議室 ― 本日、窓際王ご出席"][i]
		_sign(label, Vector3(0.0, DOOR_H + 0.6, gz + 0.27), 64, Color(1.0, 0.85, 0.5), 0.0).outline_size = 0


# ---------------------------------------------------------------- 窓の外（夕焼けの高層階からの眺め）

func _build_view() -> void:
	var room_mid := (-66.0 + end_z) * 0.5
	var room_len := -66.0 - end_z
	# 奥の壁と左の壁は床から天井までのガラス（ブロンズの桟）
	_box(Vector3(half_width * 2.0, ROOM_H, 0.06), Vector3(0.0, ROOM_H * 0.5, end_z - 0.2), Color(0.95, 0.85, 0.75, 0.05))
	_box(Vector3(0.06, ROOM_H, room_len), Vector3(-half_width - 0.2, ROOM_H * 0.5, room_mid), Color(0.95, 0.85, 0.75, 0.05))
	var frame := Color(0.28, 0.2, 0.13)
	for k in 9:
		_box(Vector3(0.18, ROOM_H, 0.22), Vector3(-half_width + k * half_width * 2.0 / 8.0, ROOM_H * 0.5, end_z - 0.2), frame, Color.BLACK, 0.0, null, 0.5)
	for k in 10:
		_box(Vector3(0.22, ROOM_H, 0.18), Vector3(-half_width - 0.2, ROOM_H * 0.5, -66.0 - k * room_len / 9.0), frame, Color.BLACK, 0.0, null, 0.5)
	_box(Vector3(half_width * 2.0, 0.45, 0.4), Vector3(0.0, 0.22, end_z - 0.1), frame)
	_box(Vector3(0.4, 0.45, room_len), Vector3(-half_width - 0.1, 0.22, room_mid), frame)
	# 眼下の街並み（ビルの屋上が窓より下に並ぶ）。夕日で西側が赤く染まる
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.7
	bm.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bm
	var n := 150
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 1013
	for k in n:
		var w := rng.randf_range(8.0, 22.0)
		var top := rng.randf_range(-42.0, -5.0)
		var p: Vector3
		if k < 95:
			p = Vector3(rng.randf_range(-200.0, 200.0), 0.0, rng.randf_range(end_z - 20.0, end_z - 340.0))
		else:
			p = Vector3(rng.randf_range(-30.0, -300.0), 0.0, rng.randf_range(end_z + 60.0, end_z - 200.0))
		p.y = (top - 70.0) * 0.5
		mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3(w, top + 70.0, rng.randf_range(8.0, 22.0))), p))
		mm.set_instance_color(k, Color(0.5, 0.48, 0.55).lerp(Color(0.85, 0.62, 0.5), rng.randf()))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# 東京タワー（モニターに隠れないよう、窓の左寄りに）
	_tokyo_tower(Vector3(-42.0, -70.0, end_z - 75.0), 140.0)
