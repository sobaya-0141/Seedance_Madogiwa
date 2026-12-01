extends RefCounted
## CPUの思考。数フレームごとに方針を決め、その間は同じ入力を押し続ける。
## 強さは「たまにガードし、間合いに入ったら殴る」程度の、遊びやすいふつうの強さ。

const F := preload("res://fighters.gd")

var side: int
var rng: RandomNumberGenerator
var plan: RefCounted
var hold_frames := 0
var tap_next := false


func _init(s: int, r: RandomNumberGenerator) -> void:
	side = s
	rng = r


func think(battle: RefCounted, me: RefCounted, opp: RefCounted) -> RefCounted:
	var Input2 = battle.Input2
	if plan == null:
		plan = Input2.new()
	# ガードした瞬間、ときどき崩しを狙う（ガードの方針で押しっぱなし中でも割り込む）
	if me.state == battle.St.BLOCKSTUN and me.parry_window == battle.PARRY_FRAMES - 2 and rng.randf() < 0.3:
		plan = Input2.make(false, false, false, false, true)
		hold_frames = 0
		tap_next = true
		return plan
	# 攻撃ボタンは押しっぱなしだと出ないので、1フレームおきに離す
	if tap_next:
		tap_next = false
		return plan.without_buttons()
	if hold_frames > 0:
		hold_frames -= 1
		return plan.without_buttons()

	var dist: float = absf(opp.x - me.x) - me.half_width() - opp.half_width()
	var toward: bool = opp.x > me.x
	var opp_threat: bool = not battle.hitbox_of(opp).is_empty() \
		or (opp.state == battle.St.ATTACK and opp.attack != null and opp.attack.startup > opp.frame)
	for p in battle.projectiles:
		if p.owner != side and absf(p.x - me.x) < 260.0:
			opp_threat = true
	var r := rng.randf()
	var walk = Input2.make(not toward, toward)
	var d: Dictionary = me.def

	if opp_threat and r < 0.45:
		plan = Input2.make(false, false, false, true)
		hold_frames = 14
	elif opp_threat and r < 0.55 and d.special == F.Special.COUNTER and me.special_ready():
		plan = Input2.make(false, false, false, false, false, false, true)
	elif dist > 340.0 and me.special_ready() and d.special == F.Special.PROJECTILE and r < 0.08:
		plan = Input2.make(false, false, false, false, false, false, true)
	elif d.special == F.Special.WINDOW_WARP and me.special_ready() and r < 0.012:
		# そば屋の窓際送りは距離に関係なく、ラウンド中にたまに使う
		plan = Input2.make(false, false, false, false, false, false, true)
	elif d.style == F.Style.EYE_LASER and me.special_ready() and r < 0.06:
		plan = Input2.make(false, false, false, false, false, false, true)
	elif d.style == F.Style.EYE_LASER and dist > 120.0 and r < 0.14:
		# おかやまんは離れていても目からレーザー
		plan = Input2.make(false, false, false, false, dist <= 380.0 and r >= 0.07, dist > 380.0 or r < 0.07)
	elif dist > 160.0 and me.special_ready() and d.special in [F.Special.ESCAPE, F.Special.OVERHEAD] and r < 0.025:
		plan = Input2.make(false, false, false, false, false, false, true)
	elif dist > 90.0 * d.reach:
		plan = walk
		hold_frames = 8 + rng.randi_range(0, 9)
	elif r < 0.05:
		plan = Input2.make(not toward, toward, true)
		hold_frames = 2
	elif r < 0.12:
		plan = Input2.make(toward, not toward)
		hold_frames = 10
	elif r < 0.30:
		plan = Input2.make(false, false, false, false, false, true)
	elif r < 0.34 and me.special_ready():
		plan = Input2.make(false, false, false, false, false, false, true)
	elif r < 0.62:
		plan = Input2.make(false, false, false, false, true)
	else:
		plan = Input2.new()
		hold_frames = 6
	if plan.light or plan.heavy or plan.special:
		tap_next = true
	return plan
