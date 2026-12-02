extends "res://stage_base.gd"
## ステージ6: 河川敷BBQ。週末の河川敷で窓際族がBBQ。「直火禁止です！」と公園管理員が止めに来る。
## 河川敷の駐車場 → フェンス1 → BBQ広場（芝生・タープ・グリル）→ フェンス2 → 鉄橋の下（頭上を鉄道の鉄橋が横切る。ゴールは大きなBBQコンロ）。
## 左（-X）は土手（堤防）、右（+X）は広い川。川の向こうに対岸の街並み。
## 大道具・小物は Blender 製（04_GAME_ASSETS/props_blender/bbq_props.py → models/blender/bbq/）と Kenney（CC0）。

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
// 芝生: 濃淡のムラと、刈り込みの縞
vec3 grass(vec2 w, float detail) {
	float n = noise(w * 0.35) * 0.6 + noise(w * 1.7) * 0.3 + hash(floor(w * 24.0)) * 0.1;
	vec3 col = mix(vec3(0.2, 0.36, 0.1), vec3(0.36, 0.5, 0.16), n);
	col *= 0.92 + 0.08 * step(0.5, fract(w.x / 3.0));
	col = mix(col, vec3(0.5, 0.48, 0.25), smoothstep(0.72, 0.8, noise(w * 0.22 + 7.0)) * 0.5);   // 踏まれて薄くなった所
	return col * (0.8 + detail * 0.35);
}
// 砂利: 小石の粒（明るさのばらつき）と、ところどころの土
vec3 gravel(vec2 w, float detail) {
	vec2 c = floor(w * 9.0);
	float s = hash(c);
	vec3 col = mix(vec3(0.46, 0.43, 0.38), vec3(0.66, 0.63, 0.57), s);
	col *= 0.85 + 0.25 * smoothstep(0.2, 0.0, length(fract(w * 9.0) - 0.5) - 0.25);
	col = mix(col, vec3(0.4, 0.33, 0.24), smoothstep(0.6, 0.75, noise(w * 0.4)) * 0.6);
	return col * (0.75 + detail * 0.4);
}
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 w = world_pos.xz;
	float ax = abs(w.x);
	vec3 col;
	vec3 arm;
	vec3 nm;
	if (ax > 13.3) {
		// 駐車場・広場の外（右の川岸の草地）
		vec2 uv = w / 3.0;
		arm = texture(b_arm, uv).rgb;
		nm = mix(texture(b_nor, uv).rgb, vec3(0.5, 0.5, 1.0), 0.5);
		col = grass(w, arm.r);
		arm.g = 0.95;
	} else if (w.y > -30.0) {
		// エリア1: 駐車場のアスファルト（a）。白線（駐車枠）と、中央の通路の矢印の代わりの破線
		vec2 uv = w / 4.0;
		col = texture(a_diff, uv).rgb * 1.1;
		arm = texture(a_arm, uv).rgb;
		nm = texture(a_nor, uv).rgb;
		float paint = 0.0;
		bool stall_z = w.y < 5.5 && w.y > -26.0;
		paint = max(paint, step(abs(ax - 7.5), 0.07) * (stall_z ? 1.0 : 0.0));
		if (stall_z && ax > 7.5) paint = max(paint, step(abs(fract((w.y - 5.5) / 2.6 + 0.5) - 0.5) * 2.6, 0.06));
		paint = max(paint, step(ax, 0.08) * step(0.55, fract(w.y / 3.0)) * (stall_z ? 1.0 : 0.0));
		col = mix(col, vec3(0.9) * (0.85 + arm.r * 0.15), paint * 0.9);
		// 地面の継ぎ目（駐車場の端は砂利）
		if (ax > 12.8) col = gravel(w, arm.r);
	} else if (w.y > -66.0) {
		// エリア2: BBQ広場の芝生。中央は踏み固められた砂利の小道、タープの下は土
		vec2 uv = w / 3.0;
		arm = texture(b_arm, uv).rgb;
		nm = mix(texture(b_nor, uv).rgb, vec3(0.5, 0.5, 1.0), 0.4);
		float path = smoothstep(3.4, 2.2, abs(w.x - sin(w.y * 0.12) * 1.2) + noise(w * 0.8) * 0.8);
		col = mix(grass(w, arm.r), gravel(w, arm.r), path);
		arm.g = mix(0.95, 0.85, path);
	} else {
		// エリア3: 鉄橋の下は砂利（草は生えない）。両端に少し草
		vec2 uv = w / 3.0;
		arm = texture(b_arm, uv).rgb;
		nm = texture(b_nor, uv).rgb;
		float g = smoothstep(9.0, 12.5, ax + noise(w * 0.5) * 2.0) * (1.0 - smoothstep(-86.0, -88.0, w.y) * smoothstep(-96.0, -94.0, w.y));
		col = mix(gravel(w, arm.r), grass(w, arm.r), g);
		arm.g = 0.9;
	}
	ALBEDO = col;
	ROUGHNESS = clamp(arm.g, 0.3, 1.0);
	AO = arm.r;
	NORMAL_MAP = nm;
}
"""

## 土手・対岸・遠くの地面の草（テクスチャなし。ワールド座標の模様だけ）
const GRASS_SHADER := """
shader_type spatial;
uniform vec3 tint : source_color = vec3(1.0);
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
	vec2 w = world_pos.xz + world_pos.y * 0.7;
	float n = noise(w * 0.3) * 0.55 + noise(w * 1.6) * 0.3 + hash(floor(w * 20.0)) * 0.15;
	vec3 col = mix(vec3(0.2, 0.36, 0.1), vec3(0.38, 0.52, 0.17), n);
	// 土手の斜面に、刈った草の縞
	col *= 0.9 + 0.1 * step(0.5, fract(world_pos.z / 4.0));
	ALBEDO = col * tint;
	ROUGHNESS = 0.95;
}
"""

## 川の水面（ゆっくり流れる波。空を映す）
const WATER_SHADER := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world_pos.xz;
	float t = TIME;
	// 流れは -Z（下流）へ。大きなうねりと細かいさざ波
	float w1 = sin(p.x * 0.31 + sin(p.y * 0.17 + t * 0.4) * 1.5 + t * 0.6);
	float w2 = sin(p.y * 0.45 + t * 1.4 + p.x * 0.12);
	vec2 rip = vec2(sin(p.x * 2.3 + p.y * 1.1 + t * 2.2), cos(p.y * 2.9 - p.x * 0.8 + t * 2.6));
	vec3 n = normalize(vec3(w1 * 0.08 + rip.x * 0.04, 1.0, w2 * 0.08 + rip.y * 0.04));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float d = clamp((world_pos.x - 18.0) / 40.0, 0.0, 1.0);
	ALBEDO = mix(vec3(0.2, 0.32, 0.28), vec3(0.1, 0.22, 0.3), d) * (0.92 + w1 * 0.08);
	ROUGHNESS = 0.06;
	SPECULAR = 0.65;
}
"""

const GATE_Z := [-30.0, -66.0]
const BRIDGE_Z := -91.0       # 鉄橋の中心線（床版の幅は約6.6m）
const DECK_Y := 8.0           # 床版の下端の高さ
const RAIL_Y := 9.17          # レールの上面（truss_span の床版の下端から +1.17m）
const PIERS := [-42.0, -12.0, 18.0, 48.0, 78.0, 108.0, 138.0, 168.0]   # 橋脚（x）。-12 は遊べる範囲の左端
const RIVER_X := 18.0         # 川岸（ここから右が水面）
const CHAIR_COLORS := ["green", "blue", "red"]


func _init() -> void:
	stage_title = "河川敷BBQ"
	stage_tagline = "週末の河川敷で窓際族のBBQ。「直火禁止です！」と管理員たちが止めに来た！\n駐車場から鉄橋の下まで、肉とビールを守れ！"
	half_width = 13.0
	start_z = 8.0
	end_z = -100.0
	goal_pos = Vector3(0.0, 0.0, -95.0)
	zones = [
		{"name": "河川敷の駐車場", "z_far": -30.0, "z_near": 8.0, "mix": {"guard": 0.5, "ranger": 0.5}, "captain": "ranger_lead", "captain_at": 15},
		{"name": "BBQ広場", "z_far": -66.0, "z_near": -30.0, "mix": {"ranger": 0.8, "guard": 0.2}, "captain": "captain", "captain_at": 22},
		{"name": "鉄橋の下", "z_far": -100.0, "z_near": -66.0, "mix": {"ranger": 0.7, "guard": 0.3}, "captain": "ranger_boss", "captain_at": 0},
	]
	start_line = "BBQ日和です！"
	goal_objective = "鉄橋の下のBBQコンロにビールを届けろ！（F 長押し）"
	goal_banner = "河川敷 管理所長 撃破！"
	goal_line = "コンロ、使います！"
	gate_open_text = "フェンスが開いた！ 奥へ進め"
	win_banner = "BBQ、開幕！"
	win_result = "河川敷BBQ 守り抜き"
	views = [[Vector3(2.0, 4.5, 10.0), Vector3(0.0, 1.0, -18.0)], [Vector3(1.0, 4.5, -32.0), Vector3(0.0, 1.0, -52.0)],
		[Vector3(-2.0, 3.6, -68.0), Vector3(1.0, 4.0, -98.0)], [Vector3(-4.0, 2.4, -4.0), Vector3(-11.0, 1.4, -6.0)],
		[Vector3(-3.0, 2.4, -33.0), Vector3(-10.0, 1.0, -39.0)], [Vector3(3.5, 2.4, -42.0), Vector3(9.5, 1.0, -47.5)],
		[Vector3(-2.0, 2.2, -86.0), Vector3(0.0, 1.0, -96.0)], [Vector3(0.0, 3.0, -60.0), Vector3(40.0, 6.0, -95.0)],
		[Vector3(6.0, 2.0, -14.0), Vector3(30.0, 3.0, -16.0)], [Vector3(-6.0, 1.8, -54.0), Vector3(-10.0, 1.0, -58.0)],
		[Vector3(0.0, 1.6, -78.0), Vector3(-6.0, 12.0, -91.0)]]


# ---------------------------------------------------------------- 電車（ときどき鉄橋を渡る）

var train: Node3D
var train_t := 0.0
var train_dir := 1.0
const TRAIN_CARS := 6
const TRAIN_SPEED := 26.0     # m/s
const TRAIN_RANGE := 260.0    # x = -RANGE 〜 +RANGE を走る（画面の外で折り返す）
const TRAIN_WAIT := 7.0       # 渡り終えてから次が来るまで（秒）


func update(delta: float) -> void:
	if train == null:
		return
	# 片道を走り終えたら少し待って、反対向きの電車として戻ってくる
	train_t += delta
	var run := (TRAIN_RANGE * 2.0 + TRAIN_CARS * 20.0) / TRAIN_SPEED
	if train_t > run + TRAIN_WAIT:
		train_t = 0.0
		train_dir = -train_dir
	var u := clampf(train_t / run, 0.0, 1.0)
	var span := TRAIN_RANGE + TRAIN_CARS * 10.0
	train.position.x = lerpf(-span, span, u) * train_dir
	train.rotation.y = 0.0 if train_dir > 0.0 else PI
	train.visible = train_t < run


func _build_stage() -> void:
	# 晴れた昼: 青空と白い雲。日差しは手前（入口側）から差し、鉄橋の影がゴールのコンロに落ちる
	_build_environment({"top": Color(0.24, 0.5, 0.92), "horizon": Color(0.82, 0.88, 0.92), "ground": Color(0.4, 0.42, 0.36), "clouds": 0.32,
		"sun_rot": Vector3(-55.0, 20.0, 0.0), "sun_color": Color(1.0, 0.96, 0.88), "sun_energy": 1.9, "ambient": 0.75, "ssr": true})
	_build_floor(FLOOR_SHADER, 13.0, {"a": "clean_asphalt", "b": "concrete_floor_painted"})
	_build_landscape()
	_build_bridge()
	_build_parking()
	_build_bbq_plaza()
	_build_under_bridge()
	_build_gates()


# ---------------------------------------------------------------- 景色: 土手・川・対岸

func _grass_mat(tint := Color(1, 1, 1)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(GRASS_SHADER)
	m.set_shader_parameter("tint", tint)
	return m


## 断面（x, y の多角形・反時計回り）を z0〜z1 に押し出した柱体（土手・盛土）
func _prism(section: Array, z0: float, z1: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := section.size()
	for i in n:
		var a: Vector2 = section[i]
		var b: Vector2 = section[(i + 1) % n]
		# 側面（帯）。外向きが表になるよう頂点の順を決める
		st.add_vertex(Vector3(a.x, a.y, z0))
		st.add_vertex(Vector3(b.x, b.y, z1))
		st.add_vertex(Vector3(b.x, b.y, z0))
		st.add_vertex(Vector3(a.x, a.y, z0))
		st.add_vertex(Vector3(a.x, a.y, z1))
		st.add_vertex(Vector3(b.x, b.y, z1))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	return mi


func _build_landscape() -> void:
	var grass := _grass_mat()
	# 周りの地面（遊べる範囲の外。土手の裏の住宅地・奥の河川敷）
	var ground := PlaneMesh.new()
	ground.size = Vector2(260.0, 380.0)
	var gi := MeshInstance3D.new()
	gi.mesh = ground
	gi.material_override = grass
	gi.position = Vector3(-112.0 + RIVER_X * 0.5, -0.03, -80.0)
	add_child(gi)
	# 左の土手（堤防）: 斜面 → 天端（管理用の道路）→ 裏の斜面。上から見て z の負の方へ長く続く
	_prism([Vector2(-13.4, 0.0), Vector2(-24.0, 5.2), Vector2(-31.0, 5.2), Vector2(-41.0, 0.0)], 60.0, -260.0, grass)
	_box(Vector3(5.0, 0.08, 320.0), Vector3(-27.5, 5.24, -100.0), Color(0.36, 0.36, 0.38))   # 天端の道路
	for x: float in [-25.0, -30.0]:
		_box(Vector3(0.1, 0.12, 320.0), Vector3(x, 5.26, -100.0), Color(0.92, 0.92, 0.9))   # 路肩の白線
	# 土手の足元（駐車場の側）はコンクリートの低い擁壁
	surface = "concrete"
	_box(Vector3(0.5, 0.7, 40.0), Vector3(-13.6, 0.35, -11.0), Color(0.68, 0.67, 0.64))
	surface = ""
	# 土手の階段（BBQ広場から天端へ）
	for i in 14:
		var y := i * 0.37
		_box(Vector3(0.8, 0.18, 2.4), Vector3(-13.8 - i * 0.75, y + 0.1, -47.0), Color(0.7, 0.69, 0.66))
	for dz: float in [-1.3, 1.3]:
		var rail := _box(Vector3(11.6, 0.05, 0.05), Vector3(-19.0, 3.6, -47.0 + dz), Color(0.85, 0.85, 0.82), Color.BLACK, 0.0, null, 0.6)
		rail.rotation.z = atan2(5.2, 10.6)
	# 土手の上の木と、裏の住宅（屋根が土手の上に見える）
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	var z := 30.0
	while z > -220.0:
		if absf(z - BRIDGE_Z) > 10.0:
			_prop("city-kit-suburban/tree-large", Vector3(-32.5 + rng.randf_range(-0.5, 0.5), 5.2, z), rng.randf() * TAU, 0.0, false, rng.randf_range(6.0, 8.0))
		z -= rng.randf_range(16.0, 26.0)
	var houses := ["city-kit-suburban/building-type-a", "city-kit-suburban/building-type-c", "city-kit-suburban/building-type-f", "city-kit-suburban/building-type-k"]
	z = 40.0
	while z > -230.0:
		if absf(z - BRIDGE_Z) > 12.0:
			_prop(houses[rng.randi() % houses.size()], Vector3(rng.randf_range(-52.0, -48.0), 0.0, z), PI * 0.5, 0.0, false, rng.randf_range(7.5, 9.5))
		z -= rng.randf_range(11.0, 15.0)
	# 右の川岸: 草の斜面と、水際のコンクリートの護岸
	var bank := MeshInstance3D.new()
	var bm := PlaneMesh.new()
	bm.size = Vector2(RIVER_X - 15.0 + 0.5, 380.0)
	bank.mesh = bm
	bank.material_override = grass
	bank.position = Vector3((15.0 + RIVER_X) * 0.5, -0.02, -80.0)
	add_child(bank)
	surface = "concrete"
	_box(Vector3(1.2, 0.9, 380.0), Vector3(RIVER_X + 0.4, -0.45, -80.0), Color(0.64, 0.63, 0.6))
	surface = ""
	# 川の水面
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(170.0, 420.0)
	water.mesh = wm
	var wmat := ShaderMaterial.new()
	wmat.shader = _shader(WATER_SHADER)
	water.material_override = wmat
	water.position = Vector3(RIVER_X + 85.0, -0.55, -80.0)
	add_child(water)
	# 対岸: 土手と、その向こうの街並み（中低層のビルと、遠くの高層ビル）
	_prism([Vector2(203.0, -0.6), Vector2(192.0, 5.0), Vector2(185.0, 5.0), Vector2(175.0, -0.6)], 100.0, -280.0, grass)
	var far := ["city-kit-commercial/low-detail-building-a", "city-kit-commercial/low-detail-building-b", "city-kit-commercial/low-detail-building-c", "city-kit-commercial/low-detail-building-d"]
	z = 90.0
	while z > -270.0:
		_prop(far[rng.randi() % far.size()], Vector3(rng.randf_range(212.0, 232.0), 0.0, z), -PI * 0.5, 0.0, false, rng.randf_range(12.0, 26.0))
		z -= rng.randf_range(14.0, 22.0)
	var towers := ["city-kit-commercial/building-skyscraper-a", "city-kit-commercial/building-skyscraper-b", "city-kit-commercial/building-skyscraper-c", "city-kit-commercial/building-skyscraper-d", "city-kit-commercial/building-skyscraper-e"]
	for k in 9:
		_prop(towers[k % towers.size()], Vector3(rng.randf_range(250.0, 300.0), 0.0, rng.randf_range(-230.0, 40.0)), -PI * 0.5, 0.0, false, rng.randf_range(40.0, 75.0))
	# 川岸の木と石（右の外）
	for p: Vector3 in [Vector3(15.6, 0, -6.0), Vector3(16.0, 0, -40.0), Vector3(15.4, 0, -56.0), Vector3(16.2, 0, 4.0)]:
		_prop("city-kit-suburban/tree-large", p, randf() * TAU, 0.0, false, 7.0)
	for p: Vector3 in [Vector3(17.0, 0, -18.0), Vector3(16.6, 0, -33.0), Vector3(17.2, 0, -62.0), Vector3(16.8, 0, -79.0)]:
		_prop("survival-kit/rock-a", p, randf() * TAU, 1.2, false)
	# 葦（川岸に沿って。鉄橋の下の右側と奥はびっしり）
	var pts: Array[Vector3] = []
	z = 10.0
	while z > -110.0:
		var dense := z < -64.0
		for i in (5 if dense else 2):
			var x := rng.randf_range(13.6 if dense else 16.0, RIVER_X + 0.3)
			pts.append(Vector3(x, 0.0, z + rng.randf_range(-1.0, 1.0)))
		z -= 1.4 if dense else 3.2
	# 奥（行き止まり）の葦原
	for i in 70:
		pts.append(Vector3(rng.randf_range(-13.0, 17.0), 0.0, rng.randf_range(-101.5, -108.0)))
	_reeds(pts, rng)


## 葦の株を MultiMesh でまとめて置く
func _reeds(points: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _prop_mesh("blender/bbq/reed_clump")
	mm.instance_count = points.size()
	for i in points.size():
		var s := rng.randf_range(0.8, 1.25)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.15), s)), points[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


# ---------------------------------------------------------------- 鉄道の鉄橋と電車

func _build_bridge() -> void:
	# トラスの径間（Blender 製・長さ30m）を橋脚の間に渡す
	for i in range(PIERS.size() - 1):
		var x0: float = PIERS[i]
		var x1: float = PIERS[i + 1]
		_prop("blender/bbq/truss_span", Vector3((x0 + x1) * 0.5, DECK_Y, BRIDGE_Z), 0.0, 0.0, false)
	# 橋脚（コンクリート。川の中は水面の下から）
	surface = "concrete"
	for x: float in PIERS:
		var bottom := -1.0 if x > RIVER_X else 0.0
		var h := DECK_Y - bottom
		_box(Vector3(2.4, h, 6.0), Vector3(x, bottom + h * 0.5 - 0.3, BRIDGE_Z), Color(0.66, 0.65, 0.62))
		_box(Vector3(3.0, 0.6, 7.4), Vector3(x, DECK_Y - 0.3, BRIDGE_Z), Color(0.7, 0.69, 0.66))
		if x > RIVER_X:
			# 川の中の橋脚は、上流側を尖らせた水切り
			var nose := _box(Vector3(1.7, h, 1.7), Vector3(x, bottom + h * 0.5 - 0.3, BRIDGE_Z + 3.0), Color(0.66, 0.65, 0.62))
			nose.rotation.y = PI * 0.25
	# 両岸の先は高架（コンクリートの桁と柱）で続く
	for side: float in [-1.0, 1.0]:
		var xa: float = PIERS[0] if side < 0.0 else PIERS[PIERS.size() - 1]
		var xb := side * 300.0
		var mid := (xa + xb) * 0.5
		var ln := absf(xb - xa)
		_box(Vector3(ln, 1.0, 6.4), Vector3(mid, DECK_Y + 0.5, BRIDGE_Z), Color(0.68, 0.67, 0.64))
		_box(Vector3(ln, 0.25, 3.0), Vector3(mid, DECK_Y + 1.12, BRIDGE_Z), Color(0.36, 0.34, 0.32))
		for dz: float in [-0.72, 0.72]:
			_box(Vector3(ln, 0.14, 0.08), Vector3(mid, RAIL_Y - 0.07, BRIDGE_Z + dz), Color(0.5, 0.48, 0.46), Color.BLACK, 0.0, null, 0.8)
		var x := xa + side * 15.0
		while absf(x) < 300.0:
			_box(Vector3(1.6, DECK_Y, 3.0), Vector3(x, DECK_Y * 0.5, BRIDGE_Z), Color(0.66, 0.65, 0.62))
			x += side * 15.0
	surface = ""
	# 遊べる範囲の中の橋脚（左端）
	var px: float = PIERS[1]
	_obstacle(Rect2(px - 1.5, BRIDGE_Z - 3.7, 3.0, 7.4), DECK_Y)
	_sign("列車見張り\nご注意ください", Vector3(px + 1.22, 2.4, BRIDGE_Z + 1.2), 40, Color(0.95, 0.95, 0.9), PI * 0.5)
	# 電車（Blender 製の20m の車両を6両。update() で x 方向へ走らせる）
	train = Node3D.new()
	train.position = Vector3(-TRAIN_RANGE - 200.0, RAIL_Y, BRIDGE_Z)
	add_child(train)
	for k in TRAIN_CARS:
		_prop("blender/bbq/train_car", Vector3((k - (TRAIN_CARS - 1) * 0.5) * 20.0, 0.0, 0.0), 0.0, 0.0, false, 0.0, train)
	train_t = 4.0


# ---------------------------------------------------------------- エリア1: 河川敷の駐車場

const CARS := ["car-kit/sedan", "car-kit/suv", "car-kit/van", "car-kit/hatchback-sports"]


func _build_parking() -> void:
	# 入口のゲート（遮断機。開いたまま）
	var gp := Vector3(-6.0, 0.0, 10.5)
	_box(Vector3(0.5, 1.0, 0.5), gp + Vector3(0, 0.5, 0), Color(0.9, 0.75, 0.15))
	var arm := _box(Vector3(0.12, 4.0, 0.12), gp + Vector3(0.2, 3.0, 0), Color(0.95, 0.95, 0.95))
	arm.rotation.z = -0.15
	for i in 4:
		_box(Vector3(0.13, 0.35, 0.13), gp + Vector3(0.2 + 0.3 * (i + 0.5) * sin(0.15), 1.3 + i * 1.0, 0), Color(0.85, 0.1, 0.08))
	# 管理事務所（Blender 製のプレハブ。正面の窓を通路側 +X へ向ける）
	var hut := Vector3(-11.3, 0.0, -3.0)
	_prop("blender/bbq/mgmt_hut", hut, PI * 0.5, 0.0, true)
	_sign("河川敷 管理事務所", hut + Vector3(1.5, 2.25, 0.5), 32, Color(0.1, 0.25, 0.45), PI * 0.5).outline_size = 0
	# 自動販売機（2台並び）とゴミ箱
	for i in 2:
		_prop("blender/azabu/vending_machine", Vector3(-12.0, 0.0, -6.6 - i * 1.15), PI * 0.5, 0.0, false)
	_obstacle(Rect2(-12.6, -8.8, 1.1, 2.9), 1.9)
	for i in 2:
		_loose_prop("furniture-kit/trashcan", Vector3(-11.9, 0.0, -9.6 - i * 0.6), 0.0, 0.0, 0.85)
	# 駐車中の車（左右の駐車枠に、前から突っ込んで停める）。空いている枠にはコーン
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var stalls_r := [4.2, 1.6, -1.0, -6.2, -8.8, -14.0, -19.2, -21.8]
	var stalls_l := [-14.0, -16.6, -21.8, -24.4]
	var k := 0
	for z: float in stalls_r:
		_prop(CARS[k % CARS.size()], Vector3(10.3, 0.0, z), -PI * 0.5 if k % 3 != 0 else PI * 0.5, 4.3)
		k += 1
	for z: float in stalls_l:
		_prop(CARS[(k + 1) % CARS.size()], Vector3(-10.3, 0.0, z), PI * 0.5 if k % 2 == 0 else -PI * 0.5, 4.3)
		k += 1
	# 車止め（各枠の奥）
	for side: float in [-1.0, 1.0]:
		var z := 4.2
		while z > -25.0:
			_box(Vector3(0.18, 0.12, 1.4), Vector3(side * 12.4, 0.06, z), Color(0.72, 0.71, 0.68))
			z -= 2.6
	_cones([Vector3(9.0, 0, -3.6), Vector3(9.0, 0, -11.4), Vector3(9.0, 0, -16.6), Vector3(-9.0, 0, -19.2),
		Vector3(-3.0, 0, -28.6), Vector3(0.0, 0, -28.6), Vector3(3.0, 0, -28.6)])
	# 案内看板（Blender 製。白い板に文字を書く）
	_info_board(Vector3(10.4, 0.0, -26.6), 0.0, "河川敷のご利用について", "・直火禁止\n・ゴミはお持ち帰りください\n・花火・騒音はご遠慮ください", Color(0.08, 0.35, 0.2))
	_info_board(Vector3(-10.4, 0.0, -26.6), 0.0, "", "BBQ広場 →\n鉄橋下 →", Color(0.75, 0.25, 0.05), 90)
	# 駐車場の照明柱（右の端）
	for z: float in [-2.4, -17.0]:
		_prop("city-kit-roads/light-curved", Vector3(12.9, 0.0, z), -PI * 0.5, 0.0, false, 6.0)
		_obstacle(Rect2(12.7, z - 0.2, 0.4, 0.4), 6.0)
	# 右の端のガードレール（川岸との境）
	_guard_rail(13.5, 8.0, -29.6)
	# 着いたばかりの窓際族（車の横で荷物を降ろしている）
	bystanders.append({"pos": Vector3(8.2, 0, -13.0), "yaw": -PI * 0.5, "anim": "Idle_TalkingPhone", "cfg": "office_b"})
	bystanders.append({"pos": Vector3(-8.0, 0, -22.4), "yaw": PI * 0.4, "anim": "Idle_Talking", "cfg": "traveler_b"})
	bystanders.append({"pos": Vector3(-8.4, 0, -23.8), "yaw": PI * 0.6 + PI, "anim": "addon/Idle Listening", "cfg": "traveler_a"})
	_obstacle(Rect2(7.7, -13.5, 1.0, 1.0), 1.8)
	_obstacle(Rect2(-8.9, -24.3, 1.4, 2.4), 1.8)
	# 降ろした荷物（クーラーボックス・炭・バケツ）。殴ると飛ぶ
	_loose_prop("blender/bbq/cooler_blue", Vector3(8.4, 0.0, -14.2), 0.3)
	_loose_prop("blender/bbq/charcoal_bag", Vector3(8.0, 0.0, -11.9), -0.4)
	_loose_prop("survival-kit/bucket", Vector3(-8.2, 0.0, -20.8), 0.0, 0.0, 0.35)
	_loose_prop("blender/bbq/cooler_red", Vector3(-7.9, 0.0, -25.2), 1.2)


## 案内看板（Blender 製・板 1.74×1.14m・高さ1.03〜2.17m）。title は上に大きく、body は下に
func _info_board(p: Vector3, yaw: float, title: String, body: String, color: Color, body_size := 44) -> void:
	var h := _prop("blender/bbq/info_board", p, yaw, 0.0, false)
	if title != "":
		_sign(title, Vector3(0.0, 1.98, 0.06), 46, color, 0.0, h).outline_size = 0
		_sign(body, Vector3(0.0, 1.52, 0.06), body_size, Color(0.15, 0.15, 0.15), 0.0, h).outline_size = 0
	else:
		_sign(body, Vector3(0.0, 1.6, 0.06), body_size, color, 0.0, h).outline_size = 0
	var ex := absf(cos(yaw)) * 0.95 + absf(sin(yaw)) * 0.15
	var ez := absf(sin(yaw)) * 0.95 + absf(cos(yaw)) * 0.15
	_obstacle(Rect2(p.x - ex, p.z - ez, ex * 2.0, ez * 2.0), 2.3)


## ガードレール（白い支柱と2段のレール）を x の位置に z0〜z1 で
func _guard_rail(x: float, z0: float, z1: float) -> void:
	var z := z0
	while z > z1:
		_box(Vector3(0.1, 0.9, 0.1), Vector3(x, 0.45, z), Color(0.92, 0.92, 0.9), Color.BLACK, 0.0, null, 0.3)
		z -= 2.0
	for y: float in [0.55, 0.8]:
		_box(Vector3(0.05, 0.2, z0 - z1), Vector3(x - 0.06, y, (z0 + z1) * 0.5), Color(0.94, 0.94, 0.92), Color.BLACK, 0.0, null, 0.4)


# ---------------------------------------------------------------- エリア2: BBQ広場

func _build_bbq_plaza() -> void:
	# 入口の看板
	_info_board(Vector3(11.0, 0.0, -33.4), -0.3, "BBQ広場", "コンロをご利用ください\n直火は禁止です", Color(0.75, 0.25, 0.05))
	# 左手前: 青いタープの下で、テーブルを囲んで座る窓際族。グリル係は立って焼いている
	var a := Vector3(-9.8, 0.0, -38.5)
	_prop("blender/bbq/tarp_blue", a, 0.0, 0.0, false)
	_prop("blender/bbq/camp_table", a, PI * 0.5, 0.0, false)
	_camp_chair(a + Vector3(-0.95, 0, 0.3), PI * 0.5, "office_a", "Sitting_Talking")
	_camp_chair(a + Vector3(0.0, 0, -0.85), 0.0, "office_c", "Sitting_Idle")
	_camp_chair(a + Vector3(0.0, 0, 0.9), PI, "commuter_b", "Sitting_Talking")
	_obstacle(Rect2(a.x - 1.5, a.z - 1.4, 2.6, 2.8), 1.0)
	_prop("blender/bbq/bbq_grill", a + Vector3(2.2, 0, 1.6), -PI * 0.5, 0.0, true)
	bystanders.append({"pos": a + Vector3(2.0, 0, 2.6), "yaw": PI, "anim": "Idle_Talking", "cfg": "office_b"})
	_obstacle(Rect2(a.x + 1.6, a.z + 2.2, 0.9, 0.9), 1.8)
	_loose_prop("blender/bbq/cooler_blue", a + Vector3(-1.9, 0, -1.6), 0.2)
	_loose_prop("blender/bbq/charcoal_bag", a + Vector3(2.6, 0, -0.4), 0.5)
	_loose_prop("blender/bbq/charcoal_bag", a + Vector3(2.9, 0, -0.1), -0.3)
	# 右の中ほど: オレンジのタープとケトルグリル（Blender 製・本社ビルの窓際族エリアと同じ物）
	var b := Vector3(9.9, 0.0, -47.0)
	_prop("blender/bbq/tarp_orange", b, 0.0, 0.0, false)
	_camp_chair(b + Vector3(-0.8, 0, -0.9), -PI * 0.25, "commuter_a", "Sitting_Talking")
	_camp_chair(b + Vector3(0.6, 0, -0.9), PI * 0.25 - PI * 0.5, "traveler_b", "Sitting_Idle")
	_camp_chair(b + Vector3(0.6, 0, 0.8), PI, "office_a", "Sitting_Talking")
	_prop("blender/bbq/camp_table", b + Vector3(-0.2, 0, 0.0), 0.0, 0.0, false)
	_obstacle(Rect2(b.x - 1.4, b.z - 1.4, 2.6, 2.8), 1.0)
	_prop("blender/office/kettle_grill", b + Vector3(-2.3, 0, 1.6), 0.4, 0.0, true)
	bystanders.append({"pos": b + Vector3(-2.2, 0, 2.6), "yaw": PI + 0.3, "anim": "Idle_FoldArms", "cfg": "commuter_c"})
	_obstacle(Rect2(b.x - 2.7, b.z + 2.1, 1.0, 1.0), 1.8)
	_loose_prop("blender/bbq/cooler_red", b + Vector3(1.7, 0, -1.9), -0.4)
	_loose_prop("survival-kit/bucket", b + Vector3(-2.0, 0, -2.0), 0.0, 0.0, 0.35)
	# 右手前: 立ち話の2人と、空いているキャンプ椅子
	bystanders.append({"pos": Vector3(10.4, 0, -38.2), "yaw": -PI * 0.6, "anim": "Idle_Talking", "cfg": "office_c"})
	bystanders.append({"pos": Vector3(9.6, 0, -39.4), "yaw": PI * 0.35, "anim": "addon/Idle Listening", "cfg": "traveler_a"})
	_obstacle(Rect2(9.1, -39.9, 1.8, 2.2), 1.8)
	_camp_chair(Vector3(11.8, 0, -41.5), -PI * 0.5)
	_camp_chair(Vector3(7.8, 0, -35.0), PI * 0.8)
	# 左奥: ドームテントとグリル。テントの前で座って焼けるのを待つ
	var c := Vector3(-10.4, 0.0, -58.5)
	_prop("blender/office/dome_tent", c + Vector3(-0.6, 0, -2.0), 0.3, 0.0, true)
	_prop("blender/bbq/bbq_grill", c + Vector3(1.6, 0, 1.0), PI * 0.5, 0.0, true)
	_camp_chair(c + Vector3(0.0, 0, 1.4), PI * 0.5, "commuter_b", "Sitting_Idle")
	_camp_chair(c + Vector3(-0.4, 0, 0.0), PI * 0.6, "office_b", "Sitting_Talking")
	_obstacle(Rect2(c.x - 0.8, c.z - 0.5, 1.2, 2.4), 1.0)
	bystanders.append({"pos": c + Vector3(2.7, 0, 1.0), "yaw": -PI * 0.5, "anim": "Idle_Talking", "cfg": "commuter_a"})
	_obstacle(Rect2(c.x + 2.2, c.z + 0.5, 1.0, 1.0), 1.8)
	_loose_prop("blender/bbq/cooler_blue", c + Vector3(1.0, 0, -1.6), 1.0)
	_loose_prop("blender/bbq/camp_table", c + Vector3(-1.9, 0, 1.2), 0.2)
	# 右奥: 炊事場（コンクリートの流し台と蛇口）
	var sink := Vector3(11.5, 0.0, -57.0)
	surface = "concrete"
	_box(Vector3(1.0, 0.85, 3.0), sink + Vector3(0, 0.425, 0), Color(0.7, 0.69, 0.66))
	surface = ""
	_box(Vector3(0.8, 0.05, 2.7), sink + Vector3(0, 0.86, 0), Color(0.5, 0.52, 0.55), Color.BLACK, 0.0, null, 0.7)
	for dz: float in [-0.9, 0.0, 0.9]:
		_cyl(0.025, 0.35, sink + Vector3(0.38, 1.05, dz), Color(0.75, 0.76, 0.78), 0.9)
	_sign("炊事場", sink + Vector3(-0.52, 1.25, 0.0), 44, Color(0.15, 0.3, 0.5), -PI * 0.5).outline_size = 0
	_obstacle(Rect2(sink.x - 0.5, sink.z - 1.5, 1.0, 3.0), 1.1)
	# 広場のあちこち: ビーチボール・空いた椅子・炭・バケツ・ゴミ箱（殴ると飛ぶ）
	for p: Vector3 in [Vector3(-6.8, 0, -44.0), Vector3(6.6, 0, -55.5), Vector3(-7.2, 0, -63.0)]:
		_loose_prop("blender/bbq/beach_ball", p, 0.0)
	_camp_chair(Vector3(-11.6, 0, -45.0), PI * 0.4)
	_camp_chair(Vector3(-11.8, 0, -51.5), PI * 0.6)
	_camp_chair(Vector3(8.4, 0, -60.5), -PI * 0.7)
	_loose_prop("blender/bbq/charcoal_bag", Vector3(11.8, 0, -52.0), 0.2)
	_loose_prop("survival-kit/bucket", Vector3(10.6, 0, -54.6), 0.0, 0.0, 0.35)
	for p: Vector3 in [Vector3(-12.0, 0, -32.6), Vector3(12.0, 0, -64.0)]:
		_loose_prop("furniture-kit/trashcan", p, 0.0, 0.0, 0.85)
	_cones([Vector3(-3.0, 0, -64.6), Vector3(0.0, 0, -64.6), Vector3(3.0, 0, -64.6)])
	# 右の端の木の柵（ロープ）
	var z := -30.5
	while z > -66.0:
		_cyl(0.07, 0.8, Vector3(13.4, 0.4, z), Color(0.5, 0.36, 0.22))
		z -= 2.5
	_box(Vector3(0.04, 0.04, 35.5), Vector3(13.4, 0.68, -48.2), Color(0.85, 0.8, 0.65))


## キャンプ椅子（Blender 製・座面の高さ0.44m）。yaw は座る人の向き。人が座っていれば固定、空いていれば殴ると飛ぶ
func _camp_chair(p: Vector3, yaw: float, cfg := "", anim := "Sitting_Idle") -> void:
	var path: String = "blender/bbq/camp_chair_" + CHAIR_COLORS[int(absf(p.x * 3.0 + p.z)) % CHAIR_COLORS.size()]
	if cfg == "":
		_loose_prop(path, p, yaw)
	else:
		_prop(path, p, yaw, 0.0, false)
		bystanders.append({"pos": p, "yaw": yaw, "anim": anim, "cfg": cfg})


# ---------------------------------------------------------------- エリア3: 鉄橋の下

func _build_under_bridge() -> void:
	# ゴール: 大きなBBQコンロ（Blender 製・レンガ積み・幅2.8m）。正面（焚き口）を手前 +Z へ
	_prop("blender/bbq/bbq_stove_big", goal_pos + Vector3(0, 0, -0.9), 0.0, 0.0, true)
	_add_goal_glow(Color(1.0, 0.7, 0.4))
	_sign("窓際BBQ 本会場", goal_pos + Vector3(0, 2.9, -1.4), 70, Color(1.0, 0.9, 0.55), 0.0)
	# ビールのケース（工場ステージと同じゴールデン麦酒の箱）と、待ちかねた窓際族
	_prop("blender/factory/crates_yellow", goal_pos + Vector3(2.6, 0, -1.0), 0.2, 1.0, true)
	for i in 3:
		var x := -4.8 + i * 1.2
		_camp_chair(Vector3(x, 0, -98.3), 0.15 - i * 0.15, ["office_a", "office_c", "office_b"][i], "Sitting_Talking" if i != 1 else "Sitting_Idle")
	_obstacle(Rect2(-5.3, -98.9, 3.4, 1.2), 1.2)
	bystanders.append({"pos": Vector3(4.6, 0, -97.6), "yaw": -PI * 0.75, "anim": "Idle_FoldArms", "cfg": "office_a"})
	bystanders.append({"pos": Vector3(5.8, 0, -96.6), "yaw": -PI * 0.6, "anim": "Idle_TalkingPhone", "cfg": "commuter_c"})
	_obstacle(Rect2(4.0, -98.2, 2.4, 2.4), 1.8)
	_prop("blender/bbq/camp_table", Vector3(-3.6, 0, -96.9), 0.0, 0.0, true)
	_loose_prop("blender/bbq/cooler_red", Vector3(-6.6, 0, -96.4), 0.4)
	_loose_prop("blender/bbq/cooler_blue", Vector3(7.6, 0, -97.8), -0.2)
	# 奥の行き止まり: 土手の葦原との境の低い柵と、看板
	var z_end := end_z - 0.4
	var x := -13.0
	while x <= 13.0:
		_box(Vector3(0.12, 1.0, 0.12), Vector3(x, 0.5, z_end), Color(0.5, 0.36, 0.22))
		x += 2.0
	_box(Vector3(26.0, 0.06, 0.06), Vector3(0, 0.85, z_end), Color(0.85, 0.8, 0.65))
	_box(Vector3(26.0, 0.06, 0.06), Vector3(0, 0.45, z_end), Color(0.85, 0.8, 0.65))
	_info_board(Vector3(9.5, 0.0, -99.0), 0.0, "この先 葦原", "立入禁止\n（野鳥の保護区です）", Color(0.08, 0.35, 0.2))
	# 鉄橋の下の資材置き場（左の橋脚の手前）: ドラム缶・コーン・バケツ
	for p: Vector3 in [Vector3(-11.6, 0, -84.6), Vector3(-10.8, 0, -83.8), Vector3(-11.7, 0, -83.4)]:
		_loose_prop("survival-kit/barrel", p, randf() * TAU, 0.0, 0.95)
	_cones([Vector3(-9.6, 0, -86.4), Vector3(-9.4, 0, -95.8), Vector3(9.6, 0, -86.0), Vector3(-3.0, 0, -67.2), Vector3(0.0, 0, -67.2), Vector3(3.0, 0, -67.2)])
	_loose_prop("survival-kit/bucket", Vector3(10.6, 0, -88.4), 0.0, 0.0, 0.35)
	_loose_prop("blender/bbq/beach_ball", Vector3(7.0, 0, -80.0), 0.0)
	_loose_prop("blender/bbq/beach_ball", Vector3(-6.4, 0, -73.0), 0.0)
	# 手前: 釣り人の椅子と、川を眺める人（右の葦の手前）
	_camp_chair(Vector3(11.4, 0, -72.0), -PI * 0.5, "traveler_a", "Sitting_Idle")
	_loose_prop("survival-kit/bucket", Vector3(11.0, 0, -73.0), 0.0, 0.0, 0.35)
	bystanders.append({"pos": Vector3(11.6, 0, -77.0), "yaw": -PI * 0.5, "anim": "addon/Idle_Subtle", "cfg": "traveler_b"})
	_obstacle(Rect2(10.9, -77.5, 1.4, 6.0), 1.2)
	_camp_chair(Vector3(-11.0, 0, -76.0), PI * 0.5)
	_camp_chair(Vector3(-10.6, 0, -77.2), PI * 0.35)
	_loose_prop("blender/bbq/charcoal_bag", Vector3(-11.8, 0, -70.0), 0.5)
	_loose_prop("furniture-kit/trashcan", Vector3(-12.2, 0, -79.6), 0.0, 0.0, 0.85)
	# 鉄橋の看板（左の土手側）
	_info_board(Vector3(-10.0, 0.0, -68.6), 0.3, "鉄橋下 BBQエリア", "炭はコンロの中で！\n火の始末をお願いします", Color(0.75, 0.25, 0.05))


# ---------------------------------------------------------------- フェンス（エリアの境目）

func _build_gates() -> void:
	var labels := ["BBQ広場 → 管理員が封鎖中", "鉄橋下 → 管理員が封鎖中"]
	for i in GATE_Z.size():
		var gz: float = GATE_Z[i]
		var gate := Node3D.new()
		gate.position = Vector3(0.0, 0.0, gz)
		# 緑の金網フェンス（柱・上下の枠・透ける網）。床へ沈んで開く
		var x := -half_width
		while x <= half_width + 0.01:
			_box(Vector3(0.1, 1.9, 0.1), Vector3(x, 0.95, 0.0), Color(0.12, 0.38, 0.2), Color.BLACK, 0.0, gate, 0.3)
			x += 2.6
		for y: float in [0.08, 1.85]:
			_box(Vector3(half_width * 2.0, 0.06, 0.06), Vector3(0.0, y, 0.0), Color(0.12, 0.38, 0.2), Color.BLACK, 0.0, gate, 0.3)
		_box(Vector3(half_width * 2.0, 1.75, 0.02), Vector3(0.0, 0.96, 0.0), Color(0.12, 0.32, 0.18, 0.45), Color.BLACK, 0.0, gate)
		# 黄色と黒のトラロープ
		_box(Vector3(half_width * 2.0, 0.05, 0.05), Vector3(0.0, 1.25, 0.12), Color(0.95, 0.8, 0.1), Color.BLACK, 0.0, gate)
		_box(Vector3(1.6, 0.5, 0.04), Vector3(0.0, 1.3, 0.1), Color(0.97, 0.97, 0.95), Color.BLACK, 0.0, gate)
		_sign("直火禁止", Vector3(0.0, 1.3, 0.13), 56, Color(0.8, 0.1, 0.05), 0.0, gate).outline_size = 0
		_add_gate(gate, "sink")
		_sign(labels[i], Vector3(0.0, 2.6, gz + 0.4), 70, Color(1, 1, 1), 0.0)
