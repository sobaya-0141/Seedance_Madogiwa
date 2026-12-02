extends Node3D
## ビール横丁ファイト（ベルトスクロールアクション）
## ビール泥棒団に横丁のビールを盗まれた！ そば屋 か いーさん を選んで、夜の横丁を右へ進み、アジトの親分を倒してビールを取り返す。
## 樽・ビールケース・木箱を壊すとビールが手に入り、ストックして好きなときに飲める（飲んだときの効果はキャラごとに違う）。
## 攻撃はドタバタ表現（吹っ飛んで目を回し、床に沈んで退場）。

const SobayaScript := preload("res://sobaya.gd")
const IisanScript := preload("res://iisan.gd")
const EnemyScript := preload("res://enemy.gd")
const StageScript := preload("res://stage.gd")
const AddonScene := preload("res://models/mannequin_addon.glb")
const BaseScene := preload("res://models/mannequin_base.glb")
const MugScene := preload("res://models/beer_mug.glb")

const LIVES := 3
const MAX_STOCK := 20
const MAX_TOKENS := 3
const MAX_ACTIVE := 5
const CAM_DIST := 9.2
const CAM_HEIGHT := 2.7
const HALF_VIEW := 5.9         # 画面の左右の端（カメラ中心からの距離）

const ENEMY_TYPES := {
	"thug": {"key": "thug", "hp": 50.0, "speed": 3.0, "dmg": 10.0, "attack_anim": "Punch_Jab", "base_attack_speed": 1.6, "base_attack_hit": 0.4, "range": 1.1, "cooldown": 1.15, "score": 100,
		"shirt": Color(0.12, 0.12, 0.14), "stripe": Color(0.92, 0.92, 0.9), "pants": Color(0.28, 0.27, 0.32)},
	"thrower": {"key": "thrower", "hp": 38.0, "speed": 2.8, "dmg": 8.0, "attack_anim": "OverhandThrow", "base_attack_speed": 1.5, "base_attack_hit": 0.5, "range": 1.0, "cooldown": 2.4, "score": 150, "thrower": true,
		"shirt": Color(0.1, 0.16, 0.36), "stripe": Color(0.98, 0.82, 0.2), "pants": Color(0.2, 0.22, 0.3)},
	"heavy": {"key": "heavy", "hp": 130.0, "speed": 2.3, "dmg": 16.0, "attack_anim": "Melee_Hook", "base_attack_speed": 1.0, "base_attack_hit": 0.5, "range": 1.3, "cooldown": 1.7, "scale": 1.18, "heavy": true, "score": 300,
		"shirt": Color(0.45, 0.2, 0.12), "stripe": Color(0.85, 0.7, 0.45), "pants": Color(0.2, 0.18, 0.16)},
	"boss": {"key": "boss", "title": "泥棒団の親分", "hp": 800.0, "speed": 2.5, "dmg": 18.0, "attack_anim": "Melee_Hook", "base_attack_speed": 0.9, "base_attack_hit": 0.5, "range": 1.55, "cooldown": 1.4, "scale": 1.45, "heavy": true, "armor": true, "special": true, "score": 3000,
		"shirt": Color(0.5, 0.08, 0.1), "stripe": Color(0.95, 0.8, 0.2), "pants": Color(0.12, 0.1, 0.12)},
}
# 区間: カメラが止まる位置と、出てくる敵の波（生きている敵が2人以下になると次の波が来る）
const SECTIONS := [
	{"cam": 8.0, "name": "横丁の入口", "waves": [["thug", "thug", "thug"], ["thug", "thug", "thrower"], ["thug", "thug"]]},
	{"cam": 27.0, "name": "もつ焼き通り", "waves": [["thug", "thug", "heavy"], ["thug", "thrower", "thug", "thug"], ["heavy", "thug"]]},
	{"cam": 45.0, "name": "炉端小路", "waves": [["thug", "heavy", "thrower", "thug"], ["heavy", "thug", "thug", "thrower"], ["thug", "thug", "thrower", "heavy"]]},
	{"cam": 71.5, "name": "泥棒団のアジト", "boss": true, "waves": [["boss", "thug", "thug"], ["thug", "thrower"], ["thug", "heavy"], ["thug", "thug", "thrower"], ["heavy", "thug", "thug"]]},
]
# 落とし物の確率（beer=ビール、snack=ツマミ）
const DROPS := {
	"barrel": {"beer": 0.3, "snack": 0.2},
	"pbox": {"beer": 0.35, "snack": 0.1},
	"crate": {"beer": 0.05, "snack": 0.3},
	"thug": {"beer": 0.04, "snack": 0.08},
	"thrower": {"beer": 0.05, "snack": 0.1},
	"heavy": {"beer": 0.15, "snack": 0.25},
	"boss": {"beer": 1.0, "snack": 0.0},
}
# ツマミ: 取った瞬間に体力が回復する
const SNACKS := {
	"yakitori": {"name": "焼き鳥", "heal": 35.0},
	"oden": {"name": "おでん", "heal": 45.0},
	"edamame": {"name": "枝豆", "heal": 25.0},
}
const LAUNCH_WORDS := ["ドカッ！", "バキッ！", "ズドン！", "ドゴォ！"]
const PORTRAITS := {
	"sobaya": ["res://textures/Sobaya_sheet.png", Rect2(1250, 30, 260, 260)],
	"iisan": ["res://textures/Iisan_sheet.png", Rect2(1150, 40, 300, 300)],
}

enum Phase { SELECT, PLAY, CLEAR, GAMEOVER }

var phase := Phase.SELECT
var stage: Node3D
var player: Node3D
var candidates: Array[Node3D] = []
var select_index := 0
var select_t := 0.0
var select_locked := false
var debug_pick := -1
var debug_restart := false
var combo_test_every := 0.0
var debug_walk := Vector2.ZERO
var items_demo := false
var enemies: Array[Node3D] = []
var tokens: Array[Node3D] = []
var pickups: Array[Dictionary] = []
var texts: Array[Dictionary] = []
var camera: Camera3D
var cam_x := 0.0
var shake := 0.0
var t := 0.0
var play_time := 0.0
var lives := LIVES
var down_t := 0.0
var section := 0
var section_active := false
var wave := 0
var boss: Node3D
var ko_total := 0
var score := 0
var hit_combo := 0
var combo_t := 0.0
var max_combo := 0
var cans: Array[Dictionary] = []
var drinks_total := 0
var end_t := 0.0

var addon_library: AnimationLibrary
var base_mesh: Mesh
var thief_meshes := {}
var thief_materials := {}
var hood_material: ShaderMaterial
var jp_font: Font

# 演出
var bursts: Array[CPUParticles3D] = []
var burst_i := 0
var vomits: Array[CPUParticles3D] = []
var vomit_i := 0
var dusts: Array[CPUParticles3D] = []
var dust_i := 0
var debris: Array[CPUParticles3D] = []
var debris_i := 0

# UI
var hud: Control
var portrait: TextureRect
var name_label: Label
var hp_bar: ProgressBar
var mug_icons: Control
var lives_label: Label
var go_label: Label
var banner: Label
var banner_t := 0.0
var boss_box: VBoxContainer
var boss_bar: ProgressBar
var flash: ColorRect
var select_ui: Control
var select_cards: Array[PanelContainer] = []
var result_label: Label
var help_label: Label
var combo_label: Label
var score_label: Label

# 動作確認用
var shot_path := ""
var shot_frame := 300
var snap_frames: Array[int] = []
var frame_count := 0
var auto_play := false
var auto_char := "sobaya"
var preset_drinks := -1
var preset_stock := -1
var bot_drink_limit := -1
var start_section := 0
var quit_after_end := -1.0
var bot_cool := 0.0
var bot_log_t := 0.0
var bot_breakable: Dictionary = {}
var preset_vomit := false
var bot_kick := 0.08


## ジョッキの絵を並べてストックを表示する
class MugIcons extends Control:
	var count := 0
	var per_row := 10

	func _draw() -> void:
		for i in count:
			var x := float(i % per_row) * 30.0
			var y := float(i / per_row) * 38.0
			var glass := Rect2(x + 2.0, y + 6.0, 20.0, 28.0)
			draw_rect(glass, Color(0.92, 0.6, 0.12))
			draw_rect(Rect2(x + 2.0, y + 6.0, 20.0, 7.0), Color(1.0, 0.98, 0.92))
			draw_circle(Vector2(x + 7.0, y + 6.0), 4.5, Color(1.0, 0.98, 0.92))
			draw_circle(Vector2(x + 13.0, y + 5.0), 5.0, Color(1.0, 0.98, 0.92))
			draw_circle(Vector2(x + 19.0, y + 6.0), 4.0, Color(1.0, 0.98, 0.92))
			draw_rect(glass, Color(1, 1, 1, 0.9), false, 2.0)
			draw_arc(Vector2(x + 23.0, y + 20.0), 6.5, -PI * 0.5, PI * 0.5, 10, Color(1, 1, 1, 0.9), 3.0)
			draw_line(Vector2(x + 6.0, y + 16.0), Vector2(x + 6.0, y + 30.0), Color(1, 0.85, 0.5, 0.7), 2.0)


func _ready() -> void:
	randomize()
	# ブラウザ版では端末のフォントが使えないので、同梱の日本語フォント（OFL）を使う
	jp_font = load("res://fonts/MPLUSRounded1c-ExtraBold.ttf")
	_parse_debug_args()
	_setup_input()
	_load_enemy_resources()
	_build_environment()
	stage = StageScript.new()
	add_child(stage)
	stage.build(jp_font)
	camera = Camera3D.new()
	camera.fov = 40.0
	add_child(camera)
	_build_fx()
	_build_ui()
	_enter_select()
	# --pick と --auto を一緒に使うと、キャラ選択画面を見せてから決定し、そのままボットが遊ぶ（動画撮影用）
	if auto_play and debug_pick < 0:
		select_index = 0 if auto_char == "sobaya" else 1
		_start_game()


# ---------------------------------------------------------------- 準備

func _setup_input() -> void:
	_add_action("move_left", [_key(KEY_A), _key(KEY_LEFT), _button(JOY_BUTTON_DPAD_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add_action("move_right", [_key(KEY_D), _key(KEY_RIGHT), _button(JOY_BUTTON_DPAD_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_add_action("move_up", [_key(KEY_W), _key(KEY_UP), _button(JOY_BUTTON_DPAD_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add_action("move_down", [_key(KEY_S), _key(KEY_DOWN), _button(JOY_BUTTON_DPAD_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_add_action("attack", [_key(KEY_J), _key(KEY_Z), _button(JOY_BUTTON_X)])
	_add_action("jump", [_key(KEY_K), _key(KEY_X), _key(KEY_SPACE), _button(JOY_BUTTON_A)])
	_add_action("drink", [_key(KEY_L), _key(KEY_C), _button(JOY_BUTTON_Y)])
	_add_action("start", [_key(KEY_ENTER), _button(JOY_BUTTON_START)])
	_add_action("restart", [_key(KEY_R), _button(JOY_BUTTON_BACK)])


func _add_action(action: StringName, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
	for ev: InputEvent in events:
		InputMap.action_add_event(action, ev)


func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	return ev


func _button(index: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = index
	return ev


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	return ev


func _load_enemy_resources() -> void:
	var addon: Node = AddonScene.instantiate()
	var addon_ap: AnimationPlayer = addon.find_children("*", "AnimationPlayer", true, false)[0]
	addon_library = addon_ap.get_animation_library("")
	addon.free()
	for a: String in ["Dizzy", "Fighting Idle"]:
		addon_library.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	var base: Node = BaseScene.instantiate()
	var base_ap: AnimationPlayer = base.find_children("*", "AnimationPlayer", true, false)[0]
	for a: String in ["Walk", "Idle_A"]:
		base_ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	base_mesh = (base.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	base.free()
	# 緑の唐草ほっかむり（白い渦巻き模様をシェーダーで描く）
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
void fragment() {
	vec2 p = UV * vec2(9.0, 6.0);
	vec2 c = fract(p) - 0.5;
	float r = length(c);
	float a = atan(c.y, c.x);
	float swirl = abs(fract(r * 6.0 - a / 6.2832) - 0.5);
	float line = (1.0 - smoothstep(0.06, 0.12, swirl)) * step(r, 0.45);
	ALBEDO = mix(vec3(0.03, 0.28, 0.08), vec3(0.85, 0.9, 0.8), line);
	ROUGHNESS = 0.85;
}
"""
	hood_material = ShaderMaterial.new()
	hood_material.shader = sh


## 泥棒団の服: 休止姿勢（Tポーズ）の頂点位置で部位を決める。シャツは印（α=0.5）を付けて、しま模様をシェーダーで描く
func thief_mesh(cfg: Dictionary) -> ArrayMesh:
	if thief_meshes.has(cfg.key):
		return thief_meshes[cfg.key]
	var out := ArrayMesh.new()
	for s in base_mesh.get_surface_count():
		var arrays := base_mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors := PackedColorArray()
		var uv2 := PackedVector2Array()
		colors.resize(verts.size())
		uv2.resize(verts.size())
		for i in verts.size():
			colors[i] = _thief_color(verts[i], cfg)
			uv2[i] = Vector2(verts[i].x, verts[i].y)
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		var flags: int = base_mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	thief_meshes[cfg.key] = out
	return out


func _thief_color(v: Vector3, cfg: Dictionary) -> Color:
	var ax := absf(v.x)
	var skin := Color(0.9, 0.74, 0.6)
	if v.y < 0.09:
		return Color(0.08, 0.07, 0.07)
	if ax > 0.66 and v.y > 1.2:
		return skin
	if v.y > 1.47 and ax < 0.2:
		return skin
	if v.y < 0.92:
		return cfg.pants
	if ax > 0.5:
		return skin                                    # 腕まくり
	var c: Color = cfg.shirt
	return Color(c.r, c.g, c.b, 0.5)


func thief_material(cfg: Dictionary) -> ShaderMaterial:
	if thief_materials.has(cfg.key):
		return thief_materials[cfg.key]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec4 stripe : source_color;
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	if (COLOR.a < 0.75) {
		c = mod(floor(UV2.y / 0.06), 2.0) < 0.5 ? c : stripe.rgb;
	}
	ALBEDO = c;
	ROUGHNESS = 0.8;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("stripe", cfg.stripe)
	thief_materials[cfg.key] = m
	return m


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.75)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.08
	# Compatibility（Web版）描画では霧のシェーダーがエラーになる端末があるので使わない
	env.fog_enabled = RenderingServer.get_current_rendering_method() != "gl_compatibility"
	env.fog_light_color = Color(0.12, 0.12, 0.22)
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55.0, -25.0, 0.0)
	moon.light_color = Color(0.85, 0.85, 1.0)
	moon.light_energy = 0.9
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 30.0
	add_child(moon)


func _particles(mesh: Mesh, mat: Material, amount: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.material_override = mat
	p.amount = amount
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 1.0
	add_child(p)
	return p


func _build_fx() -> void:
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.albedo_color = Color(1.0, 0.95, 0.6)
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spark_mat.vertex_color_use_as_albedo = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.12, 0.12)
	for i in 8:
		var p := _particles(quad, spark_mat, 16)
		p.lifetime = 0.35
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 3.0
		p.initial_velocity_max = 6.0
		p.gravity = Vector3(0, -6, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.4
		p.color = Color(1.0, 0.9, 0.4)
		bursts.append(p)
	# キラキラのモザイク（虹色の四角）
	var mosaic_mat := StandardMaterial3D.new()
	mosaic_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mosaic_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mosaic_mat.vertex_color_use_as_albedo = true
	mosaic_mat.albedo_color = Color(2.4, 2.4, 2.4)   # 明るくしてグローで光らせる
	var mq := QuadMesh.new()
	mq.size = Vector2(0.14, 0.14)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.55, 0.75), Color(1.0, 0.85, 0.4), Color(0.6, 1.0, 0.6), Color(0.5, 0.85, 1.0), Color(0.8, 0.6, 1.0), Color(1.0, 1.0, 1.0)])
	for i in 6:
		var p := _particles(mq, mosaic_mat, 26)
		p.lifetime = 0.55
		p.explosiveness = 0.6
		p.spread = 16.0
		p.initial_velocity_min = 4.5
		p.initial_velocity_max = 7.0
		p.gravity = Vector3(0, -7, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.6
		p.color_initial_ramp = ramp
		p.angle_min = 0.0
		p.angle_max = 0.0
		vomits.append(p)
	var dust_mat := StandardMaterial3D.new()
	dust_mat.albedo_color = Color(0.7, 0.68, 0.62, 0.6)
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var dq := QuadMesh.new()
	dq.size = Vector2(0.35, 0.35)
	for i in 6:
		var p := _particles(dq, dust_mat, 12)
		p.lifetime = 0.5
		p.direction = Vector3.UP
		p.spread = 80.0
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 2.5
		p.gravity = Vector3(0, -1, 0)
		dusts.append(p)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.35, 0.18)
	var chunk := BoxMesh.new()
	chunk.size = Vector3(0.12, 0.08, 0.22)
	for i in 4:
		var p := _particles(chunk, wood, 14)
		p.lifetime = 0.9
		p.direction = Vector3.UP
		p.spread = 60.0
		p.initial_velocity_min = 3.0
		p.initial_velocity_max = 6.0
		p.gravity = Vector3(0, -18, 0)
		p.angular_velocity_min = -400.0
		p.angular_velocity_max = 400.0
		debris.append(p)


func _emit(pool: Array[CPUParticles3D], idx: int, pos: Vector3) -> int:
	var p := pool[idx % pool.size()]
	p.global_position = pos
	p.restart()
	p.emitting = true
	return idx + 1


# ---------------------------------------------------------------- UI

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", jp_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	l.add_theme_constant_override("outline_size", maxi(size / 4, 6))
	return l


func _bar(color: Color, width: int, height: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(width, height)
	b.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.08, 0.1, 0.85)
	bg.set_corner_radius_all(6)
	bg.set_border_width_all(2)
	bg.border_color = Color(1, 1, 1, 0.7)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(6)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	return b


func _portrait_tex(key: String) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = load(PORTRAITS[key][0])
	tex.region = PORTRAITS[key][1]
	return tex


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	flash = ColorRect.new()
	flash.color = Color(1, 0.2, 0.1, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(flash)

	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	var panel := PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.05, 0.04, 0.1, 0.62)
	ps.set_corner_radius_all(12)
	ps.content_margin_left = 14
	ps.content_margin_right = 18
	ps.content_margin_top = 10
	ps.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", ps)
	panel.position = Vector2(20, 18)
	hud.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(96, 96)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	row.add_child(portrait)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	col.add_child(top)
	name_label = _label("そば屋", 30, Color(1, 0.95, 0.85))
	top.add_child(name_label)
	lives_label = _label("のこり ×3", 22, Color(1.0, 0.8, 0.5))
	lives_label.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(lives_label)
	hp_bar = _bar(Color(0.35, 0.9, 0.4), 380, 22)
	hp_bar.max_value = 100.0
	col.add_child(hp_bar)
	# ビールのストックはジョッキの絵だけで見せる
	mug_icons = MugIcons.new()
	mug_icons.custom_minimum_size = Vector2(300, 38)
	col.add_child(mug_icons)
	go_label = _label("GO ▶", 64, Color(1.0, 0.85, 0.2))
	go_label.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	go_label.position = Vector2(-250, -40)
	go_label.visible = false
	hud.add_child(go_label)
	boss_box = VBoxContainer.new()
	boss_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	boss_box.position = Vector2(-300, -120)
	boss_box.visible = false
	hud.add_child(boss_box)
	boss_box.add_child(_label("泥棒団の親分", 26, Color(1.0, 0.75, 0.4)))
	boss_bar = _bar(Color(0.95, 0.3, 0.25), 600, 20)
	boss_box.add_child(boss_bar)
	help_label = _label("移動: WASD / 矢印　攻撃: J　ジャンプ: K　飲む: L", 18, Color(1, 1, 1, 0.75))
	help_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help_label.position = Vector2(24, -40)
	hud.add_child(help_label)

	score_label = _label("SCORE 0", 30, Color(1, 1, 1))
	score_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	score_label.position = Vector2(-330, 22)
	score_label.custom_minimum_size = Vector2(300, 0)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_child(score_label)
	combo_label = _label("", 72, Color(1.0, 0.85, 0.25))
	combo_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	combo_label.position = Vector2(-430, 70)
	combo_label.custom_minimum_size = Vector2(400, 0)
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	combo_label.pivot_offset = Vector2(400, 50)
	hud.add_child(combo_label)

	banner = _label("", 64, Color(1.0, 0.92, 0.5))
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.custom_minimum_size = Vector2(1400, 0)
	banner.position = Vector2(-700, -160)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(banner)
	result_label = _label("", 30, Color(1, 1, 1))
	result_label.set_anchors_preset(Control.PRESET_CENTER)
	result_label.custom_minimum_size = Vector2(1000, 0)
	result_label.position = Vector2(-500, -40)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.visible = false
	layer.add_child(result_label)

	# キャラ選択
	select_ui = Control.new()
	select_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	select_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(select_ui)
	var title := _label("ビール横丁ファイト", 84, Color(1.0, 0.85, 0.3))
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.custom_minimum_size = Vector2(1200, 0)
	title.position = Vector2(-600, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	select_ui.add_child(title)
	var sub := _label("ビール泥棒団に横丁のビールを盗まれた！　取り返しに行くのは――", 28, Color(1, 1, 1))
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.custom_minimum_size = Vector2(1200, 0)
	sub.position = Vector2(-600, 140)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	select_ui.add_child(sub)
	var infos := [
		["そば屋", "窓際族族長\nビールが大好き！ビールを守るために立ち上がる"],
		["いーさん", "No.1営業窓際族\n酒は飲むが即潰れる"],
	]
	for i in 2:
		var card := PanelContainer.new()
		card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		card.position = Vector2(-620 + i * 640, -240)
		card.custom_minimum_size = Vector2(600, 190)
		var v := VBoxContainer.new()
		card.add_child(v)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		v.add_child(h)
		var pr := TextureRect.new()
		pr.texture = _portrait_tex("sobaya" if i == 0 else "iisan")
		pr.custom_minimum_size = Vector2(80, 80)
		pr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		h.add_child(pr)
		var nm := _label(infos[i][0], 44, Color(1, 0.95, 0.85))
		nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(nm)
		v.add_child(_label(infos[i][1], 26, Color(0.95, 0.95, 1.0)))
		select_ui.add_child(card)
		select_cards.append(card)
	var hint := _label("◀ ▶ でえらぶ　J / Enter で決定", 26, Color(1, 1, 1, 0.85))
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.custom_minimum_size = Vector2(800, 0)
	hint.position = Vector2(-400, -30)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	select_ui.add_child(hint)


func _update_select_cards() -> void:
	for i in select_cards.size():
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.1, 0.06, 0.16, 0.85) if i == select_index else Color(0.06, 0.05, 0.08, 0.6)
		s.set_corner_radius_all(14)
		s.set_border_width_all(4 if i == select_index else 1)
		s.border_color = Color(1.0, 0.8, 0.25) if i == select_index else Color(1, 1, 1, 0.3)
		s.content_margin_left = 20
		s.content_margin_right = 20
		s.content_margin_top = 14
		s.content_margin_bottom = 14
		select_cards[i].add_theme_stylebox_override("panel", s)
		select_cards[i].modulate = Color(1, 1, 1, 1.0 if i == select_index else 0.7)


func _show_banner(text: String, time := 2.2, color := Color(1.0, 0.92, 0.5)) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", color)
	banner.modulate.a = 1.0
	banner_t = time


func _update_hud() -> void:
	if not player:
		return
	hp_bar.value = player.hp
	var fill := hp_bar.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = Color(0.35, 0.9, 0.4) if player.hp > 35.0 else Color(0.95, 0.35, 0.25)
	score_label.text = "SCORE %d" % score
	combo_label.visible = hit_combo >= 2
	combo_label.text = "%d HIT!" % hit_combo
	combo_label.modulate.a = clampf(combo_t * 2.0, 0.0, 1.0)
	(mug_icons as MugIcons).count = player.stock
	mug_icons.custom_minimum_size = Vector2(300, 38 * maxi(1, ceili(player.stock / 10.0)))
	mug_icons.queue_redraw()
	lives_label.text = "のこり ×%d" % lives
	boss_box.visible = boss != null and is_instance_valid(boss) and boss.is_alive()
	if boss_box.visible:
		boss_bar.max_value = boss.cfg.hp
		boss_bar.value = maxf(boss.hp, 0.0)


# ---------------------------------------------------------------- 進行

func _enter_select() -> void:
	phase = Phase.SELECT
	hud.visible = false
	select_ui.visible = true
	result_label.visible = false
	for c in candidates:
		c.queue_free()
	candidates.clear()
	for i in 2:
		var c: Node3D = SobayaScript.new() if i == 0 else IisanScript.new()
		c.game = self
		c.position = Vector3(-1.4 + i * 2.8, 0.0, 0.6)
		add_child(c)
		candidates.append(c)
		c.showcase(false)
	_update_select_cards()


func _start_game() -> void:
	player = candidates[select_index]
	for c in candidates:
		if c != player:
			c.queue_free()
	candidates.clear()
	phase = Phase.PLAY
	select_ui.visible = false
	hud.visible = true
	lives = LIVES
	player.reset_status()
	player.stock = 1
	if preset_drinks >= 0:
		player.drinks = preset_drinks
	if preset_stock >= 0:
		player.stock = preset_stock
	if items_demo:
		# 動作確認: アイテムを全種類、目の前に並べる
		var kinds := ["beer"] + SNACKS.keys()
		for i in kinds.size():
			_drop_item(player.position + Vector3(1.6 + i * 1.1, 0, 1.2), kinds[i])
	if preset_vomit and player.key == "sobaya":
		player.vomit_mode = true
	section = start_section
	cam_x = 0.0 if section == 0 else SECTIONS[section - 1].cam + 4.0
	player.position = Vector3(cam_x - 3.0, 0.0, 0.0)
	player.facing = 1.0
	portrait.texture = _portrait_tex(player.key)
	name_label.text = player.display_name
	help_label.text = "移動: WASD / 矢印　攻撃: J　%s飲む: L（ビールのストックを1杯）" % ("ジャンプ: K（空中で J：ドロップキック）　" if player.key == "sobaya" else "（土下座中はジャンプできない）　")
	_show_banner("%s、出動！" % player.display_name, 2.0)


func _process(raw_delta: float) -> void:
	# タブ切り替えや処理落ちで1フレームが長くなっても計算が破綻しないよう上限を設ける（Web版で重要）
	var delta := minf(raw_delta, 1.0 / 20.0)
	t += delta
	match phase:
		Phase.SELECT:
			_update_select(delta)
		Phase.PLAY:
			play_time += delta
			_update_play(delta)
		Phase.CLEAR, Phase.GAMEOVER:
			_update_play(delta)
			end_t += delta
			if Input.is_action_just_pressed("start") or Input.is_action_just_pressed("restart") or (debug_restart and end_t > 1.0):
				# 呼んだ時点でこのシーンはツリーから外れるので、以降の更新はしない
				get_tree().reload_current_scene()
				return
			if not shot_path.is_empty() and end_t >= 1.5 and end_t - delta < 1.5:
				get_viewport().get_texture().get_image().save_png(shot_path.get_basename() + "_result.png")
			if quit_after_end >= 0.0 and end_t >= quit_after_end:
				get_tree().quit()
	if phase == Phase.PLAY and Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return
	_update_texts(delta)
	_update_camera(delta)
	banner_t -= delta
	banner.modulate.a = clampf(banner_t * 2.0, 0.0, 1.0)
	flash.color.a = maxf(flash.color.a - delta * 2.5, 0.0)
	_update_hud()
	_debug()


func _update_select(delta: float) -> void:
	select_t += delta
	for c in candidates:
		c.update(delta)
		c.body.rotation.y = c.showcase_yaw
	if select_locked:
		return
	if Input.is_action_just_pressed("move_left") and select_index != 0:
		select_index = 0
		_update_select_cards()
	elif Input.is_action_just_pressed("move_right") and select_index != 1:
		select_index = 1
		_update_select_cards()
	var pick := Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("start")
	if debug_pick >= 0 and select_t > 1.0:
		select_index = debug_pick
		debug_pick = -1
		_update_select_cards()
		pick = true
	if candidates.size() == 2 and pick:
		candidates[select_index].showcase(true)
		_start_game_delayed()


func _start_game_delayed() -> void:
	select_locked = true   # 決定演出の間は入力を受けない
	await get_tree().create_timer(1.1).timeout
	select_locked = false
	_start_game()


func _update_play(delta: float) -> void:
	if phase == Phase.PLAY:
		if debug_walk != Vector2.ZERO:
			player.move_input = debug_walk   # 動作確認: 決めた向きへ歩き続ける
		elif combo_test_every > 0.0:
			# 動作確認: 敵のいない所で攻撃を一定間隔で押し続け、コンボが空振りでも進むか確かめる
			player.move_input = Vector2.ZERO
			bot_cool -= delta
			if bot_cool <= 0.0:
				bot_cool = combo_test_every
				player.press_attack()
		elif auto_play:
			_bot(delta)
		else:
			_handle_input()
	player.update(delta)
	_clamp_player()
	if phase == Phase.PLAY:
		_update_sections()
		_update_down(delta)
	for e in enemies.duplicate():
		e.update(delta)
		_clamp_enemy(e)
		if e.state == e.State.GONE:
			remove_enemy(e)
	_separate_enemies()
	_update_bowling()
	_update_combo(delta)
	_update_cans(delta)
	_update_pickups(delta)


func _handle_input() -> void:
	var inp := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	player.move_input = inp if player.is_controllable() else Vector2.ZERO
	if not player.is_controllable():
		return
	if Input.is_action_just_pressed("attack"):
		player.press_attack()
	if Input.is_action_just_pressed("jump"):
		player.press_jump()
	if Input.is_action_just_pressed("drink"):
		player.press_drink()


func _clamp_player() -> void:
	# 画面の端は奥ほど広く、手前ほど狭い（遠近）。その奥行きで見える幅まで歩ける
	var half := view_half(player.position.z) - 0.6
	var lo := cam_x - half
	var hi := cam_x + half
	if not section_active and section < SECTIONS.size():
		hi = SECTIONS[section].cam + half
	player.position.x = clampf(player.position.x, lo, hi)
	player.position.z = clampf(player.position.z, StageScript.Z_MIN, StageScript.Z_MAX)
	# 樽や木箱にはめり込まない
	if player.height < 0.9:
		for b: Dictionary in stage.breakables:
			var d := Vector2(player.position.x - b.pos.x, player.position.z - b.pos.z)
			if d.length() < 0.55 and d.length() > 0.001:
				var out := d.normalized() * 0.55
				player.position.x = b.pos.x + out.x
				player.position.z = b.pos.z + out.y


func _clamp_enemy(e: Node3D) -> void:
	# 倒れて退場していく敵はその場に残す（カメラと一緒に動かさない）
	if not e.is_alive():
		return
	e.position.z = clampf(e.position.z, StageScript.Z_MIN, StageScript.Z_MAX)
	# 一度画面に入った敵は画面の外へ出さない（画面外から殴られないように）
	var half := view_half(e.position.z)
	if absf(e.position.x - cam_x) < half - 0.6:
		e.entered = true
	var margin := (half - 0.4) if e.entered and e.state != e.State.AIR else (half + 2.0)
	e.position.x = clampf(e.position.x, cam_x - margin, cam_x + margin)


## 奥行き z の位置（体の高さ）で、画面の中心から左右の端までの距離。カメラの止まる位置（cam_x）基準で計算する
func view_half(z: float) -> float:
	var cam := Vector3(0.0, CAM_HEIGHT, CAM_DIST)
	var f := (Vector3(0.0, 1.1, -0.2) - cam).normalized()
	var depth := (Vector3(0.0, 0.9, z) - cam).dot(f)
	var size := get_viewport().get_visible_rect().size
	return tan(deg_to_rad(camera.fov * 0.5)) * size.x / size.y * depth


func _update_camera(delta: float) -> void:
	var target := cam_x
	if phase == Phase.SELECT or (phase == Phase.CLEAR and not player):
		target = 0.0
		var p := Vector3(0.0, 1.9, 6.4)
		camera.global_position = camera.global_position.lerp(p, 1.0 - exp(-delta * 4.0)) if t > 0.1 else p
		camera.look_at(Vector3(0.0, 0.35, 0.0))
		return
	if player and not section_active and section < SECTIONS.size():
		# 右へ進むとカメラが付いてくる（戻らない）。次の区間の位置で止まる
		cam_x = minf(maxf(cam_x, player.position.x - 1.0), SECTIONS[section].cam)
	var pos := Vector3(cam_x, CAM_HEIGHT, CAM_DIST)
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * shake * 0.25
	shake = maxf(shake - delta * 3.0, 0.0)
	camera.global_position = camera.global_position.lerp(pos, 1.0 - exp(-delta * 6.0)) + off
	camera.look_at(Vector3(camera.global_position.x, 1.1, -0.2))


func _update_sections() -> void:
	if section >= SECTIONS.size():
		return
	var sec: Dictionary = SECTIONS[section]
	if not section_active:
		go_label.visible = section > 0 and fmod(t, 0.8) < 0.5 and cam_x < sec.cam - 0.5
		if cam_x >= sec.cam - 0.05:
			section_active = true
			wave = 0
			go_label.visible = false
			if sec.get("boss", false):
				_show_banner("泥棒団の親分が現れた！", 2.4, Color(1.0, 0.5, 0.35))
		return
	var alive := _alive_count()
	if wave < sec.waves.size():
		if alive <= 2:
			for k: String in sec.waves[wave]:
				_spawn(k)
			wave += 1
		return
	var boss_down: bool = boss == null or not is_instance_valid(boss) or not boss.is_alive()
	if alive == 0 or (sec.get("boss", false) and boss_down and alive == 0):
		section += 1
		section_active = false
		_slowmo()
		if section >= SECTIONS.size():
			_win()
		else:
			_show_banner("制圧！ ＧＯ！", 1.6)


func _spawn(k: String) -> void:
	var cfg: Dictionary = ENEMY_TYPES[k].duplicate()
	var side := 1.0 if randf() < 0.6 or k == "boss" else -1.0
	var pos := Vector3(cam_x + side * (HALF_VIEW + 1.2), 0.0, randf_range(StageScript.Z_MIN + 0.3, StageScript.Z_MAX - 0.3))
	var e: Node3D = EnemyScript.new()
	e.setup(self, cfg, pos)
	add_child(e)
	enemies.append(e)
	if k == "boss":
		boss = e


func _alive_count() -> int:
	var n := 0
	for e in enemies:
		if e.is_alive():
			n += 1
	return n


func _update_down(delta: float) -> void:
	if player.state != player.State.DOWN:
		down_t = 0.0
		return
	down_t += delta
	if down_t > 2.4:
		down_t = 0.0
		lives -= 1
		if lives <= 0:
			_lose()
			return
		player.reset_status()


func _win() -> void:
	phase = Phase.CLEAR
	end_t = 0.0
	print("[result] CLEAR char=%s time=%.1f ko=%d drinks=%d lives=%d" % [player.key, play_time, ko_total, drinks_total, lives])
	player.win()
	go_label.visible = false
	var bonus := lives * 1000 + maxi(0, 300 - int(play_time)) * 10
	score += bonus
	_show_banner("横丁にビールが戻った！", 99.0)
	result_label.visible = true
	result_label.text = "クリア！（%s）　ランク %s\nSCORE %d（残機・タイムボーナス %d）\nタイム %d:%02d　倒した数 %d　最大 %d HIT　飲んだビール %d杯\n\nEnter でタイトルへ" % [player.display_name, _rank(), score, bonus, int(play_time) / 60, int(play_time) % 60, ko_total, max_combo, drinks_total]
	print("[score] %d rank=%s max_combo=%d" % [score, _rank(), max_combo])


func _lose() -> void:
	phase = Phase.GAMEOVER
	end_t = 0.0
	print("[result] GAMEOVER char=%s time=%.1f section=%d ko=%d" % [player.key, play_time, section, ko_total])
	_show_banner("つぶれてしまった…", 99.0, Color(0.7, 0.8, 1.0))
	result_label.visible = true
	result_label.text = "ゲームオーバー\nSCORE %d　倒した数 %d　最大 %d HIT　飲んだビール %d杯\n\nEnter でタイトルへ" % [score, ko_total, max_combo, drinks_total]


func _rank() -> String:
	if score >= 24000:
		return "S"
	if score >= 18000:
		return "A"
	if score >= 12000:
		return "B"
	return "C"


# ---------------------------------------------------------------- 戦闘

## プレイヤーの攻撃。前方 front・後方 back・奥行き depth の範囲の敵と壊せる物に当たる。hit_set を渡すと同じ相手に2度当たらない
func player_attack(p: Node3D, a: Dictionary, hit_set = null) -> int:
	var hits := 0
	var dmg: float = a.dmg * p.atk_mult()
	var launch: bool = a.get("launch", false)
	for e in enemies:
		if not e.is_hittable():
			continue
		if hit_set != null and hit_set.has(e):
			continue
		var dx: float = (e.position.x - p.position.x) * p.facing
		var dz: float = absf(e.position.z - p.position.z)
		var reach: float = a.front + (0.25 if e.cfg.get("scale", 1.0) > 1.2 else 0.0)
		if dx > -a.back and dx < reach and dz < a.depth and p.height < a.get("max_height", 1.6):
			e.hit(dmg, p.facing, launch, a.push)
			hits += 1
			_add_combo()
			if hit_set != null:
				hit_set[e] = true
			var hp_pos: Vector3 = e.global_position + Vector3(0, 1.1 * e.cfg.get("scale", 1.0), 0.3)
			burst_i = _emit(bursts, burst_i, hp_pos)
			if launch:
				burst_i = _emit(bursts, burst_i, hp_pos + Vector3(0.2 * p.facing, 0.2, 0))
				float_text(hp_pos + Vector3(0, 0.6, 0), LAUNCH_WORDS[randi() % LAUNCH_WORDS.size()], Color(1.0, 0.95, 0.5))
	for b: Dictionary in stage.breakables.duplicate():
		if hit_set != null and hit_set.has(b.node):
			continue
		var dx: float = (b.pos.x - p.position.x) * p.facing
		var dz: float = absf(b.pos.z - p.position.z)
		if dx > -a.back and dx < a.front + 0.3 and dz < a.depth + 0.3:
			if hit_set != null:
				hit_set[b.node] = true
			_hit_breakable(b, dmg)
			hits += 1
	if hits > 0:
		_hitstop(0.1 if launch else 0.05)
		shake = maxf(shake, 0.75 if launch else 0.3)
	return hits


func _hit_breakable(b: Dictionary, dmg: float) -> void:
	b.hp -= dmg
	var n: Node3D = b.node
	n.scale = Vector3(1.12, 0.9, 1.12)
	create_tween().tween_property(n, "scale", Vector3.ONE, 0.15)
	burst_i = _emit(bursts, burst_i, b.pos + Vector3(0, 0.6, 0.3))
	if b.hp <= 0.0:
		debris_i = _emit(debris, debris_i, b.pos + Vector3(0, 0.4, 0))
		stage.breakables.erase(b)
		n.queue_free()
		score += 50
		_roll_drop(b.pos, b.kind)


func on_enemy_ko(e: Node3D) -> void:
	ko_total += 1
	score += int(e.cfg.score * (1.0 + minf(hit_combo, 50) / 10.0))
	_roll_drop(e.global_position, e.cfg.key)
	if e == boss:
		if phase == Phase.PLAY:
			_show_banner("親分をやっつけた！", 2.0)
		if section < SECTIONS.size():
			wave = SECTIONS[section].waves.size()
		for o in enemies:
			if o != e and o.is_alive():
				o.hit(999.0, 1.0 if o.position.x > e.position.x else -1.0, true, 6.0)


## 親分が本気になる: 速く・手数が増え、子分を呼ぶ
func on_boss_enrage(e: Node3D) -> void:
	e.cfg.speed *= 1.35
	e.cfg.cooldown *= 0.55
	e.cfg.base_attack_speed *= 1.25
	e.special_cd = 1.0
	_show_banner("親分が本気になった！", 2.0, Color(1.0, 0.4, 0.3))
	float_text(e.global_position + Vector3(0, 3.4, 0), "おのれ〜！", Color(1.0, 0.45, 0.3))
	_spawn("thug")
	_spawn("thrower")


func _add_combo() -> void:
	hit_combo += 1
	combo_t = 1.6
	max_combo = maxi(max_combo, hit_combo)
	combo_label.scale = Vector2.ONE * 1.35
	create_tween().tween_property(combo_label, "scale", Vector2.ONE, 0.12)


func _update_combo(delta: float) -> void:
	combo_t -= delta
	if combo_t <= 0.0:
		hit_combo = 0


## 吹っ飛んだ敵がほかの敵にぶつかると、その敵も巻き込んで吹っ飛ぶ
func _update_bowling() -> void:
	for a in enemies:
		if not a.flying or a.state != a.State.AIR or absf(a.velocity.x) < 2.5:
			continue
		for b in enemies:
			if b == a or not b.is_hittable() or b.state == b.State.AIR:
				continue
			if Vector2(b.position.x - a.position.x, b.position.z - a.position.z).length() < 0.9:
				var dir := signf(a.velocity.x)
				b.hit(18.0, dir, true, absf(a.velocity.x) * 0.8)
				_add_combo()
				burst_i = _emit(bursts, burst_i, b.global_position + Vector3(0, 1.0, 0.3))
				shake = maxf(shake, 0.6)


func _slowmo() -> void:
	Engine.time_scale = 0.3
	get_tree().create_timer(0.8, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


## 投げ屋の空き缶: 投げた瞬間のプレイヤーの位置へ放物線で飛ぶ
func throw_can(e: Node3D) -> void:
	var from: Vector3 = e.global_position + Vector3(e.facing * 0.4, 1.6, 0.0)
	var to: Vector3 = player.global_position + Vector3(0, 0.6, 0)
	var dist := Vector2(to.x - from.x, to.z - from.z).length()
	var tt := clampf(dist / 8.0, 0.35, 0.85)
	var g := 14.0
	var vel := Vector3((to.x - from.x) / tt, (to.y - from.y + 0.5 * g * tt * tt) / tt, (to.z - from.z) / tt)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 0.06
	cm.height = 0.18
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.15, 0.12)
	m.metallic = 0.7
	m.roughness = 0.3
	mi.material_override = m
	add_child(mi)
	mi.global_position = from
	cans.append({"node": mi, "vel": vel, "dmg": e.cfg.dmg, "from_x": e.position.x, "t": 0.0})


func _update_cans(delta: float) -> void:
	for c: Dictionary in cans.duplicate():
		var n: MeshInstance3D = c.node
		c.t += delta
		c.vel.y -= 14.0 * delta
		n.global_position += c.vel * delta
		n.rotation += Vector3(9.0, 0.0, 6.0) * delta
		var pp: Vector3 = player.global_position
		var body_y: float = pp.y + player.height + (0.4 if player.key == "iisan" else 0.9)
		var near := Vector2(n.global_position.x - pp.x, n.global_position.z - pp.z).length() < 0.45 and absf(n.global_position.y - body_y) < 0.7
		if near and player.take_hit(c.dmg, c.from_x, false):
			burst_i = _emit(bursts, burst_i, n.global_position)
			flash.color.a = 0.2
			float_text(n.global_position + Vector3(0, 0.5, 0), "カン！", Color(0.9, 0.95, 1.0))
			cans.erase(c)
			n.queue_free()
		elif n.global_position.y < 0.05 or c.t > 3.0:
			dust_i = _emit(dusts, dust_i, Vector3(n.global_position.x, 0.05, n.global_position.z))
			cans.erase(c)
			n.queue_free()


func enemy_attack(e: Node3D, reach: float, dmg: float, heavy: bool) -> void:
	var dx: float = (player.position.x - e.position.x) * e.facing
	var dz := absf(player.position.z - e.position.z)
	if dx > -0.2 and dx < reach * e.cfg.get("scale", 1.0) and dz < 0.55 and player.height < 1.0:
		if player.take_hit(dmg, e.position.x, heavy):
			burst_i = _emit(bursts, burst_i, player.global_position + Vector3(0, 1.0, 0.3))
			flash.color.a = 0.25
			shake = maxf(shake, 0.4)


func enemy_shockwave(e: Node3D, radius: float, dmg: float) -> void:
	for i in 3:
		dust_i = _emit(dusts, dust_i, e.global_position + Vector3(randf_range(-1.5, 1.5), 0.1, randf_range(-1, 1)))
	shake = 1.0
	var d: float = Vector2(player.position.x - e.position.x, player.position.z - e.position.z).length()
	if d < radius and player.height < 0.4:
		if player.take_hit(dmg, e.position.x, true):
			flash.color.a = 0.35


func request_attack_token(e: Node3D) -> bool:
	tokens = tokens.filter(func(x: Node3D) -> bool: return is_instance_valid(x) and x.has_token)
	if tokens.size() >= MAX_TOKENS:
		return false
	# 殴りかかる役は左右に振り分ける（同じ側に重ならない）
	var right := 0
	for x in tokens:
		if x.slot_side > 0.0:
			right += 1
	var left := tokens.size() - right
	e.slot_side = 1.0 if right < left else (-1.0 if left < right else (1.0 if e.position.x > player.position.x else -1.0))
	tokens.append(e)
	return true


func release_attack_token(e: Node3D) -> void:
	tokens.erase(e)


func remove_enemy(e: Node3D) -> void:
	enemies.erase(e)
	tokens.erase(e)
	e.queue_free()


func _separate_enemies() -> void:
	for i in enemies.size():
		var a := enemies[i]
		if not a.is_alive():
			continue
		for j in range(i + 1, enemies.size()):
			var b := enemies[j]
			if not b.is_alive():
				continue
			var d := Vector2(b.position.x - a.position.x, b.position.z - a.position.z)
			var min_d := 0.7
			if d.length() < min_d and d.length() > 0.001:
				var push := d.normalized() * (min_d - d.length()) * 0.5
				a.position -= Vector3(push.x, 0, push.y)
				b.position += Vector3(push.x, 0, push.y)


func _hitstop(time: float) -> void:
	Engine.time_scale = 0.08
	get_tree().create_timer(time, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


# ---------------------------------------------------------------- ビール

func _roll_drop(pos: Vector3, table_key: String) -> void:
	var tb: Dictionary = DROPS.get(table_key, {})
	var r := randf()
	if r < tb.get("beer", 0.0):
		_drop_item(pos, "beer")
	elif r < tb.get("beer", 0.0) + tb.get("snack", 0.0):
		_drop_item(pos, SNACKS.keys()[randi() % SNACKS.size()])


func _drop_item(pos: Vector3, kind: String) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(pos.x, 0.0, clampf(pos.z, StageScript.Z_MIN, StageScript.Z_MAX))
	var item: Node3D = _beer_model() if kind == "beer" else _snack_model(kind)
	n.add_child(item)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.3
	tm.outer_radius = 0.38
	ring.mesh = tm
	var rc := Color(1.0, 0.8, 0.2) if kind == "beer" else Color(0.4, 1.0, 0.45)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = rc
	rm.emission_enabled = true
	rm.emission = rc
	rm.emission_energy_multiplier = 2.0
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rm
	ring.position.y = 0.03
	n.add_child(ring)
	pickups.append({"node": n, "mug": item, "kind": kind, "t": 0.0, "vy": 4.0, "h": 0.4})


func _beer_model() -> Node3D:
	var mug: Node3D = MugScene.instantiate()
	mug.scale = Vector3.ONE * 1.6
	var beer := StandardMaterial3D.new()
	beer.albedo_color = Color(0.95, 0.62, 0.12)
	beer.emission_enabled = true
	beer.emission = Color(0.9, 0.5, 0.1)
	beer.emission_energy_multiplier = 0.8
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.92, 0.97, 1.0, 0.3)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for mi: MeshInstance3D in mug.find_children("*", "MeshInstance3D", true, false):
		match String(mi.name):
			"GlassBody", "Handle":
				mi.material_override = glass
			"BeerVolume", "LiquidSurface":
				mi.material_override = beer
			"Carbonation":
				mi.visible = false
	return mug


func _snack_part(parent: Node3D, mesh: PrimitiveMesh, color: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _sphere(r: float) -> SphereMesh:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	return sm


func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bottom
	cm.height = h
	return cm


## ツマミの見た目（焼き鳥・おでん・枝豆）
func _snack_model(kind: String) -> Node3D:
	var root := Node3D.new()
	var inner := Node3D.new()
	root.add_child(inner)
	match kind:
		"yakitori":
			# 串にねぎま（鶏肉とねぎを交互に）
			inner.rotation.z = 0.5
			_snack_part(inner, _cyl(0.012, 0.012, 0.62), Color(0.85, 0.75, 0.55), Vector3.ZERO)
			for i in 5:
				var y := -0.18 + i * 0.085
				if i % 2 == 0:
					_snack_part(inner, _sphere(0.06), Color(0.55, 0.28, 0.1), Vector3(0, y, 0))
				else:
					_snack_part(inner, _cyl(0.04, 0.04, 0.06), Color(0.45, 0.7, 0.25), Vector3(0, y, 0), Vector3(0, 0, PI * 0.5))
		"oden":
			# 器に大根・たまご・三角のこんにゃく
			_snack_part(inner, _cyl(0.2, 0.13, 0.12), Color(0.92, 0.9, 0.85), Vector3(0, 0.0, 0))
			_snack_part(inner, _cyl(0.17, 0.17, 0.02), Color(0.75, 0.55, 0.25), Vector3(0, 0.055, 0))
			_snack_part(inner, _cyl(0.075, 0.075, 0.07), Color(0.95, 0.88, 0.6), Vector3(-0.07, 0.09, 0.02))
			var egg := _snack_part(inner, _sphere(0.05), Color(0.85, 0.65, 0.35), Vector3(0.07, 0.1, 0.03))
			egg.scale = Vector3(1.0, 1.25, 1.0)
			var kon := _snack_part(inner, _cyl(0.0, 0.07, 0.12), Color(0.45, 0.42, 0.42), Vector3(0.0, 0.11, -0.07), Vector3(PI * 0.5, 0, 0))
			kon.scale = Vector3(1.0, 1.0, 0.35)
		_:
			# 小皿に枝豆
			_snack_part(inner, _cyl(0.17, 0.12, 0.05), Color(0.2, 0.3, 0.6), Vector3.ZERO)
			for i in 6:
				var a := i * TAU / 6.0
				var pod := _snack_part(inner, _sphere(0.035), Color(0.4, 0.75, 0.2), Vector3(cos(a) * 0.08, 0.05, sin(a) * 0.08), Vector3(0, a, 0))
				pod.scale = Vector3(2.4, 1.0, 1.0)
	root.scale = Vector3.ONE * 1.8
	return root


func _update_pickups(delta: float) -> void:
	for pk: Dictionary in pickups.duplicate():
		pk.t += delta
		pk.vy -= 14.0 * delta
		pk.h = maxf(pk.h + pk.vy * delta, 0.15 + sin(pk.t * 4.0) * 0.06)
		var mug: Node3D = pk.mug
		mug.position.y = pk.h
		mug.rotation.y += delta * 2.5
		var n: Node3D = pk.node
		if player and player.is_alive() and pk.t > 0.4 and player.height < 0.8:
			var d := Vector2(player.position.x - n.position.x, player.position.z - n.position.z).length()
			if d < 0.8:
				if pk.kind == "beer":
					player.stock = mini(player.stock + 1, MAX_STOCK)
				else:
					player.heal(SNACKS[pk.kind].heal)
				score += 20
				pickups.erase(pk)
				n.queue_free()


func on_combo_step(_p: Node3D, index: int) -> void:
	if combo_test_every > 0.0:
		print("[combo] t=%.2f step=%d" % [play_time, index + 1])


func on_player_drink(p: Node3D) -> void:
	drinks_total += 1
	float_text(p.head_position(), "ごくごく…", Color(1.0, 0.9, 0.5))


# ---------------------------------------------------------------- 演出

func float_text(pos: Vector3, text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = jp_font
	l.font_size = 64
	l.pixel_size = 0.006
	l.modulate = color
	l.outline_size = 16
	l.outline_modulate = Color(0.1, 0.05, 0.1)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos
	add_child(l)
	texts.append({"node": l, "t": 0.0})


func _update_texts(delta: float) -> void:
	for tx: Dictionary in texts.duplicate():
		tx.t += delta
		var l: Label3D = tx.node
		l.position.y += delta * 0.7
		l.modulate.a = clampf(2.0 - tx.t, 0.0, 1.0)
		if tx.t > 2.0:
			texts.erase(tx)
			l.queue_free()


func landing_dust(pos: Vector3) -> void:
	dust_i = _emit(dusts, dust_i, pos + Vector3(0, 0.1, 0))


func dogeza_impact(pos: Vector3, hit: bool) -> void:
	dust_i = _emit(dusts, dust_i, pos + Vector3(0, 0.05, 0))
	if hit:
		float_text(pos + Vector3(0, 0.9, 0.3), "ゴンッ！", Color(1.0, 0.95, 0.6))
		shake = maxf(shake, 0.7)


func vomit_fx(pos: Vector3, dir: float) -> void:
	var p := vomits[vomit_i % vomits.size()]
	vomit_i += 1
	p.global_position = pos
	p.direction = Vector3(dir, -0.15, 0.0)
	p.restart()
	p.emitting = true


# ---------------------------------------------------------------- 自動プレイ（動作確認用）

func _bot(delta: float) -> void:
	var p := player
	p.move_input = Vector2.ZERO
	bot_cool -= delta
	bot_log_t += delta
	if bot_log_t > 2.0:
		bot_log_t = 0.0
		print("[bot] t=%.1f sec=%d wave=%d x=%.1f hp=%.0f stock=%d drinks=%d state=%d lives=%d alive=%d ko=%d vomit=%s" % [play_time, section, wave, p.position.x, p.hp, p.stock, p.drinks, p.state, lives, _alive_count(), ko_total, str(p.get("vomit_mode"))])
	if not p.is_controllable():
		return
	var limit := bot_drink_limit if bot_drink_limit >= 0 else (4 if p.key == "sobaya" else 99)
	if p.stock > 0 and p.state == p.State.MOVE and p.drinks < limit:
		var calm := _nearest_enemy(p.position, 4.5) == null
		var calm3 := _nearest_enemy(p.position, 3.0) == null
		var want: bool = (p.hp < 50.0 and calm) or (p.hp < 30.0 and calm3) if p.key == "iisan" else (p.hp < 60.0 or p.drinks < mini(limit, 2) or bot_drink_limit >= 0)
		if want:
			p.press_drink()
			return
	var target: Vector3
	var reach := 1.4 if p.key == "sobaya" else 0.8
	if p.key == "sobaya" and p.get("vomit_mode"):
		reach = 2.0
	var e := _nearest_enemy(p.position, 99.0)
	var has_target := false
	if e:
		target = e.position
		has_target = true
	else:
		var best := 99.0
		# 一度決めた樽は壊すまで狙い続ける（同じくらいの距離の2つの間で迷わない）
		if not stage.breakables.has(bot_breakable):
			bot_breakable = {}
			for b: Dictionary in stage.breakables:
				var d: float = b.pos.x - p.position.x
				if absf(b.pos.x - cam_x) < HALF_VIEW and absf(d) < best:
					best = absf(d)
					bot_breakable = b
		if not bot_breakable.is_empty():
			target = bot_breakable.pos
			best = absf(target.x - p.position.x)
			has_target = true
		for pk: Dictionary in pickups:
			var n: Node3D = pk.node
			if absf(n.position.x - cam_x) < HALF_VIEW - 0.4 and absf(n.position.x - p.position.x) < best + 2.0:
				target = n.position
				has_target = true
				reach = 0.0
				break
	if not has_target:
		var go := 1.0 if not section_active else clampf((cam_x - p.position.x) * 0.5, -1.0, 1.0)
		p.move_input = Vector2(go, -p.position.z * 0.5)
		return
	var side: float = -signf(target.x - p.position.x) if absf(target.x - p.position.x) > 0.2 else -1.0
	var want_x: float = target.x + side * reach
	var dx: float = want_x - p.position.x
	var dz := target.z - p.position.z
	if absf(dx) < 0.3 and absf(dz) < 0.25 and reach > 0.0:
		p.facing = signf(target.x - p.position.x) if absf(target.x - p.position.x) > 0.05 else p.facing
		if bot_cool <= 0.0:
			bot_cool = 0.12
			if p.key == "sobaya" and randf() < bot_kick and p.state == p.State.MOVE and not p.get("vomit_mode"):
				p.press_jump()
			else:
				p.press_attack()
	else:
		p.move_input = Vector2(clampf(dx * 2.0, -1, 1), clampf(dz * 3.0, -1, 1))
	if p.state == p.State.AIR and bot_cool <= 0.0 and p.vy < 2.0:
		p.press_attack()


func _nearest_enemy(from: Vector3, max_dist: float) -> Node3D:
	var best: Node3D = null
	var bd := max_dist
	for e in enemies:
		if not e.is_hittable():
			continue
		if absf(e.position.x - cam_x) > HALF_VIEW + 0.5:
			continue
		var d := Vector2(e.position.x - from.x, (e.position.z - from.z) * 1.5).length()
		if d < bd:
			bd = d
			best = e
	return best


func _parse_debug_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--auto":
			auto_play = true
		elif a.begins_with("--pick="):
			debug_pick = 0 if a.substr(7) == "sobaya" else 1
		elif a.begins_with("--walk="):
			var w := a.substr(7).split(",")
			debug_walk = Vector2(w[0].to_float(), w[1].to_float())
			auto_play = true
		elif a == "--items-demo":
			items_demo = true
		elif a.begins_with("--combo-test="):
			combo_test_every = a.substr(13).to_float()
			auto_play = true
		elif a == "--restart-after-end":
			debug_restart = true
		elif a == "--vomit":
			preset_vomit = true
		elif a.begins_with("--bot-kick="):
			bot_kick = a.substr(11).to_float()
		elif a.begins_with("--char="):
			auto_char = a.substr(7)
		elif a.begins_with("--drinks="):
			preset_drinks = a.substr(9).to_int()
		elif a.begins_with("--stock="):
			preset_stock = a.substr(8).to_int()
		elif a.begins_with("--bot-drinks="):
			bot_drink_limit = a.substr(13).to_int()
		elif a.begins_with("--section="):
			start_section = a.substr(10).to_int()
		elif a.begins_with("--quit-after-end="):
			quit_after_end = a.substr(17).to_float()
		elif a.begins_with("--shot="):
			shot_path = a.substr(7)
		elif a.begins_with("--frames="):
			shot_frame = a.substr(9).to_int()
		elif a.begins_with("--snap="):
			for f in a.substr(7).split(","):
				snap_frames.append(f.to_int())


func _debug() -> void:
	if shot_path.is_empty():
		return
	frame_count += 1
	if frame_count in snap_frames:
		get_viewport().get_texture().get_image().save_png(shot_path.get_basename() + "_%d.png" % frame_count)
	if frame_count == shot_frame:
		get_viewport().get_texture().get_image().save_png(shot_path)
		get_tree().quit()
