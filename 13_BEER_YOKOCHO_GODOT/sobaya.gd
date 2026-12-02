extends "res://player.gd"
## そば屋（高品質版モデル＋外付けジョッキ）。ジョッキで殴る5段コンボ（最後の一撃で吹っ飛ばす）・ジャンプ・ドロップキック。
## 飲酒: 1〜5杯目は体力全回復＋攻撃力・移動速度・防御力アップ。6杯目からは体力小回復＋各能力ダウン＋移動時にふらつく。
## 10杯目以降は飲むと10秒眠り、起きると攻撃がパンチから嘔吐（キラキラのモザイク）に変わる。一度倒れると最初に戻る。

const ModelScene := preload("res://models/sobaya_hq.glb")
const MugScene := preload("res://models/beer_mug.glb")

const RUN_SPEED := 5.0
const JUMP_SPEED := 8.6
const COMBO_RESET := 0.7     # 攻撃が終わってからこの秒数以内に押せば次の段へ
# コンボ各段: アニメ・再生速度・打点・次段受付・終了（クリップ長に対する割合。time があれば秒で長さを決める）・威力・範囲（前方の距離）
# ジョッキ突き → ジョッキのフック → 前蹴り → 左ストレート → ジョッキの叩きつけ（吹っ飛ばし）
const COMBO := [
	{"anim": "Hybrid_MugPunch", "speed": 2.1, "hit": 0.44, "cancel": 0.5, "end": 0.78, "dmg": 10.0, "front": 2.0, "back": 0.2, "depth": 0.65, "push": 1.2, "lunge": 0.35},
	{"anim": "Hybrid_MugHook", "speed": 2.3, "hit": 0.46, "cancel": 0.52, "end": 0.78, "dmg": 10.0, "front": 2.0, "back": 0.3, "depth": 0.7, "push": 1.2, "lunge": 0.3},
	{"anim": "Hybrid_MugHold", "time": 0.46, "kick": true, "hit": 0.42, "cancel": 0.55, "end": 0.85, "dmg": 12.0, "front": 2.1, "back": 0.2, "depth": 0.7, "push": 1.8, "lunge": 0.45},
	{"anim": "Library_Punch_Cross", "speed": 2.4, "hit": 0.4, "cancel": 0.5, "end": 0.72, "dmg": 12.0, "front": 2.0, "back": 0.2, "depth": 0.7, "push": 1.6, "lunge": 0.4},
	{"anim": "Hybrid_MugSmash", "speed": 1.9, "hit": 0.5, "cancel": 0.9, "end": 0.9, "dmg": 20.0, "front": 2.3, "back": 0.3, "depth": 0.8, "push": 9.0, "launch": true, "lunge": 0.6},
]
# 前蹴り（右脚を前へ突き出す）の伸びきった姿勢。モデル空間 +Z が前
const FRONT_KICK := {
	"RightUpLeg": ["RightLeg", Vector3(-0.05, 0.4, 1.0)],
	"RightLeg": ["RightFoot", Vector3(0.0, 0.3, 1.0)],
}
const KICK_CHAMBER := {
	"RightUpLeg": ["RightLeg", Vector3(-0.05, -0.2, 1.0)],
	"RightLeg": ["RightFoot", Vector3(0.0, -1.0, 0.2)],
}
const DROPKICK := {"front": 1.2, "back": 0.2, "depth": 0.7, "dmg": 22.0, "push": 10.0, "launch": true, "max_height": 2.5}
const VOMIT := {"anim": "Hybrid_Bow", "time": 0.95, "tick": 0.13, "dmg": 7.0, "front": 3.1, "back": 0.0, "depth": 0.8, "push": 3.5}

# ドロップキック: 両脚を前へ突き出し、体を後ろへ倒す（モデル空間 +Z が前）
const KICK_LEGS := {
	"LeftUpLeg": ["LeftLeg", Vector3(0.08, -0.45, 1.0)], "RightUpLeg": ["RightLeg", Vector3(-0.08, -0.4, 1.0)],
	"LeftLeg": ["LeftFoot", Vector3(0.05, -0.4, 1.0)], "RightLeg": ["RightFoot", Vector3(-0.05, -0.35, 1.0)],
}

var model: Node3D
var skeleton: Skeleton3D
var anim: AnimationPlayer
var body_mesh: MeshInstance3D
var liquid_meshes: Array[MeshInstance3D] = []
var current_anim := ""
var beer_level := 1.0
var vomit_mode := false        # 10杯目で眠ったあと（死ぬまで攻撃が嘔吐になる）

var attack: Dictionary = {}
var attack_t := 0.0
var attack_hit_done := false
var combo_index := 0
var queued := false
var since_attack := 9.0
var kick_hits := {}
var vomit_tick := 0.0
var sleep_wakes_vomit := false
var sway_t := 0.0


func _init() -> void:
	key = "sobaya"
	display_name = "そば屋"


func _build_model() -> void:
	model = ModelScene.instantiate()
	body.add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	for a: String in ["Hybrid_MugHold", "Hybrid_MugRun", "DanceVictory", "Procedural_Breathing", "Library_Jump_air", "Hybrid_Zombie_Walk"]:
		anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	# アニメの結果に、ドロップキックの脚などを上書きするため手動で進める
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	body_mesh = model.find_child("SobayaV3Body", true, false) as MeshInstance3D
	_attach_mug()
	_play("Hybrid_MugHold", 0.0, 1.0)


func _attach_mug() -> void:
	# 持ち手（Grip）を右手の PropSocket.R に合わせる。ジョッキはそば屋のNG要素なので常に持たせる
	var socket := BoneAttachment3D.new()
	socket.bone_name = "PropSocket.R"
	skeleton.add_child(socket)
	var mug: Node3D = MugScene.instantiate()
	socket.add_child(mug)
	var grip := mug.find_child("Grip", true, false) as Node3D
	mug.transform = grip.transform.affine_inverse()
	# Godot は glTF の透過に対応しないので、薄いガラス＋琥珀色のビールへ置き換える
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.92, 0.97, 1.0, 0.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	var beer_mat := StandardMaterial3D.new()
	beer_mat.albedo_color = Color(0.85, 0.56, 0.13)
	beer_mat.roughness = 0.25
	beer_mat.emission_enabled = true
	beer_mat.emission = Color(0.6, 0.32, 0.05)
	beer_mat.emission_energy_multiplier = 0.3
	for mi: MeshInstance3D in mug.find_children("*", "MeshInstance3D", true, false):
		match String(mi.name):
			"GlassBody", "Handle":
				mi.material_override = glass
			"BeerVolume", "LiquidSurface":
				mi.material_override = beer_mat
				liquid_meshes.append(mi)
			"Foam":
				liquid_meshes.append(mi)
			"Carbonation":
				mi.visible = false


# ---------------------------------------------------------------- 酔いの段階と能力

func tipsy() -> bool:
	return drinks >= 1 and drinks <= 5


func drunk() -> bool:
	return drinks >= 6


func atk_mult() -> float:
	if drinks <= 5:
		return 1.0 + 0.12 * drinks                       # 5杯で1.6倍
	return maxf(0.85 - 0.05 * (mini(drinks, 9) - 6), 0.6)  # 6杯目から0.85倍→0.7倍


func speed_mult() -> float:
	if drinks <= 5:
		return 1.0 + 0.06 * drinks                       # 5杯で1.3倍
	return 0.85 - 0.05 * (mini(drinks, 9) - 6)           # 6杯目から0.85倍→0.7倍


func damage_mult() -> float:
	if drinks <= 5:
		return 1.0 - 0.07 * drinks                       # 5杯で被ダメージ0.65倍
	return 1.25 + 0.1 * (mini(drinks, 9) - 6)            # 6杯目から1.25倍→1.55倍


func wobble() -> float:
	if drinks <= 5:
		return 0.0
	return 0.45 + 0.2 * (mini(drinks, 9) - 6)


func run_speed() -> float:
	return RUN_SPEED


# ---------------------------------------------------------------- 操作

func press_attack() -> void:
	match state:
		State.MOVE:
			if vomit_mode:
				_start_vomit()
				return
			combo_index = combo_index + 1 if since_attack < COMBO_RESET and combo_index < COMBO.size() - 1 else 0
			_start_attack(COMBO[combo_index])
		State.ATTACK:
			queued = true
		State.AIR:
			_set_state(State.DROPKICK)
			kick_hits = {}
			vy = maxf(vy, 2.0)
			velocity = Vector3(facing * 8.5, 0.0, velocity.z * 0.3)
			_play("Library_Jump_air", 0.08, 1.0)


func press_jump() -> void:
	if state == State.MOVE and height <= 0.0:
		_set_state(State.AIR)
		vy = JUMP_SPEED
		height = 0.01
		_play("Library_Jump_air", 0.1, 1.0)
		anim.seek(0.3, true)


func _start_attack(a: Dictionary) -> void:
	_set_state(State.ATTACK)
	attack = a
	attack_t = 0.0
	attack_hit_done = false
	queued = false
	if absf(move_input.x) > 0.2:
		facing = signf(move_input.x)
	_play(a.anim, 0.04, a.get("speed", 1.0))
	anim.seek(0.0, true)
	if game.has_method("on_combo_step"):
		game.on_combo_step(self, combo_index)


func _start_vomit() -> void:
	_set_state(State.ATTACK)
	attack = VOMIT
	attack_t = 0.0
	vomit_tick = 0.0
	queued = false
	if absf(move_input.x) > 0.2:
		facing = signf(move_input.x)
	_play("Hybrid_Bow", 0.12, 1.6)
	anim.seek(0.0, true)
	game.float_text(head_position(), "おろろろ…", Color(1.0, 0.75, 1.0))


func _drink_effect() -> void:
	if drinks <= 5:
		hp = MAX_HP
		_set_state(State.MOVE)
	elif drinks <= 9:
		heal(12.0)
		_set_state(State.MOVE)
	else:
		_set_state(State.SLEEP)
		sleep_wakes_vomit = true


func showcase(selected: bool) -> void:
	_set_state(State.SHOWCASE)
	if selected:
		_play("Toast", 0.15, 1.0)
		anim.seek(0.0, true)
	else:
		_play("Hybrid_MugHold", 0.2, 1.0)


# ---------------------------------------------------------------- 更新

func _update_state(delta: float) -> void:
	since_attack += delta
	sway_t += delta
	var kick_pose := false
	model.rotation = Vector3.ZERO
	model.position = Vector3.ZERO
	match state:
		State.MOVE:
			_steer(delta)
			var speed := Vector2(velocity.x, velocity.z).length()
			if speed > 0.6:
				if drunk():
					_play("Hybrid_Zombie_Walk", 0.2, clampf(speed / 2.2, 0.6, 1.8))
				else:
					_play("Hybrid_MugRun", 0.15, clampf(speed / 4.2, 0.6, 1.7))
			else:
				_play("Hybrid_MugHold", 0.2, 1.0)
			if drunk():
				model.rotation.z = sin(sway_t * 2.1) * 0.12 * wobble()
		State.ATTACK:
			_update_attack(delta)
		State.AIR:
			_steer(delta, 0.8)
			if anim.current_animation_position > 1.2:
				anim.seek(1.2, true)
		State.DROPKICK:
			kick_pose = true
			velocity.x = facing * 8.5
			model.rotation.x = -0.95
			model.position = Vector3(0.0, 0.45, 0.0)
			game.player_attack(self, DROPKICK, kick_hits)
		State.DRINK:
			velocity = Vector3.ZERO
			if current_anim != "Library_Consume":
				_play("Library_Consume", 0.15, 0.9)
				anim.seek(0.0, true)
			beer_level = clampf(1.0 - (state_t - 0.35) / 0.9, 0.0, 1.0)
			if state_t > 1.45:
				beer_level = 1.0
				_drink_effect()
		State.SLEEP:
			velocity = Vector3.ZERO
			_play("Procedural_Breathing", 0.3, 0.6)
			# 仰向けに寝転ぶ
			model.rotation.x = -PI * 0.5
			model.position = Vector3(0.0, 0.2, 0.0)
			if state_t >= SLEEP_TIME:
				_set_state(State.MOVE)
				invuln = 1.0
				if sleep_wakes_vomit and not vomit_mode:
					vomit_mode = true
				sleep_wakes_vomit = false
		State.HURT:
			_play("Library_Hit_Chest", 0.05, 1.2)
		State.DOWN:
			_play("Library_Kneeling_Tired", 0.2, 1.0)
		State.WIN:
			_play("DanceVictory", 0.3, 1.0)
		State.SHOWCASE:
			if current_anim == "Toast" and anim.current_animation_position > 2.4:
				_play("Hybrid_MugHold", 0.4, 1.0)
	anim.advance(delta)
	if kick_pose:
		PoseLib.apply(skeleton, KICK_LEGS)
	elif state == State.ATTACK and attack.get("kick", false):
		PoseLib.apply(skeleton, _front_kick_pose(attack_t / attack.time))
	_update_mug()


func _update_attack(delta: float) -> void:
	attack_t += delta
	var fwd_v := Vector3(facing, 0.0, 0.0)
	if attack == VOMIT:
		velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-delta * 10.0))
		if anim.current_animation_position > 1.1:
			anim.speed_scale = 0.0
		if attack_t > 0.25:
			vomit_tick -= delta
			if vomit_tick <= 0.0:
				vomit_tick = VOMIT.tick
				game.player_attack(self, VOMIT)
				game.vomit_fx(global_position + Vector3(facing * 0.55, 1.25, 0.0), facing)
		if attack_t > VOMIT.time:
			_set_state(State.MOVE)
		return
	var length: float = attack.time if attack.has("time") else anim.get_animation(attack.anim).length / attack.speed
	var p := attack_t / length
	velocity = fwd_v * (attack.lunge / (length * attack.hit) if p < attack.hit else 0.0)
	if not attack_hit_done and p >= attack.hit:
		attack_hit_done = true
		game.player_attack(self, attack)
	if p >= attack.cancel and queued and combo_index < COMBO.size() - 1:
		combo_index += 1
		_start_attack(COMBO[combo_index])
		return
	if p >= attack.end:
		_set_state(State.MOVE)
		since_attack = 0.0 if combo_index < COMBO.size() - 1 else 9.0
		if combo_index >= COMBO.size() - 1:
			combo_index = 0


## 前蹴り: 膝を上げる → 伸ばす（打点）→ 戻す
func _front_kick_pose(p: float) -> Dictionary:
	var rest := {
		"RightUpLeg": ["RightLeg", Vector3(-0.03, -1.0, 0.0)],
		"RightLeg": ["RightFoot", Vector3(0.0, -1.0, -0.05)],
	}
	if p < 0.2:
		return PoseLib.blend(rest, KICK_CHAMBER, p / 0.2)
	if p < 0.42:
		return PoseLib.blend(KICK_CHAMBER, FRONT_KICK, (p - 0.2) / 0.22)
	if p < 0.6:
		return FRONT_KICK
	return PoseLib.blend(FRONT_KICK, rest, clampf((p - 0.6) / 0.3, 0.0, 1.0))


func _update_mug() -> void:
	var grip_idx := body_mesh.find_blend_shape_by_name("MugGrip")
	if grip_idx >= 0:
		body_mesh.set_blend_shape_value(grip_idx, 1.0)
	for mi in liquid_meshes:
		var idx := mi.find_blend_shape_by_name("Fill")
		if idx >= 0:
			mi.set_blend_shape_value(idx, 1.0 - beer_level)
		mi.visible = beer_level > (0.15 if mi.name == "Foam" else 0.03)


func reset_status() -> void:
	super.reset_status()
	vomit_mode = false
	sleep_wakes_vomit = false
	combo_index = 0
	beer_level = 1.0
	_play("Hybrid_MugHold", 0.1, 1.0)


func _play(name: String, blend: float, speed: float) -> void:
	if name != current_anim:
		anim.play(name, blend)
		current_anim = name
	anim.speed_scale = speed
