extends Node3D
## 敵: ビール泥棒団（下っ端・力自慢・投げ屋・親分）。CC0 のマネキン素体に、しましまシャツ（シェーダーで描く）と
## 緑の唐草ほっかむりを付けた、昔の漫画の泥棒のような見た目。
## 倒されると吹っ飛んで目を回し、床に沈んで退場する（流血・死亡表現はしない）。

const BaseScene := preload("res://models/mannequin_base.glb")
const GRAVITY := 24.0
const CAM_BIAS := 0.3

enum State { APPROACH, ATTACK, HURT, AIR, DOWN, GETUP, KO, GONE }

var game: Node
var cfg: Dictionary
var state := State.APPROACH
var state_t := 0.0
var hp := 1.0
var velocity := Vector3.ZERO
var height := 0.0
var vy := 0.0
var facing := -1.0
var slot_side := 1.0          # プレイヤーの右(+1)・左(-1)どちらに付くか
var slot_z := 0.0
var attack_cd := 1.0
var has_token := false
var attack_hit_done := false
var special_cd := 5.0
var flying := false          # プレイヤーに吹っ飛ばされて飛んでいる（ほかの敵を巻き込む）
var enraged := false         # 親分: 体力が半分を切って本気になった
var entered := false        # 一度画面に入ったか
var hit_count := 0            # 立て続けに殴られた回数（多いとダウン）

var body: Node3D
var model: Node3D
var anim: AnimationPlayer
var skeleton: Skeleton3D
var stars: Node3D
var name_label: Label3D
var current_anim := ""


func setup(p_game: Node, p_cfg: Dictionary, pos: Vector3) -> void:
	game = p_game
	cfg = p_cfg
	position = pos
	hp = cfg.hp
	slot_side = 1.0 if randf() < 0.5 else -1.0
	slot_z = randf_range(-0.25, 0.25)
	attack_cd = randf_range(0.5, 1.6)


func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	model = BaseScene.instantiate()
	body.add_child(model)
	body.scale = Vector3.ONE * cfg.get("scale", 1.0)
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	anim.add_animation_library("addon", game.addon_library)
	var mi: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	mi.mesh = game.thief_mesh(cfg)
	mi.material_override = game.thief_material(cfg)
	_add_hood()

	stars = Node3D.new()
	stars.position = Vector3(0.0, 2.0, 0.0) * cfg.get("scale", 1.0)
	stars.visible = false
	add_child(stars)
	for i in 3:
		var s := Label3D.new()
		s.text = "★"
		s.font = game.jp_font
		s.font_size = 64
		s.pixel_size = 0.004
		s.modulate = Color(1.0, 0.9, 0.2)
		s.outline_size = 10
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.position = Vector3(cos(i * TAU / 3.0), 0.0, sin(i * TAU / 3.0)) * 0.28
		stars.add_child(s)
	if cfg.has("title"):
		name_label = Label3D.new()
		name_label.text = cfg.title
		name_label.font = game.jp_font
		name_label.font_size = 56
		name_label.pixel_size = 0.005
		name_label.modulate = Color(1.0, 0.85, 0.4)
		name_label.outline_size = 14
		name_label.outline_modulate = Color(0.2, 0.05, 0.0)
		name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_label.no_depth_test = true
		name_label.position = Vector3(0.0, 2.35, 0.0) * cfg.get("scale", 1.0)
		add_child(name_label)
	_play("Walk", 0.0, 1.0)


func _add_hood() -> void:
	# 緑の唐草ほっかむり（頭を包む布＋鼻の下の結び目）
	var hood := Node3D.new()
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.135
	sm.height = 0.24
	dome.mesh = sm
	dome.material_override = game.hood_material
	dome.scale = Vector3(1.0, 1.0, 1.05)
	hood.add_child(dome)
	var knot := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 0.04
	km.height = 0.06
	knot.mesh = km
	knot.material_override = game.hood_material
	knot.position = Vector3(0.0, -0.085, 0.12)
	hood.add_child(knot)
	for sx: float in [-1.0, 1.0]:
		var tail := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.08, 0.015)
		tail.mesh = bm
		tail.material_override = game.hood_material
		tail.position = Vector3(0.035 * sx, -0.12, 0.125)
		tail.rotation.z = 0.5 * sx
		hood.add_child(tail)
	_attach(hood, "head", Vector3(0.0, 1.72, 0.0))


func _attach(node: Node3D, bone: String, rest_pos: Vector3) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skeleton.add_child(att)
	att.add_child(node)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	node.transform = rest.affine_inverse() * Transform3D(Basis(), rest_pos)


# ---------------------------------------------------------------- 更新

func is_hittable() -> bool:
	return state in [State.APPROACH, State.ATTACK, State.HURT, State.GETUP] or (state == State.AIR and hp > 0.0)


func is_alive() -> bool:
	return state not in [State.KO, State.GONE] and hp > 0.0


func update(delta: float) -> void:
	state_t += delta
	attack_cd -= delta
	special_cd -= delta
	var p: Node3D = game.player
	match state:
		State.APPROACH:
			_approach(delta, p)
		State.ATTACK:
			velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-delta * 12.0))
			var length: float = anim.get_animation(cfg.attack_anim).length / cfg.attack_speed
			if not attack_hit_done and state_t >= length * cfg.attack_hit:
				attack_hit_done = true
				if cfg.attack_anim == "addon/Attack_Ground_Pound":
					game.enemy_shockwave(self, 3.2, cfg.dmg * 1.3)
				elif cfg.has("thrower"):
					game.throw_can(self)
				else:
					game.enemy_attack(self, cfg.range + 0.3, cfg.dmg, cfg.get("heavy", false))
			if state_t >= length * 0.92:
				_release()
				_go(State.APPROACH)
				attack_cd = randf_range(cfg.cooldown * 0.7, cfg.cooldown * 1.3)
		State.HURT:
			velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-delta * 7.0))
			if state_t > 0.38:
				_go(State.APPROACH)
				hit_count = 0
		State.AIR:
			vy -= GRAVITY * delta
			height += vy * delta
			if height <= 0.0:
				height = 0.0
				vy = 0.0
				velocity *= 0.3
				flying = false
				_go(State.DOWN)
				_play("Death_D", 0.12, 0.0)
				anim.seek(anim.get_animation("Death_D").length - 0.05, true)
				game.landing_dust(global_position)
		State.DOWN:
			velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-delta * 6.0))
			if state_t > 0.9:
				if hp <= 0.0:
					_go(State.KO)
					stars.visible = true
					stars.position = Vector3(0.0, 0.5, 0.0)   # 倒れている頭のあたり
					game.on_enemy_ko(self)
				else:
					_go(State.GETUP)
					_play("LayToIdle", 0.1, 1.6)
		State.GETUP:
			velocity = Vector3.ZERO
			if state_t > 0.85:
				_go(State.APPROACH)
				hit_count = 0
		State.KO:
			stars.rotation.y += delta * 6.0
			if state_t > 1.4:
				body.position.y -= delta * 1.2   # 床に沈んで退場
			if state_t > 2.6:
				_go(State.GONE)
	position += velocity * delta
	body.position.y = height if state != State.KO else body.position.y
	var yaw := (PI * 0.5 - CAM_BIAS) if facing > 0.0 else (-PI * 0.5 + CAM_BIAS)
	body.rotation.y = lerp_angle(body.rotation.y, yaw, 1.0 - exp(-delta * 10.0))


func _approach(delta: float, p: Node3D) -> void:
	var to_p: Vector3 = p.global_position - global_position
	facing = signf(to_p.x) if absf(to_p.x) > 0.1 else facing
	var player_ok: bool = p.is_alive()
	if cfg.has("thrower"):
		_approach_thrower(delta, p, to_p, player_ok)
		return
	# 殴る順番（トークン）を持っている敵だけが間合いへ入る。ほかは少し離れて構える
	if player_ok and not has_token and attack_cd <= 0.0:
		has_token = game.request_attack_token(self)
	var side := slot_side if has_token else (-signf(to_p.x) if absf(to_p.x) > 0.3 else slot_side)
	var dist: float = cfg.range * 0.85 if has_token else randf_range(2.6, 3.0) + cfg.get("scale", 1.0) - 1.0
	var target := Vector3(p.global_position.x + side * dist, 0.0, p.global_position.z + slot_z * (0.3 if has_token else 3.0))
	var d := target - global_position
	d.y = 0.0
	var spd: float = cfg.speed
	if d.length() > 0.15:
		velocity = velocity.lerp(d.normalized() * minf(spd, d.length() * 4.0), 1.0 - exp(-delta * 8.0))
		_play("Walk", 0.2, clampf(velocity.length() / 1.6, 0.6, 2.0))
	else:
		velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-delta * 10.0))
		_play("addon/Fighting Idle", 0.25, 1.0)
	if has_token and player_ok and absf(to_p.x) < cfg.range + 0.2 and absf(to_p.z) < 0.45 and attack_cd <= 0.0:
		_start_attack()
	elif cfg.has("special") and special_cd <= 0.0 and player_ok and to_p.length() < 3.2:
		special_cd = randf_range(6.0, 8.0)
		_start_attack("addon/Attack_Ground_Pound")


## 投げ屋: 少し離れた所から空き缶を投げてくる（順番は待たない）
func _approach_thrower(delta: float, p: Node3D, to_p: Vector3, player_ok: bool) -> void:
	var side := -signf(to_p.x) if absf(to_p.x) > 0.3 else slot_side
	var target := Vector3(p.global_position.x + side * 4.6, 0.0, p.global_position.z + slot_z * 2.0)
	# 立ち位置は画面の中に限る（画面の外に居座ると投げてこない・倒せない）
	var half: float = game.view_half(target.z) - 0.9
	target.x = clampf(target.x, game.cam_x - half, game.cam_x + half)
	var d := target - global_position
	d.y = 0.0
	if d.length() > 0.3:
		velocity = velocity.lerp(d.normalized() * minf(cfg.speed, d.length() * 3.0), 1.0 - exp(-delta * 6.0))
		_play("Walk", 0.2, clampf(velocity.length() / 1.6, 0.6, 2.0))
	else:
		velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-delta * 10.0))
		_play("addon/Fighting Idle", 0.25, 1.0)
	if player_ok and attack_cd <= 0.0 and absf(to_p.x) > 2.0 and absf(to_p.x) < 7.0 and entered:
		_start_attack()


func _start_attack(anim_name := "") -> void:
	_go(State.ATTACK)
	attack_hit_done = false
	var a: String = anim_name if anim_name != "" else cfg.attack_anim
	cfg = cfg.duplicate()
	cfg.attack_anim = a
	if a == "addon/Attack_Ground_Pound":
		cfg.attack_speed = 1.3
		cfg.attack_hit = 0.55
		game.float_text(global_position + Vector3(0, 3.2, 0), "どすこーい！", Color(1.0, 0.5, 0.3))
	else:
		cfg.attack_speed = cfg.base_attack_speed
		cfg.attack_hit = cfg.base_attack_hit
	_play(a, 0.08, cfg.attack_speed)
	anim.seek(0.0, true)


## 殴られた。launch なら吹っ飛ぶ
func hit(dmg: float, dir: float, launch: bool, push: float) -> void:
	hp -= dmg
	facing = -dir
	hit_count += 1
	if cfg.key == "boss" and not enraged and hp > 0.0 and hp < cfg.hp * 0.5:
		enraged = true
		game.on_boss_enrage(self)
	var armor: bool = cfg.get("armor", false)
	if state == State.ATTACK and armor and not launch and hp > 0.0:
		return   # 親分は小技ではひるまない
	_release()
	if launch or hp <= 0.0 or hit_count >= 7:
		_go(State.AIR)
		flying = true
		var k := 0.55 if armor else 1.0
		vy = (6.5 if launch else 4.5) * k
		height = maxf(height, 0.05)
		velocity = Vector3(dir * maxf(push, 3.0) * k, 0.0, 0.0)
		_play("Hit_Knockback", 0.03, 1.0)
		anim.seek(0.0, true)
	else:
		_go(State.HURT)
		velocity = Vector3(dir * push, 0.0, 0.0)
		_play("Hit_Chest", 0.03, 1.3)
		anim.seek(0.0, true)


func _release() -> void:
	if has_token:
		game.release_attack_token(self)
		has_token = false


func _go(s: State) -> void:
	state = s
	state_t = 0.0
	if s in [State.AIR, State.KO, State.GONE]:
		_release()


func _play(name: String, blend: float, speed: float) -> void:
	if name != current_anim:
		anim.play(name, blend)
		current_anim = name
	anim.speed_scale = speed
