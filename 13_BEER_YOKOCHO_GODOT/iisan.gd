extends "res://player.gd"
## いーさん。共用の3Dモデルが無いので、CC0 のマネキン素体を法被姿に塗り分けて作る
## （紺の法被・黒い襟に白字「奥田酒店」・裾と背中の紺白の市松・白シャツ・濃紺のパンツ・黒い靴・黒髪）。
## 顔は 02_CHARACTERS/Iisan_sheet.png の顔寄りを切り出して頭の前に貼る（美化しない・写真のまま）。
## 常に完全土下座（膝をつき、両手のひらを床、額を床）のまま移動する。ジャンプはできない。
## 攻撃は土下座で頭を下げる頭突き（超近距離・高威力・単発で吹っ飛ばす）。
## 1杯飲むと10秒眠り、起きたら体力が全回復する。

const BaseScene := preload("res://models/mannequin_base.glb")
const MugScene := preload("res://models/beer_mug.glb")
const SHEET_PATH := "res://textures/Iisan_sheet.png"
const FACE_REGION := Rect2(1185, 100, 220, 250)    # シートの顔寄り（右上）

const RUN_SPEED := 4.6
const ATTACK := {"front": 1.35, "back": 0.1, "depth": 0.65, "dmg": 54.0, "launch": true, "push": 9.0, "max_height": 1.2}
const WINDUP := 0.12
const SLAM := 0.08
const RECOVER := 0.22

# 完全土下座: 膝をつき、両手のひらを床、額を床（手の甲の手前）につける。+Z が前
const DOGEZA := {
	"thigh_l": ["calf_l", Vector3(0.05, -0.62, 0.78)], "thigh_r": ["calf_r", Vector3(-0.05, -0.62, 0.78)],
	"calf_l": ["foot_l", Vector3(0.0, -0.03, -1.0)], "calf_r": ["foot_r", Vector3(0.0, -0.03, -1.0)],
	"foot_l": ["ball_l", Vector3(0.0, -0.35, -1.0)], "foot_r": ["ball_r", Vector3(0.0, -0.35, -1.0)],
	"ball_l": ["ball_leaf_l", Vector3(0.0, -0.2, -1.0)], "ball_r": ["ball_leaf_r", Vector3(0.0, -0.2, -1.0)],
	"pelvis": ["spine_01", Vector3(0.0, 0.55, 1.0)],
	"spine_01": ["spine_02", Vector3(0.0, 0.3, 1.0)],
	"spine_02": ["spine_03", Vector3(0.0, 0.0, 1.0)],
	"spine_03": ["neck_01", Vector3(0.0, -0.55, 1.0)],
	"neck_01": ["head", Vector3(0.0, -1.0, 0.55)],
	"head": ["head_leaf", Vector3(0.0, -0.75, 0.66)],
	"upperarm_l": ["lowerarm_l", Vector3(0.28, -0.95, 0.22)], "upperarm_r": ["lowerarm_r", Vector3(-0.28, -0.95, 0.22)],
	"lowerarm_l": ["hand_l", Vector3(-0.35, -0.15, 1.0)], "lowerarm_r": ["hand_r", Vector3(0.35, -0.15, 1.0)],
	"hand_l": ["middle_01_l", Vector3(-0.2, -0.05, 1.0)], "hand_r": ["middle_01_r", Vector3(0.2, -0.05, 1.0)],
}
const DOGEZA_ROOT := Vector3(0.0, -0.635, -0.22)

# 頭を上げた姿勢（頭突きの振りかぶり・のけぞり）
const RAISE := {
	"pelvis": ["spine_01", Vector3(0.0, 1.0, 0.45)],
	"spine_01": ["spine_02", Vector3(0.0, 0.85, 0.6)],
	"spine_02": ["spine_03", Vector3(0.0, 0.6, 0.8)],
	"spine_03": ["neck_01", Vector3(0.0, 0.35, 1.0)],
	"neck_01": ["head", Vector3(0.0, 0.5, 1.0)],
	"head": ["head_leaf", Vector3(0.0, 1.0, 0.25)],
	"upperarm_l": ["lowerarm_l", Vector3(0.2, -1.0, 0.45)], "upperarm_r": ["lowerarm_r", Vector3(-0.2, -1.0, 0.45)],
	"lowerarm_l": ["hand_l", Vector3(-0.25, -0.7, 1.0)], "lowerarm_r": ["hand_r", Vector3(0.25, -0.7, 1.0)],
}
const RAISE_ROOT := Vector3(0.0, -0.52, -0.22)

# 正座で飲む姿勢（右手のジョッキを口へ）
const SEIZA := {
	"thigh_l": ["calf_l", Vector3(0.05, -0.32, 1.0)], "thigh_r": ["calf_r", Vector3(-0.05, -0.32, 1.0)],
	"pelvis": ["spine_01", Vector3(0.0, 1.0, 0.1)],
	"spine_01": ["spine_02", Vector3(0.0, 1.0, 0.0)],
	"spine_02": ["spine_03", Vector3(0.0, 1.0, -0.05)],
	"spine_03": ["neck_01", Vector3(0.0, 1.0, -0.15)],
	"neck_01": ["head", Vector3(0.0, 1.0, 0.1)],
	"head": ["head_leaf", Vector3(0.0, 1.0, -0.15)],
	"upperarm_l": ["lowerarm_l", Vector3(0.25, -0.85, 0.45)], "upperarm_r": ["lowerarm_r", Vector3(-0.15, -0.45, 0.9)],
	"lowerarm_l": ["hand_l", Vector3(-0.15, -0.35, 1.0)], "lowerarm_r": ["hand_r", Vector3(0.35, 1.0, -0.15)],
	"hand_l": ["middle_01_l", Vector3(-0.1, -0.3, 1.0)], "hand_r": ["middle_01_r", Vector3(0.3, 0.6, 0.6)],
}
const SEIZA_ROOT := Vector3(0.0, -0.74, -0.22)

var model: Node3D
var skeleton: Skeleton3D
var anim: AnimationPlayer
var mug: Node3D
var attack_t := 0.0
var attack_hit_done := false
var queued := false
var pose_dirs: Dictionary = DOGEZA
var pose_root := DOGEZA_ROOT
var walk_t := 0.0
var showcase_selected := false


func _init() -> void:
	key = "iisan"
	display_name = "いーさん"
	showcase_yaw = -1.1


func _build_model() -> void:
	model = BaseScene.instantiate()
	body.add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	for a: String in ["Idle_A"]:
		anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	var mi: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	mi.mesh = happi_mesh(mi.mesh)
	mi.material_override = happi_material()
	_attach_face()
	_attach_lapel_text()
	_attach_mug()
	anim.active = false


## 休止姿勢（Tポーズ）の頂点位置から部位を決めて色を塗る。市松の部分は印（α=0.5）だけ付け、模様はシェーダーで描く
static func happi_mesh(src: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors := PackedColorArray()
		var uv2 := PackedVector2Array()
		colors.resize(verts.size())
		uv2.resize(verts.size())
		for i in verts.size():
			var v := verts[i]
			colors[i] = _part_color(v)
			uv2[i] = Vector2(v.x + v.z * 0.6, v.y)
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		var flags: int = src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return out


static func _part_color(v: Vector3) -> Color:
	var ax := absf(v.x)
	var skin := Color(0.9, 0.74, 0.62)
	var hair := Color(0.06, 0.05, 0.05)
	var navy := Color(0.16, 0.2, 0.55)
	var white := Color(0.95, 0.95, 0.93)
	var black := Color(0.05, 0.05, 0.06)
	if v.y < 0.095:
		return Color(0.04, 0.04, 0.045)                                 # 黒い革靴
	if ax > 0.70 and v.y > 1.3:
		return skin                                                       # 手
	if ax > 0.6 and v.y > 1.3:
		return white                                                      # シャツの袖口
	if v.y > 1.53 and ax < 0.16:
		# 頭: 頭頂・後頭部・側頭部は黒髪、顔の部分は肌（顔写真を貼る）
		if v.y > 1.76 or (v.z < -0.01 and v.y > 1.6) or (v.y > 1.68 and ax > 0.07 and v.z < 0.07):
			return hair
		return skin
	if v.y > 1.47 and ax < 0.1:
		return black if v.z < 0.02 else skin                              # 首（後ろは法被の襟）
	if v.y < 0.86:
		return Color(0.07, 0.08, 0.16)                                    # 濃紺のパンツ
	# ここから法被
	if v.z > 0.0 and ax < 0.05:
		return white if v.y > 0.98 else Color(0.07, 0.08, 0.16)                                                     # 前の合わせから白シャツ
	if (v.z > 0.0 and ax < 0.115) or (v.y > 1.39 and ax < 0.14 and v.z < 0.03):
		return black                                                      # 黒い襟（前の両襟と首の後ろ）
	if v.y < 1.08 and ax < 0.3:
		return Color(navy.r, navy.g, navy.b, 0.5)                         # 裾の市松（シェーダーで描く）
	return navy


static func happi_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec4 navy : source_color = vec4(0.16, 0.2, 0.55, 1.0);
uniform vec4 cloth_white : source_color = vec4(0.95, 0.95, 0.93, 1.0);
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float rough = 0.85;
	if (COLOR.a < 0.75) {
		vec2 g = floor(UV2 / 0.066);
		c = mod(g.x + g.y, 2.0) < 0.5 ? navy.rgb : cloth_white.rgb;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _attach_face() -> void:
	var tex: Texture2D = load(SHEET_PATH)
	var size := tex.get_size()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.17, 0.195)
	var sh := Shader.new()
	# 顔写真の縁をぼかして肌になじませる
	sh.code = """
shader_type spatial;
render_mode cull_back;
uniform sampler2D face : source_color, filter_linear_mipmap;
uniform vec4 region;
void fragment() {
	vec4 c = texture(face, region.xy + UV * region.zw);
	vec2 d = (UV - vec2(0.5, 0.52)) / vec2(0.5, 0.5);
	float a = 1.0 - smoothstep(0.72, 1.0, length(d));
	ALBEDO = c.rgb;
	ALPHA = a;
	ROUGHNESS = 0.7;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("face", tex)
	m.set_shader_parameter("region", Vector4(FACE_REGION.position.x / size.x, FACE_REGION.position.y / size.y, FACE_REGION.size.x / size.x, FACE_REGION.size.y / size.y))
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_attach(mi, "head", Vector3(0.0, 1.69, 0.124))


func _attach_lapel_text() -> void:
	# 黒い襟に白字の縦書き「奥田酒店」（左右両襟）
	for sx: float in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "奥\n田\n酒\n店"
		l.font = load("res://fonts/MPLUSRounded1c-ExtraBold.ttf")
		l.font_size = 40
		l.pixel_size = 0.0016
		l.line_spacing = -6.0
		l.modulate = Color(0.97, 0.97, 0.95)
		l.outline_size = 0
		l.double_sided = false
		_attach(l, "spine_03", Vector3(0.083 * sx, 1.22, 0.128))


func _attach_mug() -> void:
	var holder := Node3D.new()
	mug = MugScene.instantiate()
	holder.add_child(mug)
	var grip := mug.find_child("Grip", true, false) as Node3D
	mug.transform = grip.transform.affine_inverse()
	mug.scale = Vector3.ONE * 0.85
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.92, 0.97, 1.0, 0.25)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var beer := StandardMaterial3D.new()
	beer.albedo_color = Color(0.85, 0.56, 0.13)
	for mi: MeshInstance3D in mug.find_children("*", "MeshInstance3D", true, false):
		match String(mi.name):
			"GlassBody", "Handle":
				mi.material_override = glass
			"BeerVolume", "LiquidSurface":
				mi.material_override = beer
			"Carbonation":
				mi.visible = false
	var hand := skeleton.get_bone_global_rest(skeleton.find_bone("hand_r")).origin
	# Tポーズの右腕の向き（-X）がジョッキの上向きになるように持たせる
	_attach(holder, "hand_r", hand + Vector3(-0.06, 0.0, 0.04), Basis(Vector3.FORWARD, -PI * 0.5))
	holder.visible = false
	mug = holder


func _attach(node: Node3D, bone: String, rest_pos: Vector3, basis := Basis()) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skeleton.add_child(att)
	att.add_child(node)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	node.transform = rest.affine_inverse() * Transform3D(basis, rest_pos)


# ---------------------------------------------------------------- 能力

func run_speed() -> float:
	return RUN_SPEED


## 土下座で身を低くしているぶん、打たれ強い
func damage_mult() -> float:
	return 0.8


# ---------------------------------------------------------------- 操作

func press_attack() -> void:
	if state == State.MOVE:
		_start_attack()
	elif state == State.ATTACK and attack_t > WINDUP + SLAM:
		queued = true


func press_jump() -> void:
	pass   # 土下座のまま移動するのでジャンプできない


func _start_attack() -> void:
	_set_state(State.ATTACK)
	attack_t = 0.0
	attack_hit_done = false
	queued = false
	if absf(move_input.x) > 0.2:
		facing = signf(move_input.x)


func _drink_effect() -> void:
	# 1杯で眠ってしまう。起きたら体力全回復
	_set_state(State.SLEEP)
	game.float_text(head_position(), "すやぁ…", Color(0.7, 0.8, 1.0))


## キャラ選択では土下座で何度も頭を下げる。決定すると深々と頭を下げる
func showcase(selected: bool) -> void:
	_set_state(State.SHOWCASE)
	showcase_selected = selected
	if selected:
		game.float_text(head_position() + Vector3(0, 0.4, 0), "よろしくお願いします！", Color(1.0, 0.9, 0.6))


# ---------------------------------------------------------------- 更新

func _update_state(delta: float) -> void:
	var dirs: Dictionary = DOGEZA
	var root := DOGEZA_ROOT
	match state:
		State.MOVE:
			_steer(delta)
			var moving := velocity.length() > 0.5
			walk_t += delta * (12.0 if moving else 2.0)
			# 土下座のまま、ちょこちょこ膝で進む
			var k := (absf(sin(walk_t)) * 0.18) if moving else (0.03 + sin(walk_t) * 0.03)
			dirs = PoseLib.blend(DOGEZA, RAISE, k)
			root = DOGEZA_ROOT.lerp(RAISE_ROOT, k)
		State.ATTACK:
			attack_t += delta
			if attack_t < WINDUP:
				var k := attack_t / WINDUP
				dirs = PoseLib.blend(DOGEZA, RAISE, k)
				root = DOGEZA_ROOT.lerp(RAISE_ROOT, k)
				velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-delta * 20.0))
			elif attack_t < WINDUP + SLAM:
				var k := (attack_t - WINDUP) / SLAM
				dirs = PoseLib.blend(RAISE, DOGEZA, k)
				root = RAISE_ROOT.lerp(DOGEZA_ROOT, k)
				velocity = Vector3(facing * 6.0, 0.0, 0.0)
			else:
				velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-delta * 18.0))
				if not attack_hit_done:
					attack_hit_done = true
					var hits: int = game.player_attack(self, ATTACK)
					game.dogeza_impact(global_position + Vector3(facing * 0.75, 0.0, 0.0), hits > 0)
				if queued and attack_t > WINDUP + SLAM + RECOVER * 0.6:
					_start_attack()
				elif attack_t > WINDUP + SLAM + RECOVER:
					_set_state(State.MOVE)
		State.DRINK:
			velocity = Vector3.ZERO
			var k := clampf(state_t / 0.35, 0.0, 1.0)
			if state_t > 1.5:
				k = clampf(1.0 - (state_t - 1.5) / 0.3, 0.0, 1.0)
			dirs = PoseLib.blend(DOGEZA, SEIZA, k)
			root = DOGEZA_ROOT.lerp(SEIZA_ROOT, k)
			mug.visible = state_t > 0.2 and state_t < 1.6
			if state_t > 1.8:
				mug.visible = false
				_drink_effect()
		State.SLEEP:
			velocity = Vector3.ZERO
			var k := 0.04 + sin(state_t * 1.6) * 0.04
			dirs = PoseLib.blend(DOGEZA, RAISE, k)
			if state_t >= SLEEP_TIME:
				hp = MAX_HP
				_set_state(State.MOVE)
				invuln = 1.0
		State.HURT:
			dirs = PoseLib.blend(DOGEZA, RAISE, 0.6)
			root = DOGEZA_ROOT.lerp(RAISE_ROOT, 0.6)
		State.DOWN:
			velocity = Vector3.ZERO
			dirs = PoseLib.blend(DOGEZA, RAISE, 0.2)
			body.rotation.z = lerpf(body.rotation.z, -1.2, 1.0 - exp(-delta * 6.0))
		State.WIN:
			# 勝っても土下座。「ありがとうございました！」
			var k := 0.5 + 0.5 * sin(state_t * 4.0)
			dirs = PoseLib.blend(DOGEZA, RAISE, k * 0.7)
			root = DOGEZA_ROOT.lerp(RAISE_ROOT, k * 0.7)
		State.SHOWCASE:
			var k := 0.0 if showcase_selected else 0.35 + 0.35 * sin(state_t * 3.0)
			dirs = PoseLib.blend(DOGEZA, RAISE, k)
			root = DOGEZA_ROOT.lerp(RAISE_ROOT, k)
	if state != State.DOWN:
		body.rotation.z = 0.0
	mug.visible = mug.visible and state == State.DRINK
	pose_dirs = dirs
	pose_root = root
	PoseLib.apply(skeleton, dirs, root, "pelvis")


func reset_status() -> void:
	super.reset_status()
	body.rotation.z = 0.0
	anim.active = false


func head_position() -> Vector3:
	return global_position + Vector3(0.0, 1.0, 0.0)
