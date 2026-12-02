extends "res://stage_base.gd"
## ステージ7: 博士の研究所（架空の「未来技術総合研究所」）。昼の郊外。白とガラスの近未来的な建物に青い差し色。
## 研究所の正門（守衛所・駐車場・第一研究棟の外観）→ 自動ドア → 実験室（実験台・ロボットアーム・観測室）
## → 格納庫の大扉 → 格納庫（メカそば屋の充電台・黄色いキャットウォーク・モニターの壁。奥のビールサーバで乾杯してゴール）。
## 博士チームは戦いに加わらず、観測室やキャットウォークから対決を見守る（WORLD_BIBLE: いじめ・パワハラなし。研究はまじめ）。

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
		if (w.x > 7.6) {
			// 来客用駐車場: アスファルト（a）に白線（2.6m ごとの区画）
			vec2 uv = w / 4.0;
			col = texture(a_diff, uv).rgb * 1.1;
			arm = texture(a_arm, uv).rgb;
			nm = texture(a_nor, uv).rgb;
			float f = fract((w.y + 4.0) / 2.6);
			float line = step(f, 0.04) * step(8.4, w.x) * step(w.y, -4.0) * step(-27.5, w.y);
			line = max(line, step(abs(w.x - 8.3), 0.06) * step(w.y, -4.0) * step(-27.5, w.y));
			col = mix(col, vec3(0.9) * (0.8 + arm.r * 0.2), line);
			if (w.x < 7.85) col = vec3(0.72, 0.72, 0.7) * (0.85 + arm.r * 0.2);   // 縁石
			rough = arm.g;
		} else {
			// 構内の歩道: 明るい敷石（b）。真ん中に青い誘導の帯
			vec2 uv = w / 2.5;
			vec3 d = texture(b_diff, uv).rgb;
			col = mix(d, vec3(dot(d, vec3(0.333))), 0.5) * 1.35;
			arm = texture(b_arm, uv).rgb;
			nm = texture(b_nor, uv).rgb;
			float band = step(abs(ax - 2.2), 0.12);
			col = mix(col, vec3(0.25, 0.5, 0.85) * (0.8 + arm.r * 0.3), band);
			rough = arm.g;
		}
	} else if (w.y > -66.0) {
		// 実験室: 白い樹脂の床（c の凹凸だけ借りる）。1.2m 角の目地と、青い誘導線
		vec2 uv = w / 3.0;
		vec3 d = texture(c_diff, uv).rgb;
		arm = texture(c_arm, uv).rgb;
		nm = mix(texture(c_nor, uv).rgb, vec3(0.5, 0.5, 1.0), 0.6);
		float lum = dot(d, vec3(0.299, 0.587, 0.114));
		col = vec3(0.86, 0.88, 0.9) * (0.88 + lum * 0.2);
		vec2 f = fract(w / 1.2);
		col -= step(0.985, max(f.x, f.y)) * 0.07;
		float lane = step(abs(ax - 4.8), 0.08);
		col = mix(col, vec3(0.1, 0.4, 0.9), lane);
		rough = 0.22;
	} else {
		// 格納庫: 灰色のコンクリート（c）。中央に対決用の青い円と黄黒の縞、大扉の前にも黄黒の縞
		vec2 uv = w / 3.5;
		vec3 d = texture(c_diff, uv).rgb;
		arm = texture(c_arm, uv).rgb;
		nm = texture(c_nor, uv).rgb;
		float lum = dot(d, vec3(0.299, 0.587, 0.114));
		col = vec3(0.5, 0.53, 0.56) * (0.6 + lum * 0.9);
		vec2 f = fract(w / 4.0);
		col -= step(0.992, max(f.x, f.y)) * 0.12;
		vec2 c = w - vec2(0.0, -85.0);
		float r = length(c);
		float stripe = step(0.5, fract((atan(c.y, c.x) / 6.2832) * 48.0));
		float hz = step(abs(r - 7.6), 0.3);
		col = mix(col, mix(vec3(0.95, 0.72, 0.08), vec3(0.08), stripe), hz);
		float ring = step(abs(r - 7.0), 0.1) + step(abs(r - 2.0), 0.08);
		col = mix(col, vec3(0.15, 0.45, 0.95), min(ring, 1.0));
		float door = step(abs(w.y + 67.4), 0.5) * step(0.5, fract((w.x + w.y) * 0.8));
		col = mix(col, vec3(0.95, 0.72, 0.08), door);
		rough = mix(0.7, arm.g, 0.6) - hz * 0.2;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	AO = arm.r;
	NORMAL_MAP = nm;
}
"""

## 格納庫の大扉: 白い鋼板のパネル・青い帯・下端の黄黒の縞
const HANGAR_DOOR_SHADER := """
shader_type spatial;
varying vec3 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
	vec3 col = vec3(0.86, 0.88, 0.9);
	float panel = step(0.97, fract(local_pos.x / 3.25)) + step(0.98, fract(local_pos.y / 1.6));
	col -= min(panel, 1.0) * 0.18;
	if (abs(local_pos.y - 0.6) < 0.25) col = vec3(0.1, 0.4, 0.9);
	float stripe = step(0.5, fract((local_pos.x + local_pos.y) * 0.9));
	if (local_pos.y < -2.6) col = mix(vec3(0.95, 0.72, 0.08), vec3(0.08), stripe);
	ALBEDO = col;
	METALLIC = 0.5;
	ROUGHNESS = 0.4;
}
"""

const GATE_Z := [-30.0, -66.0]
const CEIL_LAB := 6.6       # 実験室の天井
const CEIL_HANGAR := 13.0   # 格納庫の天井
const FACADE_H := 10.0      # 第一研究棟（正門から見える建物）の高さ
const GLASS_H := 5.0        # 自動ドア（ガラス）の高さ
const DOOR_H := 6.6         # 格納庫の大扉の高さ
const WHITE := Color(0.92, 0.93, 0.94)
const BLUE := Color(0.1, 0.4, 0.88)

var beacons: Array[StandardMaterial3D] = []   # 格納庫の警告灯（回転灯）の光る部分
var warn_light: OmniLight3D
var beacon_t := 0.0


func _init() -> void:
	stage_title = "博士の研究所"
	stage_tagline = "博士チームが、そば屋の行動データを全部学習させた対抗兵器を完成させた。\n研究所の格納庫で目覚めるメカそば屋と対決せよ！"
	half_width = 13.0
	camera_wall_margin = 2.6   # 格納庫の壁際のキャットウォーク（幅1.4m・手すりの高さ4.5m）の中や真横へカメラが入らないようにする
	start_z = 8.0
	end_z = -100.0
	goal_pos = Vector3(0.0, 0.0, -94.0)
	zones = [
		{"name": "研究所の正門", "z_far": -30.0, "z_near": 8.0, "mix": {"bldg_guard": 0.6, "bldg_baton": 0.4}, "captain": "lobby_chief", "captain_at": 15},
		{"name": "実験室", "z_far": -66.0, "z_near": -30.0, "mix": {"bldg_guard": 0.4, "bldg_baton": 0.6}, "captain": "lab_chief", "captain_at": 22},
		{"name": "格納庫", "z_far": -100.0, "z_near": -66.0, "mix": {"bldg_guard": 0.5, "bldg_baton": 0.5}, "captain": "mecha_sobaya", "captain_at": 0},
	]
	start_line = "研究所の見学です！"
	goal_objective = "格納庫のビールサーバでメカそば屋と乾杯せよ！（F 長押し）"
	goal_banner = "メカそば屋 停止！"
	goal_line = "ゴチソウサマデス…？ 乾杯です！"
	gate_open_text = "扉が開いた！ 奥へ進め"
	win_banner = "メカそば屋と、乾杯！"
	win_result = "博士の研究所 見学完了"
	views = [[Vector3(2.0, 4.0, 6.0), Vector3(0.0, 1.0, -20.0)], [Vector3(0.0, 4.5, -32.0), Vector3(0.0, 1.0, -56.0)], [Vector3(-2.0, 4.2, -68.0), Vector3(1.0, 3.0, -100.0)],
		[Vector3(3.0, 2.4, 1.0), Vector3(10.0, 1.2, 6.0)], [Vector3(2.0, 2.6, -46.0), Vector3(10.5, 1.4, -38.0)], [Vector3(-3.0, 2.4, -52.0), Vector3(-12.0, 1.4, -58.0)],
		[Vector3(2.0, 3.0, -72.0), Vector3(-8.5, 2.5, -80.0)], [Vector3(0.0, 2.6, -84.0), Vector3(0.0, 2.6, -99.0)], [Vector3(-4.0, 3.6, -70.0), Vector3(12.0, 3.4, -84.0)],
		[Vector3(-2.0, 5.0, -3.0), Vector3(-12.0, 6.0, -16.0)], [Vector3(-3.0, 3.2, -41.0), Vector3(-8.6, 3.6, -47.0)]]


func _build_stage() -> void:
	# 昼の郊外: 澄んだ青空と少しの雲。実験室の白い床・格納庫の床に少し映り込む（SSR）
	_build_environment({"top": Color(0.26, 0.5, 0.9), "horizon": Color(0.82, 0.88, 0.94), "clouds": 0.3,
		"sun_rot": Vector3(-48.0, 35.0, 0.0), "sun_color": Color(1.0, 0.96, 0.9), "sun_energy": 1.8, "ambient": 0.75, "ambient_color": Color(0.88, 0.92, 1.0),
		"ssr": true, "exposure": 1.0})
	_build_floor(FLOOR_SHADER, 13.0, {"a": "clean_asphalt", "b": "rectangular_paving", "c": "concrete_floor_painted"})
	_build_shell()
	_build_front()
	_build_lab()
	_build_hangar()
	_build_gates()


# ---------------------------------------------------------------- 外壁・天井・照明

func _build_shell() -> void:
	# --- エリア1の左: 第一研究棟の外観（白い壁・横長の窓の帯・青い帯）
	var az := (start_z + GATE_Z[0]) * 0.5
	var al := start_z - GATE_Z[0] + 4.0
	surface = "plaster"
	_box(Vector3(1.0, FACADE_H, al), Vector3(-half_width - 0.5, FACADE_H * 0.5, az - 2.0), WHITE)
	surface = ""
	for wy: float in [3.6, 7.2]:
		_box(Vector3(0.1, 1.6, al - 2.0), Vector3(-half_width + 0.02, wy, az - 2.0), Color(0.22, 0.34, 0.46), Color.BLACK, 0.0, null, 0.6)
		var z := start_z + 0.5
		while z > GATE_Z[0] - 1.0:
			_box(Vector3(0.16, 1.7, 0.1), Vector3(-half_width + 0.06, wy, z), Color(0.85, 0.87, 0.9))
			z -= 2.0
	_box(Vector3(0.12, 0.3, al), Vector3(-half_width + 0.03, 2.4, az - 2.0), BLUE)
	_box(Vector3(0.12, 0.3, al), Vector3(-half_width + 0.03, FACADE_H - 0.3, az - 2.0), BLUE)
	_sign("第一研究棟", Vector3(-half_width + 0.12, 5.4, -10.0), 160, Color(0.12, 0.25, 0.5), PI * 0.5).outline_size = 0
	# --- エリア1の右: 低いフェンスと生け垣（外の芝生・第二研究棟が見える）
	var fx := half_width + 0.3
	var z2 := start_z + 1.0
	while z2 > GATE_Z[0]:
		_box(Vector3(0.08, 1.4, 0.08), Vector3(fx, 0.7, z2), Color(0.8, 0.82, 0.85), Color.BLACK, 0.0, null, 0.5)
		z2 -= 2.5
	for fy: float in [0.3, 1.35]:
		_box(Vector3(0.06, 0.06, start_z - GATE_Z[0] + 1.0), Vector3(fx, fy, az + 0.5), Color(0.8, 0.82, 0.85), Color.BLACK, 0.0, null, 0.5)
	_box(Vector3(0.02, 1.0, start_z - GATE_Z[0] + 1.0), Vector3(fx, 0.82, az + 0.5), Color(0.75, 0.8, 0.85, 0.25))   # 金網（うっすら）
	_box(Vector3(1.2, 1.1, start_z - GATE_Z[0] + 4.0), Vector3(fx + 0.9, 0.55, az), Color(0.2, 0.42, 0.18))       # 生け垣
	_obstacle(Rect2(half_width, GATE_Z[0], 2.0, start_z - GATE_Z[0] + 4.0), 1.4)
	# 外の芝生と、構内の道路・木・第二研究棟（遠景）
	_box(Vector3(80.0, 0.02, 90.0), Vector3(half_width + 2.0 + 40.0, -0.01, -20.0), Color(0.36, 0.55, 0.26))
	_box(Vector3(6.0, 0.03, 90.0), Vector3(half_width + 8.0, 0.0, -20.0), Color(0.36, 0.37, 0.4))
	for t: Vector3 in [Vector3(17.0, 0, 4.0), Vector3(17.5, 0, -8.0), Vector3(16.8, 0, -21.0), Vector3(24.0, 0, -2.0), Vector3(25.0, 0, -26.0), Vector3(36.0, 0, 6.0)]:
		_prop("city-kit-suburban/tree-large", t, randf() * TAU, 0.0, false, randf_range(6.0, 8.0))
	_lab_building(Vector3(40.0, 0.0, -18.0), Vector2(14.0, 26.0), 14.0, "第二研究棟")
	_lab_building(Vector3(34.0, 0.0, -56.0), Vector2(18.0, 18.0), 9.0, "")
	# --- 実験室（天井 6.6m）と格納庫（天井 13m）の外壁
	var ll := GATE_Z[0] - GATE_Z[1]
	var lz := (GATE_Z[0] + GATE_Z[1]) * 0.5
	var hl := GATE_Z[1] - end_z
	var hz := (GATE_Z[1] + end_z) * 0.5
	for side: float in [-1.0, 1.0]:
		surface = "plaster"
		_box(Vector3(1.0, CEIL_LAB, ll), Vector3(side * (half_width + 0.5), CEIL_LAB * 0.5, lz), WHITE)
		surface = "metal"
		_box(Vector3(1.0, CEIL_HANGAR, hl + 1.0), Vector3(side * (half_width + 0.5), CEIL_HANGAR * 0.5, hz - 0.5), Color(0.62, 0.66, 0.72))
		surface = ""
		# 実験室の壁: 青い帯と幅木
		_box(Vector3(0.06, 0.12, ll), Vector3(side * (half_width - 0.02), 1.05, lz), BLUE)
		_box(Vector3(0.06, 0.14, ll), Vector3(side * (half_width - 0.02), 0.07, lz), Color(0.55, 0.58, 0.62))
		# 格納庫の壁: 柱と青い帯
		_box(Vector3(0.08, 0.5, hl), Vector3(side * (half_width - 0.02), 5.2, hz), BLUE)
		var cz := GATE_Z[1] - 4.0
		while cz > end_z:
			_box(Vector3(0.6, CEIL_HANGAR, 0.6), Vector3(side * (half_width - 0.1), CEIL_HANGAR * 0.5, cz), Color(0.82, 0.84, 0.88), Color.BLACK, 0.0, null, 0.4)
			cz -= 8.0
	surface = "metal"
	_box(Vector3(half_width * 2.0 + 2.0, CEIL_HANGAR, 1.0), Vector3(0.0, CEIL_HANGAR * 0.5, end_z - 0.5), Color(0.6, 0.64, 0.7))
	surface = ""
	# 天井（実験室は白い天井に照明パネル、格納庫は鉄骨のトラスと水銀灯）
	_box(Vector3(half_width * 2.0 + 2.0, 0.3, ll), Vector3(0.0, CEIL_LAB + 0.15, lz), Color(0.95, 0.95, 0.96))
	var pz := GATE_Z[0] - 3.0
	while pz > GATE_Z[1] + 1.0:
		for x: float in [-7.0, 0.0, 7.0]:
			var panel := _box(Vector3(1.0, 0.05, 3.2), Vector3(x, CEIL_LAB - 0.03, pz), Color(1, 1, 1), Color(0.92, 0.97, 1.0), 2.0)
			panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pz -= 6.0
	_box(Vector3(half_width * 2.0 + 2.0, 0.4, hl + 2.0), Vector3(0.0, CEIL_HANGAR + 0.2, hz), Color(0.5, 0.53, 0.58))
	var tz := GATE_Z[1] - 4.0
	while tz > end_z:
		_box(Vector3(half_width * 2.0, 0.5, 0.35), Vector3(0.0, CEIL_HANGAR - 0.6, tz), Color(0.45, 0.48, 0.52), Color.BLACK, 0.0, null, 0.5)
		_box(Vector3(half_width * 2.0, 0.15, 0.25), Vector3(0.0, CEIL_HANGAR - 1.6, tz), Color(0.45, 0.48, 0.52), Color.BLACK, 0.0, null, 0.5)
		for x: float in [-6.0, 0.0, 6.0]:
			var lamp := _cyl(0.45, 0.08, Vector3(x, CEIL_HANGAR - 1.75, tz), Color(1.0, 0.98, 0.94), 0.0, 3.0)
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tz -= 8.0
	# 照明（Web版の Compatibility 描画は1つの物体に当たるライトの数に上限があるので、全部で8つまでにする）
	for l: Array in [[-36.0, CEIL_LAB - 0.6, 14.0, 1.5], [-48.0, CEIL_LAB - 0.6, 14.0, 1.5], [-60.0, CEIL_LAB - 0.6, 14.0, 1.5],
			[-72.0, CEIL_HANGAR - 3.0, 20.0, 2.2], [-84.0, CEIL_HANGAR - 3.0, 20.0, 2.2], [-96.0, CEIL_HANGAR - 3.0, 20.0, 2.2]]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(0.96, 0.98, 1.0)
		lamp.light_energy = l[3]
		lamp.omni_range = l[2]
		lamp.omni_attenuation = 0.7
		lamp.position = Vector3(0.0, l[1], l[0])
		add_child(lamp)


## 遠景の研究棟（白い箱にガラスの帯と青い帯）
func _lab_building(p: Vector3, size: Vector2, h: float, label: String) -> void:
	_box(Vector3(size.x, h, size.y), p + Vector3(0, h * 0.5, 0), Color(0.9, 0.91, 0.93))
	var y := 2.6
	while y < h - 1.0:
		_box(Vector3(size.x + 0.1, 1.3, size.y + 0.1), p + Vector3(0, y, 0), Color(0.24, 0.38, 0.52), Color.BLACK, 0.0, null, 0.6)
		y += 3.2
	_box(Vector3(size.x + 0.2, 0.4, size.y + 0.2), p + Vector3(0, h - 0.3, 0), BLUE)
	if label != "":
		_sign(label, p + Vector3(-size.x * 0.5 - 0.12, h - 1.5, 0), 220, Color(0.12, 0.25, 0.5), -PI * 0.5).outline_size = 0


# ---------------------------------------------------------------- エリア1: 研究所の正門

func _build_front() -> void:
	# 正門（入口の門柱。スタート地点の後ろ）と、開いた引き戸の門扉
	for gx: float in [-5.5, 5.5]:
		_box(Vector3(1.0, 2.8, 1.0), Vector3(gx, 1.4, start_z + 2.2), WHITE)
		_box(Vector3(1.02, 0.2, 1.02), Vector3(gx, 2.2, start_z + 2.2), BLUE)
	for k in 6:
		_box(Vector3(0.06, 1.5, 0.06), Vector3(6.4 + k * 1.2, 0.75, start_z + 2.4), Color(0.75, 0.77, 0.8), Color.BLACK, 0.0, null, 0.6)
	_box(Vector3(6.2, 0.08, 0.08), Vector3(9.4, 1.45, start_z + 2.4), Color(0.75, 0.77, 0.8), Color.BLACK, 0.0, null, 0.6)
	# 研究所の銘板（正門を入ってすぐ左。御影石の台に名前）
	var mp := Vector3(-8.5, 0.0, 3.5)
	_box(Vector3(3.6, 1.4, 0.7), mp + Vector3(0, 0.7, 0), Color(0.28, 0.3, 0.33), Color.BLACK, 0.0, null, 0.2)
	_box(Vector3(3.62, 0.12, 0.72), mp + Vector3(0, 1.42, 0), BLUE)
	_sign("未来技術総合研究所", mp + Vector3(0, 0.95, 0.36), 70, Color(0.95, 0.96, 1.0), 0.0).outline_size = 0
	_sign("FUTURE TECHNOLOGY LABORATORY", mp + Vector3(0, 0.55, 0.36), 34, Color(0.6, 0.75, 1.0), 0.0).outline_size = 0
	_obstacle(Rect2(mp.x - 1.8, mp.z - 0.35, 3.6, 0.7), 1.5)
	for sx: float in [-2.3, 2.3]:
		_loose_prop("city-kit-suburban/planter", mp + Vector3(sx, 0, 0.2), 0.0, 0.0, 0.7)
	# 守衛所と遮断機（開いている）
	var gb := Vector3(10.4, 0.0, 4.0)
	_prop("blender/lab/guard_booth", gb, -PI * 0.5, 0.0)
	_sign("守衛所", gb + Vector3(-1.45, 2.62, 0.0), 60, Color(0.12, 0.25, 0.5), -PI * 0.5).outline_size = 0
	_sign("見学の方は受付へ", gb + Vector3(-1.13, 1.45, 0.0), 30, Color(0.15, 0.15, 0.2), -PI * 0.5).outline_size = 0
	var bp := Vector3(8.2, 0.0, 1.2)
	_box(Vector3(0.4, 1.0, 0.4), bp + Vector3(0, 0.5, 0), Color(0.9, 0.9, 0.92))
	for k in 5:
		# 遮断機の棒（紅白。上へ上がっている）
		var bar := _box(Vector3(0.1, 0.8, 0.1), bp + Vector3(-0.2 - k * 0.38 * 0.5, 1.4 + k * 0.38 * 0.87, 0), Color(0.85, 0.1, 0.1) if k % 2 == 0 else Color(0.96, 0.96, 0.96))
		bar.rotation.z = PI / 6.0
	_obstacle(Rect2(bp.x - 0.3, bp.z - 0.3, 0.6, 0.6), 1.0)
	# 来客用駐車場（右）: 車3台と車止め・看板
	for c: Array in [["car-kit/sedan", -7.9], ["car-kit/van", -15.7], ["car-kit/sedan", -23.5]]:
		_prop(c[0], Vector3(10.4, 0.0, c[1]), PI * 0.5, 4.3)
	for k in 8:
		_box(Vector3(0.18, 0.12, 1.2), Vector3(12.85, 0.06, -7.9 - k * 2.6), Color(0.7, 0.7, 0.68))
	var ps := Vector3(8.0, 0.0, -2.8)
	_box(Vector3(0.1, 2.4, 0.1), ps + Vector3(0, 1.2, 0), Color(0.6, 0.62, 0.65), Color.BLACK, 0.0, null, 0.6)
	_box(Vector3(0.9, 0.9, 0.06), ps + Vector3(0, 2.2, 0), BLUE)
	_sign("P", ps + Vector3(0, 2.28, 0.04), 110, Color(1, 1, 1), 0.0).outline_size = 0
	_sign("来客用", ps + Vector3(0, 1.88, 0.04), 30, Color(1, 1, 1), 0.0).outline_size = 0
	_cones([Vector3(8.3, 0, -4.4), Vector3(8.3, 0, -12.2), Vector3(8.3, 0, -20.0), Vector3(8.3, 0, -27.0), Vector3(4.0, 0, 3.0), Vector3(-4.0, 0, 3.0)])
	# 構内案内の看板
	var ip := Vector3(-6.8, 0.0, -6.0)
	for sx: float in [-0.9, 0.9]:
		_box(Vector3(0.1, 1.2, 0.1), ip + Vector3(sx, 0.6, 0), Color(0.6, 0.62, 0.65), Color.BLACK, 0.0, null, 0.6)
	_box(Vector3(2.2, 1.6, 0.12), ip + Vector3(0, 1.9, 0), WHITE)
	_box(Vector3(2.2, 0.32, 0.13), ip + Vector3(0, 2.54, 0), BLUE)
	_sign("構内案内", ip + Vector3(0, 2.54, 0.08), 44, Color(1, 1, 1), 0.0).outline_size = 0
	_sign("← 第一研究棟\n↑ 実験室・格納庫\n→ 来客用駐車場", ip + Vector3(0, 1.75, 0.08), 32, Color(0.12, 0.2, 0.35), 0.0).outline_size = 0
	_obstacle(Rect2(ip.x - 1.1, ip.z - 0.2, 2.2, 0.4), 2.7)
	# 第一研究棟の前の植え込み（低い生け垣と木）
	for pz: float in [-1.0, -12.0, -23.0]:
		_box(Vector3(1.4, 0.5, 7.0), Vector3(-11.9, 0.25, pz), Color(0.82, 0.83, 0.84))
		_box(Vector3(1.2, 0.5, 6.8), Vector3(-11.9, 0.75, pz), Color(0.22, 0.45, 0.2))
		_prop("city-kit-suburban/tree-small", Vector3(-11.9, 0.5, pz), randf() * TAU, 0.0, false, 3.6)
		_obstacle(Rect2(-12.6, pz - 3.5, 1.4, 7.0), 1.0)
	# 歩道の街灯
	for lz: float in [-4.0, -18.0]:
		_prop("city-kit-roads/light-curved", Vector3(7.2, 0.0, lz), PI * 0.5, 0.0, true, 5.0)
	# 第一研究棟の玄関前: 植木鉢（殴ると飛ぶ）と、搬入待ちの段ボール
	for p: Vector3 in [Vector3(-6.0, 0, -27.6), Vector3(6.0, 0, -27.6), Vector3(-10.4, 0, -27.0)]:
		_loose_prop("furniture-kit/pottedPlant", p, randf() * TAU, 0.0, 1.1)
	for p: Vector3 in [Vector3(9.0, 0, -28.4), Vector3(9.7, 0, -28.6), Vector3(9.3, 0.0, -27.6)]:
		_loose_prop("furniture-kit/cardboardBoxClosed", p, randf_range(-0.3, 0.3), 0.6)
	# 見学の案内をしている研究員（博士チーム）
	bystanders.append({"pos": Vector3(-10.2, 0.0, -17.0), "yaw": PI * 0.6, "anim": "Idle_Talking", "cfg": "lab_coat"})
	_obstacle(Rect2(-10.6, -17.4, 0.8, 0.8), 1.8)


# ---------------------------------------------------------------- エリア2: 実験室

## 実験台（固定）。face は実験台の正面（使う人が立つ側）の向き
func _bench(p: Vector3, yaw: float) -> void:
	_prop("blender/lab/lab_bench", p, yaw, 0.0)


## 実験室の丸椅子（殴ると飛ぶ）
func _stool(p: Vector3) -> void:
	_loose_prop("blender/lab/lab_stool", p, randf() * TAU)


## ロボットアームの区画（台座・黄黒の床の印・低いガラスの柵）
func _robot_cell(p: Vector3, model: String, h: float, yaw: float) -> void:
	for k in 4:
		var c := _box(Vector3(3.2, 0.012, 0.18), p + Vector3(0, 0.006, 0) + Vector3(0, 0, 1.5).rotated(Vector3.UP, k * PI * 0.5),
			Color(0.95, 0.72, 0.08) if k % 2 == 0 else Color(0.1, 0.1, 0.1))
		c.rotation.y = k * PI * 0.5
	_box(Vector3(1.2, 0.9, 1.2), p + Vector3(0, 0.45, 0), Color(0.82, 0.84, 0.87), Color.BLACK, 0.0, null, 0.3)
	_box(Vector3(1.22, 0.12, 1.22), p + Vector3(0, 0.8, 0), BLUE)
	_prop(model, p + Vector3(0, 0.9, 0), yaw, 0.0, false, h)
	_obstacle(Rect2(p.x - 1.6, p.z - 1.6, 3.2, 3.2), 0.9 + h)


func _build_lab() -> void:
	_box(Vector3(5.0, 0.8, 0.08), Vector3(0.0, 5.6, GATE_Z[0] - 0.4), Color(0.1, 0.25, 0.5))
	_sign("実験室 LAB-07", Vector3(0.0, 5.6, GATE_Z[0] - 0.45), 80, Color(1, 1, 1), PI)
	# 左の壁際: 実験台の列（固定）と丸椅子
	for bz: float in [-34.0, -37.1, -40.2]:
		_bench(Vector3(-12.05, 0.0, bz), PI * 0.5)
		_stool(Vector3(-10.9, 0.0, bz + randf_range(-0.6, 0.6)))
	bystanders.append({"pos": Vector3(-11.1, 0.0, -37.6), "yaw": -PI * 0.5, "anim": "addon/Idle_Subtle", "cfg": "lab_coat"})
	_obstacle(Rect2(-11.5, -38.0, 0.8, 0.8), 1.8)
	# 左: ロボットアームの区画
	_robot_cell(Vector3(-10.4, 0.0, -48.5), "factory-kit/robot-arm-a", 2.0, PI * 0.25)
	# 左の壁: ホワイトボード（手書き）と説明する研究員
	var wb := Vector3(-12.9, 0.0, -57.5)
	_box(Vector3(0.06, 1.5, 3.4), wb + Vector3(0, 1.75, 0), Color(0.98, 0.98, 0.98))
	_box(Vector3(0.08, 1.56, 0.04), wb + Vector3(0, 1.75, 1.72), Color(0.7, 0.72, 0.75), Color.BLACK, 0.0, null, 0.6)
	_box(Vector3(0.08, 1.56, 0.04), wb + Vector3(0, 1.75, -1.72), Color(0.7, 0.72, 0.75), Color.BLACK, 0.0, null, 0.6)
	_box(Vector3(0.2, 0.04, 3.4), wb + Vector3(0.1, 0.98, 0), Color(0.7, 0.72, 0.75), Color.BLACK, 0.0, null, 0.6)
	var t1 := _sign("そば屋の行動データ\n学習率 99.8%", wb + Vector3(0.05, 2.2, -0.2), 48, Color(0.1, 0.25, 0.75), PI * 0.5)
	t1.outline_size = 0
	t1.rotation.z = 0.03
	var t2 := _sign("・ビールを飲む … 再現OK\n・タンクを戻して一礼（15°）… OK\n・残り0.2% … ？？？", wb + Vector3(0.05, 1.4, 0.1), 30, Color(0.15, 0.15, 0.18), PI * 0.5)
	t2.outline_size = 0
	t2.rotation.z = -0.02
	_sign("★", wb + Vector3(0.05, 2.35, 1.3), 60, Color(0.85, 0.1, 0.1), PI * 0.5).outline_size = 0
	bystanders.append({"pos": wb + Vector3(1.0, 0.0, 1.9), "yaw": PI * 0.5 + 0.5, "anim": "Idle_Talking", "cfg": "lab_coat"})
	_obstacle(Rect2(wb.x + 0.6, wb.z + 1.5, 0.8, 0.8), 1.8)
	# 左奥の壁際: 実験台と工具カート
	_bench(Vector3(-12.05, 0.0, -62.8), PI * 0.5)
	_loose_prop("blender/lab/tool_cart", Vector3(-10.6, 0.0, -64.4), 0.3)
	# 右: 観測室（ガラスの仕切り）。博士と研究員が対決を見守る
	var ob := Rect2(8.4, -45.0, 4.6, 11.4)   # x 8.4〜13、z -45〜-33.6
	_box(Vector3(0.08, 3.0, ob.size.y), Vector3(ob.position.x, 1.5, ob.get_center().y), Color(0.6, 0.78, 0.9, 0.28))
	for gz: float in [ob.position.y, ob.end.y]:
		_box(Vector3(ob.size.x, 3.0, 0.08), Vector3(ob.get_center().x, 1.5, gz), Color(0.6, 0.78, 0.9, 0.28))
	_box(Vector3(0.12, 0.08, ob.size.y), Vector3(ob.position.x, 3.0, ob.get_center().y), Color(0.85, 0.87, 0.9), Color.BLACK, 0.0, null, 0.5)
	_box(Vector3(0.12, 0.08, ob.size.y), Vector3(ob.position.x, 0.04, ob.get_center().y), Color(0.85, 0.87, 0.9), Color.BLACK, 0.0, null, 0.5)
	_box(Vector3(0.1, 0.12, ob.size.y), Vector3(ob.position.x, 1.0, ob.get_center().y), BLUE)
	_box(Vector3(0.06, 0.5, 2.6), Vector3(ob.position.x - 0.02, 3.4, ob.get_center().y), Color(0.1, 0.25, 0.5))
	_sign("観測室", Vector3(ob.position.x - 0.06, 3.4, ob.get_center().y), 60, Color(1, 1, 1), -PI * 0.5)
	for bz: float in [-36.0, -39.1, -42.2]:
		_bench(Vector3(12.05, 0.0, bz), -PI * 0.5)
	_prop("furniture-kit/computerScreen", Vector3(11.9, 0.88, -38.6), -PI * 0.5, 0.7, false)
	_prop("furniture-kit/computerScreen", Vector3(11.9, 0.88, -41.4), -PI * 0.5, 0.7, false)
	bystanders.append({"pos": Vector3(9.6, 0.0, -39.0), "yaw": -PI * 0.5, "anim": "Idle_FoldArms", "cfg": "lab_vest"})
	bystanders.append({"pos": Vector3(9.9, 0.0, -36.4), "yaw": -PI * 0.5 - 0.3, "anim": "addon/Idle Listening", "cfg": "lab_coat"})
	bystanders.append({"pos": Vector3(9.8, 0.0, -42.0), "yaw": -PI * 0.5 + 0.4, "anim": "Idle_TalkingPhone", "cfg": "lab_coat"})
	_obstacle(Rect2(ob.position.x - 0.1, ob.position.y - 0.1, ob.size.x + 0.1, ob.size.y + 0.2), 3.0)
	# 右: ロボットアームの区画と、壁の大型モニター
	_robot_cell(Vector3(10.4, 0.0, -51.5), "factory-kit/robot-arm-b", 2.2, -PI * 0.6)
	var mz := -58.5
	_box(Vector3(0.12, 1.8, 3.2), Vector3(12.92, 2.6, mz), Color(0.08, 0.09, 0.1))
	_box(Vector3(0.02, 1.6, 3.0), Vector3(12.85, 2.6, mz), Color(0.06, 0.18, 0.4), Color(0.2, 0.45, 1.0), 1.2)
	_sign("MECHA SOBAYA\n最終調整中…", Vector3(12.83, 2.7, mz), 48, Color(0.85, 0.95, 1.0), -PI * 0.5).outline_size = 0
	_bench(Vector3(12.05, 0.0, -62.8), -PI * 0.5)
	# 島の実験台（中央の通路の両脇。真ん中は空ける）
	for ix: float in [-6.8, 6.8]:
		_bench(Vector3(ix, 0.0, -60.0), PI * 0.5 if ix < 0.0 else -PI * 0.5)
		for k in 2:
			_stool(Vector3(ix + (1.1 if ix < 0.0 else -1.1), 0.0, -60.8 + k * 1.5))
	# 壁際の保管庫（白いキャビネット・ガラス扉）と、天井のダクト・吊り下げモニター・貼り紙
	for c: Vector3 in [Vector3(-12.6, 0.0, -44.6), Vector3(12.6, 0.0, -55.4)]:
		_cabinet(c, -signf(c.x) * PI * 0.5)
	for side: float in [-1.0, 1.0]:
		var d := _box(Vector3(0.5, 0.5, GATE_Z[0] - GATE_Z[1]), Vector3(side * 11.6, CEIL_LAB - 0.4, (GATE_Z[0] + GATE_Z[1]) * 0.5), Color(0.85, 0.87, 0.9), Color.BLACK, 0.0, null, 0.5)
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# 天井から吊った案内モニター（入ってくる側へ向ける）
		var sp := Vector3(side * 8.6, 3.9, -47.0)
		var scr := _prop("factory-kit/screen-hanging-wide", sp, PI, 2.0, false)
		var top := sp.y + _model_aabb(scr).size.y
		_box(Vector3(0.08, CEIL_LAB - top, 0.08), Vector3(sp.x, (top + CEIL_LAB) * 0.5, sp.z), Color(0.7, 0.72, 0.75), Color.BLACK, 0.0, null, 0.6)
		_box(Vector3(1.5, 1.0, 0.02), sp + Vector3(0, 0.78, 0.2), Color(0.05, 0.15, 0.35), Color(0.2, 0.5, 1.0), 1.0)
		_sign(["学習中…\n99.8%", "解析中…\nビール好き度 MAX"][int(side > 0.0)], sp + Vector3(0, 0.78, 0.22), 34, Color(0.85, 0.95, 1.0), 0.0).outline_size = 0
	_box(Vector3(0.04, 1.0, 0.75), Vector3(-12.95, 2.0, -53.0), Color(0.98, 0.95, 0.85))
	_sign("目標\nそば屋を\n超える！", Vector3(-12.92, 2.0, -53.0), 30, Color(0.75, 0.1, 0.05), PI * 0.5).outline_size = 0
	_box(Vector3(0.04, 0.75, 1.0), Vector3(12.95, 2.1, -47.6), Color(0.95, 0.97, 1.0))
	_sign("安全第一\n白衣着用", Vector3(12.92, 2.1, -47.6), 34, Color(0.1, 0.35, 0.8), -PI * 0.5).outline_size = 0
	# 殴ると飛ぶ: フラスコの箱・段ボール・工具カート・植木鉢・椅子
	for p: Vector3 in [Vector3(-11.6, 0.0, -43.0), Vector3(-11.3, 0.0, -43.6), Vector3(7.8, 0.0, -56.0), Vector3(-7.0, 0.0, -57.8), Vector3(7.4, 0.0, -62.4)]:
		_loose_prop("blender/lab/flask_crate", p, randf() * TAU)
	for p: Vector3 in [Vector3(12.0, 0.0, -46.6), Vector3(12.2, 0.0, -47.4), Vector3(11.4, 0.0, -46.9), Vector3(-12.1, 0.0, -53.6)]:
		_loose_prop("furniture-kit/cardboardBoxClosed", p, randf_range(-0.4, 0.4), 0.7)
	_loose_prop("blender/lab/tool_cart", Vector3(7.8, 0.0, -48.0), -0.4)
	for p: Vector3 in [Vector3(-12.2, 0.0, -31.2), Vector3(7.6, 0.0, -31.4), Vector3(12.2, 0.0, -65.2)]:
		_loose_prop("furniture-kit/pottedPlant", p, randf() * TAU, 0.0, 1.1)
	for p: Vector3 in [Vector3(-9.0, 0.0, -44.5), Vector3(5.6, 0.0, -45.5)]:
		_loose_prop("blender/office/office_chair", p, randf() * TAU)


## 保管庫（白いキャビネット・ガラス扉の中に薬瓶）。正面が holder の +z。固定
func _cabinet(p: Vector3, yaw: float) -> void:
	var h := Node3D.new()
	h.position = p
	h.rotation.y = yaw
	add_child(h)
	_box(Vector3(1.8, 2.1, 0.6), Vector3(0, 1.05, 0), WHITE, Color.BLACK, 0.0, h)
	_box(Vector3(1.7, 1.1, 0.02), Vector3(0, 1.45, 0.3), Color(0.25, 0.4, 0.5), Color.BLACK, 0.0, h, 0.4)
	for k in 8:
		_box(Vector3(0.09, 0.22, 0.09), Vector3(-0.7 + k * 0.2, 1.08 + (k % 2) * 0.5, 0.2), [Color(0.2, 0.6, 1.0), Color(0.3, 0.85, 0.4), Color(0.95, 0.6, 0.15)][k % 3], Color.BLACK, 0.0, h)
	_box(Vector3(1.8, 0.1, 0.62), Vector3(0, 0.75, 0), BLUE, Color.BLACK, 0.0, h)
	var ex := 0.9 if absf(sin(yaw)) < 0.5 else 0.3
	var ez := 0.3 if absf(sin(yaw)) < 0.5 else 0.9
	_obstacle(Rect2(p.x - ex, p.z - ez, ex * 2.0, ez * 2.0), 2.1)


# ---------------------------------------------------------------- エリア3: 格納庫

## 壁の回転灯（警告灯）。光る部分の材質を集めて update() で点滅させる
func _beacon(p: Vector3, yaw: float) -> void:
	_box(Vector3(0.3, 0.3, 0.3), p + Vector3(0, -0.2, 0), Color(0.3, 0.32, 0.35)).rotation.y = yaw
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.4, 0.05, 0.02)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.2, 0.08)
	m.emission_energy_multiplier = 3.0
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.16
	mesh.bottom_radius = 0.18
	mesh.height = 0.3
	mesh.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = p + Vector3(0, 0.1, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	beacons.append(m)


## 床を這う太いケーブル（a から b へ、床すれすれに真っ直ぐ）
func _cable(a: Vector3, b: Vector3, r := 0.11, color := Color(0.06, 0.06, 0.07)) -> void:
	var d := b - a
	var c := _cyl(r, d.length(), (a + b) * 0.5 + Vector3(0, r, 0), color)
	c.rotation = Vector3(PI * 0.5, atan2(d.x, d.z), 0.0)


func _build_hangar() -> void:
	# 大扉の上の表示（格納庫側）と、壁の大きな表示
	_sign("MS-01 格納庫", Vector3(-half_width + 0.08, 9.0, -74.0), 150, Color(0.12, 0.25, 0.5), PI * 0.5).outline_size = 0
	_sign("高電圧注意\n関係者以外立入禁止", Vector3(half_width - 0.08, 7.6, -82.0), 70, Color(0.75, 0.1, 0.05), -PI * 0.5).outline_size = 0
	# メカそば屋の充電台（左。もう起動して出ていったので空っぽ）
	var cr := Vector3(-7.6, 0.0, -80.0)
	_prop("blender/lab/charging_cradle", cr, PI * 0.5, 0.0, false)
	_obstacle(Rect2(cr.x - 2.4, cr.z - 2.3, 4.6, 4.6), 5.4)
	_box(Vector3(0.06, 1.0, 3.6), Vector3(-half_width + 0.06, 6.6, -82.0), Color(0.1, 0.25, 0.5))
	_sign("メカそば屋 充電台\n充電完了・起動済み", Vector3(-half_width + 0.1, 6.6, -82.0), 44, Color(1, 1, 1), PI * 0.5)
	# 充電台から壁・モニターへ延びる太いケーブル
	for k in 3:
		var off := -0.6 + k * 0.6
		_cable(cr + Vector3(-1.2, 0, off), Vector3(-half_width + 0.3, 0, cr.z + off + 1.0), 0.1)
	_cable(cr + Vector3(0.6, 0, -2.0), Vector3(-6.0, 0, -97.0), 0.14, Color(0.08, 0.1, 0.18))
	_cable(cr + Vector3(1.0, 0, -2.0), Vector3(-5.2, 0, -97.0), 0.1, Color(0.85, 0.55, 0.05))
	_cable(Vector3(-6.0, 0, -97.0), Vector3(-3.0, 0, -98.8), 0.14, Color(0.08, 0.1, 0.18))
	# 整備用の足場: 左右の壁際の黄色いキャットウォークと階段
	for side: float in [-1.0, 1.0]:
		var cx := side * (half_width - 0.8)
		for cz: float in [-71.0, -77.0, -83.0]:
			_prop("blender/lab/catwalk", Vector3(cx, 0.0, cz), PI * 0.5, 0.0, false)
		_prop("blender/lab/catwalk_stairs", Vector3(cx, 0.0, -88.3), PI, 0.0, false)
		_obstacle(Rect2(cx - 0.75, -91.0, 1.5, 23.0), 4.6)
	# キャットウォークの上から見守る研究員
	bystanders.append({"pos": Vector3(half_width - 0.8, 3.45, -76.0), "yaw": -PI * 0.5, "anim": "addon/Idle Listening", "cfg": "lab_coat"})
	bystanders.append({"pos": Vector3(half_width - 0.8, 3.45, -78.0), "yaw": -PI * 0.5 + 0.3, "anim": "Idle_FoldArms", "cfg": "lab_vest"})
	bystanders.append({"pos": Vector3(-half_width + 0.8, 3.45, -71.5), "yaw": PI * 0.5, "anim": "Idle_TalkingPhone", "cfg": "lab_coat"})
	# 整備用の大きなロボットアーム（右手前）
	_robot_cell(Vector3(8.2, 0.0, -72.0), "factory-kit/robot-arm-b", 3.2, -PI * 0.7)
	# 警告灯（壁の回転灯）と、赤い警告の明かり
	for side: float in [-1.0, 1.0]:
		for bz: float in [-70.0, -86.0, -98.0]:
			_beacon(Vector3(side * (half_width - 0.25), 6.0, bz), 0.0)
	warn_light = OmniLight3D.new()
	warn_light.light_color = Color(1.0, 0.25, 0.1)
	warn_light.light_energy = 0.0
	warn_light.omni_range = 14.0
	warn_light.position = Vector3(0.0, 7.0, -78.0)
	add_child(warn_light)
	# 奥の壁: モニターの壁（4×3）
	var mw := Vector3(0.0, 0.0, end_z + 0.1)
	_box(Vector3(11.0, 5.4, 0.2), mw + Vector3(0, 5.1, 0.0), Color(0.08, 0.09, 0.1))
	var texts := ["MECHA SOBAYA\n起動シーケンス", "学習率\n99.8%", "ビール残量\n100%", "そば屋\n行動予測",
		"一礼角度\n15°", "目の光\nBLUE→RED", "出力\n120%", "SYSTEM\nALL GREEN",
		"ジョッキ\n認識OK", "乾杯\nモード待機", "博士チーム\n見守り中", "MS-01\nONLINE"]
	for row in 3:
		for col in 4:
			var p := mw + Vector3(-3.9 + col * 2.6, 6.85 - row * 1.65, 0.12)
			var red := (row + col) % 5 == 1
			_box(Vector3(2.45, 1.5, 0.04), p, Color(0.05, 0.12, 0.3) if not red else Color(0.3, 0.05, 0.04),
				Color(0.2, 0.5, 1.0) if not red else Color(1.0, 0.25, 0.15), 0.9)
			_sign(texts[row * 4 + col], p + Vector3(0, 0, 0.03), 40, Color(0.85, 0.95, 1.0), 0.0).outline_size = 0
	_box(Vector3(11.2, 0.6, 0.3), mw + Vector3(0, 8.1, 0.1), BLUE)
	_sign("MS-01 メカそば屋 管制モニター", mw + Vector3(0, 8.1, 0.27), 70, Color(1, 1, 1), 0.0).outline_size = 0
	# ゴール: 格納庫のビールサーバ（メカそば屋もそば屋と同じくビールを飲む）
	var g := goal_pos
	_prop("blender/lab/beer_server", g, 0.0, 0.0, false)
	_box(Vector3(3.2, 0.55, 0.08), g + Vector3(0, 2.15, 0.6), Color(0.95, 0.75, 0.2))
	_box(Vector3(0.06, 1.0, 0.06), g + Vector3(-1.4, 1.6, 0.6), Color(0.6, 0.62, 0.65), Color.BLACK, 0.0, null, 0.6)
	_box(Vector3(0.06, 1.0, 0.06), g + Vector3(1.4, 1.6, 0.6), Color(0.6, 0.62, 0.65), Color.BLACK, 0.0, null, 0.6)
	_sign("燃料補給所（ビール）", g + Vector3(0, 2.15, 0.65), 56, Color(0.25, 0.12, 0.02), 0.0).outline_size = 0
	_obstacle(Rect2(g.x - 1.6, g.z - 1.1, 3.2, 1.6), 1.6)
	_add_goal_glow(Color(1.0, 0.8, 0.4))
	# 右奥: 計算機のラック（青い点滅ランプ）と整備の作業台
	for k in 4:
		var rp := Vector3(6.6 + k * 0.9, 0.0, -98.9)
		_box(Vector3(0.8, 2.2, 1.0), rp + Vector3(0, 1.1, 0), Color(0.15, 0.16, 0.18), Color.BLACK, 0.0, null, 0.4)
		for ly in 5:
			_box(Vector3(0.6, 0.03, 0.02), rp + Vector3(0, 0.4 + ly * 0.38, 0.51), Color(0.1, 0.3, 0.8), Color(0.3, 0.7, 1.0), 2.0)
	_obstacle(Rect2(6.1, -99.5, 3.6, 1.1), 2.2)
	_box(Vector3(2.4, 0.06, 0.9), Vector3(-8.0, 0.9, -98.6), Color(0.6, 0.62, 0.66), Color.BLACK, 0.0, null, 0.5)
	_box(Vector3(2.3, 0.85, 0.8), Vector3(-8.0, 0.43, -98.6), Color(0.15, 0.3, 0.6))
	_obstacle(Rect2(-9.3, -99.1, 2.6, 1.0), 1.0)
	# 殴ると飛ぶ: 工具カート・コーン・段ボール・フラスコの箱
	for p: Vector3 in [Vector3(-5.6, 0.0, -96.4), Vector3(9.4, 0.0, -93.2)]:
		_loose_prop("blender/lab/tool_cart", p, randf() * TAU)
	_cones([Vector3(-4.6, 0, -76.6), Vector3(-4.6, 0, -83.4), Vector3(5.6, 0, -76.8), Vector3(9.6, 0, -78.2), Vector3(-9.6, 0, -89.0), Vector3(4.0, 0, -97.2)])
	for p: Vector3 in [Vector3(-10.6, 0.0, -96.0), Vector3(-10.2, 0.0, -96.8), Vector3(-10.9, 0.0, -96.9), Vector3(10.0, 0.0, -88.6)]:
		_loose_prop("furniture-kit/cardboardBoxClosed", p, randf_range(-0.4, 0.4), 0.7)
	for p: Vector3 in [Vector3(-7.4, 0.0, -98.0), Vector3(8.8, 0.0, -96.2)]:
		_loose_prop("blender/lab/flask_crate", p, randf() * TAU)


func update(delta: float) -> void:
	# 格納庫の警告灯: 左右が交互に強くなる回転灯
	beacon_t += delta
	for i in beacons.size():
		var k := 0.1 + 0.9 * pow(maxf(0.0, sin(beacon_t * 5.0 + float(i % 2) * PI)), 3.0)
		beacons[i].emission_energy_multiplier = 6.0 * k
	if warn_light:
		warn_light.light_energy = 0.6 * (0.5 + 0.5 * sin(beacon_t * 5.0))


# ---------------------------------------------------------------- ゲート（自動ドア・格納庫の大扉）

func _build_gates() -> void:
	# ゲート1: 第一研究棟の玄関（ガラスの自動ドアが左右に開く）。上は建物の外壁
	var g1 := Node3D.new()
	g1.position = Vector3(0.0, 0.0, GATE_Z[0])
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position = Vector3(side * half_width * 0.5, 0.0, 0.0)
		g1.add_child(half)
		_box(Vector3(half_width, GLASS_H, 0.08), Vector3(0, GLASS_H * 0.5, 0), Color(0.6, 0.8, 0.92, 0.3), Color.BLACK, 0.0, half)
		_box(Vector3(half_width, 0.1, 0.14), Vector3(0, GLASS_H - 0.05, 0), Color(0.82, 0.84, 0.87), Color.BLACK, 0.0, half, 0.5)
		_box(Vector3(half_width, 0.08, 0.14), Vector3(0, 0.04, 0), Color(0.82, 0.84, 0.87), Color.BLACK, 0.0, half, 0.5)
		_box(Vector3(half_width, 0.1, 0.1), Vector3(0, 1.1, 0.02), BLUE, Color.BLACK, 0.0, half)
		for k in 3:
			_box(Vector3(0.08, GLASS_H, 0.12), Vector3(-half_width * 0.5 + 0.04 + k * (half_width - 0.08) * 0.5, GLASS_H * 0.5, 0), Color(0.82, 0.84, 0.87), Color.BLACK, 0.0, half, 0.5)
	_add_gate(g1, "slide")
	surface = "plaster"
	_box(Vector3(half_width * 2.0 + 2.0, FACADE_H - GLASS_H, 0.6), Vector3(0.0, GLASS_H + (FACADE_H - GLASS_H) * 0.5, GATE_Z[0] - 0.2), WHITE)
	surface = ""
	_box(Vector3(half_width * 2.0 + 2.0, 1.0, 0.1), Vector3(0.0, 7.4, GATE_Z[0] + 0.12), Color(0.22, 0.34, 0.46), Color.BLACK, 0.0, null, 0.6)
	_box(Vector3(half_width * 2.0 + 2.0, 0.3, 0.1), Vector3(0.0, FACADE_H - 0.3, GATE_Z[0] + 0.12), BLUE)
	# 玄関のひさし（カメラより上）
	_box(Vector3(12.0, 0.25, 3.0), Vector3(0.0, 5.7, GATE_Z[0] + 1.4), WHITE)
	_box(Vector3(12.02, 0.06, 3.02), Vector3(0.0, 5.56, GATE_Z[0] + 1.4), Color(0.3, 0.7, 1.0), Color(0.3, 0.7, 1.0), 2.0)
	_sign("第一研究棟　実験室 →", Vector3(0.0, 6.4, GATE_Z[0] + 0.2), 80, Color(0.12, 0.25, 0.5), 0.0).outline_size = 0
	_sign("見学の方は、そのままお進みください", Vector3(0.0, 4.2, GATE_Z[0] + 0.1), 40, Color(0.12, 0.25, 0.5), 0.0).outline_size = 0
	# ゲート2: 格納庫の大扉（上へ開く）。上は格納庫の高い壁
	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(half_width * 2.0, DOOR_H, 0.3)
	var sm := ShaderMaterial.new()
	sm.shader = _shader(HANGAR_DOOR_SHADER)
	dm.material = sm
	door.mesh = dm
	door.position = Vector3(0.0, DOOR_H * 0.5, GATE_Z[1] + 0.2)
	_add_gate(door, "up")
	surface = "metal"
	_box(Vector3(half_width * 2.0 + 2.0, CEIL_HANGAR - CEIL_LAB, 0.4), Vector3(0.0, CEIL_LAB + (CEIL_HANGAR - CEIL_LAB) * 0.5, GATE_Z[1] - 0.2), Color(0.62, 0.66, 0.72))
	surface = ""
	_box(Vector3(half_width * 2.0 + 2.0, 0.5, 0.3), Vector3(0.0, CEIL_LAB - 0.25, GATE_Z[1] + 0.55), Color(0.3, 0.32, 0.36))
	_sign("格納庫 HANGAR ― 関係者以外立入禁止", Vector3(0.0, 5.0, GATE_Z[1] + 0.4), 70, Color(0.1, 0.1, 0.12), 0.0).outline_size = 0
	# 格納庫側から見た大扉の上: 表示と警告灯
	_box(Vector3(6.0, 0.8, 0.1), Vector3(0.0, 8.0, GATE_Z[1] - 0.45), Color(0.1, 0.25, 0.5))
	_sign("← 実験室", Vector3(0.0, 8.0, GATE_Z[1] - 0.52), 70, Color(1, 1, 1), PI)
