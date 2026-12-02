extends "res://stage_base.gd"
## ステージ9: 東京駅 社員旅行。
## 丸の内 駅前（赤レンガの駅舎・タクシー乗り場）→ 駅舎の入口 → 構内コンコース（発車案内・駅弁屋・売店）
## → 改札 → 新幹線ホーム（停車中の新幹線。車内販売のワゴンにビールを届けてゴール）。
## 鉄道会社・実在の車両のロゴや塗装は出さない（新幹線は「白い車体に青い帯の、先の長い高速鉄道」）。列車名は架空の「まどぎわ号」。

const FLOOR_SHADER := """
shader_type spatial;
//FLOOR_SAMPLERS
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 w = world_pos.xz;
	float ax = abs(w.x);
	vec3 col;
	vec3 arm;
	vec3 nm;
	float rough;
	if (w.y > -30.5) {
		// 駅前広場: 敷石（a）。6m ごとに明るい御影石の帯
		vec2 uv = w / 3.0;
		vec3 d = texture(a_diff, uv).rgb;
		col = mix(d, vec3(dot(d, vec3(0.333))), 0.55) * vec3(1.18, 1.12, 1.05);
		arm = texture(a_arm, uv).rgb;
		nm = texture(a_nor, uv).rgb;
		rough = arm.g;
		if (abs(fract(w.y / 6.0) - 0.5) < 0.05 && ax < 8.4) col = vec3(0.78, 0.76, 0.72) * (0.8 + arm.r * 0.3);
		if (w.x > 8.6 && w.y < 2.0) {
			// タクシーの乗り入れ（アスファルト色に沈め、白い区画線）
			col = vec3(0.24, 0.24, 0.25) * (0.75 + arm.r * 0.4);
			rough = 0.85;
			float paint = step(abs(w.x - 8.75), 0.07) + step(abs(w.x - 12.4), 0.07);
			paint = max(paint, step(fract((w.y - 1.0) / 6.5), 0.012) * step(9.0, w.x));
			col = mix(col, vec3(0.9), clamp(paint, 0.0, 1.0));
		}
		if (ax < 8.4 && ax > 7.9 && w.y < 4.0) col = vec3(0.95, 0.78, 0.15) * (0.7 + arm.r * 0.4);   // 点字ブロック
	} else if (w.y > -66.0) {
		// 構内コンコース: 大理石（b）を大判の市松に。磨いてあるので映り込む
		vec2 uv = w / 3.0;
		vec3 d = texture(b_diff, uv).rgb;
		arm = texture(b_arm, uv).rgb;
		nm = mix(texture(b_nor, uv).rgb, vec3(0.5, 0.5, 1.0), 0.5);
		float lum = dot(d, vec3(0.299, 0.587, 0.114));
		vec2 c = floor(w / 3.0);
		float checker = mod(c.x + c.y, 2.0);
		col = mix(vec3(0.86, 0.84, 0.8), vec3(0.7, 0.68, 0.64), checker) * (0.75 + lum * 0.5);
		vec2 f = fract(w / 3.0);
		col -= step(0.993, max(f.x, f.y)) * 0.1;
		// 改札へ向かう誘導の点字ブロック（中央）
		if (abs(w.x) < 0.3 && w.y < -38.0) col = vec3(0.95, 0.78, 0.15) * (0.7 + arm.r * 0.4);
		rough = 0.12 + arm.g * 0.15;
	} else {
		// 新幹線ホーム: コンクリート（c）。端に黄色の点字ブロックと白い縁、その外は線路（バラストと枕木）
		vec2 uv = w / 3.0;
		// テクスチャの色は使わず明暗だけ借りて、明るい灰色のホームにする
		float lum = dot(texture(c_diff, uv).rgb, vec3(0.299, 0.587, 0.114));
		col = vec3(0.6, 0.61, 0.6) * clamp(0.55 + lum * 0.9, 0.6, 1.25);
		col -= step(0.992, fract(w.y / 2.0)) * 0.08;   // 目地
		arm = texture(c_arm, uv).rgb;
		nm = texture(c_nor, uv).rgb;
		rough = arm.g;
		if (ax > 11.45 && ax < 11.95) {
			// 点字ブロック（線状の突起）
			col = vec3(0.98, 0.8, 0.12) * (0.8 + 0.2 * step(0.5, fract(w.y / 0.1)));
			rough = 0.6;
		}
		if (ax > 12.6 && ax < 13.0) col = vec3(0.88, 0.88, 0.86) * (0.8 + arm.r * 0.3);   // ホームの縁
		if (ax >= 13.0) {
			// 線路: バラスト（砕石）と枕木
			float g = noise(w * 9.0) * 0.6 + noise(w * 23.0) * 0.4;
			col = vec3(0.3, 0.29, 0.27) * (0.55 + g * 0.8);
			if (fract(w.y / 0.62) < 0.32 && abs(ax - 14.7) < 1.25) col = vec3(0.55, 0.54, 0.52) * (0.8 + g * 0.3);
			nm = vec3(0.5, 0.5, 1.0);
			rough = 0.95;
		}
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	AO = arm.r;
	NORMAL_MAP = nm;
}
"""

const GATE_Z := [-30.0, -66.0]
const CEILING := 9.0          # コンコースの天井
const ROOF_H := 6.2           # ホームの屋根
const DOOR_H := 6.0           # 駅舎の入口（ゲート）の高さ
const TRAIN_X := 14.69        # 停車中の新幹線の中心（車体の側面が x = 13.0）
const RAIL_Y := -1.0          # レール面（ホームより1m 下）

## 発車案内の「まもなく発車」の点滅
var blink_labels: Array[Label3D] = []
var blink_t := 0.0


func _init() -> void:
	stage_title = "東京駅 社員旅行"
	stage_tagline = "窓際族の社員旅行。新幹線の発車まであと少しなのに、鉄道警察隊が立ちはだかる！\n丸の内の駅前から新幹線ホームまで駆け抜けろ！"
	half_width = 13.0
	start_z = 8.0
	end_z = -100.0
	goal_pos = Vector3(10.9, 0.0, -91.9)
	zones = [
		{"name": "丸の内 駅前", "z_far": -30.0, "z_near": 8.0, "mix": {"police": 0.5, "rail": 0.5}, "captain": "rail_lead", "captain_at": 15},
		{"name": "構内コンコース", "z_far": -66.0, "z_near": -30.0, "mix": {"rail": 0.8, "police": 0.2}, "captain": "koban", "captain_at": 22},
		{"name": "新幹線ホーム", "z_far": -100.0, "z_near": -66.0, "mix": {"rail": 0.7, "police": 0.3}, "captain": "rail_chief", "captain_at": 0},
	]
	start_line = "社員旅行です！"
	goal_objective = "車内販売のワゴンにビールを届けろ！（ワゴンで F 長押し）"
	goal_banner = "鉄道警察隊長 撃破！"
	goal_line = "発車に間に合いました！"
	gate_open_text = "改札が開いた！ 奥へ進め"
	win_banner = "社員旅行、出発！"
	win_result = "まどぎわ号に乗車成功"
	views = [
		[Vector3(2.0, 4.0, 7.0), Vector3(0.0, 4.0, -30.0)],          # 1: 駅前広場と赤レンガの駅舎
		[Vector3(0.0, 4.5, -33.0), Vector3(0.0, 2.5, -56.0)],        # 2: コンコース
		[Vector3(-3.0, 3.6, -67.5), Vector3(4.0, 1.5, -100.0)],       # 3: 新幹線ホーム
		[Vector3(-4.0, 2.4, -64.0), Vector3(13.0, 1.6, -70.0)],       # 4: 新幹線の先頭（ノーズ）
		[Vector3(6.0, 2.2, -86.0), Vector3(11.5, 1.0, -92.5)],        # 5: ゴールの車内販売ワゴン
		[Vector3(4.0, 2.6, -40.0), Vector3(-12.0, 2.0, -40.0)],       # 6: 駅弁屋と売店
		[Vector3(-2.0, 2.4, -14.0), Vector3(11.0, 1.2, -8.0)],        # 7: タクシー乗り場
		[Vector3(0.0, 2.0, -25.0), Vector3(0.0, 5.0, -31.0)],         # 8: 駅舎の入口（ゲート）
		[Vector3(3.0, 2.2, -60.0), Vector3(0.0, 1.0, -66.5)],         # 9: 改札（ゲート）
	]


func update(delta: float) -> void:
	blink_t += delta
	var on := fmod(blink_t, 1.2) < 0.75
	for l in blink_labels:
		l.visible = on


func _build_stage() -> void:
	# 朝: 低い朝日が赤レンガの駅舎の正面を照らす。コンコースの大理石とホームの床は少し映り込む（SSR）
	_build_environment({"top": Color(0.33, 0.56, 0.9), "horizon": Color(0.95, 0.88, 0.8), "clouds": 0.3,
		"sun_rot": Vector3(-32.0, 25.0, 0.0), "sun_color": Color(1.0, 0.9, 0.76), "sun_energy": 2.0, "ambient": 0.75, "ambient_color": Color(0.85, 0.9, 1.0),
		"fog": 0.0012, "fog_color": Color(0.9, 0.88, 0.85), "ssr": true, "exposure": 1.05})
	_build_floor(FLOOR_SHADER, 4.0, {"a": "rectangular_paving", "b": "marble_tiles", "c": "concrete_floor_painted"})
	_build_ground()
	_build_plaza()
	_build_station_building()
	_build_concourse()
	_build_platform()
	_build_train()
	_build_gates()
	_build_skyline()


# ---------------------------------------------------------------- 地面・遠景

## 床（ステージの幅＋2m）の外側の地面。広場の外は敷石、ホームの外は線路と向かいのホーム
func _build_ground() -> void:
	_box(Vector3(260.0, 0.1, 320.0), Vector3(0.0, -0.08, -40.0), Color(0.56, 0.55, 0.52))
	# 向かいの線路（ホームの左）。バラストの帯とレール・枕木
	_box(Vector3(4.2, 0.1, 110.0), Vector3(-17.1, -0.04, -120.0), Color(0.22, 0.21, 0.2))
	_box(Vector3(4.0, 0.1, 110.0), Vector3(16.9, -0.04, -120.0), Color(0.22, 0.21, 0.2))
	for side: float in [-1.0, 1.0]:
		var xc := side * TRAIN_X
		for dx: float in [-0.72, 0.72]:
			var rail := _box(Vector3(0.08, 0.12, 110.0), Vector3(xc + dx, 0.03, -120.0), Color(0.42, 0.4, 0.38), Color.BLACK, 0.0, null, 0.8)
			rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 向かいのホーム（左。白い縁と黄色の点字ブロック、屋根と柱）
	var op := Vector3(-22.5, 0.0, -100.0)
	_box(Vector3(6.6, 0.12, 90.0), op + Vector3(0, 0.0, 0), Color(0.62, 0.62, 0.6))
	_box(Vector3(0.4, 0.13, 90.0), op + Vector3(3.1, 0.0, 0), Color(0.88, 0.88, 0.86))
	_box(Vector3(0.45, 0.14, 90.0), op + Vector3(2.4, 0.0, 0), Color(0.95, 0.78, 0.15))
	_box(Vector3(7.5, 0.25, 90.0), op + Vector3(0, ROOF_H, 0), Color(0.82, 0.83, 0.84))
	var z := -60.0
	while z > -144.0:
		_cyl(0.18, ROOF_H, op + Vector3(0, ROOF_H * 0.5, z - op.z), Color(0.75, 0.76, 0.78), 0.6)
		z -= 12.0


## 丸の内・八重洲の高層ビル（Blender 製。麻布十番ステージと同じ）
func _build_skyline() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9090
	var names := ["tower_glass", "tower_office", "tower_office", "tower_glass", "tower_mansion"]
	for side: float in [-1.0, 1.0]:
		var z := start_z + 30.0
		while z > -150.0:
			# 駅舎の横（塔のある辺り）は低いまま空けて、ドーム屋根が空を背に見えるようにする
			if z < -22.0 and z > -46.0:
				z -= 8.0
				continue
			var x := side * rng.randf_range(34.0, 46.0)
			if z < -60.0 and side < 0.0:
				x = -rng.randf_range(40.0, 52.0)   # 向かいのホームの奥
			_prop("blender/azabu/" + names[rng.randi() % names.size()], Vector3(x, 0.0, z), -side * PI * 0.5, 0.0, false, rng.randf_range(40.0, 70.0))
			z -= rng.randf_range(18.0, 26.0)
	# 入口側（そば屋の後ろ）の丸の内のオフィス街
	for k in 4:
		_prop("blender/azabu/" + names[k % names.size()], Vector3(-36.0 + k * 24.0, 0.0, start_z + rng.randf_range(40.0, 55.0)), PI, 0.0, false, rng.randf_range(45.0, 70.0))
	# 駅の向こう（八重洲側）の高層ビル。駅舎の屋根越しに見える
	for k in 5:
		_prop("blender/azabu/" + names[(k + 2) % names.size()], Vector3(-50.0 + k * 25.0, 0.0, -150.0 - rng.randf_range(0.0, 40.0)), 0.0, 0.0, false, rng.randf_range(55.0, 85.0))


# ---------------------------------------------------------------- エリア1: 丸の内 駅前

func _build_plaza() -> void:
	# 両脇の植え込み（低い生け垣とケヤキの並木）。エリアの左右の端
	for side: float in [-1.0, 1.0]:
		_box(Vector3(1.2, 0.9, 38.0), Vector3(side * 13.9, 0.45, -11.0), Color(0.16, 0.34, 0.14))
		_box(Vector3(1.4, 0.3, 38.2), Vector3(side * 13.9, 0.15, -11.0), Color(0.62, 0.6, 0.56))
		var z := 5.0
		while z > -28.0:
			_prop("blender/azabu/zelkova_tree", Vector3(side * 14.6, 0.0, z), randf() * TAU, 0.0, false, 8.5)
			z -= 8.0
	# 街灯（朝なので消えている。Blender 製の腕付き。腕を広場の側へ）
	for p: Vector3 in [Vector3(-12.3, 0, -2.0), Vector3(-12.3, 0, -17.0), Vector3(12.9, 0, 2.5), Vector3(8.2, 0, -26.0)]:
		var side := signf(p.x)
		_prop("blender/azabu/street_lamp", p + Vector3(-side * 0.535, 0, 0), 0.0 if side > 0.0 else PI, 0.0, false)
		_obstacle(Rect2(p.x - 0.15, p.z - 0.15, 0.3, 0.3), 5.6)
	_build_taxi_stand()
	# 左: 植え込み（紫陽花の鉢）とベンチ、旅行客の集合場所
	for p: Vector3 in [Vector3(-10.2, 0, -8.0), Vector3(-10.2, 0, -22.0)]:
		_planter(p, Vector3(1.6, 0.6, 3.0))
	_bench(Vector3(-11.4, 0.0, -14.5), PI * 0.5)
	bystanders.append({"pos": Vector3(-11.4, 0.0, -14.0), "yaw": PI * 0.5, "anim": "Sitting_Idle", "cfg": "traveler_a"})
	# 「窓際族 社員旅行 ご一行様」の幟（スタート地点の左前）
	var fl := Vector3(-7.6, 0.0, 1.0)
	for dx: float in [-0.9, 0.9]:
		_cyl(0.03, 2.6, fl + Vector3(dx, 1.3, 0), Color(0.75, 0.76, 0.78), 0.8)
	var cloth := _box(Vector3(1.8, 0.75, 0.03), fl + Vector3(0, 2.15, 0), Color(0.95, 0.94, 0.9))
	cloth.rotation.y = 0.35
	_sign("窓際族 社員旅行\nご一行様", fl + Vector3(0.008, 2.15, 0.03), 48, Color(0.75, 0.1, 0.08), 0.35).outline_size = 0
	_obstacle(Rect2(fl.x - 1.0, fl.z - 0.3, 2.0, 0.6), 2.5)
	# 集合している旅行客（スーツケースを横に置いている。殴るとスーツケースは飛ぶ）
	bystanders.append({"pos": Vector3(-9.8, 0, 2.6), "yaw": 0.6, "anim": "Idle_Talking", "cfg": "traveler_b"})
	bystanders.append({"pos": Vector3(-8.6, 0, 3.8), "yaw": PI + 0.4, "anim": "addon/Idle Listening", "cfg": "traveler_a"})
	_obstacle(Rect2(-10.4, 2.0, 2.4, 2.4), 1.8)
	_loose_prop("blender/station/suitcase_red", Vector3(-10.6, 0, 3.5), 0.4)
	_loose_prop("blender/station/suitcase_navy", Vector3(-7.7, 0, 3.2), -0.3)
	# 散らばるスーツケース・コーン・ゴミ箱・案内の A 型看板（殴ると飛ぶ）
	_loose_prop("blender/station/suitcase_silver", Vector3(-6.0, 0, -12.0), 1.1)
	_loose_prop("blender/station/suitcase_red", Vector3(5.8, 0, -19.5), -0.6)
	_loose_prop("blender/station/recycle_bin", Vector3(-12.2, 0, -4.0), PI * 0.5)
	_loose_prop("blender/station/recycle_bin", Vector3(7.6, 0, -27.6), 0.0)
	_aframe(Vector3(-5.5, 0, -27.0), 0.2, "社員旅行の方\n← 新幹線のりば")
	_aframe(Vector3(5.0, 0, -2.0), -0.3, "タクシーのりば →")
	_cones([Vector3(-3.0, 0, -28.4), Vector3(3.0, 0, -28.4), Vector3(-1.0, 0, -28.6), Vector3(1.0, 0, -28.6)])


## タクシー乗り場（右）: 並んで客待ちするタクシー・乗り場の標識・待つ旅行客
func _build_taxi_stand() -> void:
	for k in 3:
		var tz := -4.5 - k * 6.5
		var taxi := _prop("tripo/azabu/taxi", Vector3(10.6, 0.0, tz), PI, 4.7)   # Tripo 製（全長4.7m）
		_glow_part(taxi, Vector3(-0.09, 0.372, -0.17), Vector3(0.09, 0.42, -0.055), Color(1.0, 0.9, 0.7), 1.6, 2.0)
	# 標識（柱と、黄色の地に黒い文字の板）
	var sp := Vector3(8.4, 0.0, 0.6)
	_cyl(0.05, 2.8, sp + Vector3(0, 1.4, 0), Color(0.6, 0.62, 0.64), 0.8)
	_box(Vector3(1.4, 0.5, 0.06), sp + Vector3(0, 2.6, 0), Color(0.98, 0.82, 0.12))
	_sign("タクシーのりば", sp + Vector3(0, 2.6, 0.04), 40, Color(0.08, 0.08, 0.08), 0.0).outline_size = 0
	_sign("タクシーのりば", sp + Vector3(0, 2.6, -0.04), 40, Color(0.08, 0.08, 0.08), PI).outline_size = 0
	_obstacle(Rect2(sp.x - 0.15, sp.z - 0.15, 0.3, 0.3), 2.8)
	# 待つ人の列を区切る柵（ポールとベルト）
	for k in 4:
		var pz := -0.4 - k * 1.6
		_cyl(0.04, 0.95, Vector3(8.4, 0.48, pz), Color(0.7, 0.72, 0.74), 0.8)
		if k > 0:
			_box(Vector3(0.03, 0.06, 1.6), Vector3(8.4, 0.88, pz + 0.8), Color(0.15, 0.25, 0.6))
	_obstacle(Rect2(8.25, -5.4, 0.3, 5.2), 1.0)
	bystanders.append({"pos": Vector3(9.3, 0, 0.4), "yaw": PI, "anim": "Idle_TalkingPhone", "cfg": "traveler_b"})
	bystanders.append({"pos": Vector3(9.3, 0, -0.9), "yaw": PI, "anim": "addon/Idle_Subtle", "cfg": "commuter_a"})
	_obstacle(Rect2(8.8, -1.4, 1.0, 2.3), 1.8)
	_loose_prop("blender/station/suitcase_navy", Vector3(10.2, 0, 0.0), 0.2)
	_cones([Vector3(9.6, 0, -23.5), Vector3(11.6, 0, -23.5)])


# ---------------------------------------------------------------- 赤レンガの駅舎（エリア1の奥。入口がゲート）

func _build_station_building() -> void:
	var fz := -30.9   # 正面の壁の中心
	surface = "brick"
	# 左右の翼（ステージの外まで伸びる）と、入口の上の壁
	for side: float in [-1.0, 1.0]:
		_box(Vector3(36.0, 13.0, 1.4), Vector3(side * (13.0 + 18.0), 6.5, fz), Color(1, 1, 1))
	_box(Vector3(26.0, 13.0 - DOOR_H, 1.4), Vector3(0.0, DOOR_H + (13.0 - DOOR_H) * 0.5, fz), Color(1, 1, 1))
	# 中央の張り出し（入口の上の切妻）
	_box(Vector3(12.0, 4.0, 1.8), Vector3(0.0, 15.0, fz - 0.2), Color(1, 1, 1))
	surface = ""
	# 白い石の帯・軒・切妻の三角屋根
	var stone := Color(0.88, 0.86, 0.8)
	for y: float in [DOOR_H + 0.2, 9.6, 12.8]:
		_box(Vector3(98.0, 0.35, 1.6), Vector3(0.0, y, fz + 0.1), stone)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(36.0, 0.8, 1.6), Vector3(side * 31.0, 0.4, fz + 0.1), stone)   # 腰の石張り（入口の外だけ）
	_box(Vector3(12.6, 0.4, 2.2), Vector3(0.0, 17.1, fz - 0.2), stone)
	# 切妻の三角屋根: 45度回した箱を、縦につぶした親に入れる
	var gable := Node3D.new()
	gable.position = Vector3(0.0, 17.2, fz - 0.25)
	gable.scale = Vector3(1.0, 0.36, 1.0)
	add_child(gable)
	_box(Vector3(9.0, 9.0, 1.9), Vector3.ZERO, Color(0.22, 0.25, 0.27), Color.BLACK, 0.0, gable).rotation.z = PI * 0.25
	# 窓の列（2階・3階）。白い石の窓枠
	var x := -48.0
	while x <= 48.0:
		for y: float in [8.0, 11.2]:
			if absf(x) < 6.6 and y > 10.0:
				continue   # 中央の時計の下は窓を空ける
			_box(Vector3(1.4, 2.0, 0.1), Vector3(x, y, fz + 0.72), Color(0.86, 0.85, 0.8))
			_box(Vector3(1.0, 1.65, 0.1), Vector3(x, y, fz + 0.76), Color(0.09, 0.11, 0.14), Color.BLACK, 0.0, null, 0.4)
		if absf(x) > 13.5:
			# 1階の窓（入口の外の翼だけ）
			_box(Vector3(1.4, 2.4, 0.1), Vector3(x, 3.0, fz + 0.72), Color(0.86, 0.85, 0.8))
			_box(Vector3(1.0, 2.1, 0.1), Vector3(x, 3.0, fz + 0.76), Color(0.09, 0.11, 0.14), Color.BLACK, 0.0, null, 0.4)
		x += 3.2
	# 時計と駅名
	_cyl(1.1, 0.15, Vector3(0.0, 15.2, fz + 0.75), Color(0.96, 0.95, 0.9)).rotation.x = PI * 0.5
	for k in 2:
		var hand := _box(Vector3(0.08, 0.8 - k * 0.25, 0.04), Vector3(0.0, 15.2, fz + 0.85), Color(0.08, 0.08, 0.08))
		hand.rotation.z = [0.5, -2.2][k]
		hand.position += Vector3(-sin(hand.rotation.z), cos(hand.rotation.z), 0.0) * (0.4 - k * 0.12)
	_box(Vector3(9.0, 1.1, 0.12), Vector3(0.0, DOOR_H + 1.25, fz + 0.76), Color(0.1, 0.12, 0.18))
	_sign("東京駅　丸の内中央口", Vector3(0.0, DOOR_H + 1.25, fz + 0.84), 90, Color(1.0, 0.97, 0.88), 0.0).outline_size = 0
	# ドーム屋根の塔（Blender 製・高さ約25m）を左右の端に
	for side: float in [-1.0, 1.0]:
		_prop("blender/station/station_tower", Vector3(side * 19.0, 0.0, fz - 2.6), 0.0, 0.0, false)
	# 正面の入口の脇の植え込み（壁際）
	for side: float in [-1.0, 1.0]:
		_prop("blender/office/potted_palm", Vector3(side * 12.2, 0.0, -29.0), randf() * TAU, 0.0, false)
		_obstacle(Rect2(side * 12.2 - 0.4, -29.4, 0.8, 0.8), 2.0)


# ---------------------------------------------------------------- エリア2: 構内コンコース

func _build_concourse() -> void:
	var z0 := -31.6
	var z1 := -66.0
	var length := z0 - z1
	var mid := (z0 + z1) * 0.5
	# 壁と天井（天井が日差しを遮るので、中は照明で明るくする）
	surface = "plaster"
	for side: float in [-1.0, 1.0]:
		_box(Vector3(1.0, CEILING, length), Vector3(side * (half_width + 0.5), CEILING * 0.5, mid), Color(0.92, 0.9, 0.86))
		_box(Vector3(0.08, 0.2, length), Vector3(side * (half_width - 0.02), 0.1, mid), Color(0.45, 0.42, 0.38))
	surface = ""
	_box(Vector3(half_width * 2.0 + 2.0, 0.3, length), Vector3(0.0, CEILING + 0.15, mid), Color(0.93, 0.93, 0.92))
	# 天井の格子梁と照明パネル
	var z := z0 - 2.0
	while z > z1 + 1.0:
		_box(Vector3(half_width * 2.0, 0.5, 0.35), Vector3(0.0, CEILING - 0.25, z), Color(0.8, 0.8, 0.78))
		for lx: float in [-8.0, -2.7, 2.7, 8.0]:
			var panel := _box(Vector3(3.0, 0.05, 1.6), Vector3(lx, CEILING - 0.03, z - 2.0), Color(1, 1, 1), Color(1.0, 0.98, 0.92), 1.5)
			panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		z -= 4.5
	for lz: float in [-37.0, -48.5, -60.0]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.96, 0.9)
		lamp.light_energy = 1.8
		lamp.omni_range = 17.0
		lamp.omni_attenuation = 0.7
		lamp.position = Vector3(0.0, CEILING - 1.0, lz)
		add_child(lamp)
	# 柱の列（石張りの角柱。戦う中央を空けて左右に）
	for side: float in [-1.0, 1.0]:
		for cz: float in [-38.0, -47.5, -57.0]:
			_box(Vector3(0.9, CEILING, 0.9), Vector3(side * 7.6, CEILING * 0.5, cz), Color(0.84, 0.82, 0.78))
			_box(Vector3(1.0, 0.25, 1.0), Vector3(side * 7.6, 0.12, cz), Color(0.45, 0.43, 0.4))
			_obstacle(Rect2(side * 7.6 - 0.5, cz - 0.5, 1.0, 1.0), CEILING)
	# 発車案内の電光掲示板（天井から吊る。オレンジの光る文字。列車名は架空の「まどぎわ号」）
	_departure_board(Vector3(0.0, 6.6, -40.0), [
		["まどぎわ号　 1号", "新大阪", " 8:03", "18"],
		["まどぎわ号　 3号", "博　多", " 8:21", "19"],
		["ひるやすみ号 5号", "名古屋", " 8:30", "18"],
	])
	_departure_board(Vector3(0.0, 6.6, -55.0), [
		["まどぎわ号　 1号", "新大阪", " 8:03", "18"],
		["ていじあがり号 7号", "京　都", " 8:42", "17"],
		["まどぎわ号　 9号", "岡　山", " 8:50", "19"],
	])
	# 左の壁際: 駅弁屋と売店
	_shop("blender/station/ekiben_shop", Vector3(-11.8, 0.0, -36.0), PI * 0.5, "駅弁", Color(0.55, 0.1, 0.08))
	bystanders.append({"pos": Vector3(-11.95, 0, -36.0), "yaw": PI * 0.5, "anim": "addon/Idle_Subtle", "cfg": "vendor"})
	_shop("blender/station/kiosk", Vector3(-11.8, 0.0, -45.0), PI * 0.5, "売店", Color(0.1, 0.45, 0.25))
	bystanders.append({"pos": Vector3(-11.95, 0, -45.0), "yaw": PI * 0.5, "anim": "addon/Idle_Subtle", "cfg": "vendor"})
	# 駅弁を選ぶ旅行客
	bystanders.append({"pos": Vector3(-10.0, 0, -35.2), "yaw": -PI * 0.5, "anim": "addon/Idle Listening", "cfg": "traveler_a"})
	_obstacle(Rect2(-10.5, -35.7, 1.0, 1.0), 1.8)
	# 駅弁の箱の山・A 型看板（殴ると飛ぶ）
	for p: Vector3 in [Vector3(-9.8, 0, -38.0), Vector3(-9.6, 0, -33.4)]:
		_loose_prop("blender/station/ekiben_stack", p, randf_range(-0.3, 0.3) + PI * 0.5)
	_aframe(Vector3(-9.4, 0, -41.0), 1.2, "名物 駅弁\nそば屋も\nおすすめ")
	# 右の壁際: おみやげ屋・コインロッカー
	_shop("blender/station/ekiben_shop", Vector3(11.8, 0.0, -36.5), -PI * 0.5, "東京みやげ", Color(0.15, 0.2, 0.45))
	bystanders.append({"pos": Vector3(11.95, 0, -36.5), "yaw": -PI * 0.5, "anim": "addon/Idle_Subtle", "cfg": "vendor"})
	_lockers(Vector3(12.5, 0.0, -51.5))
	bystanders.append({"pos": Vector3(11.2, 0, -50.4), "yaw": -PI * 0.5, "anim": "Idle_TalkingPhone", "cfg": "traveler_b"})
	_obstacle(Rect2(10.7, -50.9, 1.0, 1.0), 1.8)
	_loose_prop("blender/station/suitcase_silver", Vector3(10.9, 0, -51.6), 0.2)
	# ベンチ（柱の外側。壁に背を向けて座る）
	_bench(Vector3(-11.6, 0.0, -52.5), PI * 0.5)
	bystanders.append({"pos": Vector3(-11.6, 0.0, -52.0), "yaw": PI * 0.5, "anim": "Sitting_Talking", "cfg": "traveler_b"})
	bystanders.append({"pos": Vector3(-11.6, 0.0, -53.2), "yaw": PI * 0.5, "anim": "Sitting_Idle", "cfg": "traveler_a"})
	_bench(Vector3(11.6, 0.0, -58.5), -PI * 0.5)
	bystanders.append({"pos": Vector3(11.6, 0.0, -58.0), "yaw": -PI * 0.5, "anim": "Sitting_Idle", "cfg": "office_b"})
	# 観葉植物・ゴミ箱・スーツケース・清掃中のコーン（殴ると飛ぶ）
	for p: Vector3 in [Vector3(-12.3, 0, -32.6), Vector3(12.3, 0, -32.6), Vector3(-12.3, 0, -64.6), Vector3(12.3, 0, -64.6)]:
		_loose_prop("blender/office/potted_palm", p, randf() * TAU)
	_loose_prop("blender/station/recycle_bin", Vector3(-12.4, 0, -56.0), PI * 0.5)
	_loose_prop("blender/station/recycle_bin", Vector3(12.4, 0, -44.0), -PI * 0.5)
	_loose_prop("blender/station/suitcase_red", Vector3(-6.4, 0, -60.5), 0.7)
	_loose_prop("blender/station/suitcase_navy", Vector3(5.9, 0, -43.0), -1.2)
	_cones([Vector3(4.6, 0, -50.0), Vector3(5.6, 0, -50.8)])


## 発車案内の電光掲示板。rows: [列車名, 行き先, 時刻, 番線]
func _departure_board(c: Vector3, rows: Array) -> void:
	_box(Vector3(10.0, 2.7, 0.35), c, Color(0.08, 0.08, 0.09), Color.BLACK, 0.0, null, 0.4)
	_box(Vector3(10.2, 0.08, 0.4), c + Vector3(0, 1.38, 0), Color(0.65, 0.66, 0.68), Color.BLACK, 0.0, null, 0.8)
	for dx: float in [-4.0, 4.0]:
		_box(Vector3(0.06, CEILING - c.y - 1.35, 0.06), Vector3(c.x + dx, (CEILING + c.y + 1.35) * 0.5, c.z), Color(0.6, 0.6, 0.62), Color.BLACK, 0.0, null, 0.8)
	var face := c.z + 0.18
	var orange := Color(1.0, 0.55, 0.12)
	var cols := [-2.8, 0.6, 2.4, 4.1]
	var heads := ["新幹線　列車名", "行先", "発車", "番線"]
	for k in 4:
		_sign(heads[k], Vector3(c.x + cols[k], c.y + 1.0, face), 32, Color(1, 1, 1), 0.0).outline_size = 0
	for i in rows.size():
		var r: Array = rows[i]
		var y := c.y + 0.4 - i * 0.6
		for k in 4:
			var l := _sign(r[k], Vector3(c.x + cols[k], y, face), 52, orange, 0.0)
			l.outline_size = 0
			l.modulate = orange * 1.6   # 光って見えるよう明るく
	# 板の下の帯: 「まもなく発車します」が点滅する
	_box(Vector3(5.0, 0.45, 0.3), c + Vector3(0, -1.6, 0), Color(0.08, 0.08, 0.09), Color.BLACK, 0.0, null, 0.4)
	var soon := _sign("まどぎわ号 1号　まもなく発車します", Vector3(c.x, c.y - 1.6, face - 0.02), 34, Color(1.0, 0.3, 0.2) * 1.6, 0.0)
	soon.outline_size = 0
	blink_labels.append(soon)
	# 板の裏（ホーム側から見たとき）
	_sign("まどぎわ号　発車まであと少し", Vector3(c.x, c.y, c.z - 0.18), 52, Color(1.0, 0.55, 0.12) * 1.5, PI).outline_size = 0


## 売店（Blender 製・幅3m×奥行き1.8m）。看板の帯に店名を書く。yaw は正面の向き
func _shop(path: String, p: Vector3, yaw: float, title: String, color: Color) -> void:
	_prop(path, p, yaw, 0.0, false)
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	_sign(title, p + fwd * 1.27 + Vector3(0, 2.3, 0), 64, Color(1, 1, 1), yaw)
	var ex := absf(sin(yaw)) * 0.95 + absf(cos(yaw)) * 1.55
	var ez := absf(cos(yaw)) * 0.95 + absf(sin(yaw)) * 1.55
	_obstacle(Rect2(p.x - ex, p.z - ez, ex * 2.0, ez * 2.0), 2.6)
	# 店の前の明かり
	var spot := OmniLight3D.new()
	spot.light_color = color.lerp(Color(1, 0.9, 0.75), 0.7)
	spot.light_energy = 0.8
	spot.omni_range = 4.0
	spot.position = p + fwd * 1.0 + Vector3(0, 2.0, 0)
	add_child(spot)


## コインロッカー（壁際。右の壁に背を付ける）
func _lockers(p: Vector3) -> void:
	_box(Vector3(0.9, 2.2, 5.0), p + Vector3(0, 1.1, 0), Color(0.72, 0.74, 0.78), Color.BLACK, 0.0, null, 0.5)
	for iz in 8:
		for iy in 4:
			_box(Vector3(0.04, 0.5, 0.58), p + Vector3(-0.46, 0.28 + iy * 0.53, -2.2 + iz * 0.63), Color(0.82, 0.84, 0.88), Color.BLACK, 0.0, null, 0.5)
			_box(Vector3(0.03, 0.06, 0.06), p + Vector3(-0.49, 0.42 + iy * 0.53, -2.0 + iz * 0.63), Color(0.2, 0.75, 0.35), Color(0.2, 1.0, 0.4), 0.8)
	_box(Vector3(0.1, 0.4, 2.0), p + Vector3(-0.3, 2.5, 0), Color(0.15, 0.25, 0.55))
	_sign("コインロッカー", p + Vector3(-0.36, 2.5, 0), 40, Color(1, 1, 1), -PI * 0.5).outline_size = 0
	_obstacle(Rect2(p.x - 0.45, p.z - 2.5, 0.9, 5.0), 2.2)


# ---------------------------------------------------------------- エリア3: 新幹線ホーム

func _build_platform() -> void:
	var z0 := -66.3
	var z1 := -140.0
	# 屋根（ホームの上。柱の列は左右に寄せて中央を空ける）
	_box(Vector3(30.0, 0.3, z0 - z1), Vector3(0.0, ROOF_H + 0.15, (z0 + z1) * 0.5), Color(0.86, 0.87, 0.88))
	_box(Vector3(30.4, 0.5, 0.3), Vector3(0.0, ROOF_H + 0.25, z0), Color(0.75, 0.76, 0.78))
	var z := z0 - 4.0
	while z > z1:
		_box(Vector3(26.0, 0.35, 0.25), Vector3(0.0, ROOF_H - 0.15, z), Color(0.72, 0.73, 0.75), Color.BLACK, 0.0, null, 0.5)
		for lx: float in [-5.0, 0.0, 5.0]:
			var tube := _box(Vector3(1.6, 0.06, 0.18), Vector3(lx, ROOF_H - 0.35, z - 3.0), Color(1, 1, 1), Color(1.0, 0.98, 0.94), 1.6)
			tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		z -= 6.0
	for side: float in [-1.0, 1.0]:
		var cz := -72.0
		while cz > z1:
			_cyl(0.22, ROOF_H, Vector3(side * 8.2, ROOF_H * 0.5, cz), Color(0.78, 0.79, 0.8), 0.6)
			if cz > end_z:
				_obstacle(Rect2(side * 8.2 - 0.25, cz - 0.25, 0.5, 0.5), ROOF_H)
			cz -= 11.0
	for lz: float in [-74.0, -90.0]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.97, 0.92)
		lamp.light_energy = 1.2
		lamp.omni_range = 15.0
		lamp.omni_attenuation = 0.8
		lamp.position = Vector3(0.0, ROOF_H - 1.0, lz)
		add_child(lamp)
	# ホームの左の縁: ホームドア（白い腰壁と、ガラス）。向かいの線路との境目
	var hz := -67.5
	while hz > -100.0:
		_box(Vector3(0.25, 1.3, 2.8), Vector3(-12.75, 0.65, hz - 1.5), Color(0.9, 0.9, 0.9))
		_box(Vector3(0.05, 0.4, 2.7), Vector3(-12.75, 1.5, hz - 1.5), Color(0.6, 0.75, 0.85, 0.35))
		_box(Vector3(0.27, 0.12, 2.82), Vector3(-12.75, 0.95, hz - 1.5), Color(0.1, 0.3, 0.65))
		hz -= 3.6
	# 先（奥）の柵: ここから先は関係者以外立入禁止
	_box(Vector3(26.0, 1.2, 0.1), Vector3(0.0, 0.6, end_z - 0.4), Color(0.85, 0.86, 0.87, 0.6))
	_box(Vector3(26.0, 0.08, 0.14), Vector3(0.0, 1.22, end_z - 0.4), Color(0.6, 0.62, 0.64), Color.BLACK, 0.0, null, 0.8)
	_box(Vector3(2.4, 0.5, 0.06), Vector3(-4.0, 1.0, end_z - 0.32), Color(0.95, 0.95, 0.93))
	_sign("関係者以外 立入禁止", Vector3(-4.0, 1.0, end_z - 0.28), 32, Color(0.75, 0.1, 0.08), 0.0).outline_size = 0
	# 柵の向こうにもホームが続く
	_box(Vector3(25.0, 0.1, 40.0), Vector3(0.0, -0.04, end_z - 24.0), Color(0.6, 0.6, 0.58))
	_box(Vector3(0.45, 0.11, 40.0), Vector3(11.7, -0.03, end_z - 24.0), Color(0.95, 0.78, 0.15))
	# 吊り下げの番線の案内（屋根から。左右に寄せてカメラの通り道を空ける）
	for p: Vector3 in [Vector3(-6.0, 5.1, -70.0), Vector3(6.0, 5.1, -82.0)]:
		_box(Vector3(3.6, 0.7, 0.12), p, Color(0.12, 0.2, 0.35))
		for dx: float in [-1.5, 1.5]:
			_box(Vector3(0.04, ROOF_H - p.y - 0.35, 0.04), p + Vector3(dx, (ROOF_H - p.y) * 0.5, 0), Color(0.6, 0.6, 0.62))
		_sign("18番線　まどぎわ号　新大阪行", p + Vector3(0, 0, 0.07), 34, Color(1, 1, 1), 0.0).outline_size = 0
	# 乗車位置の表示（床。号車番号）
	for k in 3:
		var bz := -73.0 - k * 8.0
		_box(Vector3(0.8, 0.01, 0.5), Vector3(10.9, 0.005, bz), Color(0.15, 0.3, 0.7))
		var l := _sign("%d号車" % (k + 1), Vector3(10.9, 0.02, bz), 34, Color(1, 1, 1), -PI * 0.5)
		l.rotation.x = -PI * 0.5
		l.outline_size = 0
	# 左の縁沿い: ホームの売店・駅弁屋とベンチ
	_shop("blender/station/kiosk", Vector3(-11.0, 0.0, -77.0), PI * 0.5, "売店", Color(0.1, 0.45, 0.25))
	bystanders.append({"pos": Vector3(-11.15, 0, -77.0), "yaw": PI * 0.5, "anim": "addon/Idle_Subtle", "cfg": "vendor"})
	_shop("blender/station/ekiben_shop", Vector3(-11.0, 0.0, -94.0), PI * 0.5, "駅弁", Color(0.55, 0.1, 0.08))
	bystanders.append({"pos": Vector3(-11.15, 0, -94.0), "yaw": PI * 0.5, "anim": "addon/Idle_Subtle", "cfg": "vendor"})
	_loose_prop("blender/station/ekiben_stack", Vector3(-9.2, 0, -96.4), PI * 0.5)
	for bz: float in [-84.0, -88.0]:
		_platform_bench(Vector3(-11.6, 0.0, bz), PI * 0.5)
	bystanders.append({"pos": Vector3(-11.6, 0.0, -83.4), "yaw": PI * 0.5, "anim": "Sitting_Idle", "cfg": "traveler_b"})
	bystanders.append({"pos": Vector3(-11.6, 0.0, -88.6), "yaw": PI * 0.5, "anim": "Sitting_Talking", "cfg": "office_a"})
	# 乗車を待つ旅行客（右の新幹線の前。整列乗車）
	bystanders.append({"pos": Vector3(10.4, 0, -73.8), "yaw": -PI * 0.5, "anim": "Idle_TalkingPhone", "cfg": "traveler_a"})
	bystanders.append({"pos": Vector3(9.4, 0, -73.8), "yaw": -PI * 0.5, "anim": "addon/Idle Listening", "cfg": "traveler_b"})
	_obstacle(Rect2(8.9, -74.3, 2.0, 1.0), 1.8)
	_loose_prop("blender/station/suitcase_silver", Vector3(10.4, 0, -72.9), 0.0)
	_loose_prop("blender/station/suitcase_red", Vector3(9.3, 0, -72.9), 0.3)
	# 殴ると飛ぶ: ゴミ箱・コーン・A 型看板・スーツケース
	_loose_prop("blender/station/recycle_bin", Vector3(-12.2, 0, -80.8), PI * 0.5)
	_loose_prop("blender/station/recycle_bin", Vector3(-12.2, 0, -98.4), PI * 0.5)
	_loose_prop("blender/station/suitcase_navy", Vector3(-5.0, 0, -86.0), 2.2)
	_aframe(Vector3(-7.2, 0, -70.5), 0.9, "まどぎわ号\n8:03 発車")
	_cones([Vector3(6.4, 0, -97.6), Vector3(7.4, 0, -98.4), Vector3(-2.0, 0, -99.2)])
	# ゴール: 新幹線の扉の前の車内販売ワゴン（ここにビールを届ける）と販売員
	var g := goal_pos
	_prop("blender/station/sales_wagon", g, -PI * 0.5, 0.0, false)
	_obstacle(Rect2(g.x - 0.3, g.z - 0.5, 0.6, 1.0), 1.1)
	bystanders.append({"pos": g + Vector3(0.9, 0, -1.0), "yaw": -PI * 0.6, "anim": "Idle_Talking", "cfg": "vendor"})
	_obstacle(Rect2(g.x + 0.4, g.z - 1.5, 1.0, 1.0), 1.8)
	_box(Vector3(1.4, 0.4, 0.06), g + Vector3(-0.6, 1.9, -0.9), Color(0.62, 0.08, 0.06)).rotation.y = 0.4
	_sign("車内販売", g + Vector3(-0.58, 1.9, -0.86), 44, Color(1, 1, 1), 0.4).outline_size = 0
	_add_goal_glow(Color(1.0, 0.85, 0.5))


## ホームのベンチ（Blender 製・青い樹脂の3人掛け）。yaw は座る人の向き
func _platform_bench(p: Vector3, yaw: float) -> void:
	_prop("blender/station/platform_bench", p, yaw, 0.0, false)
	_obstacle(Rect2(p.x - 0.35, p.z - 0.95, 0.7, 1.9), 1.0)


## 停車中の新幹線（Blender 製。先頭車のノーズを改札の側へ向け、ホームの右に沿って3両並べる）
func _build_train() -> void:
	# 車体の側面が x = 13.0（ホームの縁）に来る。レール面はホームより1m 下
	_prop("blender/station/shinkansen_head", Vector3(TRAIN_X, RAIL_Y, -68.4 - 12.6), 0.0, 0.0, false)
	for k in 2:
		_prop("blender/station/shinkansen_car", Vector3(TRAIN_X, RAIL_Y, -68.4 - 25.3 - 12.8 - k * 25.6), 0.0, 0.0, false)
	# 車体の行き先表示（側面の LED）
	for zc: float in [-80.0, -106.0]:
		_box(Vector3(0.04, 0.22, 1.0), Vector3(TRAIN_X - 1.71, 1.95 + RAIL_Y + 0.9, zc), Color(0.05, 0.05, 0.05))
		_sign("まどぎわ号 新大阪", Vector3(TRAIN_X - 1.74, 1.95 + RAIL_Y + 0.9, zc), 22, Color(1.0, 0.6, 0.15) * 1.5, -PI * 0.5).outline_size = 0


# ---------------------------------------------------------------- ゲート（駅舎の入口のガラス扉 / 改札）

func _build_gates() -> void:
	# ゲート1: 駅舎の入口のガラスの引き戸（左右に開く）
	var g1 := Node3D.new()
	g1.position = Vector3(0.0, 0.0, GATE_Z[0])
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position = Vector3(side * half_width * 0.5, 0.0, 0.0)
		g1.add_child(half)
		_box(Vector3(half_width, DOOR_H - 0.2, 0.08), Vector3(0, (DOOR_H - 0.2) * 0.5, 0), Color(0.62, 0.78, 0.88, 0.3), Color.BLACK, 0.0, half)
		for fx: float in [-half_width * 0.5, -half_width * 0.25, 0.0, half_width * 0.25, half_width * 0.5]:
			_box(Vector3(0.12, DOOR_H - 0.2, 0.14), Vector3(fx, (DOOR_H - 0.2) * 0.5, 0), Color(0.3, 0.26, 0.22), Color.BLACK, 0.0, half, 0.4)
		for fy: float in [0.06, 1.0, DOOR_H - 0.26]:
			_box(Vector3(half_width, 0.12, 0.14), Vector3(0, fy, 0), Color(0.3, 0.26, 0.22), Color.BLACK, 0.0, half, 0.4)
	_add_gate(g1, "slide")
	# ゲート2: 新幹線の改札（自動改札機の列。左右に分かれて開く）
	var g2 := Node3D.new()
	g2.position = Vector3(0.0, 0.0, GATE_Z[1])
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position = Vector3(side * half_width * 0.5, 0.0, 0.0)
		g2.add_child(half)
		for k in 7:
			var gx := -half_width * 0.5 + 0.4 + k * 1.95
			_prop("blender/station/ticket_gate", Vector3(gx, 0.0, 0.6), 0.0, 0.0, false, 0.0, half)
			# 閉じたフラップの間をふさぐ低い板（通せんぼ）
			if k < 6:
				_box(Vector3(1.7, 0.35, 0.05), Vector3(gx + 0.97, 0.7, 0.2), Color(0.95, 0.35, 0.1), Color.BLACK, 0.0, half)
	_add_gate(g2, "slide")
	# 改札の上の壁と案内（カメラの高さより上だけ）
	_box(Vector3(half_width * 2.0, 1.0, 0.12), Vector3(0.0, 5.7, GATE_Z[1] + 0.25), Color(0.12, 0.2, 0.35))
	_sign("新幹線 中央のりかえ口　まどぎわ号 18・19番線", Vector3(0.0, 5.7, GATE_Z[1] + 0.33), 64, Color(1, 1, 1), 0.0).outline_size = 0
	_box(Vector3(half_width * 2.0, CEILING - 5.2, 0.3), Vector3(0.0, 5.2 + (CEILING - 5.2) * 0.5, GATE_Z[1] + 0.05), Color(0.9, 0.89, 0.86))


# ---------------------------------------------------------------- 小物

## 案内の A 型看板（Blender 製の段ボール色の板。殴ると飛ぶ）。文字は手前の面に
func _aframe(p: Vector3, yaw: float, text: String) -> void:
	var h := _loose_prop("blender/office/aframe_sign", p, yaw)
	var l := _sign(text, Vector3(0.0, 0.5, 0.2), 26, Color(0.12, 0.1, 0.08), 0.0, h)
	l.rotation.x = -0.24
	l.outline_size = 0


## 紫陽花の鉢（Blender 製・0.66m 角）を、植え込みの大きさに敷き詰める
func _planter(p: Vector3, size: Vector3) -> void:
	var nx := maxi(1, roundi(size.x / 0.75))
	var nz := maxi(1, roundi(size.z / 0.75))
	for ix in nx:
		for iz in nz:
			var q := p + Vector3((ix - (nx - 1) * 0.5) * size.x / nx, 0.0, (iz - (nz - 1) * 0.5) * size.z / nz)
			_prop("blender/azabu/hydrangea_blue" if (ix + iz) % 2 == 0 else "blender/azabu/hydrangea_pink", q, (ix * 3 + iz) * 1.3, 0.0, false)
	_obstacle(Rect2(p.x - size.x * 0.5, p.z - size.z * 0.5, size.x, size.z), size.y + 0.3)


## ベンチ（Blender 製・長さ2.0m）。yaw は座る人の向き
func _bench(p: Vector3, yaw: float) -> void:
	_prop("blender/azabu/bench", p, yaw, 0.0, false)
	var ex := absf(sin(yaw)) * 0.35 + absf(cos(yaw)) * 1.0
	var ez := absf(cos(yaw)) * 0.35 + absf(sin(yaw)) * 1.0
	_obstacle(Rect2(p.x - ex, p.z - ez, ex * 2.0, ez * 2.0), 1.0)
