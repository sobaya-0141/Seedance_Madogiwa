extends "res://stage_base.gd"
## ステージ4: 赤坂 大逃走（年表 第十話「逃走」）。夕暮れから夜の赤坂を、やめ太郎の賞金2億を狙う賞金稼ぎから逃げる。
## 赤坂見附交差点（頭上を首都高の高架が横切る）→ 検問 → 一ツ木通り（雑居ビルと袖看板の飲み屋街）→ イベント設営の柵 →
## サカス前広場（冬のスケートリンク・大型ビジョン・イルミネーション。奥のキッチンカーがゴール）。
## 店名・看板はすべて一般名詞（実在の店・ブランドは出さない）。やめ太郎本人は出さず、手配書だけ貼る。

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
	float rough_add = 0.0;
	float metal = 0.0;
	// どこが車道か: 交差点（z > -30）は |x| < 8.5 と横の通り（z -11〜-21）、一ツ木通りは |x| < 4.2
	bool cross_street = w.y < -11.0 && w.y > -21.0;
	bool road = (w.y > -30.0 && (ax < 8.5 || cross_street)) || (w.y <= -30.0 && w.y > -66.5 && ax < 4.2);
	bool rink = w.x > -11.4 && w.x < -4.4 && w.y < -71.0 && w.y > -89.0;
	if (rink) {
		// スケートリンクの氷: 白っぽい青、滑らか。滑った跡の細い線
		float scratch = noise(vec2(w.x * 3.0 + w.y * 0.7, w.y * 9.0)) * noise(w * 1.7);
		col = vec3(0.78, 0.88, 0.96) * (0.92 + scratch * 0.12);
		arm = vec3(1.0, 0.05, 0.0);
		nm = vec3(0.5, 0.5, 1.0);
		rough_add = scratch * 0.12;
	} else if (road) {
		// 車道: アスファルト（b）。白線・横断歩道、ところどころ水たまり（街の明かりが映る）
		vec2 uv = w / 4.0;
		col = texture(b_diff, uv).rgb * 1.05;
		arm = texture(b_arm, uv).rgb;
		nm = texture(b_nor, uv).rgb;
		float paint = 0.0;
		if (w.y > -30.0) {
			// 交差点: 車線の破線、横断歩道（本線をまたぐ2本と、横の通りをまたぐ左右2本）、停止線
			if (!cross_street) {
				paint = max(paint, step(abs(ax - 4.2), 0.07) * step(0.5, fract(w.y / 6.0)));
				paint = max(paint, step(ax, 0.12) * step(abs(ax - 0.0), 0.12));
			}
			bool zebra_main = (w.y < -6.5 && w.y > -10.0) || (w.y < -22.0 && w.y > -25.5);
			if (zebra_main && ax < 8.4) paint = max(paint, step(0.5, fract(w.x / 1.1)));
			bool zebra_side = cross_street && ax > 9.0 && ax < 12.2 && w.y < -11.6 && w.y > -20.4;
			if (zebra_side) paint = max(paint, step(0.5, fract(w.y / 1.1)));
			if (abs(w.y + 5.6) < 0.2 && w.x > 0.2 && w.x < 8.3) paint = 1.0;
			if (abs(w.y + 26.0) < 0.2 && w.x < -0.2 && w.x > -8.3) paint = 1.0;
		} else {
			// 一ツ木通り: 路側の白線と、交差点の手前の「止まれ」の線
			paint = max(paint, step(abs(ax - 3.95), 0.06));
		}
		col = mix(col, vec3(0.86) * (0.85 + arm.r * 0.15), paint);
		float puddle = smoothstep(0.74, 0.78, noise(w * 0.45 + vec2(4.0, 9.0))) * (1.0 - paint);
		col *= 1.0 - puddle * 0.1;
		rough_add = -puddle * 0.9;
		nm = mix(nm, vec3(0.5, 0.5, 1.0), puddle);
	} else if (w.y < -66.5) {
		// サカス前広場: 大判の石張り（c）。2色の市松と、細い目地
		vec2 uv = w / 3.2;
		col = texture(c_diff, uv).rgb;
		col = mix(col, vec3(dot(col, vec3(0.333))), 0.5) * 1.1;
		vec2 cell = floor(w / 1.6);
		col *= mod(cell.x + cell.y, 2.0) < 1.0 ? 1.0 : 0.82;
		arm = texture(c_arm, uv).rgb;
		nm = texture(c_nor, uv).rgb;
		vec2 g = abs(fract(w / 1.6) - 0.5);
		col *= 1.0 - step(0.485, max(g.x, g.y)) * 0.4;
		rough_add = -0.2;
	} else {
		// 歩道: 敷石（a）。縁石と点字ブロック。一ツ木通りは赤みのある煉瓦色
		vec2 uv = w / 2.5;
		col = texture(a_diff, uv).rgb;
		col = mix(col, vec3(dot(col, vec3(0.333))), 0.5) * 1.15;
		if (w.y <= -30.0) col *= vec3(1.08, 0.86, 0.78);
		arm = texture(a_arm, uv).rgb;
		nm = texture(a_nor, uv).rgb;
		float curb = w.y > -30.0 ? 8.5 : 4.2;
		if (ax < curb + 0.3) col = vec3(0.6, 0.6, 0.58) * (0.8 + arm.r * 0.3);
		if (abs(ax - curb - 0.8) < 0.16) col = vec3(0.95, 0.78, 0.15) * (0.7 + arm.r * 0.4);
	}
	ALBEDO = col;
	ROUGHNESS = clamp(arm.g + rough_add, 0.04, 1.0);
	METALLIC = metal;
	AO = arm.r;
	NORMAL_MAP = nm;
}
"""

## サカス前の大型ビジョン: 走る光の帯・走査線・画素の格子。mode 0 = 手配書（赤）、1 = イルミネーションの告知（青）
const SCREEN_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float mode = 0.0;
void fragment() {
	vec2 uv = UV;
	float t = TIME;
	vec3 a = mix(vec3(0.55, 0.06, 0.02), vec3(0.04, 0.12, 0.45), mode);
	vec3 b = mix(vec3(1.0, 0.55, 0.1), vec3(0.4, 0.8, 1.0), mode);
	float band = 0.5 + 0.5 * sin((uv.x * 3.0 - uv.y * 2.0) * 3.14159 + t * 1.6);
	vec3 col = mix(a, b, band * 0.55);
	// 縁の光る枠
	vec2 e = min(uv, 1.0 - uv);
	col = mix(col, b * 1.4, step(min(e.x, e.y * 1.8), 0.025));
	// 画素の格子と走査線
	vec2 px = fract(uv * vec2(192.0, 108.0));
	col *= 0.72 + 0.28 * step(0.18, px.x) * step(0.18, px.y);
	col *= 0.9 + 0.1 * sin(uv.y * 600.0 + t * 8.0);
	ALBEDO = col * 1.6;
}
"""

const GATE_Z := [-30.0, -66.0]
## 一ツ木通りの雑居ビル（Blender 製・幅6m）: [階数, 袖看板の枠の位置（モデルの x の向き）]
const ZAKKYO := {"zakkyo_a": [7, 1.0], "zakkyo_b": [6, -1.0], "zakkyo_c": [8, 1.0], "zakkyo_d": [5, -1.0]}
## 袖看板に入る店（一般名詞だけ）
const TENANTS := ["居酒屋", "焼肉", "やきとり", "スナック", "カラオケ", "中華", "寿司", "炉端", "もつ鍋", "BAR", "韓国料理", "ワイン", "おでん", "天ぷら", "ラーメン", "串カツ", "割烹", "餃子", "そば", "麻雀"]
## 袖看板の色: [板の色, 文字の色]（板は内側から光る）
const SIGN_COLORS := [[Color(0.98, 0.96, 0.9), Color(0.75, 0.05, 0.05)], [Color(1.0, 0.85, 0.1), Color(0.08, 0.06, 0.05)],
	[Color(0.8, 0.06, 0.08), Color(1, 1, 1)], [Color(0.08, 0.12, 0.45), Color(1, 1, 1)], [Color(0.95, 0.35, 0.6), Color(1, 1, 1)],
	[Color(0.05, 0.45, 0.25), Color(1, 1, 0.9)], [Color(0.35, 0.1, 0.5), Color(1.0, 0.9, 0.3)], [Color(0.05, 0.05, 0.06), Color(1.0, 0.75, 0.2)]]


func _init() -> void:
	stage_title = "赤坂 大逃走"
	stage_tagline = "やめ太郎の賞金2億を狙う賞金稼ぎが、赤坂の街に押し寄せた！\nやめさんと一緒に、赤坂見附からサカス前広場まで逃げ切れ！"
	half_width = 12.0
	camera_wall_margin = 2.6   # 一ツ木通りの袖看板・軒（壁から約1.2m 張り出す）の外にカメラを置く
	start_z = 8.0
	end_z = -100.0
	goal_pos = Vector3(0.0, 0.0, -93.6)
	zones = [
		{"name": "赤坂見附交差点", "z_far": -30.0, "z_near": 8.0, "mix": {"police": 0.6, "hunter": 0.4}, "captain": "hunter_lead", "captain_at": 15},
		{"name": "一ツ木通り", "z_far": -66.0, "z_near": -30.0, "mix": {"hunter": 0.7, "police": 0.3}, "captain": "koban", "captain_at": 22},
		{"name": "サカス前広場", "z_far": -100.0, "z_near": -66.0, "mix": {"hunter": 0.6, "police": 0.4}, "captain": "hunter_boss", "captain_at": 0},
	]
	start_line = "逃走開始です！"
	goal_objective = "サカス前のキッチンカーにビールを届けろ！（F 長押し）"
	goal_banner = "賞金稼ぎの親分 撃破！"
	goal_line = "逃げ切りです！ 乾杯です！"
	gate_open_text = "検問が開いた！ 奥へ進め"
	win_banner = "赤坂、逃げ切り！"
	win_result = "赤坂サカスまで逃走成功"
	views = [[Vector3(3.0, 4.5, 9.0), Vector3(0.0, 3.0, -16.0)], [Vector3(1.0, 4.0, -33.0), Vector3(0.0, 3.0, -52.0)],
		[Vector3(2.0, 4.0, -68.0), Vector3(-1.0, 4.0, -100.0)], [Vector3(-4.0, 2.0, -14.0), Vector3(10.0, 5.0, -16.0)],
		[Vector3(-3.0, 2.2, -44.0), Vector3(-11.0, 4.0, -52.0)], [Vector3(4.0, 2.2, -86.0), Vector3(-1.0, 1.4, -96.0)],
		[Vector3(1.0, 2.4, -72.0), Vector3(-8.0, 1.0, -82.0)], [Vector3(6.5, 2.0, -6.0), Vector3(9.0, 1.0, -26.0)]]


var station_parts: Array[Node3D] = []
var station_rect := Rect2()
var screen_mat: ShaderMaterial
var screen_groups: Array[Node3D] = []
var screen_light: OmniLight3D
var screen_t := 0.0


func update(delta: float) -> void:
	# 大型ビジョンの切り替え（手配書 ⇔ イルミネーションの告知、8秒ごと）
	screen_t += delta
	var mode := 1 if fmod(screen_t, 16.0) > 8.0 else 0
	if screen_mat:
		screen_mat.set_shader_parameter("mode", float(mode))
		for i in screen_groups.size():
			screen_groups[i].visible = i == mode
		screen_light.light_color = Color(1.0, 0.45, 0.2) if mode == 0 else Color(0.4, 0.65, 1.0)
	# 地下鉄の出入口: カメラが近いか、カメラとそば屋の間にはさまったら隠す（stage_street.gd と同じ）
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var near := station_rect.grow(2.5).has_point(Vector2(cam.position.x, cam.position.z))
	var player := get_parent().get("player") as Node3D
	if player and not near:
		var a := Vector2(cam.position.x, cam.position.z)
		var b := Vector2(player.position.x, player.position.z)
		var r := station_rect.grow(0.5)
		for i in 9:
			if r.has_point(a.lerp(b, i / 8.0)):
				near = true
				break
	for n in station_parts:
		n.visible = not near


func _build_stage() -> void:
	# 夕暮れの終わり: 空の上は群青、地平線に赤紫の残照。低い西日はほとんど落ち、街の明かり・ネオンが主役。路面の水たまりと氷に映り込む（SSR）
	_build_environment({"top": Color(0.03, 0.05, 0.17), "horizon": Color(0.62, 0.3, 0.4), "ground": Color(0.06, 0.05, 0.08), "clouds": 0.35,
		"cloud_color": Color(0.75, 0.45, 0.5), "cloud_shade": Color(0.18, 0.15, 0.28),
		"sun_rot": Vector3(-10.0, -70.0, 0.0), "sun_color": Color(1.0, 0.55, 0.4), "sun_energy": 0.55, "ambient": 0.45, "ambient_color": Color(0.38, 0.42, 0.85),
		"fog": 0.003, "fog_color": Color(0.32, 0.2, 0.35), "ssr": true, "glow": 0.9, "exposure": 1.15})
	_build_wide_floor()
	_build_crossing()
	_build_highway()
	_build_hitotsugi()
	_build_plaza()
	_build_gates()
	_tokyo_tower(Vector3(-58.0, 0.0, -178.0), 90.0)
	_build_skyline()


## 床: 横の通りが壁の外まで続いて見えるよう、ステージより広い1枚の板にする（シェーダーは場所で車道・歩道・広場・氷を描き分ける）
func _build_wide_floor() -> void:
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(200.0, 240.0)
	var fm := ShaderMaterial.new()
	fm.shader = _shader(FLOOR_SHADER.replace("//FLOOR_SAMPLERS", FLOOR_SAMPLERS))
	_floor_textures(fm, {"a": "rectangular_paving", "b": "clean_asphalt", "c": "marble_tiles"})
	floor_mesh.material = fm
	var floor_inst := MeshInstance3D.new()
	floor_inst.mesh = floor_mesh
	floor_inst.position = Vector3(0.0, 0.0, -80.0)
	add_child(floor_inst)


## 街灯（Blender 製・腕は支柱から0.535m）。腕を車道へ向けて置き、灯りを足す
func _lamp(x: float, z: float, color := Color(1.0, 0.82, 0.6), energy := 1.8) -> void:
	var side := signf(x)
	_prop("blender/azabu/street_lamp", Vector3(x - side * 0.535, 0.0, z), 0.0 if side > 0.0 else PI, 0.0, false)
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = 10.0
	lamp.position = Vector3(x - side * 1.0, 4.7, z)
	add_child(lamp)
	_obstacle(Rect2(x - 0.15, z - 0.15, 0.3, 0.3), 5.6)


## やめ太郎の手配書（貼り紙）。yaw の向き（+Z が表）に貼る
func _wanted(pos: Vector3, yaw: float, s := 1.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	add_child(holder)
	_box(Vector3(0.9, 1.25, 0.02) * s, Vector3.ZERO, Color(0.93, 0.86, 0.68), Color.BLACK, 0.0, holder)
	_box(Vector3(0.8, 0.03, 0.022) * s, Vector3(0, 0.37, 0) * s, Color(0.45, 0.2, 0.1), Color.BLACK, 0.0, holder)
	_box(Vector3(0.8, 0.03, 0.022) * s, Vector3(0, -0.4, 0) * s, Color(0.45, 0.2, 0.1), Color.BLACK, 0.0, holder)
	for it: Array in [["WANTED", 0.47, 52, Color(0.55, 0.12, 0.05)], ["やめ太郎", 0.12, 50, Color(0.15, 0.1, 0.08)],
			["賞金 2億", -0.17, 46, Color(0.6, 0.08, 0.05)], ["※確保でビール永久無料", -0.5, 17, Color(0.25, 0.18, 0.12)]]:
		var l := _sign(it[0], Vector3(0, float(it[1]), 0.015) * s, int(int(it[2]) * s), it[3], 0.0, holder)
		l.outline_size = 0


# ---------------------------------------------------------------- エリア1: 赤坂見附交差点

func _build_crossing() -> void:
	# 両側のオフィスビル（Blender 製の高層ビルを拡縮）。正面を車道へ向け、外壁を x = ±(half_width + 0.6) に揃える
	for it: Array in [["tower_office", -1.0, 8.5, -11.0], ["tower_glass", 1.0, 8.5, -11.0], ["tower_mansion", -1.0, -21.0, -30.5], ["tower_glass", 1.0, -21.0, -30.5]]:
		_tower_front("blender/azabu/" + it[0], it[1], it[2], it[3])
	# 1階の店（光るガラスの帯と看板）
	_ground_shop(-1.0, -2.0, 7.0, "カフェ", Color(0.95, 0.7, 0.35))
	_ground_shop(-1.0, -24.0, 5.0, "書店", Color(1.0, 0.9, 0.7))
	_ground_shop(1.0, -6.5, 7.0, "コンビニ", Color(0.85, 0.95, 1.0))
	_ground_shop(1.0, -26.5, 6.0, "ドラッグストア", Color(0.8, 1.0, 0.85))
	# 地下鉄の出入口（そば屋はここから出てくる）。Blender 製（+Z の端が壁、-Z の端が入口）
	var ex := Vector3(-10.2, 0.0, 1.6)
	var first_child := get_child_count()
	_prop("blender/azabu/subway_entrance", ex, 0.0, 0.0, false)
	_sign("赤坂見附", ex + Vector3(0, 3.25, -1.97), 90, Color(1, 1, 1), PI)
	_sign("赤坂見附", ex + Vector3(0, 3.25, 1.97), 90, Color(1, 1, 1), 0.0)
	_obstacle(Rect2(ex.x - 1.6, ex.z - 2.4, 3.2, 4.8), 3.8)
	for i in range(first_child, get_child_count()):
		station_parts.append(get_child(i) as Node3D)
	station_rect = Rect2(ex.x - 1.6, ex.z - 2.4, 3.2, 4.8)
	# 自動販売機と分別ゴミ箱（ゴミ箱は殴ると飛ぶ）
	for i in 2:
		_prop("blender/azabu/vending_machine", Vector3(11.0, 0.0, -2.6 - i * 1.15), -PI * 0.5, 0.0, false)
	_obstacle(Rect2(10.5, -4.9, 1.0, 2.9), 1.9)
	_loose_prop("blender/akasaka/recycle_bin", Vector3(11.1, 0.0, -5.9), -PI * 0.5)
	_loose_prop("blender/akasaka/recycle_bin", Vector3(-11.1, 0.0, -22.4), PI * 0.5)
	# タクシー乗り場と、客待ちのタクシー（Tripo 製・全長4.7m）。屋根の行灯を灯す
	var taxi := _prop("tripo/azabu/taxi", Vector3(6.4, 0.0, -1.0), 0.0, 4.7)
	_glow_part(taxi, Vector3(-0.09, 0.372, -0.17), Vector3(0.09, 0.42, -0.055), Color(1.0, 0.9, 0.7), 2.2, 3.0)
	_cyl(0.05, 2.4, Vector3(9.1, 1.2, 1.8), Color(0.5, 0.52, 0.55), 0.6)
	_box(Vector3(0.06, 0.5, 0.9), Vector3(9.1, 2.3, 1.8), Color(0.98, 0.85, 0.1))
	_sign("タクシー\nのりば", Vector3(9.06, 2.3, 1.8), 40, Color(0.05, 0.05, 0.05), -PI * 0.5).outline_size = 0
	_sign("タクシー\nのりば", Vector3(9.14, 2.3, 1.8), 40, Color(0.05, 0.05, 0.05), PI * 0.5).outline_size = 0
	_obstacle(Rect2(9.0, 1.7, 0.2, 0.2), 2.6)
	# 信号機（交差点の四隅）
	for p: Vector3 in [Vector3(-9.0, 0, -10.4), Vector3(9.0, 0, -10.4), Vector3(-9.0, 0, -21.6), Vector3(9.0, 0, -21.6)]:
		_prop("city-kit-roads/traffic-light", p, 0.0 if p.x < 0.0 else PI, 0.0, true, 4.4)
	_lamp(-8.9, -3.0)
	_lamp(8.9, -9.0)
	_lamp(-8.9, -27.0)
	_lamp(8.9, -24.0)
	# 横の通りの入口のガードレール（その先も道が続いて見える）と、信号待ちの車
	for side: float in [-1.0, 1.0]:
		_guard_rail(side * 12.2, -11.4, -20.6)
	for it: Array in [["car-kit/taxi", Vector3(-17.0, 0, -13.6), PI * 0.5], ["car-kit/sedan", Vector3(-23.0, 0, -13.6), PI * 0.5],
			["car-kit/van", Vector3(18.0, 0, -18.4), -PI * 0.5], ["car-kit/delivery", Vector3(25.0, 0, -18.4), -PI * 0.5], ["car-kit/taxi", Vector3(32.0, 0, -18.4), -PI * 0.5]]:
		_prop(it[0], it[1], it[2], 4.5, false)
	# 三角コーン（路上工事の囲い・検問の手前）
	_cones([Vector3(4.6, 0, -5.0), Vector3(6.8, 0, -5.0), Vector3(4.6, 0, -6.8), Vector3(-4.0, 0, -28.6), Vector3(-1.4, 0, -28.6), Vector3(1.4, 0, -28.6), Vector3(4.0, 0, -28.6)])
	# 駐輪場の自転車（Blender 製のママチャリ。殴ると飛ぶ）
	for i in 6:
		_loose_prop("blender/azabu/bicycle_red" if i % 3 == 1 else "blender/azabu/bicycle_silver", Vector3(10.7, 0.0, -23.6 - i * 0.7), PI * 0.5 + randf_range(-0.08, 0.08))
	# カフェの前の立て看板・鉢植え（殴ると飛ぶ）
	_loose_prop("blender/office/aframe_sign", Vector3(-9.5, 0.0, -4.5), PI * 0.5 + 0.2)
	var ls := _loose_prop("blender/akasaka/lit_sign", Vector3(9.6, 0.0, -9.0), -PI * 0.5)
	_sign("定\n食", Vector3(0, 0.66, 0.15), 40, Color(0.6, 0.05, 0.05), 0.0, ls).outline_size = 0
	for p: Vector3 in [Vector3(-11.1, 0, -6.0), Vector3(-11.1, 0, -9.2), Vector3(11.1, 0, -28.6)]:
		_loose_prop("blender/akasaka/pot_conifer", p, randf() * TAU)
	# 信号待ちの人・地図を見る旅行客（騒ぎに動じない）
	bystanders.append({"pos": Vector3(-9.8, 0, -8.6), "yaw": PI * 0.5, "anim": "Idle_TalkingPhone", "cfg": "commuter_a"})
	bystanders.append({"pos": Vector3(-10.6, 0, -9.6), "yaw": PI * 0.5 + 0.3, "anim": "addon/Idle_Subtle", "cfg": "office_b"})
	bystanders.append({"pos": Vector3(10.1, 0, -21.0), "yaw": -PI * 0.5, "anim": "Idle_FoldArms", "cfg": "commuter_c"})
	bystanders.append({"pos": Vector3(-11.0, 0, -2.6), "yaw": PI * 0.8, "anim": "Idle_TalkingPhone", "cfg": "traveler_a"})
	_obstacle(Rect2(-11.1, -10.1, 1.8, 2.0), 1.8)
	_obstacle(Rect2(9.6, -21.5, 1.0, 1.0), 1.8)
	_obstacle(Rect2(-11.5, -3.1, 1.0, 1.0), 1.8)
	_wanted(Vector3(-12.52, 1.7, -14.0), PI * 0.5)
	_wanted(Vector3(-12.55, 1.7, -28.6), PI * 0.5, 0.9)


## 高層ビルを、区画（z0〜z1）の幅に合わせて拡縮し、正面を車道へ向けて置く
func _tower_front(path: String, side: float, z0: float, z1: float) -> void:
	var inst: Node3D = (load(_model_path(path)) as PackedScene).instantiate()
	var box := _model_aabb(inst)
	inst.free()
	var w := absf(z0 - z1)
	var sc := w / box.size.x
	_prop(path, Vector3(side * (half_width + 0.6 + box.size.z * sc * 0.5), 0.0, (z0 + z1) * 0.5), -side * PI * 0.5, w, false)


## 1階の店: 光るガラスの帯・ひさし・看板（ビルの外壁 x = ±(half_width + 0.6) の手前）
func _ground_shop(side: float, zc: float, w: float, label: String, glow: Color) -> void:
	var x := side * (half_width + 0.55)
	_box(Vector3(0.1, 3.0, w), Vector3(x, 1.5, zc), Color(glow.r * 0.5, glow.g * 0.5, glow.b * 0.5), glow, 1.1)
	for k in int(w / 1.5) + 1:
		_box(Vector3(0.14, 3.0, 0.08), Vector3(x - side * 0.02, 1.5, zc - w * 0.5 + k * w / int(w / 1.5)), Color(0.2, 0.2, 0.22), Color.BLACK, 0.0, null, 0.6)
	_box(Vector3(1.0, 0.12, w + 0.4), Vector3(x - side * 0.5, 3.1, zc), Color(0.18, 0.18, 0.2))
	_box(Vector3(0.12, 0.7, w * 0.8), Vector3(x - side * 0.08, 3.6, zc), Color(0.08, 0.08, 0.1))
	_sign(label, Vector3(x - side * 0.15, 3.6, zc), 80, glow, -side * PI * 0.5).outline_size = 4
	var l := OmniLight3D.new()
	l.light_color = glow
	l.light_energy = 1.2
	l.omni_range = 6.0
	l.position = Vector3(x - side * 1.6, 2.2, zc)
	add_child(l)


## 歩行者用の柵（白い管）。x の位置に、z0〜z1 まで
func _guard_rail(x: float, z0: float, z1: float) -> void:
	var span := absf(z0 - z1)
	var mid := (z0 + z1) * 0.5
	for y: float in [0.45, 0.9]:
		_cyl(0.035, span, Vector3(x, y, mid), Color(0.92, 0.93, 0.95), 0.3).rotation.x = PI * 0.5
	var n := int(span / 1.5)
	for k in n + 1:
		_cyl(0.04, 0.95, Vector3(x, 0.475, z0 - k * span / n), Color(0.92, 0.93, 0.95), 0.3)


# ---------------------------------------------------------------- 首都高の高架（交差点の上を横切る）

func _build_highway() -> void:
	var zc := -16.0
	var deck_w := 10.0
	surface = "concrete"
	# 桁（下に3本の主桁が見える）と床版
	for dz: float in [-3.2, 0.0, 3.2]:
		_box(Vector3(200.0, 1.3, 0.6), Vector3(0.0, 8.65, zc + dz), Color(0.62, 0.62, 0.6))
	_box(Vector3(200.0, 0.5, deck_w), Vector3(0.0, 9.55, zc), Color(0.68, 0.67, 0.65))
	_box(Vector3(200.0, 0.4, 0.5), Vector3(0.0, 9.1, zc - deck_w * 0.5 + 0.25), Color(0.66, 0.66, 0.64))
	_box(Vector3(200.0, 0.4, 0.5), Vector3(0.0, 9.1, zc + deck_w * 0.5 - 0.25), Color(0.66, 0.66, 0.64))
	# 遮音壁（両側）
	for sz: float in [-1.0, 1.0]:
		_box(Vector3(200.0, 1.0, 0.3), Vector3(0.0, 10.3, zc + sz * (deck_w * 0.5 - 0.15)), Color(0.72, 0.72, 0.7))
		_box(Vector3(200.0, 1.2, 0.08), Vector3(0.0, 11.4, zc + sz * (deck_w * 0.5 - 0.15)), Color(0.6, 0.7, 0.75, 0.55))
	# 橋脚（T 字の太いコンクリート）。ステージの外側（横の通りの中央）に立つ
	for x: float in [-14.4, 14.4, -42.0, 42.0, -70.0, 70.0]:
		_box(Vector3(2.4, 7.4, 3.0), Vector3(x, 3.7, zc), Color(0.64, 0.63, 0.6))
		_box(Vector3(2.8, 1.0, deck_w), Vector3(x, 7.5, zc), Color(0.64, 0.63, 0.6))
		_box(Vector3(2.6, 0.25, 3.2), Vector3(x, 0.12, zc), Color(0.5, 0.5, 0.48))
	surface = ""
	_wanted(Vector3(-13.18, 1.8, zc), PI * 0.5)
	_wanted(Vector3(13.18, 1.8, zc), -PI * 0.5)
	# 高架の上の照明（遮音壁の上に頭が見える）
	var x := -60.0
	while x <= 60.0:
		_cyl(0.07, 3.2, Vector3(x, 11.4, zc - deck_w * 0.5 + 0.4), Color(0.45, 0.46, 0.48), 0.5)
		_box(Vector3(0.6, 0.12, 0.9), Vector3(x, 13.0, zc - deck_w * 0.5 + 0.9), Color(0.3, 0.3, 0.32), Color(1.0, 0.75, 0.45), 3.0)
		x += 15.0
	# 高架の下の照明（オレンジのナトリウム灯）と、高架から吊った案内標識
	for dz: float in [-2.0, 2.0]:
		var bar := _box(Vector3(14.0, 0.06, 0.2), Vector3(0.0, 7.98, zc + dz), Color(0.2, 0.2, 0.2), Color(1.0, 0.7, 0.35), 4.0)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var under := OmniLight3D.new()
	under.light_color = Color(1.0, 0.72, 0.42)
	under.light_energy = 2.2
	under.omni_range = 14.0
	under.position = Vector3(0.0, 7.2, zc)
	add_child(under)
	var sg := Vector3(0.0, 6.6, zc + deck_w * 0.5 + 0.2)
	_box(Vector3(7.6, 2.0, 0.12), sg, Color(0.08, 0.2, 0.55), Color(0.1, 0.25, 0.6), 0.4)
	_box(Vector3(7.4, 0.04, 0.13), sg + Vector3(0, 0.2, 0), Color(0.95, 0.95, 0.95))
	_sign("赤坂見附", sg + Vector3(0, 0.6, 0.08), 70, Color(1, 1, 1), 0.0).outline_size = 0
	_sign("← 永田町　　↑ 青山・渋谷　　四ツ谷 →", sg + Vector3(0, -0.3, 0.08), 56, Color(1, 1, 1), 0.0).outline_size = 0
	for dx: float in [-3.0, 3.0]:
		_box(Vector3(0.08, 1.4, 0.08), sg + Vector3(dx, 1.7, -0.1), Color(0.4, 0.4, 0.42), Color.BLACK, 0.0, null, 0.6)


# ---------------------------------------------------------------- エリア2: 一ツ木通り

func _build_hitotsugi() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	var names := ["zakkyo_a", "zakkyo_b", "zakkyo_c", "zakkyo_d"]
	var widths := [6.2, 5.6, 6.6, 5.8, 6.0, 5.3]
	var k := 0
	for side: float in [-1.0, 1.0]:
		var z := -30.5
		for w: float in widths:
			var zc := z - w * 0.5
			var nm: String = names[(k * 3 + (1 if side > 0.0 else 0)) % names.size()]
			_zakkyo(nm, side, zc, w - 0.1, rng)
			# 店先からこぼれる光
			var glow := OmniLight3D.new()
			glow.light_color = Color(1.0, 0.75, 0.5)
			glow.light_energy = 1.1
			glow.omni_range = 5.0
			glow.position = Vector3(side * (half_width - 1.6), 2.4, zc)
			add_child(glow)
			z -= w
			k += 1
	# 通りの街灯（フラッグ付き）。左右交互に、店の前（壁寄り）に立てる。車道寄りだと戦闘中のカメラの前に旗がかぶる
	var li := 0
	for lp: Vector2 in [Vector2(-1.0, -34.0), Vector2(1.0, -38.0), Vector2(-1.0, -45.5), Vector2(1.0, -52.0), Vector2(-1.0, -62.0)]:
		_lamp(lp.x * 9.9, lp.y, Color(1.0, 0.86, 0.7), 1.5)
		_street_flag(Vector3(lp.x * 9.9, 0.0, lp.y), li)
		li += 1
	# 立ち飲みの樽テーブルで飲む会社員（動じない）
	for it: Array in [[Vector3(-9.2, 0, -41.0), "office_a", "office_c"], [Vector3(9.3, 0, -57.5), "office_b", "commuter_b"]]:
		var p: Vector3 = it[0]
		var s := signf(p.x)
		_prop("blender/office/barrel", p, 0.0, 0.0, false)
		bystanders.append({"pos": p + Vector3(0, 0, 0.75), "yaw": PI, "anim": "Idle_Talking", "cfg": it[1]})
		bystanders.append({"pos": p + Vector3(-s * 0.75, 0, 0.0), "yaw": s * PI * 0.5, "anim": "addon/Idle Listening", "cfg": it[2]})
		_obstacle(Rect2(p.x - 1.2, p.z - 0.5, 2.4, 1.8), 1.8)
	# 店先の電飾スタンド看板・のぼり・ゴミ箱・鉢植え（殴ると飛ぶ）
	var lits := [[Vector3(-10.4, 0, -33.6), "焼肉"], [Vector3(10.4, 0, -36.2), "居酒屋"], [Vector3(-10.4, 0, -47.8), "BAR"],
		[Vector3(10.4, 0, -44.6), "やきとり"], [Vector3(-10.4, 0, -60.5), "中華"], [Vector3(10.4, 0, -63.0), "カラオケ"]]
	for it: Array in lits:
		var p: Vector3 = it[0]
		var h := _loose_prop("blender/akasaka/lit_sign", p, -signf(p.x) * PI * 0.5 + randf_range(-0.2, 0.2))
		# 店名は縦書き（4文字は小さめ）
		var t: String = it[1]
		_sign("\n".join(t.split("")), Vector3(0, 0.66, 0.15), 40 if t.length() <= 3 else 30, Color(0.6, 0.05, 0.05), 0.0, h).outline_size = 0
	for it: Array in [[Vector3(9.9, 0, -39.0), "飲\n放\n題"], [Vector3(-9.9, 0, -52.0), "生\nビ\nー\nル"], [Vector3(9.9, 0, -50.5), "焼\n鳥"], [Vector3(-9.9, 0, -64.4), "宴\n会"]]:
		var h := _loose_prop("blender/azabu/nobori", it[0], 0.0)
		_sign(it[1], Vector3(0.11, 1.88, 0.02), 64, Color(1, 1, 1), 0.0, h)
	for p: Vector3 in [Vector3(-10.9, 0, -44.2), Vector3(10.9, 0, -53.8)]:
		_loose_prop("blender/akasaka/recycle_bin", p, -signf(p.x) * PI * 0.5)
	for p: Vector3 in [Vector3(-10.9, 0, -37.0), Vector3(10.9, 0, -41.5), Vector3(-10.9, 0, -55.6), Vector3(10.9, 0, -61.0)]:
		_loose_prop("blender/akasaka/pot_conifer", p, randf() * TAU)
	_loose_prop("blender/office/aframe_sign", Vector3(-9.8, 0.0, -57.4), PI * 0.5 + 0.3)
	_loose_prop("furniture-kit/trashcan", Vector3(10.6, 0.0, -48.0), 0.0, 0.0, 0.6)
	_cones([Vector3(-3.6, 0, -64.2), Vector3(-1.2, 0, -64.2), Vector3(1.2, 0, -64.2), Vector3(3.6, 0, -64.2)])
	# 自動販売機（固定）
	_prop("blender/azabu/vending_machine", Vector3(-11.0, 0.0, -50.0), PI * 0.5, 0.0, false)
	_obstacle(Rect2(-11.5, -50.5, 1.0, 1.0), 1.9)
	# 立ち話する2人と、電話する人
	bystanders.append({"pos": Vector3(10.4, 0, -46.2), "yaw": -PI * 0.5 - 0.5, "anim": "Idle_Talking", "cfg": "commuter_a"})
	bystanders.append({"pos": Vector3(10.6, 0, -47.3), "yaw": -PI * 0.5 + 0.4, "anim": "addon/Idle Listening", "cfg": "office_c"})
	_obstacle(Rect2(9.9, -47.8, 1.2, 2.1), 1.8)
	bystanders.append({"pos": Vector3(-10.6, 0, -35.4), "yaw": PI * 0.5, "anim": "Idle_TalkingPhone", "cfg": "office_b"})
	_obstacle(Rect2(-11.1, -35.9, 1.0, 1.0), 1.8)
	# 手配書（雑居ビルの1階の壁）
	_wanted(Vector3(-11.55, 1.7, -42.4), PI * 0.5, 0.8)
	_wanted(Vector3(11.55, 1.7, -59.0), -PI * 0.5, 0.8)


## 雑居ビルを置き、各階に袖看板（光る板に店の名前）を付ける。外壁の正面は x = ±(half_width - 0.4)
func _zakkyo(nm: String, side: float, zc: float, width: float, rng: RandomNumberGenerator) -> void:
	var path := "blender/akasaka/" + nm
	var inst: Node3D = (load(_model_path(path)) as PackedScene).instantiate()
	var box := _model_aabb(inst)
	inst.free()
	var sc := width / box.size.x
	var cz := box.get_center().z * sc
	var front := side * (half_width - 0.4)
	_prop(path, Vector3(front - side * cz, 0.0, zc), -side * PI * 0.5, width, false)
	# 袖看板: 枠（モデルの x = ±2.55、壁から 0.55〜1.15m）に、2階から上の各階に1枚ずつ
	var floors: int = ZAKKYO[nm][0]
	var sx: float = ZAKKYO[nm][1] * 2.55 * sc
	var sz := zc + side * sx
	var sxw := front - side * 0.85 * sc
	for f in range(1, floors):
		var c: Array = SIGN_COLORS[rng.randi() % SIGN_COLORS.size()]
		var bg: Color = c[0]
		var board := _box(Vector3(0.8 * sc, 2.4 * sc, 0.22), Vector3(sxw, (f * 3.0 + 1.5) * sc, sz), bg, bg, 0.9)
		board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var t: String = TENANTS[rng.randi() % TENANTS.size()]
		var vert := "\n".join(t.split("")) if t != "BAR" else "B\nA\nR"
		var fs := int(clampf(2.0 / maxf(t.length(), 2) / 0.006 * 0.9, 40.0, 70.0) * sc)
		_sign(vert, board.position + Vector3(0, 0, 0.12), fs, c[1], 0.0).outline_size = 0


## 街灯に付けるフラッグ（「一ツ木通り」。紅と紺を交互に）。旗は通りの奥（-Z）から見える向き
func _street_flag(p: Vector3, i: int) -> void:
	var side := signf(p.x)
	var col := Color(0.62, 0.06, 0.1) if i % 2 == 0 else Color(0.06, 0.1, 0.35)
	var c := p + Vector3(-side * 0.42, 3.55, 0.0)
	_box(Vector3(0.7, 0.03, 0.03), Vector3(p.x - side * 0.38, 4.25, p.z), Color(0.3, 0.3, 0.32), Color.BLACK, 0.0, null, 0.6)
	_box(Vector3(0.62, 1.35, 0.03), c, col)
	_sign("一\nツ\n木\n通\nり", c + Vector3(0, 0, 0.02), 34, Color(1, 1, 1), 0.0).outline_size = 0


# ---------------------------------------------------------------- エリア3: サカス前広場

func _build_plaza() -> void:
	# スケートリンク（左側）: 白い板の囲い・青い腰板・手すり。中で滑る人
	var r := Rect2(-11.4, -89.0, 7.0, 18.0)
	var c := Vector3(r.get_center().x, 0.0, r.get_center().y)
	for it: Array in [[Vector3(r.size.x, 0, 0), Vector3(0, 0, -r.size.y * 0.5)], [Vector3(r.size.x, 0, 0), Vector3(0, 0, r.size.y * 0.5)],
			[Vector3(0, 0, r.size.y), Vector3(-r.size.x * 0.5, 0, 0)], [Vector3(0, 0, r.size.y), Vector3(r.size.x * 0.5, 0, 0)]]:
		var span: Vector3 = it[0]
		var off: Vector3 = it[1]
		var sz := Vector3(maxf(span.x, 0.12), 0.95, maxf(span.z, 0.12))
		_box(sz, c + off + Vector3(0, 0.475, 0), Color(0.95, 0.96, 0.97))
		_box(Vector3(maxf(span.x, 0.14), 0.18, maxf(span.z, 0.14)), c + off + Vector3(0, 0.12, 0), Color(0.1, 0.3, 0.7))
		_box(Vector3(maxf(span.x, 0.1) + 0.04, 0.06, maxf(span.z, 0.1) + 0.04), c + off + Vector3(0, 1.0, 0), Color(0.75, 0.78, 0.82), Color.BLACK, 0.0, null, 0.7)
	_obstacle(Rect2(r.position.x - 0.2, r.position.y - 0.2, r.size.x + 0.4, r.size.y + 0.4), 1.1)
	# リンクの看板（手前の囲いの上）と照明
	_box(Vector3(4.2, 0.9, 0.1), Vector3(c.x, 1.9, r.end.y + 0.05), Color(0.06, 0.1, 0.3), Color(0.2, 0.4, 1.0), 0.6)
	for dx: float in [-1.9, 1.9]:
		_box(Vector3(0.08, 1.0, 0.08), Vector3(c.x + dx, 1.0, r.end.y + 0.05), Color(0.5, 0.5, 0.52), Color.BLACK, 0.0, null, 0.6)
	_sign("アイスリンク", Vector3(c.x, 1.95, r.end.y + 0.12), 72, Color(0.85, 0.95, 1.0), 0.0).outline_size = 0
	var rink_light := OmniLight3D.new()
	rink_light.light_color = Color(0.85, 0.92, 1.0)
	rink_light.light_energy = 1.8
	rink_light.omni_range = 13.0
	rink_light.position = c + Vector3(0, 5.5, 0)
	add_child(rink_light)
	bystanders.append({"pos": c + Vector3(-1.2, 0, 3.0), "yaw": 0.6, "anim": "addon/Idle_Subtle", "cfg": "idol_a"})
	bystanders.append({"pos": c + Vector3(1.0, 0, -4.0), "yaw": PI - 0.4, "anim": "Idle_Talking", "cfg": "traveler_b"})
	bystanders.append({"pos": c + Vector3(1.8, 0, -3.2), "yaw": -PI * 0.7, "anim": "addon/Idle Listening", "cfg": "idol_b"})
	_wanted(Vector3(c.x + 3.56, 0.6, -80.0), PI * 0.5, 0.55)
	# リンクの外の鉢植え（殴ると飛ぶ）
	for z: float in [-73.5, -80.0, -86.5]:
		_loose_prop("blender/akasaka/pot_conifer", Vector3(-3.7, 0.0, z), randf() * TAU)
	# イルミネーションの木（右側は金、奥の両隅は青）
	for it: Array in [["illum_tree_gold", Vector3(9.8, 0, -72.5)], ["illum_tree_gold", Vector3(9.8, 0, -83.0)],
			["illum_tree_blue", Vector3(-9.6, 0, -95.5)], ["illum_tree_blue", Vector3(9.6, 0, -95.0)]]:
		var p: Vector3 = it[1]
		_prop("blender/akasaka/" + it[0], p, randf() * TAU, 0.0, false, 6.0)
		_obstacle(Rect2(p.x - 1.0, p.z - 1.0, 2.0, 2.0), 1.0)
	for p: Vector3 in [Vector3(9.8, 0, -77.8), Vector3(0.0, 0, -95.5)]:
		var tl := OmniLight3D.new()
		tl.light_color = Color(1.0, 0.8, 0.5)
		tl.light_energy = 1.3
		tl.omni_range = 9.0
		tl.position = p + Vector3(0, 4.0, 0)
		add_child(tl)
	_build_light_canopy()
	# ゴール: キッチンカー（Blender 製・全長5.2m）。販売口を手前（+Z）へ向ける
	var kc := Vector3(0.2, 0.0, -96.6)
	_prop("blender/akasaka/kitchen_car", kc, 0.0, 0.0, false)
	_obstacle(Rect2(kc.x - 2.65, kc.z - 1.5, 5.3, 2.9), 3.4)
	_sign("クラフトビール", kc + Vector3(-0.6 - 0.165, 3.15, 0.12), 56, Color(0.6, 0.06, 0.04), 0.0).outline_size = 0
	_add_goal_glow(Color(1.0, 0.85, 0.5))
	var kl := OmniLight3D.new()
	kl.light_color = Color(1.0, 0.78, 0.5)
	kl.light_energy = 1.4
	kl.omni_range = 6.0
	kl.position = kc + Vector3(-0.7, 2.2, 2.4)
	add_child(kl)
	# キッチンカーの横: 立て看板・電飾看板（殴ると飛ぶ）、立ち飲みの客と店員
	var lit := _loose_prop("blender/akasaka/lit_sign", Vector3(3.6, 0.0, -93.8), -0.3)
	_sign("生\nビ\nー\nル", Vector3(0, 0.66, 0.15), 40, Color(0.6, 0.05, 0.05), 0.0, lit).outline_size = 0
	_loose_prop("blender/office/aframe_sign", Vector3(-3.6, 0.0, -93.6), 0.3)
	bystanders.append({"pos": Vector3(3.9, 0, -96.2), "yaw": -0.3, "anim": "addon/Idle_Subtle", "cfg": "vendor"})
	_obstacle(Rect2(3.4, -96.7, 1.0, 1.0), 1.8)
	for it: Array in [[Vector3(-6.2, 0, -92.0), "office_a", "office_c"], [Vector3(6.4, 0, -90.6), "traveler_a", "commuter_c"]]:
		var p: Vector3 = it[0]
		_prop("blender/office/barrel", p, 0.0, 0.0, false)
		bystanders.append({"pos": p + Vector3(0, 0, -0.75), "yaw": 0.0, "anim": "Idle_Talking", "cfg": it[1]})
		bystanders.append({"pos": p + Vector3(0.75 * signf(p.x), 0, 0), "yaw": -signf(p.x) * PI * 0.5, "anim": "addon/Idle Listening", "cfg": it[2]})
		_obstacle(Rect2(p.x - 1.2, p.z - 1.2, 2.4, 1.8), 1.8)
	# 大型ビジョンを見上げるテレビ局の人
	bystanders.append({"pos": Vector3(-6.0, 0, -98.0), "yaw": 0.5, "anim": "Idle_FoldArms", "cfg": "tv_staff"})
	_obstacle(Rect2(-6.5, -98.5, 1.0, 1.0), 1.8)
	# ゴミ箱・コーン・シェアサイクル（殴ると飛ぶ）
	_loose_prop("blender/akasaka/recycle_bin", Vector3(11.2, 0.0, -78.0), -PI * 0.5)
	_loose_prop("blender/akasaka/recycle_bin", Vector3(-2.8, 0.0, -98.8), 0.0)
	_cones([Vector3(-3.4, 0, -70.0), Vector3(3.4, 0, -70.0), Vector3(-2.4, 0, -89.6)])
	for i in 4:
		_loose_prop("blender/azabu/bicycle_red", Vector3(11.0, 0.0, -87.6 - i * 0.7), -PI * 0.5 + randf_range(-0.08, 0.08))
	# 広場の街灯
	_lamp(-3.6, -71.0, Color(0.85, 0.9, 1.0), 1.4)
	_lamp(11.0, -91.5, Color(0.85, 0.9, 1.0), 1.4)
	_build_plaza_buildings()
	_build_vision()


## 広場の上に渡した電球の天蓋（青白い LED。ゆるく垂れた線を何本も）
func _build_light_canopy() -> void:
	var bulb := SphereMesh.new()
	bulb.radius = 0.05
	bulb.height = 0.1
	bulb.radial_segments = 6
	bulb.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.85, 1.0)
	m.emission_enabled = true
	m.emission = Color(0.55, 0.75, 1.0)
	m.emission_energy_multiplier = 6.0
	bulb.material = m
	var lines: Array[float] = [-70.0, -75.0, -80.0, -85.0, -90.0]
	var per := 40
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bulb
	mm.instance_count = lines.size() * per
	var i := 0
	for gz: float in lines:
		var prev := Vector3.ZERO
		for k in per + 1:
			var u := float(k) / per
			var pt := Vector3(lerpf(-11.6, 11.6, u), 7.4 - sin(u * PI) * 1.1, gz)
			if k > 0:
				var wire := _box(Vector3(pt.distance_to(prev), 0.015, 0.015), (pt + prev) * 0.5, Color(0.08, 0.08, 0.08))
				wire.look_at(pt, Vector3.UP)
				wire.rotate_object_local(Vector3.UP, PI * 0.5)
				wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if k < per:
				mm.set_instance_transform(i, Transform3D(Basis(), pt + Vector3(0, -0.06, 0)))
				i += 1
			prev = pt
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## 広場の両側の高層ビルと、奥の低層棟（大型ビジョンを載せる）
func _build_plaza_buildings() -> void:
	_tower_front("blender/azabu/tower_office", -1.0, -66.5, -100.5)
	_tower_front("blender/azabu/tower_glass", 1.0, -66.5, -100.5)
	_ground_shop(-1.0, -70.0, 4.0, "カフェ", Color(1.0, 0.8, 0.5))
	_ground_shop(-1.0, -95.0, 6.0, "レストラン", Color(1.0, 0.85, 0.6))
	_ground_shop(1.0, -88.0, 8.0, "ショップ", Color(0.9, 0.9, 1.0))
	_ground_shop(1.0, -71.0, 4.0, "ベーカリー", Color(1.0, 0.85, 0.6))
	# 奥の低層棟（ガラスの1階・石張りの壁）と、その後ろの高層タワー
	surface = "concrete"
	_box(Vector3(46.0, 21.0, 14.0), Vector3(0.0, 10.5, end_z - 7.6), Color(0.55, 0.55, 0.58))
	surface = ""
	# 1階はガラス張りの商業棟の入口: 暗いガラスに、灯った店の区画と縦の桟
	_box(Vector3(30.0, 3.6, 0.15), Vector3(0.0, 1.8, end_z - 0.5), Color(0.12, 0.13, 0.16), Color(0.25, 0.22, 0.2), 0.3, null, 0.5)
	for x: float in [-12.0, -7.5, 7.5, 12.0]:
		_box(Vector3(3.6, 3.0, 0.1), Vector3(x, 1.6, end_z - 0.4), Color(0.9, 0.75, 0.5), Color(1.0, 0.78, 0.5), 0.9)
	var mx := -15.0
	while mx <= 15.0:
		_box(Vector3(0.12, 3.6, 0.2), Vector3(mx, 1.8, end_z - 0.35), Color(0.3, 0.3, 0.32), Color.BLACK, 0.0, null, 0.6)
		mx += 1.5
	_box(Vector3(32.0, 0.3, 2.2), Vector3(0.0, 3.8, end_z + 0.5), Color(0.2, 0.2, 0.22))
	_prop("blender/azabu/tower_glass", Vector3(14.0, 0.0, end_z - 34.0), 0.0, 0.0, false, 120.0)
	_prop("blender/azabu/tower_office", Vector3(-20.0, 0.0, end_z - 40.0), 0.0, 0.0, false, 70.0)


## 大型ビジョン（低層棟の正面・幅16m）。手配書とイルミネーションの告知を交互に映す
func _build_vision() -> void:
	var pos := Vector3(0.0, 12.5, end_z - 0.5)
	_box(Vector3(17.2, 10.0, 0.6), pos + Vector3(0, 0, -0.35), Color(0.08, 0.08, 0.09), Color.BLACK, 0.0, null, 0.5)
	var q := QuadMesh.new()
	q.size = Vector2(16.0, 9.0)
	screen_mat = ShaderMaterial.new()
	screen_mat.shader = _shader(SCREEN_SHADER)
	q.material = screen_mat
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var g0 := Node3D.new()
	g0.position = pos + Vector3(0, 0, 0.05)
	add_child(g0)
	_sign("WANTED", Vector3(0, 2.6, 0), 420, Color(1.0, 0.92, 0.6), 0.0, g0)
	_sign("やめ太郎", Vector3(0, -0.2, 0), 520, Color(1, 1, 1), 0.0, g0)
	_sign("賞金 2億", Vector3(0, -2.9, 0), 380, Color(1.0, 0.85, 0.2), 0.0, g0)
	var g1 := Node3D.new()
	g1.position = pos + Vector3(0, 0, 0.05)
	add_child(g1)
	_sign("WINTER ILLUMINATION", Vector3(0, 2.2, 0), 220, Color(0.85, 0.95, 1.0), 0.0, g1)
	_sign("赤坂 冬のイルミネーション", Vector3(0, -0.2, 0), 300, Color(1, 1, 1), 0.0, g1)
	_sign("アイスリンク 営業中", Vector3(0, -2.6, 0), 260, Color(0.6, 0.85, 1.0), 0.0, g1)
	screen_groups = [g0, g1]
	g1.visible = false
	screen_light = OmniLight3D.new()
	screen_light.light_color = Color(1.0, 0.45, 0.2)
	screen_light.light_energy = 2.0
	screen_light.omni_range = 18.0
	screen_light.position = pos + Vector3(0, -3.0, 4.0)
	add_child(screen_light)


# ---------------------------------------------------------------- エリアの境目

func _build_gates() -> void:
	# 1つめ: 賞金稼ぎの検問（工事用のバリケードを並べた柵。床へ沈んで開く）
	var g := Node3D.new()
	g.position = Vector3(0.0, 0.0, GATE_Z[0])
	var n := 9
	for k in n:
		var x := -half_width + (k + 0.5) * half_width * 2.0 / n
		_prop("blender/azabu/barricade", Vector3(x, 0.0, 0.0), 0.0, half_width * 2.0 / n, false, 0.0, g)
	var tape := _box(Vector3(half_width * 2.0, 0.12, 0.02), Vector3(0.0, 1.45, 0.38), Color(1.0, 0.85, 0.1), Color.BLACK, 0.0, g)
	tape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(Vector3(5.6, 0.8, 0.08), Vector3(0.0, 2.2, 0.3), Color(0.95, 0.95, 0.9), Color.BLACK, 0.0, g)
	_sign("賞金稼ぎ 検問中", Vector3(0.0, 2.2, 0.36), 90, Color(0.75, 0.08, 0.05), 0.0, g).outline_size = 0
	_add_gate(g, "sink")
	# 2つめ: 冬のイベントの設営の柵（白いパネル。左右に開く）
	var g2 := Node3D.new()
	g2.position = Vector3(0.0, 0.0, GATE_Z[1])
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position = Vector3(side * half_width * 0.5, 0.0, 0.0)
		g2.add_child(half)
		for k in 4:
			var bx := (k - 1.5) * 3.0
			_box(Vector3(2.9, 2.0, 0.08), Vector3(bx, 1.15, 0.0), Color(0.95, 0.96, 0.98), Color.BLACK, 0.0, half)
			_box(Vector3(2.9, 0.35, 0.09), Vector3(bx, 1.5, 0.0), Color(0.1, 0.3, 0.7), Color.BLACK, 0.0, half)
			for fx: float in [-1.3, 1.3]:
				_box(Vector3(0.5, 0.08, 0.6), Vector3(bx + fx, 0.04, 0.0), Color(0.3, 0.3, 0.32), Color.BLACK, 0.0, half)
		_sign("冬のイベント 設営中", Vector3(0.0, 1.5, 0.06), 64, Color(1, 1, 1), 0.0, half).outline_size = 0
	_add_gate(g2, "slide")


## 街並みの奥の高層ビル（夜なので窓がところどころ灯っている）
func _build_skyline() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4444
	var names := ["tower_glass", "tower_office", "tower_mansion", "tower_office", "tower_glass"]
	for side: float in [-1.0, 1.0]:
		var z := 20.0
		while z > -160.0:
			if side < 0.0 and z < -110.0:
				break   # 東京タワーの見える方向（左奥）は空けておく
			if z < -9.0 and z > -23.0:
				z -= 16.0   # 首都高の通りの先は空ける
				continue
			_prop("blender/azabu/" + names[rng.randi() % names.size()], Vector3(side * rng.randf_range(40.0, 52.0), 0.0, z), -side * PI * 0.5, 0.0, false, rng.randf_range(30.0, 60.0))
			z -= rng.randf_range(16.0, 24.0)
	for k in 5:
		_prop("blender/azabu/" + names[k % names.size()], Vector3(rng.randf_range(-10.0, 50.0), 0.0, end_z - rng.randf_range(55.0, 90.0)), 0.0, 0.0, false, rng.randf_range(40.0, 80.0))
