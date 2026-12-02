extends "res://stage_base.gd"
## ステージ5: 隅田川 屋形船（花火の夜）。
## 船着き場（木の桟橋・係留中の屋形船・受付小屋）→ 乗船口の障子戸 → 屋形船の座敷（畳・座卓・窓際の腰掛け・カラオケ）
## → 簾（すだれ）→ 屋形船の屋根（甲板・手すり・提灯の列。奥にビール樽）。
## 夜空には数秒おきに花火が上がり（update()）、川面・障子・甲板がその色に照らされる。
## 遠景は川の両岸の街明かりと、ライトアップされたアーチ橋。船の宴会客・窓際族は戦わず、騒ぎを肴に宴会を続ける。

const FLOOR_SHADER := """
shader_type spatial;
//FLOOR_SAMPLERS
uniform vec3 flash : source_color = vec3(0.0);
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 w = world_pos.xz;
	float ax = abs(w.x);
	vec3 col;
	vec3 arm;
	vec3 nm;
	float rough;
	if (w.y > -30.0) {
		// 船着き場: 横に渡した板張りの桟橋（a）。板ごとに色と古び方を変え、継ぎ目を暗く
		float board = floor(w.y / 0.32);
		vec2 uv = vec2(w.x / 3.0 + hash(vec2(board, 1.0)) * 7.0, w.y / 3.0);
		vec3 d = texture(a_diff, uv).rgb;
		arm = texture(a_arm, uv).rgb;
		nm = texture(a_nor, uv).rgb;
		float lum = dot(d, vec3(0.299, 0.587, 0.114));
		col = vec3(0.42, 0.33, 0.25) * (0.6 + lum * 0.9) * (0.8 + hash(vec2(board, 3.0)) * 0.35);
		col *= 1.0 - step(0.93, fract(w.y / 0.32)) * 0.6;
		if (ax > 14.5) col = vec3(0.12, 0.09, 0.07);   // 桟橋の縁の角材
		rough = mix(0.8, arm.g, 0.5);
	} else if (w.y > -66.0) {
		// 座敷: 畳（1.8m 角に2枚。向きを市松に変える）。い草の細い筋と、黒い畳縁
		vec2 c = floor(w / 1.8);
		vec2 f = fract(w / 1.8);
		bool turn = mod(c.x + c.y, 2.0) > 0.5;
		vec2 g = turn ? f.yx : f;
		float half_ = step(0.5, g.x);
		vec2 mat_uv = vec2(fract(g.x * 2.0), g.y);
		float weave = 0.5 + 0.5 * sin((turn ? w.x : w.y) * 95.0);
		vec3 igusa = mix(vec3(0.6, 0.6, 0.36), vec3(0.68, 0.64, 0.4), hash(c + half_ * 7.0));
		col = igusa * (0.9 + weave * 0.12);
		float heri = step(mat_uv.y, 0.025) + step(0.975, mat_uv.y);
		col = mix(col, vec3(0.06, 0.08, 0.06), clamp(heri, 0.0, 1.0));
		col *= 1.0 - (step(mat_uv.x, 0.012) + step(0.988, mat_uv.x)) * 0.45;
		arm = texture(a_arm, w / 2.0).rgb;
		nm = vec3(0.5, 0.5, 1.0);
		rough = 0.85;
	} else {
		// 屋根の甲板: 縦に張った板（a）。少し赤みのある濃い色。縁は黒い角材
		float plank = floor(w.x / 0.26);
		vec2 uv = vec2(w.y / 3.0 + hash(vec2(plank, 5.0)) * 9.0, w.x / 3.0);
		vec3 d = texture(a_diff, uv).rgb;
		arm = texture(a_arm, uv).rgb;
		nm = texture(a_nor, uv).rgb;
		float lum = dot(d, vec3(0.299, 0.587, 0.114));
		col = vec3(0.4, 0.26, 0.18) * (0.6 + lum * 0.9) * (0.82 + hash(vec2(plank, 2.0)) * 0.3);
		col *= 1.0 - step(0.94, fract(w.x / 0.26)) * 0.6;
		if (ax > 14.4) col = vec3(0.05, 0.04, 0.04);
		rough = mix(0.55, arm.g, 0.5);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	AO = arm.r;
	NORMAL_MAP = nm;
	// 屋外（桟橋・甲板）は花火の色をほんのり受ける
	if (w.y > -30.0 || w.y < -66.0) EMISSION = flash * col * 0.6;
}
"""

## 川面: 暗い水。2層のゆらぎで法線を揺らし、明かり（提灯・街）の照り返しをきらめかせる。
## flash に花火の色を入れると、その色がゆらぎに沿って映る
const WATER_SHADER := """
shader_type spatial;
uniform vec3 flash : source_color = vec3(0.0);
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float height(vec2 p, float t) {
	return noise(p * 0.45 + vec2(t * 0.12, t * 0.05)) + 0.5 * noise(p * 1.3 - vec2(t * 0.18, -t * 0.1)) + 0.25 * noise(p * 3.1 + vec2(0.0, t * 0.3));
}
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world_pos.xz;
	float t = TIME;
	float e = 0.08;
	float h = height(p, t);
	float hx = height(p + vec2(e, 0.0), t) - h;
	float hz = height(p + vec2(0.0, e), t) - h;
	NORMAL_MAP = normalize(vec3(-hx / e * 0.35, -hz / e * 0.35, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = vec3(0.008, 0.014, 0.03);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	// 遠くの街明かりの照り返し（縦に伸びたきらめき）と、花火の色の映り込み
	float streak = smoothstep(0.72, 0.95, noise(vec2(p.x * 0.6, p.y * 0.05 + t * 0.4)) * (0.6 + h * 0.4));
	float far_ = smoothstep(18.0, 60.0, abs(p.x));
	vec3 city = vec3(1.0, 0.72, 0.42) * streak * far_ * 0.5;
	vec3 fw = flash * (0.25 + 0.75 * smoothstep(0.45, 0.9, h * 0.6)) * 0.35;
	EMISSION = city + fw;
}
"""

## 遠景のビル: 夜の窓明かり（ワールド座標の格子。ところどころ灯っている）
const NIGHT_BUILDING_SHADER := """
shader_type spatial;
varying vec3 world_pos;
varying vec3 local_n;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; local_n = NORMAL; }
void fragment() {
	vec3 n = abs(local_n);
	ALBEDO = vec3(0.025, 0.028, 0.04);
	ROUGHNESS = 0.7;
	if (n.y > 0.5) {
		EMISSION = vec3(0.0);
	} else {
		vec2 g = n.x > n.z ? vec2(world_pos.z, world_pos.y) : vec2(world_pos.x, world_pos.y);
		vec2 cell = g / vec2(1.7, 3.0);
		vec2 f = fract(cell);
		float win = step(0.18, f.x) * step(f.x, 0.82) * step(0.25, f.y) * step(f.y, 0.78);
		float r = hash(floor(cell) + floor(world_pos.x * 0.01) * 3.7);
		float lit = step(0.68, r);
		vec3 warm = vec3(1.0, 0.78, 0.5);
		vec3 cool = vec3(0.7, 0.82, 1.0);
		EMISSION = mix(warm, cool, step(0.9, r)) * win * lit * (0.6 + fract(r * 17.0) * 0.6);
	}
}
"""

## 花火の粒: 板をカメラに向け、丸くぼかして加算合成で光らせる（色は粒子の色 COLOR）
const SPARK_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float boost = 1.7;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = clamp(1.0 - d, 0.0, 1.0);
	a = a * a * (0.6 + 0.4 * a);
	ALBEDO = COLOR.rgb * boost * a * COLOR.a;
}
"""

const GATE_Z := [-30.0, -66.0]
const WATER_Y := -2.2          # 川面の高さ（桟橋・甲板の床が 0）
const CEILING := 6.4           # 座敷の天井
const SHOJI_H := 3.3           # 座敷の障子窓の上端
## 花火の色（菊・牡丹・柳の定番の色）
const FIREWORK_COLORS := [Color(1.0, 0.18, 0.08), Color(1.0, 0.62, 0.08), Color(0.15, 0.7, 1.0), Color(0.35, 1.0, 0.2),
	Color(1.0, 0.2, 0.7), Color(0.55, 0.3, 1.0), Color(1.0, 0.85, 0.55)]

# ---- 花火
var fw_bursts: Array[CPUParticles3D] = []
var fw_cores: Array[CPUParticles3D] = []    # 内側のもう1色（芯）
var fw_rockets: Array[Node3D] = []
var fw_next := 0
var fw_timer := 0.25
var fw_flash := 0.0                       # いまの閃光の強さ（0〜1）
var fw_flash_color := Color.WHITE
var fw_light: OmniLight3D
var water_mat: ShaderMaterial
var floor_mat: ShaderMaterial
var shoji_mat: StandardMaterial3D        # 座敷の障子（花火が上がると外からの光で色づく）
var rng := RandomNumberGenerator.new()


func _init() -> void:
	stage_title = "隅田川 屋形船"
	stage_tagline = "花火の夜、窓際族は屋形船で宴会。そこへ水上警察が乗り込んできた！\n船着き場から屋根の上まで、宴会を守り抜け！"
	half_width = 13.0
	camera_wall_margin = 2.4   # 座敷の窓際の腰掛け（客が座っている）の上にカメラが入らないようにする
	start_z = 8.0
	end_z = -100.0
	goal_pos = Vector3(0.0, 0.0, -94.0)
	zones = [
		{"name": "船着き場", "z_far": -30.0, "z_near": 8.0, "mix": {"police": 1.0}, "captain": "sergeant", "captain_at": 15},
		{"name": "屋形船の座敷", "z_far": -66.0, "z_near": -30.0, "mix": {"police": 0.7, "motor": 0.3}, "captain": "river_sergeant", "captain_at": 22},
		{"name": "屋形船の屋根", "z_far": -100.0, "z_near": -66.0, "mix": {"police": 0.6, "motor": 0.4}, "captain": "river_captain", "captain_at": 0},
	]
	start_line = "宴会です！ 乾杯です！"
	goal_objective = "屋根の上の樽からビールを注げ！（F 長押し）"
	goal_banner = "水上警察の船長 撃破！"
	goal_line = "花火がきれいです！"
	gate_open_text = "道が開いた！ 奥へ進め"
	win_banner = "屋形船、宴会続行！"
	win_result = "隅田川の花火まで宴会成功"
	views = [[Vector3(2.0, 4.0, 6.0), Vector3(0.0, 1.0, -20.0)], [Vector3(0.0, 4.5, -32.0), Vector3(0.0, 1.0, -56.0)], [Vector3(-2.0, 3.6, -68.0), Vector3(1.0, 2.0, -100.0)],
		[Vector3(7.0, 3.2, -2.0), Vector3(20.0, 0.0, -14.0)], [Vector3(-3.0, 2.6, -40.0), Vector3(-12.0, 1.0, -47.0)], [Vector3(0.0, 2.0, -74.0), Vector3(0.0, 16.0, -200.0)],
		[Vector3(-4.0, 2.6, -55.0), Vector3(-10.0, 1.0, -64.0)], [Vector3(-6.0, 2.4, -2.0), Vector3(-10.5, 1.2, -9.0)], [Vector3(3.0, 2.4, -84.0), Vector3(0.0, 1.0, -95.0)]]


func _build_stage() -> void:
	rng.seed = 5050
	# 夜: 濃紺の空。月明かりは弱く、提灯・障子・花火で照らす。遠景は街明かりでかすむ
	_build_environment({"top": Color(0.012, 0.02, 0.07), "horizon": Color(0.11, 0.08, 0.17), "ground": Color(0.02, 0.02, 0.04), "clouds": 0.16,
		"cloud_color": Color(0.14, 0.12, 0.2), "cloud_shade": Color(0.05, 0.05, 0.09),
		"sun_rot": Vector3(-55.0, 150.0, 0.0), "sun_color": Color(0.55, 0.65, 1.0), "sun_energy": 0.35, "ambient": 0.45, "ambient_color": Color(0.3, 0.36, 0.62),
		"fog": 0.0035, "fog_color": Color(0.09, 0.07, 0.14), "glow": 0.85, "exposure": 1.1, "saturation": 1.15})
	_build_floor(FLOOR_SHADER, 3.0, {"a": "wood_floor"})
	floor_mat = ((get_child(get_child_count() - 1) as MeshInstance3D).mesh as PrimitiveMesh).material
	_build_water()
	_build_pier()
	_build_zashiki()
	_build_roof()
	_build_gates()
	_build_riverside()
	_build_fireworks()


# ---------------------------------------------------------------- 小さな道具

## 2点の間に細い線（提灯の吊り紐・ロープ）を張る
func _wire(a: Vector3, b: Vector3, color: Color, thick := 0.02) -> void:
	var w := _box(Vector3(thick, thick, a.distance_to(b)), (a + b) * 0.5, color)
	w.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 提灯（Blender 製の赤提灯・原点は下端、高さ0.63m）を MultiMesh でまとめて吊るす
func _lanterns(points: Array[Vector3]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _prop_mesh("blender/azabu/lantern")
	mm.instance_count = points.size()
	for i in points.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 0.7), points[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## 柱の列の間に提灯を吊るす（垂れた紐に沿って per 個ずつ）
func _lantern_line(posts: Array[Vector3], top: float, sag: float, per: int) -> void:
	var pts: Array[Vector3] = []
	for k in posts.size() - 1:
		var a := posts[k] + Vector3(0, top, 0)
		var b := posts[k + 1] + Vector3(0, top, 0)
		var prev := a
		for s in range(1, 9):
			var u := s / 8.0
			var p := a.lerp(b, u) - Vector3(0, sin(u * PI) * sag, 0)
			_wire(prev, p, Color(0.08, 0.06, 0.05), 0.015)
			prev = p
		for s in per:
			var u := (s + 0.5) / per
			pts.append(a.lerp(b, u) - Vector3(0, sin(u * PI) * sag + 0.66, 0))
	_lanterns(pts)


func _warm_light(p: Vector3, energy := 1.6, light_range := 12.0, color := Color(1.0, 0.62, 0.32)) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 0.8
	l.position = p
	add_child(l)


## 係留・航行中の屋形船の外観（Tripo 製。全長 length に合わせて大きさを決める）。
## pos は喫水線の高さ・船の中心、yaw は船の向き。以前の Blender 製の仮の大道具は models/blender/yakatabune/yakatabune
func _yakatabune(pos: Vector3, yaw: float, length := 18.0) -> Node3D:
	# Tripo で作った屋形船（models/tripo/yakatabune/ → 04_GAME_ASSETS/models3d/tripo/yakatabune/）。船底の分だけ水に沈める
	var b := _prop("tripo/yakatabune/yakatabune", pos + Vector3(0, -0.9, 0), yaw, length, false)
	# 船の窓明かりを川面へ落とし、障子と提灯のある船の側面を外から照らす（船の中に置くと船体にさえぎられる）
	for side: float in [-1.0, 1.0]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.42)
		l.light_energy = 1.4
		l.omni_range = 8.0
		l.position = Vector3(side * 3.6, 2.6, 0)
		b.add_child(l)
	return b


## 腰掛け・縁台（宴会客が座る）。足元の中心 p、長さ length（z 方向）、座面の高さ0.42m
func _bench_seat(p: Vector3, length: float, depth := 0.6, felt := Color(0.62, 0.06, 0.05)) -> void:
	_box(Vector3(depth, 0.36, length), p + Vector3(0, 0.18, 0), Color(0.18, 0.1, 0.06))
	_box(Vector3(depth + 0.04, 0.06, length + 0.04), p + Vector3(0, 0.39, 0), felt)


# ---------------------------------------------------------------- 川面

func _build_water() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(900.0, 1100.0)
	pm.subdivide_width = 0
	water_mat = ShaderMaterial.new()
	water_mat.shader = _shader(WATER_SHADER)
	pm.material = water_mat
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = Vector3(0.0, WATER_Y, -300.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ---------------------------------------------------------------- エリア1: 船着き場

func _build_pier() -> void:
	# 桟橋の側面と杭（川面まで）
	var pz0 := start_z + 3.0
	var pz1 := -30.0
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.3, -WATER_Y + 0.05, pz0 - pz1), Vector3(side * 15.1, WATER_Y * 0.5, (pz0 + pz1) * 0.5), Color(0.16, 0.12, 0.09))
		var z := pz0 - 1.0
		while z > pz1:
			_cyl(0.2, -WATER_Y + 0.6, Vector3(side * 15.25, WATER_Y * 0.5 - 0.2, z), Color(0.12, 0.09, 0.07))
			z -= 3.0
		# 低い手すり（杭とロープ）
		var posts: Array[Vector3] = []
		z = pz0 - 0.5
		while z > pz1 + 1.0:
			_box(Vector3(0.14, 0.95, 0.14), Vector3(side * 13.7, 0.475, z), Color(0.22, 0.15, 0.1))
			posts.append(Vector3(side * 13.7, 0.0, z))
			z -= 2.4
		for k in posts.size() - 1:
			for y: float in [0.85, 0.5]:
				_wire(posts[k] + Vector3(0, y, 0), posts[k + 1] + Vector3(0, y - 0.06, 0), Color(0.72, 0.62, 0.42), 0.035)
		# 係船柱（鉄のビット）
		for bz: float in [3.0, -9.5, -22.5]:
			_prop("blender/yakatabune/bitt", Vector3(side * 12.7, 0.0, bz), PI * 0.5, 0.0, true)
	# 提灯の柱と、柱の間の提灯
	for side: float in [-1.0, 1.0]:
		var posts: Array[Vector3] = []
		for pz: float in [5.0, -3.0, -11.0, -19.0, -27.0]:
			var p := Vector3(side * 11.6, 0.0, pz)
			if side < 0.0 and pz == -11.0:
				p.x = -12.4   # 受付小屋の裏に回す
			_box(Vector3(0.16, 3.7, 0.16), p + Vector3(0, 1.85, 0), Color(0.2, 0.13, 0.08))
			_box(Vector3(0.5, 0.08, 0.08), p + Vector3(0, 3.55, 0), Color(0.2, 0.13, 0.08))
			_obstacle(Rect2(p.x - 0.15, p.z - 0.15, 0.3, 0.3), 3.7)
			posts.append(p)
		_lantern_line(posts, 3.5, 0.35, 5)
	_warm_light(Vector3(-8.5, 3.2, 1.0))
	_warm_light(Vector3(8.5, 3.2, -11.0))
	_warm_light(Vector3(-8.0, 3.2, -23.0))
	# 受付小屋（左）。窓口は通路（+X）向き
	var bo := Vector3(-10.7, 0.0, -7.0)
	surface = "wood"
	_box(Vector3(2.4, 2.4, 0.12), bo + Vector3(0, 1.2, -1.1), Color(0.55, 0.4, 0.28))
	_box(Vector3(2.4, 2.4, 0.12), bo + Vector3(0, 1.2, 1.1), Color(0.55, 0.4, 0.28))
	_box(Vector3(0.12, 2.4, 2.3), bo + Vector3(-1.15, 1.2, 0), Color(0.55, 0.4, 0.28))
	surface = ""
	_box(Vector3(0.12, 1.0, 2.3), bo + Vector3(1.15, 0.5, 0), Color(0.5, 0.36, 0.25))                     # 窓口の下の腰板
	_box(Vector3(0.12, 0.5, 2.3), bo + Vector3(1.15, 2.15, 0), Color(0.5, 0.36, 0.25))                    # 窓口の上
	_box(Vector3(0.4, 0.06, 2.2), bo + Vector3(1.25, 1.02, 0), Color(0.35, 0.22, 0.12))                   # 窓口の台
	_box(Vector3(2.2, 2.2, 2.1), bo + Vector3(0, 1.1, 0), Color(0.08, 0.06, 0.05), Color(1.0, 0.75, 0.45), 0.35)   # 中の明かり
	_box(Vector3(3.0, 0.14, 3.0), bo + Vector3(0.2, 2.5, 0), Color(0.12, 0.1, 0.09))                      # 屋根
	_box(Vector3(0.06, 0.5, 2.0), bo + Vector3(1.32, 2.15, 0), Color(0.05, 0.08, 0.25))                   # 紺の暖簾
	_sign("受付", bo + Vector3(1.36, 2.15, 0), 70, Color(1, 1, 1), PI * 0.5).outline_size = 0
	_sign("屋形船\n乗船受付", bo + Vector3(0.2, 3.05, 1.55), 60, Color(1.0, 0.9, 0.6), 0.0)
	_obstacle(Rect2(bo.x - 1.3, bo.z - 1.5, 2.9, 3.0), 2.6)
	_warm_light(bo + Vector3(1.8, 1.8, 0), 0.9, 5.0, Color(1.0, 0.78, 0.5))
	bystanders.append({"pos": bo + Vector3(0.3, 0, 0.0), "yaw": PI * 0.5, "anim": "addon/Idle_Subtle", "cfg": "vendor"})
	# 乗船を待つ浴衣の客（騒ぎに動じず、花火の話をしている）
	bystanders.append({"pos": Vector3(-8.7, 0, -9.2), "yaw": -PI * 0.5, "anim": "Idle_Talking", "cfg": "yukata"})
	bystanders.append({"pos": Vector3(-8.5, 0, -10.6), "yaw": -PI * 0.6, "anim": "addon/Idle Listening", "cfg": "yukata"})
	_obstacle(Rect2(-9.2, -11.1, 1.2, 2.4), 1.8)
	# 乗船口の看板（右・ゲートの手前）
	var sg := Vector3(9.8, 0.0, -25.0)
	for sx: float in [-1.2, 1.2]:
		_box(Vector3(0.12, 3.1, 0.12), sg + Vector3(sx, 1.55, 0), Color(0.2, 0.13, 0.08))
	_box(Vector3(2.7, 1.5, 0.1), sg + Vector3(0, 2.25, 0), Color(0.9, 0.86, 0.76), Color(1.0, 0.85, 0.6), 0.25)
	_box(Vector3(2.9, 0.12, 0.2), sg + Vector3(0, 3.06, 0), Color(0.12, 0.1, 0.09))
	_sign("屋形船「窓際丸」\n乗船口 こちら\n本日 花火見物便", sg + Vector3(0, 2.25, 0.07), 52, Color(0.12, 0.08, 0.06), 0.0).outline_size = 0
	_obstacle(Rect2(sg.x - 1.4, sg.z - 0.15, 2.8, 0.3), 3.1)
	bystanders.append({"pos": Vector3(10.9, 0, -19.6), "yaw": 0.4 + PI, "anim": "Idle_TalkingPhone", "cfg": "yukata"})
	bystanders.append({"pos": Vector3(11.0, 0, -21.2), "yaw": PI * 0.85, "anim": "Idle_FoldArms", "cfg": "commuter_b"})
	_obstacle(Rect2(10.4, -21.8, 1.2, 2.8), 1.8)
	# 係留中の屋形船（右）と、川に出ている屋形船（左）
	_yakatabune(Vector3(21.5, WATER_Y, -11.0), 0.0)
	_yakatabune(Vector3(-23.0, WATER_Y, -4.0), PI + 0.05)
	_wire(Vector3(12.7, 0.45, -9.5), Vector3(19.3, WATER_Y + 1.0, -14.0), Color(0.72, 0.62, 0.42), 0.04)
	_wire(Vector3(12.7, 0.45, 3.0), Vector3(19.6, WATER_Y + 1.0, -3.0), Color(0.72, 0.62, 0.42), 0.04)
	# 殴ると飛ぶ小物: 浮き輪・ビール瓶のケース・お銚子の箱・うちわ立て・置き提灯
	for p: Vector3 in [Vector3(-12.0, 0, 0.5), Vector3(12.0, 0, -5.5), Vector3(-12.0, 0, -16.5), Vector3(12.0, 0, -15.0)]:
		_loose_prop("blender/yakatabune/ukiwa_stand", p, PI * 0.5 if p.x < 0.0 else -PI * 0.5)
	for p: Vector3 in [Vector3(-9.0, 0, -4.6), Vector3(-8.4, 0, -4.9), Vector3(-9.0, 0.31, -4.6)]:
		_loose_prop("blender/yakatabune/beer_crate", p, randf_range(-0.2, 0.2))
	_loose_prop("blender/yakatabune/sake_crate", Vector3(-8.6, 0, -5.6), 0.3)
	for p: Vector3 in [Vector3(7.5, 0, 2.0), Vector3(-6.5, 0, -25.5)]:
		_loose_prop("blender/yakatabune/uchiwa_stand", p, randf() * TAU)
	for p: Vector3 in [Vector3(-4.8, 0, -28.3), Vector3(4.8, 0, -28.3), Vector3(-9.0, 0, -28.3), Vector3(7.6, 0, -28.3)]:
		_loose_prop("blender/yakatabune/oki_chochin", p, 0.0)


# ---------------------------------------------------------------- エリア2: 屋形船の座敷

func _build_zashiki() -> void:
	var z0 := -30.0
	var z1 := -66.0
	var mid := (z0 + z1) * 0.5
	var length := z0 - z1
	# 船体（座敷の下。川面まで）と、客室の外壁
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.4, -WATER_Y + 0.1, 72.0), Vector3(side * 15.0, WATER_Y * 0.5 - 0.05, -65.5), Color(0.85, 0.85, 0.82))
		_box(Vector3(0.44, 0.3, 72.0), Vector3(side * 15.0, -0.25, -65.5), Color(0.04, 0.06, 0.15))
		_box(Vector3(1.0, CEILING, length), Vector3(side * 13.6, CEILING * 0.5, mid), Color(0.42, 0.05, 0.04))
		# 外から見える障子窓（灯っている）
		_box(Vector3(0.06, 2.2, length - 1.0), Vector3(side * 14.12, 2.2, mid), Color(0.95, 0.85, 0.65), Color(1.0, 0.8, 0.5), 1.4)
		_box(Vector3(0.6, 0.12, length), Vector3(side * 14.4, 0.06, mid), Color(0.8, 0.8, 0.78))
	# 天井（梁）と屋根
	_box(Vector3(30.0, 0.3, length), Vector3(0.0, CEILING + 0.15, mid), Color(0.42, 0.3, 0.2))
	_box(Vector3(30.6, 0.18, length + 0.8), Vector3(0.0, CEILING + 0.4, mid), Color(0.1, 0.16, 0.14))
	var bz := z0 - 1.5
	while bz > z1 + 1.0:
		_box(Vector3(26.0, 0.2, 0.2), Vector3(0.0, CEILING - 0.1, bz), Color(0.22, 0.14, 0.08))
		bz -= 3.0
	# 内側の壁: 朱の腰板・灯る障子窓（花火の色が透ける）・長押・漆喰
	shoji_mat = StandardMaterial3D.new()
	shoji_mat.albedo_color = Color(0.95, 0.9, 0.78)
	shoji_mat.emission_enabled = true
	shoji_mat.emission = Color(1.0, 0.8, 0.55)
	shoji_mat.emission_energy_multiplier = 0.9
	shoji_mat.roughness = 0.9
	for side: float in [-1.0, 1.0]:
		var wx := side * 13.08
		_box(Vector3(0.08, 0.7, length), Vector3(wx, 0.35, mid), Color(0.5, 0.06, 0.04))
		var paper := _box(Vector3(0.05, SHOJI_H - 0.7, length), Vector3(wx, (SHOJI_H + 0.7) * 0.5, mid), Color.WHITE)
		paper.material_override = shoji_mat
		for y: float in [0.72, 1.35, 2.0, 2.65, SHOJI_H]:
			_box(Vector3(0.08, 0.05, length), Vector3(side * 13.03, y, mid), Color(0.16, 0.1, 0.06))
		var x := z0 - 0.45
		while x > z1:
			_box(Vector3(0.08, SHOJI_H - 0.7, 0.05), Vector3(side * 13.03, (SHOJI_H + 0.7) * 0.5, x), Color(0.16, 0.1, 0.06))
			x -= 0.9
		_box(Vector3(0.14, 0.18, length), Vector3(side * 13.0, SHOJI_H + 0.12, mid), Color(0.28, 0.18, 0.1))   # 長押
		surface = "wood"
		_box(Vector3(0.06, CEILING - SHOJI_H - 0.2, length), Vector3(side * 13.08, (CEILING + SHOJI_H + 0.2) * 0.5, mid), Color(0.5, 0.36, 0.24))
		surface = ""
	# 天井の提灯（4列）と照明（Web版の上限を考えて少なく大きく）
	var pts: Array[Vector3] = []
	for lx: float in [-8.5, -3.0, 3.0, 8.5]:
		_box(Vector3(0.02, 0.02, length - 2.0), Vector3(lx, 5.78, mid), Color(0.1, 0.07, 0.05))
		var lz := z0 - 2.2
		while lz > z1 + 1.5:
			pts.append(Vector3(lx, 5.12, lz))
			lz -= 2.6
	_lanterns(pts)
	for lz: float in [-35.0, -47.0, -59.0]:
		_warm_light(Vector3(0.0, 5.0, lz), 1.9, 15.0, Color(1.0, 0.7, 0.42))
	# 窓際の腰掛けと座卓（窓際族と宴会客が座っている。固定）
	var cfgs := ["yukata", "office_a", "yukata", "office_b", "yukata", "office_c"]
	var ci := 0
	for side: float in [-1.0, 1.0]:
		_bench_seat(Vector3(side * 12.45, 0.0, -45.7), 25.0, 0.6)
		_obstacle(Rect2(side * 12.45 - 0.35, -58.2, 0.7, 25.0), 1.2)
		for k in 6:
			var tz := -34.5 - k * 4.5
			# 座卓を2台つなげて、宴会の長い列にする
			for dz: float in [-0.92, 0.92]:
				_prop("blender/yakatabune/zataku", Vector3(side * 10.6, 0.0, tz + dz), PI * 0.5, 0.0, true)
			# 座布団（通路側）。殴ると飛ぶ
			for dz: float in [-1.35, -0.45, 0.45, 1.35]:
				_loose_prop("blender/yakatabune/zabuton", Vector3(side * 9.55, 0.0, tz + dz), randf_range(-0.2, 0.2))
			# 窓際の席（座卓の向こう）に座る客。いくつかは空席
			for dz: float in [-1.4, -0.5, 0.5, 1.4]:
				if (k * 4 + int(dz * 2.0 + 3.0) + int(side > 0.0)) % 3 == 2:
					continue
				bystanders.append({"pos": Vector3(side * 12.35, 0.0, tz + dz), "yaw": -side * PI * 0.5, "anim": "Sitting_Talking" if ci % 2 == 0 else "Sitting_Idle", "cfg": cfgs[ci % cfgs.size()]})
				ci += 1
	# 中央寄りの座卓（島）。座布団は殴ると飛ぶ。間を戦える広さにする
	for side: float in [-1.0, 1.0]:
		for tz: float in [-38.0, -47.0, -56.0]:
			var tp := Vector3(side * 5.9, 0.0, tz)
			for dx: float in [-0.92, 0.92]:
				_prop("blender/yakatabune/zataku", tp + Vector3(dx, 0.0, 0.0), 0.0, 0.0, true)
			for dx: float in [-1.35, -0.45, 0.45, 1.35]:
				for dz: float in [-0.8, 0.8]:
					_loose_prop("blender/yakatabune/zabuton", tp + Vector3(dx, 0.0, dz), randf_range(-0.3, 0.3))
	# カラオケの小上がり（左の奥）
	var ka := Vector3(-9.8, 0.0, -63.4)
	_box(Vector3(3.4, 0.3, 2.6), ka + Vector3(0, 0.15, 0), Color(0.3, 0.2, 0.12))
	_box(Vector3(3.3, 0.02, 2.5), ka + Vector3(0, 0.31, 0), Color(0.62, 0.6, 0.36))
	_box(Vector3(1.6, 0.95, 0.12), ka + Vector3(0, 1.55, -1.1), Color(0.04, 0.04, 0.05))
	_box(Vector3(1.48, 0.83, 0.02), ka + Vector3(0, 1.55, -1.03), Color(0.2, 0.3, 0.8), Color(0.4, 0.6, 1.0), 1.6)
	_sign("♪ 隅田川 花火音頭 ♪", ka + Vector3(0, 1.7, -1.01), 32, Color(1, 1, 1), 0.0)
	_box(Vector3(0.5, 0.75, 0.4), ka + Vector3(0, 0.67, -1.0), Color(0.12, 0.1, 0.09))
	_box(Vector3(0.03, 1.2, 0.03), ka + Vector3(0.9, 0.9, 0.2), Color(0.6, 0.6, 0.62), Color.BLACK, 0.0, null, 0.8)
	_box(Vector3(1.6, 0.45, 0.06), ka + Vector3(0, 2.4, -1.15), Color(0.5, 0.06, 0.04))
	_sign("宴会カラオケ", ka + Vector3(0, 2.4, -1.11), 48, Color(1.0, 0.9, 0.6), 0.0).outline_size = 0
	bystanders.append({"pos": ka + Vector3(0.6, 0.3, 0.1), "yaw": 0.3, "anim": "Idle_Talking", "cfg": "office_b"})
	_obstacle(Rect2(ka.x - 1.7, ka.z - 1.3, 3.4, 2.6), 1.8)
	# 右の奥: 生ビールの在庫（ケース・お銚子の箱は殴ると飛ぶ）とうちわ立て
	for p: Vector3 in [Vector3(10.6, 0, -63.6), Vector3(11.2, 0, -64.4), Vector3(10.6, 0.31, -63.6), Vector3(9.9, 0, -64.6)]:
		_loose_prop("blender/yakatabune/beer_crate", p, randf_range(-0.3, 0.3))
	_loose_prop("blender/yakatabune/sake_crate", Vector3(11.8, 0, -62.6), 0.2)
	_loose_prop("blender/yakatabune/sake_crate", Vector3(8.8, 0, -63.4), -0.4)
	for p: Vector3 in [Vector3(-5.8, 0, -64.6), Vector3(6.4, 0, -64.6), Vector3(-6.8, 0, -31.2), Vector3(6.8, 0, -31.2)]:
		_loose_prop("blender/yakatabune/uchiwa_stand", p, randf() * TAU)
	for p: Vector3 in [Vector3(-11.6, 0, -31.4), Vector3(11.6, 0, -31.4), Vector3(-7.6, 0, -64.8), Vector3(8.2, 0, -61.8)]:
		_loose_prop("blender/yakatabune/oki_chochin", p, 0.0)
	# 床の空き瓶（飲み終わり）
	for k in 10:
		var bottle := _cyl(0.035, 0.24, Vector3(rng.randf_range(-11.0, 11.0), 0.035, rng.randf_range(-64.0, -32.0)), Color(0.22, 0.07, 0.01))
		bottle.rotation.z = PI * 0.5
		bottle.rotation.y = rng.randf() * TAU


# ---------------------------------------------------------------- エリア3: 屋形船の屋根

func _build_roof() -> void:
	var z0 := -66.0
	var z1 := end_z
	# 船首の側面（甲板の先。川面まで）
	_box(Vector3(30.4, -WATER_Y + 0.1, 0.4), Vector3(0.0, WATER_Y * 0.5 - 0.05, end_z - 3.2), Color(0.85, 0.85, 0.82))
	_box(Vector3(30.4, 0.3, 0.44), Vector3(0.0, -0.25, end_z - 3.2), Color(0.04, 0.06, 0.15))
	# 低い朱塗りの手すり（左右と船首）
	for side: float in [-1.0, 1.0]:
		var z := z0 - 0.4
		while z > z1 - 1.5:
			_box(Vector3(0.12, 0.95, 0.12), Vector3(side * 13.7, 0.475, z), Color(0.55, 0.06, 0.04))
			z -= 2.0
		for y: float in [0.92, 0.5]:
			_box(Vector3(0.08, 0.08, z0 - z1 + 1.5), Vector3(side * 13.7, y, (z0 + z1 - 1.5) * 0.5), Color(0.55, 0.06, 0.04))
	var bx := -13.7
	while bx <= 13.71:
		_box(Vector3(0.12, 0.95, 0.12), Vector3(bx, 0.475, end_z - 1.6), Color(0.55, 0.06, 0.04))
		bx += 2.0
	for y: float in [0.92, 0.5]:
		_box(Vector3(27.5, 0.08, 0.08), Vector3(0.0, y, end_z - 1.6), Color(0.55, 0.06, 0.04))
	# 提灯の柱と提灯の列（甲板の左右）
	for side: float in [-1.0, 1.0]:
		var posts: Array[Vector3] = []
		for pz: float in [-68.0, -76.0, -84.0, -92.0, -100.0]:
			var p := Vector3(side * 12.6, 0.0, pz)
			_box(Vector3(0.14, 3.4, 0.14), p + Vector3(0, 1.7, 0), Color(0.12, 0.08, 0.05))
			_obstacle(Rect2(p.x - 0.15, p.z - 0.15, 0.3, 0.3), 3.4)
			posts.append(p)
		_lantern_line(posts, 3.25, 0.3, 5)
	_warm_light(Vector3(-9.0, 3.0, -72.0), 1.5)
	_warm_light(Vector3(9.0, 3.0, -82.0), 1.5)
	_warm_light(Vector3(-6.0, 3.0, -92.0), 1.5)
	# ゴール: ビール樽（正面＝注ぎ口が手前）と、のぼりの看板
	var g := goal_pos
	_prop("blender/yakatabune/beer_taru", g, 0.0, 0.0, false)
	_obstacle(Rect2(g.x - 0.8, g.z - 0.65, 1.6, 1.5), 1.8)
	for sx: float in [-1.1, 1.1]:
		_box(Vector3(0.1, 2.9, 0.1), g + Vector3(sx, 1.45, -0.9), Color(0.12, 0.08, 0.05))
	_box(Vector3(2.4, 0.7, 0.08), g + Vector3(0, 2.6, -0.9), Color(0.95, 0.9, 0.78), Color(1.0, 0.85, 0.6), 0.3)
	_sign("生ビール 樽出し", g + Vector3(0, 2.6, -0.85), 64, Color(0.5, 0.06, 0.04), 0.0).outline_size = 0
	_add_goal_glow(Color(1.0, 0.8, 0.45))
	# 樽の前で乾杯を待つ客
	bystanders.append({"pos": g + Vector3(-2.2, 0, -0.4), "yaw": PI * 0.2, "anim": "Idle_Talking", "cfg": "yukata"})
	bystanders.append({"pos": g + Vector3(2.2, 0, -0.4), "yaw": -PI * 0.2, "anim": "addon/Idle Listening", "cfg": "office_a"})
	_obstacle(Rect2(g.x - 2.7, g.z - 0.9, 1.0, 1.0), 1.8)
	_obstacle(Rect2(g.x + 1.7, g.z - 0.9, 1.0, 1.0), 1.8)
	# 花火を見物する縁台（毛氈）と客
	var cfgs := ["yukata", "yukata", "office_c", "yukata"]
	var ci := 0
	for side: float in [-1.0, 1.0]:
		for ez: float in [-80.0, -88.0]:
			var ep := Vector3(side * 11.0, 0.0, ez)
			_bench_seat(ep, 2.2, 0.6)
			_obstacle(Rect2(ep.x - 0.4, ep.z - 1.15, 0.8, 2.3), 1.2)
			for dz: float in [-0.5, 0.5]:
				bystanders.append({"pos": ep + Vector3(side * -0.08, 0, dz), "yaw": -side * PI * 0.5, "anim": "Sitting_Idle" if ci % 2 else "Sitting_Talking", "cfg": cfgs[ci % cfgs.size()]})
				ci += 1
	# 手すりにもたれて花火を見る客
	bystanders.append({"pos": Vector3(-12.2, 0, -71.5), "yaw": PI * 0.75, "anim": "addon/Idle_Subtle", "cfg": "yukata"})
	bystanders.append({"pos": Vector3(12.2, 0, -96.5), "yaw": -PI * 0.8, "anim": "Idle_TalkingPhone", "cfg": "yukata"})
	_obstacle(Rect2(-12.7, -72.0, 1.0, 1.0), 1.8)
	_obstacle(Rect2(11.7, -97.0, 1.0, 1.0), 1.8)
	# 殴ると飛ぶ小物
	for p: Vector3 in [Vector3(-10.4, 0, -69.0), Vector3(10.4, 0, -98.4), Vector3(9.8, 0, -69.2)]:
		_loose_prop("blender/yakatabune/uchiwa_stand", p, randf() * TAU)
	for p: Vector3 in [Vector3(-2.6, 0, -92.4), Vector3(2.6, 0, -92.4), Vector3(-12.0, 0, -77.0), Vector3(12.0, 0, -77.0), Vector3(-6.0, 0, -68.2), Vector3(6.0, 0, -68.2)]:
		_loose_prop("blender/yakatabune/oki_chochin", p, 0.0)
	for p: Vector3 in [Vector3(-12.1, 0, -84.0), Vector3(12.1, 0, -92.0)]:
		_loose_prop("blender/yakatabune/ukiwa_stand", p, PI * 0.5 if p.x < 0.0 else -PI * 0.5)
	for p: Vector3 in [Vector3(-6.0, 0, -98.2), Vector3(-6.6, 0, -98.6), Vector3(-6.0, 0.31, -98.2), Vector3(6.2, 0, -98.4)]:
		_loose_prop("blender/yakatabune/beer_crate", p, randf_range(-0.3, 0.3))
	_loose_prop("blender/yakatabune/sake_crate", Vector3(7.0, 0, -98.6), 0.3)
	for p: Vector3 in [Vector3(-10.2, 0, -79.4), Vector3(10.2, 0, -87.4), Vector3(-10.2, 0, -88.6)]:
		_loose_prop("blender/yakatabune/zabuton", p, randf_range(-0.3, 0.3))


# ---------------------------------------------------------------- ゲート（乗船口の障子戸・屋根へ上がる簾）

func _build_gates() -> void:
	# ゲート1: 乗船口（客室の前面）。上の鴨居と看板・軒の提灯は固定、障子戸が左右に開く
	var gz: float = GATE_Z[0]
	_box(Vector3(30.0, CEILING + 0.3 - 5.0, 0.5), Vector3(0.0, (CEILING + 0.3 + 5.0) * 0.5, gz), Color(0.06, 0.05, 0.05))
	_box(Vector3(30.0, 0.25, 0.52), Vector3(0.0, 5.12, gz), Color(0.5, 0.06, 0.04))
	_box(Vector3(31.0, 0.14, 1.6), Vector3(0.0, CEILING + 0.3, gz + 0.6), Color(0.1, 0.16, 0.14))   # 軒
	_box(Vector3(8.0, 0.95, 0.08), Vector3(0.0, 5.85, gz + 0.27), Color(0.92, 0.86, 0.7), Color(1.0, 0.85, 0.6), 0.3)
	_sign("屋形船　窓際丸", Vector3(0.0, 5.85, gz + 0.32), 110, Color(0.08, 0.05, 0.04), 0.0).outline_size = 0
	var eave: Array[Vector3] = []
	for k in 16:
		var x := -14.0 + k * (28.0 / 15.0)
		if absf(x) < 4.5:
			continue
		eave.append(Vector3(x, CEILING - 0.48, gz + 1.15))
	_lanterns(eave)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.6, CEILING, 0.6), Vector3(side * 13.3, CEILING * 0.5, gz + 0.05), Color(0.06, 0.05, 0.05))
	var gate := Node3D.new()
	gate.position = Vector3(0.0, 0.0, gz)
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position = Vector3(side * half_width * 0.5, 0.0, 0.0)
		gate.add_child(half)
		for k in 4:
			var px := (k - 1.5) * 3.25
			_shoji_door(half, Vector3(px, 0.0, 0.0))
	_add_gate(gate, "slide")
	# ゲート2: 屋根へ上がる簾（巻き上がる）。上の壁は固定
	gz = GATE_Z[1]
	_box(Vector3(28.0, CEILING + 0.3 - 5.0, 0.4), Vector3(0.0, (CEILING + 0.3 + 5.0) * 0.5, gz), Color(0.28, 0.18, 0.1))
	_box(Vector3(5.0, 0.6, 0.06), Vector3(0.0, 5.6, gz + 0.22), Color(0.92, 0.86, 0.7))
	_sign("↑ 屋根の上へ（花火見物）", Vector3(0.0, 5.6, gz + 0.26), 56, Color(0.4, 0.05, 0.03), 0.0).outline_size = 0
	var blind := Node3D.new()
	blind.position = Vector3(0.0, 0.0, gz)
	_box(Vector3(26.0, 5.0, 0.05), Vector3(0.0, 2.5, 0.0), Color(0.66, 0.56, 0.32), Color.BLACK, 0.0, blind)
	var y := 0.12
	while y < 5.0:
		_box(Vector3(26.0, 0.018, 0.07), Vector3(0.0, y, 0.0), Color(0.36, 0.28, 0.14), Color.BLACK, 0.0, blind)
		y += 0.16
	for x: float in [-9.0, -3.0, 3.0, 9.0]:
		_box(Vector3(0.03, 5.0, 0.08), Vector3(x, 2.5, 0.0), Color(0.5, 0.06, 0.04), Color.BLACK, 0.0, blind)
	_sign("宴会中\n屋根の上は 花火見物席", Vector3(0.0, 2.6, 0.06), 70, Color(0.3, 0.05, 0.03), 0.0, blind).outline_size = 0
	_add_gate(blind, "up")


## 障子戸1枚（幅3.25m・高さ5m）: 灯った障子紙・黒い框・桟・朱の腰板
func _shoji_door(parent: Node3D, p: Vector3) -> void:
	var paper := _box(Vector3(3.15, 4.35, 0.06), p + Vector3(0, 2.95, 0), Color(0.96, 0.9, 0.76), Color(1.0, 0.8, 0.52), 0.9, parent)
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(Vector3(3.15, 0.8, 0.1), p + Vector3(0, 0.4, 0), Color(0.45, 0.05, 0.04), Color.BLACK, 0.0, parent)
	var frame := Color(0.06, 0.05, 0.04)
	for sx: float in [-1.55, 1.55]:
		_box(Vector3(0.1, 5.0, 0.12), p + Vector3(sx, 2.5, 0), frame, Color.BLACK, 0.0, parent)
	_box(Vector3(3.2, 0.1, 0.12), p + Vector3(0, 4.95, 0), frame, Color.BLACK, 0.0, parent)
	for k in 3:
		_box(Vector3(0.035, 4.3, 0.1), p + Vector3(-0.78 + k * 0.78, 2.95, 0), frame, Color.BLACK, 0.0, parent)
	for k in 5:
		_box(Vector3(3.1, 0.035, 0.1), p + Vector3(0, 1.5 + k * 0.72, 0), frame, Color.BLACK, 0.0, parent)


# ---------------------------------------------------------------- 遠景: 両岸の街明かりとアーチ橋

func _build_riverside() -> void:
	# 両岸の護岸と、遊歩道の街灯
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.35
	lamp_mesh.height = 0.7
	lamp_mesh.radial_segments = 8
	lamp_mesh.rings = 4
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.85, 0.6)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.78, 0.5)
	lamp_mat.emission_energy_multiplier = 4.0
	lamp_mesh.material = lamp_mat
	var lamps := MultiMesh.new()
	lamps.transform_format = MultiMesh.TRANSFORM_3D
	lamps.mesh = lamp_mesh
	var lp: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		_box(Vector3(8.0, 4.0, 900.0), Vector3(side * 70.0, WATER_Y + 2.0, -330.0), Color(0.16, 0.16, 0.18))
		var z := 100.0
		while z > -760.0:
			lp.append(Vector3(side * 66.5, WATER_Y + 4.8, z))
			z -= 14.0
	lamps.instance_count = lp.size()
	for i in lp.size():
		lamps.set_instance_transform(i, Transform3D(Basis(), lp[i]))
	var lmi := MultiMeshInstance3D.new()
	lmi.multimesh = lamps
	lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lmi)
	# 両岸のビル（夜の窓明かり）
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	var bmat := ShaderMaterial.new()
	bmat.shader = _shader(NIGHT_BUILDING_SHADER)
	bm.material = bmat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm
	var xf: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		var z := 120.0
		while z > -800.0:
			var w := rng.randf_range(14.0, 30.0)
			var d := rng.randf_range(14.0, 26.0)
			var h := rng.randf_range(10.0, 42.0) * (1.6 if rng.randf() < 0.15 else 1.0)
			var x := side * rng.randf_range(100.0, 120.0)
			xf.append(Transform3D(Basis().scaled(Vector3(d, h, w)), Vector3(x, WATER_Y + h * 0.5, z - w * 0.5)))
			if rng.randf() < 0.7:
				var h2 := rng.randf_range(20.0, 70.0)
				xf.append(Transform3D(Basis().scaled(Vector3(d, h2, w * 0.8)), Vector3(x + side * rng.randf_range(30.0, 70.0), WATER_Y + h2 * 0.5, z - w * 0.5)))
			z -= w + rng.randf_range(2.0, 8.0)
	# 正面の遠くの街並み（川の行き止まりの先）
	for k in 30:
		var h := rng.randf_range(20.0, 80.0)
		xf.append(Transform3D(Basis().scaled(Vector3(rng.randf_range(20.0, 40.0), h, 20.0)), Vector3(rng.randf_range(-200.0, 200.0), WATER_Y + h * 0.5, rng.randf_range(-830.0, -900.0))))
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# ライトアップされたアーチ橋（手前）と、桁橋（奥）
	_arch_bridge(-250.0, Color(0.35, 0.75, 1.0))
	_girder_bridge(-520.0, Color(0.45, 1.0, 0.6))
	# 川に出ている屋形船（花火見物）
	_yakatabune(Vector3(34.0, WATER_Y, -92.0), 0.12)
	_yakatabune(Vector3(-36.0, WATER_Y, -150.0), PI - 0.1)
	_yakatabune(Vector3(28.0, WATER_Y, -200.0), 0.05)
	_yakatabune(Vector3(-30.0, WATER_Y, -40.0), PI + 0.08)


## アーチ橋（川幅いっぱいの1径間。2本のアーチ・吊り材・桁・欄干の灯り）。アーチを淡い色でライトアップする
func _arch_bridge(z: float, glow: Color) -> void:
	var span := 136.0
	var deck_y := WATER_Y + 9.0
	var rise := 24.0
	var steel := Color(0.12, 0.14, 0.18)
	_box(Vector3(span + 10.0, 1.6, 16.0), Vector3(0.0, deck_y, z), Color(0.1, 0.1, 0.12))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(span + 10.0, 0.25, 0.25), Vector3(0.0, deck_y + 1.4, z + side * 7.8), Color(glow.r * 0.6, glow.g * 0.6, glow.b * 0.6), Color(1.0, 0.85, 0.6), 2.5)
		_box(Vector3(6.0, deck_y - WATER_Y + 2.0, 18.0), Vector3(side * (span * 0.5 + 1.0), (deck_y + WATER_Y) * 0.5, z), Color(0.2, 0.2, 0.22))
	var n := 28
	for dz: float in [-7.0, 7.0]:
		var prev := Vector3.ZERO
		for i in n + 1:
			var u := float(i) / n
			var x := lerpf(-span * 0.5, span * 0.5, u)
			var p := Vector3(x, deck_y + rise * (1.0 - pow(2.0 * u - 1.0, 2.0)), z + dz)
			if i > 0:
				var seg := _box(Vector3(1.2, 1.4, p.distance_to(prev) + 0.3), (p + prev) * 0.5, steel, glow, 2.2)
				seg.look_at(p, Vector3.UP)
				# 吊り材
				var hx := (p + prev) * 0.5
				var hh := hx.y - deck_y
				if hh > 1.5:
					_box(Vector3(0.25, hh, 0.25), Vector3(hx.x, deck_y + hh * 0.5, hx.z), steel, glow, 0.8)
			prev = p


## 桁橋（3本の橋脚・欄干の灯りの列）
func _girder_bridge(z: float, glow: Color) -> void:
	var span := 140.0
	var deck_y := WATER_Y + 8.0
	_box(Vector3(span, 2.2, 14.0), Vector3(0.0, deck_y, z), Color(0.14, 0.15, 0.18), glow, 0.25)
	for x: float in [-35.0, 0.0, 35.0]:
		_box(Vector3(4.0, deck_y - WATER_Y, 10.0), Vector3(x, (deck_y + WATER_Y) * 0.5, z), Color(0.2, 0.2, 0.22))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(span, 0.3, 0.3), Vector3(0.0, deck_y + 1.6, z + side * 6.8), glow, glow, 3.0)


# ---------------------------------------------------------------- 花火

func _build_fireworks() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var spark := ShaderMaterial.new()
	spark.shader = _shader(SPARK_SHADER)
	quad.material = spark
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(0.6, 0.8))
	fade.add_point(Vector2(1.0, 0.0))
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	ramp.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	ramp.add_point(0.55, Color(1.0, 1.0, 1.0, 0.9))
	for i in 6:
		var p := CPUParticles3D.new()
		p.mesh = quad
		p.amount = 150
		p.lifetime = 2.6
		p.one_shot = true
		p.explosiveness = 0.97
		p.emitting = false
		p.local_coords = false
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 19.0
		p.initial_velocity_max = 21.0
		p.damping_min = 8.5
		p.damping_max = 9.5
		p.gravity = Vector3(0, -1.6, 0)
		p.scale_amount_min = 1.4
		p.scale_amount_max = 2.0
		p.scale_amount_curve = fade
		p.color_ramp = ramp
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
		add_child(p)
		fw_bursts.append(p)
		var core := p.duplicate() as CPUParticles3D
		core.amount = 60
		add_child(core)
		fw_cores.append(core)
		# 打ち上げの火の玉（上昇中に火の粉を引く）
		var rocket := CPUParticles3D.new()
		rocket.mesh = quad
		rocket.amount = 24
		rocket.lifetime = 0.6
		rocket.emitting = false
		rocket.local_coords = false
		rocket.direction = Vector3.DOWN
		rocket.spread = 12.0
		rocket.initial_velocity_min = 0.5
		rocket.initial_velocity_max = 1.5
		rocket.gravity = Vector3(0, -2.0, 0)
		rocket.scale_amount_min = 0.5
		rocket.scale_amount_max = 0.8
		rocket.scale_amount_curve = fade
		rocket.color = Color(1.0, 0.75, 0.4)
		rocket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rocket)
		fw_rockets.append(rocket)
	# 花火の閃光（1つだけ。プレイヤーの頭上で、上がった花火の色に一瞬光る）
	fw_light = OmniLight3D.new()
	fw_light.light_energy = 0.0
	fw_light.omni_range = 60.0
	fw_light.omni_attenuation = 0.5
	fw_light.shadow_enabled = false
	add_child(fw_light)


func update(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	fw_timer -= delta
	if fw_timer <= 0.0:
		_launch_firework(cam)
		# たまに2発続けて上がる
		fw_timer = rng.randf_range(0.25, 0.5) if rng.randf() < 0.25 else rng.randf_range(1.0, 2.4)
	# 閃光を弱めていく。川面・床・障子・明かりがその色に染まる
	fw_flash = maxf(fw_flash - delta * 1.4, 0.0)
	var f := fw_flash * fw_flash
	var tint := Color(fw_flash_color.r * f, fw_flash_color.g * f, fw_flash_color.b * f)
	water_mat.set_shader_parameter("flash", tint)
	floor_mat.set_shader_parameter("flash", tint * 0.3)
	shoji_mat.emission = Color(1.0, 0.8, 0.55).lerp(fw_flash_color, f * 0.7)
	shoji_mat.emission_energy_multiplier = 0.9 + f * 1.6
	fw_light.light_color = fw_flash_color
	fw_light.light_energy = f * 1.0
	fw_light.position = cam.position + Vector3(0.0, 18.0, -30.0)


## 1発打ち上げる: カメラの前方の遠く（または真上）から火の玉が上がり、上で開いて光の粒が広がって消える
func _launch_firework(cam: Camera3D) -> void:
	var i := fw_next
	fw_next = (fw_next + 1) % fw_bursts.size()
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right := fwd.cross(Vector3.UP)
	# 上がる場所は3通り: 屋根の上ではときどき真上（near）、半分ほどは左右の川の上に低め（戦闘中の見下ろしのカメラにも映る）、
	# 残りは正面の遠く高く（画面の上端に開く）
	var near := rng.randf() < 0.18 and cam.position.z < -70.0
	var side_ := not near and rng.randf() < 0.55
	var top: Vector3
	var sc: float
	if near:
		top = cam.position + fwd * rng.randf_range(35.0, 50.0) + right * rng.randf_range(-12.0, 12.0)
		top.y = rng.randf_range(16.0, 22.0)
		sc = 0.7
	elif side_:
		top = cam.position + fwd * rng.randf_range(50.0, 85.0) + right * (rng.randf_range(28.0, 45.0) * (-1.0 if rng.randf() < 0.5 else 1.0))
		top.y = rng.randf_range(6.5, 10.0)
		sc = 0.75
	else:
		var dist := rng.randf_range(140.0, 230.0)
		top = cam.position + fwd * dist + right * rng.randf_range(-0.45, 0.45) * dist * 0.6
		top.y = 0.08 * dist + rng.randf_range(4.0, 10.0)
		sc = dist / 140.0
	var col: Color = FIREWORK_COLORS[rng.randi() % FIREWORK_COLORS.size()]
	var burst := fw_bursts[i]
	burst.initial_velocity_min = 19.0 * sc
	burst.initial_velocity_max = 21.0 * sc
	burst.scale_amount_min = 0.8 * sc
	burst.scale_amount_max = 1.2 * sc
	burst.color = Color(col.r, col.g, col.b, 1.0)
	# 芯: 半分の大きさに、別の色で開く
	var core := fw_cores[i]
	var col2: Color = FIREWORK_COLORS[rng.randi() % FIREWORK_COLORS.size()]
	core.initial_velocity_min = 9.0 * sc
	core.initial_velocity_max = 10.5 * sc
	core.scale_amount_min = 0.8 * sc
	core.scale_amount_max = 1.1 * sc
	core.color = Color(col2.r, col2.g, col2.b, 1.0)
	var rocket := fw_rockets[i]
	var rise := 1.0
	rocket.position = top - Vector3(0, top.y - WATER_Y, 0)
	rocket.restart()
	rocket.emitting = true
	var tw := create_tween()
	tw.tween_property(rocket, "position", top, rise).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		rocket.emitting = false
		burst.position = top
		burst.restart()
		burst.emitting = true
		core.position = top
		core.restart()
		core.emitting = true
		fw_flash = minf(1.0, fw_flash + (1.0 if near else 0.75))
		fw_flash_color = col)


## 雑魚の出どころ: 船着き場・屋根は左右の縁（川から上がってくる）、座敷は座卓の間の通路
func spawn_point(zone_index: int, z: Dictionary) -> Vector3:
	var side := -1.0 if randf() < 0.5 else 1.0
	var x := side * (8.5 if zone_index == 1 else half_width - 1.4)
	return free_point(Vector3(x, 0.0, randf_range(z.z_far + 2.0, z.z_near - 2.0)))


func respawn_point(player_pos: Vector3, z: Dictionary) -> Vector3:
	var side := -1.0 if player_pos.x > 0.0 else 1.0
	return free_point(Vector3(side * 8.0, 0.0, clampf(player_pos.z - 4.0, z.z_far + 2.0, z.z_near - 2.0)))
