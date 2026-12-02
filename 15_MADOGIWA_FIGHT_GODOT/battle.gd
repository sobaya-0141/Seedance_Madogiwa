extends RefCounted
## 戦闘ロジック。描画に依存せず、1回の step() が1フレーム（60fps）。
## 座標はステージ座標（幅1280 x 高さ720）。y は床からの高さ（上が正）。

const F := preload("res://fighters.gd")
const CpuBrain := preload("res://cpu.gd")

const FLOOR := 640.0
const LEFT := 70.0
const RIGHT := 1210.0
const GRAVITY := 0.85
const ROUND_SECONDS := 99
const WINS_NEEDED := 2
## 崩し: ガードした瞬間（ガード硬直の最初の PARRY_FRAMES フレーム）に弱か強を押すと、
## 相手を CRUSH_STUN フレームよろけさせ、自分はすぐその技を出す。ビーム・飛び道具では使えない。
const PARRY_FRAMES := 10
const CRUSH_STUN := 45

enum Phase { INTRO, FIGHT, ROUND_END, MATCH_END }
enum St { IDLE, WALK, JUMP, GUARD, ATTACK, HITSTUN, BLOCKSTUN, KO, WIN, WARPED }
enum Move { LIGHT, HEAVY, SPECIAL }


class Input2:
	var left := false
	var right := false
	var up := false
	var guard := false
	var light := false
	var heavy := false
	var special := false

	static func make(l := false, r := false, u := false, g := false, li := false, h := false, s := false) -> Input2:
		var i := Input2.new()
		i.left = l; i.right = r; i.up = u; i.guard = g; i.light = li; i.heavy = h; i.special = s
		return i

	func without_buttons() -> Input2:
		return Input2.make(left, right, up, guard)


class AttackSpec:
	var move: int
	var startup: int
	var active: int
	var recovery: int
	var damage: int
	var reach: float
	var low: float
	var high: float
	var knockback: float
	var hitstun: int
	var rehit_every := 0
	var beam := false
	var beam_width := 0.0
	var tracking := false
	var guard_break := false

	func _init(m: int, su: int, ac: int, rc: int, dmg: int, rch: float, lo: float, hi: float, kb: float, hs: int) -> void:
		move = m; startup = su; active = ac; recovery = rc; damage = dmg; reach = rch
		low = lo; high = hi; knockback = kb; hitstun = hs

	func total() -> int:
		return startup + active + recovery


class PopupText:
	var text: String
	var x: float
	var y: float
	var color: Color
	var big: bool
	var life: int

	func _init(t: String, px: float, py: float, c: Color, b: bool, l: int) -> void:
		text = t; x = px; y = py; color = c; big = b; life = l


class Spark:
	var x: float
	var y: float
	var heavy: bool
	var guard: bool
	var life := 14

	func _init(px: float, py: float, h: bool, g: bool) -> void:
		x = px; y = py; heavy = h; guard = g


class Projectile:
	var owner: int
	var kind: String
	var x: float
	var y: float
	var vx: float
	var damage: int
	var hitstun: int
	var age := 0
	var alive := true

	func radius() -> float:
		return 46.0 if kind == "wave" else 34.0


## そば屋の窓際送りで現れる窓。x は中心、bottom は下端の床からの高さ。
class WarpWindow:
	const OPEN_FRAMES := 42   # 窓が開ききって相手を吸い込むまで
	const FALL_FRAMES := 70   # 吸い込まれてから落ちきってKOになるまで
	var owner: int
	var x: float
	var bottom: float
	var w: float
	var h: float
	var age := 0
	var captured_at := -1

	func captured() -> bool:
		return captured_at >= 0


class Fighter:
	var def: Dictionary
	var side: int
	var x: float
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var facing: int
	var hp: int
	var state: int = St.IDLE
	var frame := 0
	var attack: AttackSpec = null
	var hit_this_attack := false
	var last_hit_frame := -100
	var special_cooldown := 0
	var combo := 0
	var flash := 0
	var invincible := 0
	var rounds_won := 0
	var stun_frames := 0
	var beam_slope := 0.0
	## 崩しを受け付ける残りフレーム（近接攻撃をガードした瞬間に立つ）
	var parry_window := 0
	## 崩されてよろけている残りフレーム（演出用）
	var crushed := 0
	var special_used := false
	var warped_out := false
	var counter_stance := false
	var display_hp: float
	var input := Input2.new()
	## ヒットストップ中に押されたボタン（止まっている間の一瞬の押下も取りこぼさない）
	var buffered := {}
	var _last_raw := Input2.new()

	func latch(raw: Input2) -> void:
		for k in ["light", "heavy", "special"]:
			if raw.get(k) and not _last_raw.get(k):
				buffered[k] = true
		_last_raw = raw
	var prev := Input2.new()

	func _init(d: Dictionary, s: int) -> void:
		def = d
		side = s
		hp = d.max_hp
		display_hp = hp
		facing = 1 if s == 0 else -1
		x = 400.0 if s == 0 else 880.0

	func half_width() -> float:
		return clampf(def.height * 0.2, 38.0, 78.0)

	func bottom() -> float:
		return y + def.hover

	func top() -> float:
		return y + def.hover + def.height

	func grounded() -> bool:
		return y <= 0.0

	func special_ready() -> bool:
		return special_cooldown == 0 and not (def.once_per_round and special_used)

	func reset_for_round(start_x: float) -> void:
		x = start_x; y = 0.0; vx = 0.0; vy = 0.0
		hp = def.max_hp; display_hp = hp
		state = St.IDLE; frame = 0; attack = null; combo = 0; flash = 0; invincible = 0
		special_cooldown = 30; counter_stance = false; special_used = false; warped_out = false
		facing = 1 if side == 0 else -1

	func set_input(next: Input2) -> void:
		prev = input
		input = next

	func enter(s: int) -> void:
		state = s
		frame = 0


var fighters: Array = []
var projectiles: Array = []
var popups: Array = []
var sparks: Array = []
var sfx: Array[String] = []
var voices: Array[String] = []
var warp_window: WarpWindow = null
var phase: int = Phase.INTRO
var phase_frame := 0
var round_no := 1
var timer_frames := ROUND_SECONDS * 60
var hit_stop := 0
var shake := 0
var frame_count := 0
var round_winner := -1
var time_up := false
var cpu: Array = []
var rng := RandomNumberGenerator.new()
var _brains: Array = []


func _init(p1: Dictionary, p2: Dictionary, cpu_sides: Array = [1], seed_value := 7) -> void:
	fighters = [Fighter.new(p1, 0), Fighter.new(p2, 1)]
	cpu = cpu_sides
	rng.seed = seed_value
	_brains = [CpuBrain.new(0, rng), CpuBrain.new(1, rng)]
	_start_round()


func match_winner() -> int:
	if fighters[0].rounds_won >= WINS_NEEDED:
		return 0
	if fighters[1].rounds_won >= WINS_NEEDED:
		return 1
	return -1


func announce() -> String:
	match phase:
		Phase.INTRO:
			return "ROUND %d" % round_no if phase_frame < 70 else "はじめ！"
		Phase.ROUND_END:
			if phase_frame < 80:
				return "タイムアップ！" if time_up else "そこまで！"
			return "ひきわけ" if round_winner < 0 else fighters[round_winner].def.name + " の勝ち！"
		Phase.MATCH_END:
			return fighters[maxi(match_winner(), 0)].def.name + " 優勝！"
	return ""


func other(f: Fighter) -> Fighter:
	return fighters[1 - f.side]


func _start_round() -> void:
	fighters[0].reset_for_round(400.0)
	fighters[1].reset_for_round(880.0)
	projectiles.clear()
	warp_window = null
	timer_frames = ROUND_SECONDS * 60
	time_up = false
	phase = Phase.INTRO
	phase_frame = 0
	sfx.append("round")


## 1フレーム進める。CPU側は内部のAIで操作する。
func step(inputs: Array) -> void:
	frame_count += 1
	phase_frame += 1
	if shake > 0:
		shake -= 1
	_update_effects()
	var live := phase == Phase.FIGHT
	# 人が操作する側は、押した瞬間をヒットストップ中も覚えておく
	if live:
		for f: Fighter in fighters:
			if not (f.side in cpu):
				f.latch(inputs[f.side] if f.side < inputs.size() else Input2.new())
	if hit_stop > 0:
		hit_stop -= 1
		return
	for f: Fighter in fighters:
		var raw: Input2
		if not live:
			raw = Input2.new()
		elif f.side in cpu:
			raw = _brains[f.side].think(self, f, other(f))
		else:
			raw = inputs[f.side] if f.side < inputs.size() else Input2.new()
		f.set_input(raw)
	for f: Fighter in fighters:
		_update_fighter(f, other(f))
		f.buffered.clear()
	_separate()
	_update_warp_window()
	if live:
		for f: Fighter in fighters:
			_check_hit(f, other(f))
		_update_projectiles()
		timer_frames = maxi(0, timer_frames - 1)
	for f: Fighter in fighters:
		f.display_hp += (f.hp - f.display_hp) * 0.12
		if f.flash > 0: f.flash -= 1
		if f.invincible > 0: f.invincible -= 1
		if f.parry_window > 0: f.parry_window -= 1
		if f.crushed > 0: f.crushed -= 1
		if f.special_cooldown > 0: f.special_cooldown -= 1
	_update_phase()


func _update_phase() -> void:
	match phase:
		Phase.INTRO:
			if phase_frame >= 110:
				phase = Phase.FIGHT
				phase_frame = 0
		Phase.FIGHT:
			var ko := fighters.filter(func(f: Fighter) -> bool: return f.hp <= 0)
			if not ko.is_empty() or timer_frames == 0:
				_end_round(ko)
		Phase.ROUND_END:
			if phase_frame >= 170:
				if match_winner() >= 0:
					phase = Phase.MATCH_END
					phase_frame = 0
				else:
					round_no += 1
					_start_round()


func _end_round(ko: Array) -> void:
	time_up = ko.is_empty()
	var a: Fighter = fighters[0]
	var b: Fighter = fighters[1]
	if ko.size() == 2:
		round_winner = -1
	elif ko.size() == 1:
		round_winner = 1 - ko[0].side
	elif a.hp * b.def.max_hp > b.hp * a.def.max_hp:
		round_winner = 0
	elif b.hp * a.def.max_hp > a.hp * b.def.max_hp:
		round_winner = 1
	else:
		round_winner = -1
	# 5ラウンドで決着しなければ残り体力の多い方
	if round_winner < 0 and round_no >= 5:
		round_winner = 0 if a.hp >= b.hp else 1
	if round_winner >= 0:
		fighters[round_winner].rounds_won += 1
		fighters[round_winner].enter(St.WIN)
	for f: Fighter in fighters:
		if f.hp <= 0:
			f.enter(St.KO)
	phase = Phase.ROUND_END
	phase_frame = 0
	hit_stop = 24
	sfx.append("ko")


# ---- 個々のキャラの更新 ----

func _pressed(f: Fighter, key: String) -> bool:
	return (f.input.get(key) and not f.prev.get(key)) or f.buffered.get(key, false)


func _update_fighter(f: Fighter, opp: Fighter) -> void:
	f.frame += 1
	var inp := f.input
	match f.state:
		St.IDLE, St.WALK, St.GUARD:
			f.facing = 1 if opp.x >= f.x else -1
			if _pressed(f, "special") and f.special_ready():
				_start_attack(f, Move.SPECIAL)
			elif _pressed(f, "heavy"):
				_start_attack(f, Move.HEAVY)
			elif _pressed(f, "light"):
				_start_attack(f, Move.LIGHT)
			elif inp.up:
				f.vy = f.def.jump
				f.vx = -f.def.walk * 1.25 if inp.left else (f.def.walk * 1.25 if inp.right else 0.0)
				f.enter(St.JUMP)
				sfx.append("jump")
			elif inp.guard:
				if f.state != St.GUARD:
					f.enter(St.GUARD)
				f.vx = 0.0
			elif inp.left or inp.right:
				if f.state != St.WALK:
					f.enter(St.WALK)
				f.vx = (-1.0 if inp.left else 1.0) * f.def.walk
				# 後ろ歩きは少し遅い
				if signi(int(signf(f.vx))) != f.facing:
					f.vx *= 0.8
			else:
				if f.state != St.IDLE:
					f.enter(St.IDLE)
				f.vx = 0.0
		St.JUMP:
			if _pressed(f, "heavy"):
				_start_attack(f, Move.HEAVY, true)
			elif _pressed(f, "light"):
				_start_attack(f, Move.LIGHT, true)
		St.ATTACK:
			_update_attack(f, opp)
		St.HITSTUN, St.BLOCKSTUN:
			f.vx *= 0.86
			if f.state == St.BLOCKSTUN and f.parry_window > 0 and (_pressed(f, "light") or _pressed(f, "heavy")):
				_guard_crush(f, opp, Move.HEAVY if _pressed(f, "heavy") else Move.LIGHT)
				return
			if f.frame >= f.stun_frames and f.grounded():
				f.attack = null
				f.enter(St.IDLE)
		St.KO:
			f.vx *= 0.9
		St.WIN:
			f.vx = 0.0
		St.WARPED:
			# 窓の外へ落ちている最中。操作できず、落ちきったらKO
			f.vx = 0.0
			f.vy = 0.0
			f.invincible = 2
			if f.frame >= WarpWindow.FALL_FRAMES:
				f.hp = 0
				f.warped_out = true
	# 物理
	f.x += f.vx
	if not f.grounded() or f.vy > 0.0:
		f.y += f.vy
		f.vy -= GRAVITY
		if f.y <= 0.0:
			f.y = 0.0
			f.vy = 0.0
			if f.state == St.JUMP:
				f.enter(St.IDLE)
				f.vx = 0.0
			if f.state == St.ATTACK and f.attack != null and f.attack.move != Move.SPECIAL:
				f.attack = null
				f.enter(St.IDLE)
				f.vx = 0.0
	f.x = clampf(f.x, LEFT, RIGHT)


func _start_attack(f: Fighter, move: int, keep_jump := false) -> void:
	var d := f.def
	var spec: AttackSpec
	var p: float = d.power
	if move == Move.SPECIAL:
		spec = _special_spec(d)
	elif d.style == F.Style.EYE_LASER and move == Move.LIGHT:
		spec = AttackSpec.new(move, 4, 6, 10, int(7 * p), 460.0, 0.0, 0.0, 4.0, 16)
		spec.beam = true; spec.beam_width = 18.0
	elif d.style == F.Style.EYE_LASER:
		spec = AttackSpec.new(move, 9, 8, 16, int(13 * p), 1400.0, 0.0, 0.0, 10.0, 24)
		spec.beam = true; spec.beam_width = 28.0
	elif move == Move.LIGHT:
		spec = AttackSpec.new(move, 4, 4, 9, int(5 * p), 78.0 * d.reach, 0.3, 0.92, 3.5, 14)
	else:
		spec = AttackSpec.new(move, 10, 5, 18, int(10 * p), 104.0 * d.reach, 0.12, 0.85, 9.0, 22)
	f.attack = spec
	f.hit_this_attack = false
	f.last_hit_frame = -100
	f.counter_stance = false
	f.enter(St.ATTACK)
	if not keep_jump:
		f.vx = 0.0
	if spec.beam:
		_aim_beam(f, other(f))
	if move == Move.SPECIAL:
		f.special_cooldown = d.special_cd
		f.special_used = true
		if d.voice != "":
			voices.append(d.voice)
		if d.special == F.Special.WINDOW_WARP:
			_open_warp_window(f, other(f))
		sfx.append("special")
		popups.append(PopupText.new(d.shout, f.x, f.top() + 40.0, Color(1, 0.88, 0.4), false, 60))
	else:
		sfx.append("whiff")


func _special_spec(d: Dictionary) -> AttackSpec:
	var p: float = d.power
	var s: AttackSpec
	match d.special:
		F.Special.MULTI_HIT:
			s = AttackSpec.new(Move.SPECIAL, 8, 30, 16, maxi(3, int(3 * p)), 150.0 * d.reach, 0.0, 1.4, 2.0, 14)
			s.rehit_every = 6
		F.Special.PROJECTILE:
			s = AttackSpec.new(Move.SPECIAL, 14, 1, 22, 0, 0.0, 0.0, 0.0, 0.0, 0)
		F.Special.BURST:
			s = AttackSpec.new(Move.SPECIAL, 12, 8, 20, int(11 * p), 170.0, -0.2, 1.2, 16.0, 30)
		F.Special.ESCAPE:
			s = AttackSpec.new(Move.SPECIAL, 4, 26, 12, int(8 * p), 10.0, 0.0, 1.0, 6.0, 20)
		F.Special.OVERHEAD:
			s = AttackSpec.new(Move.SPECIAL, 6, 60, 18, int(15 * p), 120.0, -0.6, 1.0, 10.0, 32)
		F.Special.COUNTER:
			s = AttackSpec.new(Move.SPECIAL, 2, 36, 18, int(12 * p), 0.0, 0.0, 0.0, 0.0, 0)
		F.Special.EYE_BEAM:
			s = AttackSpec.new(Move.SPECIAL, 12, 45, 18, int(6 * p), 1500.0, 0.0, 0.0, 3.0, 12)
			s.rehit_every = 5; s.beam = true; s.beam_width = 72.0; s.tracking = true; s.guard_break = true
		F.Special.WINDOW_WARP:
			# 窓が開くまで動かない（その間は無敵で、止められない）
			s = AttackSpec.new(Move.SPECIAL, WarpWindow.OPEN_FRAMES, 1, 40, 0, 0.0, 0.0, 0.0, 0.0, 0)
	return s


func _update_attack(f: Fighter, opp: Fighter) -> void:
	var a := f.attack
	if a == null:
		f.enter(St.IDLE)
		return
	var active_start := a.startup
	var active_end := a.startup + a.active
	if a.move == Move.SPECIAL:
		match f.def.special:
			F.Special.ESCAPE:
				if f.frame >= active_start and f.frame < active_end:
					f.vx = f.facing * 14.0
					f.invincible = 2
				else:
					f.vx *= 0.6
			F.Special.OVERHEAD:
				if f.frame == active_start:
					f.vy = 15.0
					f.vx = f.facing * 6.5
				# 着地したら硬直へ
				if f.frame > active_start + 2 and f.grounded() and f.frame < active_end:
					f.frame = active_end
					f.vx = 0.0
					shake = 8
			F.Special.PROJECTILE:
				if f.frame == active_start:
					_spawn_projectile(f)
			F.Special.COUNTER:
				f.counter_stance = f.frame >= active_start and f.frame < active_end
			F.Special.WINDOW_WARP:
				# 窓を作っている間は無敵（殴られても技が途切れない）
				if f.frame <= active_start:
					f.invincible = 2
	if a.tracking and f.frame < active_end:
		_aim_beam(f, opp)
	if f.frame >= a.total():
		f.attack = null
		f.counter_stance = false
		f.enter(St.IDLE if f.grounded() else St.JUMP)
		if f.grounded():
			f.vx = 0.0


func _spawn_projectile(f: Fighter) -> void:
	var p := Projectile.new()
	p.owner = f.side
	p.kind = "note" if f.def.id == "tokun" else "wave"
	var speed := 6.5 if p.kind == "note" else 10.0
	p.y = 44.0 if p.kind == "wave" else f.bottom() + f.def.height * 0.55
	p.x = f.x + f.facing * (f.half_width() + 30.0)
	p.vx = f.facing * speed
	p.damage = int(10 * f.def.power)
	p.hitstun = 24
	projectiles.append(p)


# ---- 窓際送り（そば屋）: 発動したら相手の負け ----

func _open_warp_window(f: Fighter, opp: Fighter) -> void:
	var w := WarpWindow.new()
	w.owner = f.side
	w.w = maxf(opp.half_width() * 2.0 + 90.0, 190.0)
	w.h = opp.def.height + 70.0
	w.x = opp.x
	w.bottom = maxf(0.0, opp.bottom() - 20.0)
	warp_window = w
	sfx.append("window")


func _update_warp_window() -> void:
	var win := warp_window
	if win == null:
		return
	win.age += 1
	var victim: Fighter = fighters[1 - win.owner]
	if not win.captured():
		# 時間切れなどでラウンドが終わったら窓は消える
		if phase != Phase.FIGHT:
			warp_window = null
			return
		# 窓は相手を追いかける（歩いても跳んでも逃げられない）
		win.x = victim.x
		win.bottom = maxf(0.0, victim.bottom() - 20.0)
		if win.age >= WarpWindow.OPEN_FRAMES:
			# 窓が開いたら必ず吸い込む（ガード・返し技・無敵の技も効かない）
			win.captured_at = win.age
			victim.attack = null
			victim.counter_stance = false
			victim.enter(St.WARPED)
			sfx.append("warp")
			shake = 10
	elif win.age > win.captured_at + WarpWindow.FALL_FRAMES + 30:
		warp_window = null


# ---- 目からレーザー（おかやまん） ----

func beam_origin(f: Fighter) -> Vector2:
	return Vector2(f.x + f.facing * f.half_width() * 0.15, f.bottom() + f.def.height * f.def.beam_level)


func _aim_beam(f: Fighter, opp: Fighter) -> void:
	var o := beam_origin(f)
	var along := (opp.x - o.x) * f.facing
	var target_y: float = opp.bottom() + opp.def.height * 0.5
	f.beam_slope = 0.0 if along < 40.0 else clampf((target_y - o.y) / along, -1.5, 1.5)


## 撃っているレーザー [始点x, 始点y, 終点x, 終点y, 太さ]。床で止まる。撃っていなければ空。
func beam_of(f: Fighter) -> Array:
	var a := f.attack
	if a == null or f.state != St.ATTACK or not a.beam:
		return []
	if f.frame < a.startup or f.frame >= a.startup + a.active:
		return []
	var o := beam_origin(f)
	var length := a.reach
	if f.beam_slope < 0.0:
		length = minf(length, o.y / -f.beam_slope)
	var end_x := clampf(o.x + f.facing * length, -100.0, 1380.0)
	var real := absf(end_x - o.x)
	return [o.x, o.y, end_x, o.y + f.beam_slope * real, a.beam_width]


# ---- 当たり判定 ----

## 今のフレームで出ている攻撃判定 [左, 右, 下, 上]。無ければ空。
func hitbox_of(f: Fighter) -> Array:
	var a := f.attack
	if a == null or f.state != St.ATTACK:
		return []
	var b := beam_of(f)
	if not b.is_empty():
		return [minf(b[0], b[2]), maxf(b[0], b[2]), minf(b[1], b[3]) - b[4] / 2.0, maxf(b[1], b[3]) + b[4] / 2.0]
	if f.frame < a.startup or f.frame >= a.startup + a.active or a.reach <= 0.0:
		return []
	if a.move == Move.SPECIAL and f.def.special == F.Special.OVERHEAD and f.vy > 0.0:
		return []
	var h: float = f.def.height
	if a.move == Move.SPECIAL and f.def.special == F.Special.BURST:
		return [f.x - a.reach, f.x + a.reach, f.bottom() + h * a.low, f.bottom() + h * a.high]
	var near := f.x + f.facing * f.half_width() * 0.4
	var far := f.x + f.facing * (f.half_width() + a.reach)
	return [minf(near, far), maxf(near, far), f.bottom() + h * a.low, f.bottom() + h * a.high]


func _check_hit(f: Fighter, opp: Fighter) -> void:
	var a := f.attack
	if a == null:
		return
	var box := hitbox_of(f)
	if box.is_empty():
		return
	if a.rehit_every == 0 and f.hit_this_attack:
		return
	if a.rehit_every > 0 and f.frame - f.last_hit_frame < a.rehit_every:
		return
	if opp.state == St.KO or opp.invincible > 0:
		return
	var hit_y: float
	if a.beam:
		var beam := beam_of(f)
		var along: float = (opp.x - beam[0]) * f.facing
		var length: float = absf(beam[2] - beam[0])
		if along < -opp.half_width() or along > length + opp.half_width():
			return
		hit_y = beam[1] + f.beam_slope * clampf(along, 0.0, length)
		if hit_y + beam[4] / 2.0 < opp.bottom() or hit_y - beam[4] / 2.0 > opp.top():
			return
	else:
		var overlap: bool = box[0] < opp.x + opp.half_width() and box[1] > opp.x - opp.half_width() \
			and box[2] < opp.top() and box[3] > opp.bottom()
		if not overlap:
			return
		hit_y = (maxf(box[2], opp.bottom()) + minf(box[3], opp.top())) / 2.0
	f.hit_this_attack = true
	f.last_hit_frame = f.frame
	var gb: bool = a.guard_break or (a.move == Move.SPECIAL and f.def.special == F.Special.OVERHEAD)
	_apply_hit(f, opp, a.damage, a.knockback, a.hitstun, a.move != Move.LIGHT, gb, hit_y, f.x, not a.beam)


func _update_projectiles() -> void:
	for p: Projectile in projectiles:
		p.age += 1
		p.x += p.vx
		if p.kind == "note":
			p.y += sin(p.age / 6.0) * 3.0
		if p.x < LEFT - 80.0 or p.x > RIGHT + 80.0:
			p.alive = false
		var target: Fighter = fighters[1 - p.owner]
		if p.alive and target.state != St.KO and target.invincible == 0 \
				and absf(p.x - target.x) < target.half_width() + p.radius() \
				and p.y > target.bottom() - p.radius() and p.y < target.top() + p.radius():
			p.alive = false
			_apply_hit(fighters[p.owner], target, p.damage, 7.0, p.hitstun, true, false, p.y, p.x - p.vx * 4)
	# 飛び道具どうしは相殺
	for pa: Projectile in projectiles:
		for pb: Projectile in projectiles:
			if pa.owner == 0 and pb.owner == 1 and pa.alive and pb.alive \
					and absf(pa.x - pb.x) < pa.radius() + pb.radius() and absf(pa.y - pb.y) < pa.radius() + pb.radius():
				pa.alive = false
				pb.alive = false
				sparks.append(Spark.new((pa.x + pb.x) / 2.0, (pa.y + pb.y) / 2.0, true, true))
	projectiles = projectiles.filter(func(p: Projectile) -> bool: return p.alive)


## can_parry: ガードされたときに崩しを受け付けるか（近接攻撃だけ。ビーム・飛び道具は false）
func _apply_hit(attacker: Fighter, defender: Fighter, damage: int, knockback: float, hitstun: int,
		heavy: bool, guard_break: bool, hit_y: float, from_x: float, can_parry := false) -> void:
	var dir := 1 if defender.x >= from_x else -1
	# いーさんの高速土下座: 受け止めて返す
	if defender.counter_stance:
		defender.counter_stance = false
		defender.attack = null
		defender.enter(St.IDLE)
		defender.invincible = 20
		var dmg := int(12 * defender.def.power)
		attacker.hp = maxi(0, attacker.hp - dmg)
		attacker.stun_frames = 46
		attacker.attack = null
		attacker.enter(St.HITSTUN)
		attacker.vx = -dir * 8.0
		attacker.flash = 10
		popups.append(PopupText.new("競謝カウンター！", defender.x, defender.top() + 170.0, Color(1, 0.82, 0.25), true, 70))
		sparks.append(Spark.new(attacker.x, hit_y, true, false))
		hit_stop = 14
		shake = 10
		sfx.append("counter")
		return
	var from_side := signi(int(signf(from_x - defender.x)))
	var facing_attack := from_side == 0 or from_side == defender.facing
	var guarding := defender.state == St.GUARD and facing_attack
	if guarding and not guard_break:
		defender.hp = maxi(1, defender.hp - (1 if heavy else 0))
		defender.stun_frames = 14 if heavy else 10
		defender.enter(St.BLOCKSTUN)
		defender.parry_window = PARRY_FRAMES if can_parry else 0
		defender.vx = dir * knockback * 0.6
		sparks.append(Spark.new(defender.x - dir * defender.half_width(), hit_y, heavy, true))
		hit_stop = 5
		sfx.append("guard")
		return
	var dmg2 := damage / 2 if guarding else damage
	defender.hp = maxi(0, defender.hp - dmg2)
	attacker.combo = attacker.combo + 1 if defender.state == St.HITSTUN else 1
	defender.stun_frames = hitstun
	defender.attack = null
	defender.counter_stance = false
	defender.enter(St.HITSTUN)
	defender.vx = dir * knockback
	if not defender.grounded() or heavy:
		defender.vy = maxf(defender.vy, 0.0 if defender.grounded() else 6.0)
	defender.flash = 8
	sparks.append(Spark.new(defender.x - dir * defender.half_width() * 0.5, hit_y, heavy, false))
	# 当たったときの擬音は出さず、連続ヒット数だけ表示する
	if attacker.combo >= 2:
		popups = popups.filter(func(p: PopupText) -> bool: return not p.text.ends_with(" HIT!"))
		popups.append(PopupText.new("%d HIT!" % attacker.combo, defender.x, defender.top() + 120.0, Color(1, 0.88, 0.4), true, 45))
	hit_stop = 9 if heavy else 4
	if heavy:
		shake = 7
	sfx.append("heavy_hit" if heavy else "light_hit")


## 崩し: ガードした側(f)が相手(opp)をよろけさせ、すぐ技を出す。
func _guard_crush(f: Fighter, opp: Fighter, move: int) -> void:
	f.parry_window = 0
	f.attack = null
	f.enter(St.IDLE)
	opp.attack = null
	opp.counter_stance = false
	opp.stun_frames = CRUSH_STUN
	opp.crushed = CRUSH_STUN
	opp.enter(St.HITSTUN)
	opp.vx = signf(opp.x - f.x) * 3.0
	opp.flash = 8
	var mid := (f.x + opp.x) / 2.0
	sparks.append(Spark.new(mid, f.bottom() + f.def.height * 0.5, true, true))
	popups.append(PopupText.new("崩し！", opp.x, opp.top() + 60.0, Color(0.6, 0.85, 1.0), true, 50))
	hit_stop = 10
	shake = 6
	sfx.append("parry")
	_start_attack(f, move)


func _separate() -> void:
	var a: Fighter = fighters[0]
	var b: Fighter = fighters[1]
	for f: Fighter in fighters:
		if f.state == St.WARPED:
			return
		if f.state == St.ATTACK and f.def.special == F.Special.ESCAPE and f.attack != null \
				and f.attack.move == Move.SPECIAL and f.invincible > 0:
			return
	var min_dist := a.half_width() + b.half_width()
	var dx := b.x - a.x
	var vertical := a.bottom() < b.top() and b.bottom() < a.top()
	if absf(dx) < min_dist and vertical:
		var push := (min_dist - absf(dx)) / 2.0
		var s := (1.0 if a.side == 0 else -1.0) if dx == 0.0 else signf(dx)
		a.x = clampf(a.x - s * push, LEFT, RIGHT)
		b.x = clampf(b.x + s * push, LEFT, RIGHT)


func _update_effects() -> void:
	for p: PopupText in popups:
		p.life -= 1
		p.y += 0.8
	popups = popups.filter(func(p: PopupText) -> bool: return p.life > 0)
	for s: Spark in sparks:
		s.life -= 1
	sparks = sparks.filter(func(s: Spark) -> bool: return s.life > 0)
