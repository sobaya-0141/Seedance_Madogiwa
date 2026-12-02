extends Node2D
## 窓際ファイト！（Godot版）。画面はすべてコードで描く（main.tscn はルートだけ）。
##
## 動作確認用（-- の後ろに書く）:
##   --shot=out.png --frames=120 [--snap=30,60]  … 画面を保存して終わる
##   --screen=title|select|victory|fight          … 最初に出す画面
##   --auto                                       … CPU同士で戦う（--p1= --p2= --seed= でキャラと展開を指定）
##   --quit-after-end=6                           … 勝利画面を出してから何秒で終了するか（ムービー撮影用）
##   --unlock                                     … 隠しキャラを最初から解放
##   --demo=sobaya,yotan,420,640,heavy,12         … 2人を置いて技を出し、Nフレーム進めて止める（技の見た目の確認）
##   --demo=sobaya,yotan,420,560,crush,6          … 1Pの弱を2Pがガードした瞬間に崩し、Nフレーム進めて止める

const D := preload("res://draw.gd")
const F := preload("res://fighters.gd")
const Battle := preload("res://battle.gd")
const Painter := preload("res://painter.gd")
const TitleScreen := preload("res://screens/title_screen.gd")
const SelectScreen := preload("res://screens/select_screen.gd")
const BattleScreen := preload("res://screens/battle_screen.gd")
const VictoryScreen := preload("res://screens/victory_screen.gd")
const Sfx := preload("res://sfx.gd")

enum Mode { VS_CPU, VS_PLAYER }

## キーボードで「mado」と打つと隠しキャラ（おかやまん）が選べるようになる
const SECRET_CODE := "mado"

var screen: RefCounted
var sfx: Node
var unlocked := false
var unlocked_at := -1
var frame := 0
var last_p1 := 0
var last_p2 := 1
var _typed := ""
var _world: Node2D
var _clip: Control
var _clip_painter: Node2D
var _fx: Node2D
var _hud: Node2D

# 動作確認用
var shot_path := ""
var shot_frame := 120
var snap_frames: Array[int] = []
var auto := false
var quit_after_end := -1.0
var _ended_at := -1
var _demo: PackedStringArray = []
var _frozen := false


func _ready() -> void:
	D.load_art()
	sfx = Sfx.new()
	add_child(sfx)
	_world = _painter(self)
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_clip)
	_clip_painter = _painter(_clip)
	_fx = _painter(_world)
	_hud = _painter(self)
	var start := _parse_debug_args()
	match start:
		"select": go_select(Mode.VS_CPU)
		"victory": go_victory(Mode.VS_CPU, "sobaya", "yotan", 0, 2, 1, "sobaya", "yotan")
		"fight": go_fight(Mode.VS_CPU, "sobaya", "yotan", 0, 3)
		_: go_title()
	if auto:
		var p1 := _arg("--p1=", "yotan")
		var p2 := _arg("--p2=", "sobaya")
		screen = BattleScreen.new(self, Mode.VS_CPU, p1, p2, [0, 1], _arg("--seed=", str(hash(p1 + p2))).to_int())
	if not _demo.is_empty():
		_run_demo()


func _painter(parent: Node) -> Node2D:
	var p := Painter.new()
	parent.add_child(p)
	return p


# ---- 画面の切り替え ----

func go_title() -> void:
	screen = TitleScreen.new(self)


func go_select(mode: int) -> void:
	screen = SelectScreen.new(self, mode, last_p1, last_p2)


func go_fight(mode: int, p1: String, p2: String, i1: int, i2: int) -> void:
	if i1 >= 0:
		last_p1 = i1
		last_p2 = i2
	var cpu := [1] if mode == Mode.VS_CPU else []
	if auto:
		cpu = [0, 1]
	screen = BattleScreen.new(self, mode, p1, p2, cpu, hash(p1 + p2) + frame)


func go_victory(mode: int, winner: String, loser: String, winner_side: int, wr: int, lr: int, p1: String, p2: String) -> void:
	screen = VictoryScreen.new(self, mode, {
		"winner": winner, "loser": loser, "winner_side": winner_side,
		"winner_rounds": wr, "loser_rounds": lr, "p1": p1, "p2": p2,
	})
	if _ended_at < 0:
		_ended_at = frame


# ---- 入力 ----

func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed:
		return
	var code := k.physical_keycode
	if not k.echo:
		_track_secret(code)
	var m := _menu_key(code)
	if not m.is_empty() and screen != null:
		screen.on_menu(m[0], m[1], code)
	get_viewport().set_input_as_handled()


func _track_secret(code: Key) -> void:
	var c := OS.get_keycode_string(code).to_lower()
	if c.length() != 1:
		_typed = ""
		return
	_typed = (_typed + c).right(SECRET_CODE.length())
	if _typed == SECRET_CODE and not unlocked:
		unlocked = true
		unlocked_at = frame
		sfx.play("counter")


## [メニューのキー, プレイヤー]。Enter/Esc は 1P 扱い。
func _menu_key(code: Key) -> Array:
	match code:
		KEY_W: return ["up", 0]
		KEY_S: return ["down", 0]
		KEY_A: return ["left", 0]
		KEY_D: return ["right", 0]
		KEY_J, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: return ["confirm", 0]
		KEY_K, KEY_ESCAPE: return ["back", 0]
		KEY_UP: return ["up", 1]
		KEY_DOWN: return ["down", 1]
		KEY_LEFT: return ["left", 1]
		KEY_RIGHT: return ["right", 1]
		KEY_COMMA, KEY_KP_1: return ["confirm", 1]
		KEY_PERIOD, KEY_KP_2: return ["back", 1]
	return []


## 戦闘中の押しっぱなしの状態。
## 1P: A/D 移動・W ジャンプ・S ガード・J 弱・K 強・L 必殺
## 2P: ←/→ 移動・↑ ジャンプ・↓ ガード・, 弱・. 強・/ 必殺（テンキー 1/2/3 も可）
func player_input(i: int) -> RefCounted:
	var p := func(code: Key) -> bool: return Input.is_physical_key_pressed(code)
	if i == 0:
		return Battle.Input2.make(p.call(KEY_A), p.call(KEY_D), p.call(KEY_W), p.call(KEY_S), p.call(KEY_J), p.call(KEY_K), p.call(KEY_L))
	return Battle.Input2.make(p.call(KEY_LEFT), p.call(KEY_RIGHT), p.call(KEY_UP), p.call(KEY_DOWN),
		p.call(KEY_COMMA) or p.call(KEY_KP_1), p.call(KEY_PERIOD) or p.call(KEY_KP_2), p.call(KEY_SLASH) or p.call(KEY_KP_3))


# ---- 進行と描画 ----

func _physics_process(_delta: float) -> void:
	frame += 1
	if screen != null and not _frozen:
		screen.update()
	_world.paint = screen.draw_world
	_hud.paint = screen.draw_hud
	_fx.paint = screen.draw_fx if screen.has_method("draw_fx") else Callable()
	_world.position = screen.shake_offset() if screen.has_method("shake_offset") else Vector2.ZERO
	var clip_rect: Rect2 = screen.clip_rect() if screen.has_method("clip_rect") else Rect2()
	_clip.visible = clip_rect.size.x > 0.0
	if _clip.visible:
		_clip.position = clip_rect.position
		_clip.size = clip_rect.size
		_clip_painter.paint = func(ci: CanvasItem) -> void: screen.draw_clip(ci, clip_rect.position)
	for n in [_world, _clip_painter, _fx, _hud]:
		n.queue_redraw()
	if quit_after_end >= 0.0 and _ended_at >= 0 and frame - _ended_at > quit_after_end * 60.0:
		get_tree().quit()


func _process(_delta: float) -> void:
	if shot_path.is_empty():
		return
	var f := Engine.get_process_frames()
	if f in snap_frames:
		get_viewport().get_texture().get_image().save_png(shot_path.get_basename() + "_%d.png" % f)
	if f == shot_frame:
		get_viewport().get_texture().get_image().save_png(shot_path)
		get_tree().quit()


# ---- 動作確認用 ----

func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _parse_debug_args() -> String:
	var start := "title"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_path = a.substr(7)
		elif a.begins_with("--frames="):
			shot_frame = a.substr(9).to_int()
		elif a.begins_with("--snap="):
			for s in a.substr(7).split(","):
				snap_frames.append(s.to_int())
		elif a.begins_with("--screen="):
			start = a.substr(9)
		elif a == "--auto":
			auto = true
		elif a == "--unlock":
			unlocked = true
		elif a.begins_with("--quit-after-end="):
			quit_after_end = a.substr(17).to_float()
		elif a.begins_with("--demo="):
			_demo = a.substr(7).split(",")
	return start


## --demo=p1,p2,x1,x2,技,フレーム数[,押し続ける向き]
func _run_demo() -> void:
	var bs = BattleScreen.new(self, Mode.VS_PLAYER, _demo[0], _demo[1], [], 7)
	screen = bs
	var b = bs.battle
	for i in 120:
		b.step([])
	b.fighters[0].x = _demo[2].to_float()
	b.fighters[1].x = _demo[3].to_float()
	var move := _demo[4]
	var none := Battle.Input2.new()
	if move == "crush":
		var guard := Battle.Input2.make(false, false, false, true)
		b.step([Battle.Input2.make(false, false, false, false, true), guard])
		while b.fighters[1].state != Battle.St.BLOCKSTUN:
			b.step([none, guard])
		b.step([none, Battle.Input2.make(false, false, false, false, true)])
		for i in _demo[5].to_int():
			b.step([none, none])
		b.sfx.clear()
		b.voices.clear()
		_frozen = true
		return
	var first := Battle.Input2.make(move == "left", move == "right", move == "jump", move == "guard",
		move == "light", move == "heavy", move == "special")
	b.step([first, none])
	for i in _demo[5].to_int() - 1:
		var hold: RefCounted = first.without_buttons() if move in ["left", "right", "jump", "guard"] else none
		b.step([hold, none])
	b.sfx.clear()
	b.voices.clear()
	_frozen = true
