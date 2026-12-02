extends Node3D
## プレイヤーの共通部分（そば屋 sobaya.gd・いーさん iisan.gd がこれを継承する）。
## 位置は床の上の点（x=道の奥行き方向へのスクロール、z=手前/奥）、ジャンプの高さは height に持つ。
## 当たり判定・ダメージ計算は game（main.gd）に問い合わせる。

const MAX_HP := 100.0
const GRAVITY := 24.0
const SLEEP_TIME := 10.0
const CAM_BIAS := 0.38          # 真横より少しカメラ側へ向ける（顔・体の正面が少し見える）
const PoseLib := preload("res://pose.gd")

enum State { MOVE, ATTACK, AIR, DROPKICK, DRINK, SLEEP, HURT, DOWN, WIN, SHOWCASE }

var game: Node
var key := ""                   # "sobaya" / "iisan"
var display_name := ""
var state := State.MOVE
var state_t := 0.0
var hp := MAX_HP
var stock := 0                  # 持っているビールの杯数
var drinks := 0                 # 飲んだ杯数（死ぬと0に戻る）
var velocity := Vector3.ZERO
var height := 0.0
var vy := 0.0
var facing := 1.0               # +1 右向き / -1 左向き
var move_input := Vector2.ZERO  # main が毎フレーム入れる（x=左右, y=手前奥）
var invuln := 0.0
var hurt_t := 0.0

var body: Node3D
var zzz: Label3D
var status_text := ""
var showcase_yaw := 0.0         # キャラ選択画面での向き


func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	_build_model()
	zzz = Label3D.new()
	zzz.text = "Z z z"
	zzz.font = load("res://fonts/MPLUSRounded1c-ExtraBold.ttf")
	zzz.font_size = 72
	zzz.pixel_size = 0.006
	zzz.modulate = Color(0.75, 0.85, 1.0)
	zzz.outline_size = 14
	zzz.outline_modulate = Color(0.05, 0.08, 0.25)
	zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	zzz.no_depth_test = true
	zzz.visible = false
	add_child(zzz)


# ---------------------------------------------------------------- キャラごとに上書きする

func _build_model() -> void:
	pass


func _update_state(_delta: float) -> void:
	pass


func press_attack() -> void:
	pass


func press_jump() -> void:
	pass


func _drink_effect() -> void:
	pass


func atk_mult() -> float:
	return 1.0


func speed_mult() -> float:
	return 1.0


func damage_mult() -> float:
	return 1.0


func wobble() -> float:
	return 0.0


func run_speed() -> float:
	return 5.0


func showcase(_selected: bool) -> void:
	pass


## 死んでやり直すとき: 酔いの状態は最初に戻す（ストックは持ち越す）
func reset_status() -> void:
	hp = MAX_HP
	drinks = 0
	state = State.MOVE
	state_t = 0.0
	height = 0.0
	vy = 0.0
	velocity = Vector3.ZERO
	invuln = 2.0
	zzz.visible = false


# ---------------------------------------------------------------- 共通の操作

func press_drink() -> void:
	if stock <= 0 or state != State.MOVE or height > 0.01:
		return
	stock -= 1
	drinks += 1
	_set_state(State.DRINK)
	velocity = Vector3.ZERO
	game.on_player_drink(self)


func is_controllable() -> bool:
	return state in [State.MOVE, State.ATTACK, State.AIR, State.DROPKICK]


func is_alive() -> bool:
	return state != State.DOWN


func update(delta: float) -> void:
	invuln = maxf(invuln - delta, 0.0)
	state_t += delta
	if state == State.SLEEP:
		zzz.visible = true
		zzz.position = Vector3(0.3 * facing, 1.2 + sin(state_t * 2.0) * 0.12, 0.0)
		zzz.text = ["Z", "Z z", "Z z z"][int(state_t * 1.5) % 3]
		zzz.modulate.a = 0.75 + 0.25 * sin(state_t * 3.0)
	else:
		zzz.visible = false
	if state == State.HURT:
		hurt_t -= delta
		velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-delta * 8.0))
		if hurt_t <= 0.0:
			_set_state(State.MOVE)
	_update_state(delta)
	# 重力（ジャンプ中・吹っ飛び中）
	if height > 0.0 or vy > 0.0:
		vy -= GRAVITY * delta
		height += vy * delta
		if height <= 0.0:
			height = 0.0
			vy = 0.0
			_on_land()
	position += velocity * delta
	body.position.y = height
	var yaw := (PI * 0.5 - CAM_BIAS) if facing > 0.0 else (-PI * 0.5 + CAM_BIAS)
	body.rotation.y = lerp_angle(body.rotation.y, yaw, 1.0 - exp(-delta * 20.0))


func _on_land() -> void:
	if state in [State.AIR, State.DROPKICK]:
		_set_state(State.MOVE)
		game.landing_dust(global_position)


func _set_state(s: State) -> void:
	state = s
	state_t = 0.0


## 移動入力から速度を作る。酔うとふらつく（入力に横揺れが混ざる）
func _steer(delta: float, mult := 1.0) -> void:
	var inp := move_input
	var w := wobble()
	if w > 0.0 and inp.length() > 0.1:
		var tt := Time.get_ticks_msec() * 0.001
		inp += Vector2(sin(tt * 2.3) * 0.5, sin(tt * 3.7 + 1.0)) * w
	var target := Vector3(inp.x * run_speed(), 0.0, inp.y * run_speed() * 0.65) * speed_mult() * mult
	velocity = velocity.lerp(target, 1.0 - exp(-delta * 12.0))
	if move_input.x > 0.2:
		facing = 1.0
	elif move_input.x < -0.2:
		facing = -1.0


## 敵の攻撃を受ける。戻り値は当たったかどうか
func take_hit(dmg: float, from_x: float, heavy := false) -> bool:
	if invuln > 0.0 or state in [State.DOWN, State.WIN, State.SHOWCASE]:
		return false
	hp = maxf(hp - dmg * damage_mult(), 0.0)
	if hp <= 0.0:
		_set_state(State.DOWN)
		velocity = Vector3.ZERO
		zzz.visible = false
		_on_down()
		return true
	# 寝ている間は起きない（殴られ放題）。飲んでいる途中も手を止めない（飲み終われば効果が出る）
	if state in [State.SLEEP, State.DRINK]:
		return true
	if state in [State.MOVE, State.ATTACK] or heavy:
		_set_state(State.HURT)
		hurt_t = 0.5 if heavy else 0.3
		velocity = Vector3(signf(global_position.x - from_x) * (5.0 if heavy else 2.5), 0.0, 0.0)
		invuln = 0.6 if heavy else 0.25
		_on_hurt()
	return true


func _on_hurt() -> void:
	pass


func _on_down() -> void:
	pass


func heal(amount: float) -> void:
	hp = minf(hp + amount, MAX_HP)


func win() -> void:
	_set_state(State.WIN)
	velocity = Vector3.ZERO


func fwd() -> float:
	return facing


func head_position() -> Vector3:
	return global_position + Vector3(0.0, 2.1, 0.0)
