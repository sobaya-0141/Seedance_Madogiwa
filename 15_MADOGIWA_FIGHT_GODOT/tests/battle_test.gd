extends SceneTree
## 戦闘ロジックのテスト（画面なし）。
##   godot --headless --path . --script res://tests/battle_test.gd
## 失敗があれば終了コード1で終わる。

const Battle := preload("res://battle.gd")
const F := preload("res://fighters.gd")

var failures := 0


func _init() -> void:
	every_pairing_finishes()
	same_seed_gives_same_result()
	counter_stance_reflects_attack()
	okayaman_laser_hits_across_the_stage()
	takosan_tentacle_reaches_farther()
	window_warp_is_unblockable_one_hit_ko()
	window_warp_cannot_be_escaped()
	window_warp_is_once_per_round()
	okayaman_is_hidden()
	guard_crush_on_melee()
	guard_crush_needs_timing()
	guard_crush_not_on_beam_or_projectile()
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: " + msg)


func inp(l := false, r := false, u := false, g := false, li := false, h := false, s := false) -> RefCounted:
	return Battle.Input2.make(l, r, u, g, li, h, s)


func fresh(a: String, b: String) -> RefCounted:
	var bt = Battle.new(F.by_id(a), F.by_id(b), [], 7)
	for i in 120:
		bt.step([])
	return bt


func every_pairing_finishes() -> void:
	var wins := {}
	for a in F.all():
		for b in F.all():
			var bt = Battle.new(a, b, [0, 1], hash(a.id + b.id))
			var frames := 0
			while bt.phase != Battle.Phase.MATCH_END and frames < 36000:
				bt.step([])
				for f in bt.fighters:
					if f.hp < 0 or f.hp > f.def.max_hp:
						check(false, "%s hp=%d" % [f.def.id, f.hp])
				frames += 1
			check(bt.phase == Battle.Phase.MATCH_END, "%s vs %s が決着しない" % [a.id, b.id])
			if bt.phase == Battle.Phase.MATCH_END:
				var w: String = bt.fighters[bt.match_winner()].def.id
				wins[w] = wins.get(w, 0) + 1
	print("CPU同士の勝利数: ", wins)


func same_seed_gives_same_result() -> void:
	var runs := []
	for k in 2:
		var bt = Battle.new(F.by_id("sobaya"), F.by_id("takosan"), [0, 1], 42)
		for i in 3000:
			bt.step([])
		runs.append([bt.fighters[0].hp, bt.fighters[1].hp, bt.fighters[0].rounds_won, bt.fighters[1].rounds_won])
	check(runs[0] == runs[1], "同じシードで結果が変わる %s" % [runs])


func counter_stance_reflects_attack() -> void:
	var bt = fresh("iisan", "yotan")
	var iisan = bt.fighters[0]
	var yotan = bt.fighters[1]
	yotan.x = iisan.x + 120.0
	bt.step([inp(false, false, false, false, false, false, true), inp()])
	for i in 3:
		bt.step([inp(), inp()])
	bt.step([inp(), inp(false, false, false, false, true)])
	for i in 12:
		bt.step([inp(), inp()])
	check(iisan.hp == iisan.def.max_hp, "土下座中に攻撃を受けた")
	check(yotan.hp < yotan.def.max_hp, "返し技が当たらない")


func fire_at(attacker: String, target: String, distance: float, input: RefCounted, frames: int) -> RefCounted:
	var bt = fresh(attacker, target)
	bt.fighters[0].x = 200.0
	bt.fighters[1].x = 200.0 + distance
	bt.step([input, inp()])
	for i in frames:
		bt.step([inp(), inp()])
	return bt.fighters[1]


func okayaman_laser_hits_across_the_stage() -> void:
	for target in ["sobaya", "takosan", "yumemin"]:
		var t = fire_at("okayaman", target, 900.0, inp(false, false, false, false, false, true), 30)
		check(t.hp < t.def.max_hp, "おかやまんの強レーザーが %s に当たらない" % target)
	var t2 = fire_at("okayaman", "sobaya", 700.0, inp(false, false, false, false, false, false, true), 200)
	check(t2.def.max_hp - t2.hp >= 30, "アイビームのダメージが少ない: %d" % (t2.def.max_hp - t2.hp))


func takosan_tentacle_reaches_farther() -> void:
	var far = fire_at("takosan", "sobaya", 280.0, inp(false, false, false, false, false, true), 20)
	check(far.hp < far.def.max_hp, "たこさんの触手が届かない")
	var miss = fire_at("tokun", "sobaya", 280.0, inp(false, false, false, false, false, true), 20)
	check(miss.hp == miss.def.max_hp, "とーくんの強攻撃が同じ距離で届いた")


func window_warp_is_unblockable_one_hit_ko() -> void:
	var bt = fresh("sobaya", "yotan")
	bt.fighters[1].x = bt.fighters[0].x + 500.0
	bt.step([inp(false, false, false, false, false, false, true), inp(false, false, false, true)])
	for i in Battle.WarpWindow.OPEN_FRAMES + Battle.WarpWindow.FALL_FRAMES + 10:
		bt.step([inp(), inp(false, false, false, true)])
	check(bt.fighters[1].hp == 0, "窓際送りでKOにならない")
	check(bt.fighters[0].rounds_won == 1, "窓際送りでラウンドが取れない")


func window_warp_cannot_be_escaped() -> void:
	var escapes := [inp(false, true), inp(false, true, true), inp(true, false, false, false, true)]
	for e in escapes:
		var bt = fresh("sobaya", "yametaro")
		var sobaya = bt.fighters[0]
		var target = bt.fighters[1]
		target.x = sobaya.x + 160.0
		bt.step([inp(false, false, false, false, false, false, true), inp()])
		for i in Battle.WarpWindow.OPEN_FRAMES + Battle.WarpWindow.FALL_FRAMES + 10:
			bt.step([inp(), e if i % 2 == 0 else e.without_buttons()])
		check(target.hp == 0, "窓際送りから逃げられた（%s/%s/%s）" % [e.left, e.right, e.up])
		check(sobaya.hp == sobaya.def.max_hp, "窓を作っている最中のそば屋が殴られた")


func window_warp_is_once_per_round() -> void:
	var bt = fresh("sobaya", "yotan")
	bt.step([inp(false, false, false, false, false, false, true), inp()])
	check(not bt.fighters[0].special_ready(), "1ラウンドに2回使えてしまう")


func okayaman_is_hidden() -> void:
	check(F.by_id("okayaman").hidden, "おかやまんが隠しキャラになっていない")
	var hidden := F.all().filter(func(d: Dictionary) -> bool: return d.hidden)
	check(hidden.size() == 1, "隠しキャラが1人ではない")


## 守る側(side 1)がガードし、攻める側(side 0)が技を出す。ガード硬直に入ってから wait フレーム後に弱を押す。
## 戻り値: [攻める側, 守る側, ガード硬直に入ったか]
func guard_then_press(attacker: String, defender: String, distance: float, attack: RefCounted, wait: int) -> Array:
	var bt = fresh(attacker, defender)
	var a = bt.fighters[0]
	var d = bt.fighters[1]
	d.x = a.x + distance
	var guard = inp(false, false, false, true)
	bt.step([attack, guard])
	var blocked := -1
	for i in 60:
		if blocked < 0 and d.state == Battle.St.BLOCKSTUN:
			blocked = i
		var press: bool = blocked >= 0 and i == blocked + wait
		bt.step([inp(), inp(false, false, false, not press, press) if blocked >= 0 else guard])
		if press:
			# 押したのがヒットストップ中なら、止まりが解けてから崩しが出る
			for k in 8:
				if a.state == Battle.St.HITSTUN:
					break
				bt.step([inp(), inp()])
			return [a, d, true, bt]
	return [a, d, blocked >= 0, bt]


func guard_crush_on_melee() -> void:
	var r := guard_then_press("sobaya", "yotan", 120.0, inp(false, false, false, false, true), 1)
	var a = r[0]
	var d = r[1]
	check(r[2], "そば屋のパンチをガードできていない")
	check(a.state == Battle.St.HITSTUN and a.crushed > 0, "ガードした瞬間に押しても崩れない")
	check(d.state == Battle.St.ATTACK, "崩したあとすぐ技が出ない")
	var bt = r[3]
	var hp_before: int = a.hp
	for i in 20:
		bt.step([inp(), inp()])
	check(a.hp < hp_before, "崩したあとの反撃が当たらない")


func guard_crush_needs_timing() -> void:
	# 受付時間が過ぎてから（ガード硬直はまだ続いている）押しても崩れない
	var bt = fresh("sobaya", "yotan")
	var a = bt.fighters[0]
	var d = bt.fighters[1]
	d.x = a.x + 120.0
	var guard = inp(false, false, false, true)
	bt.step([inp(false, false, false, false, false, true), guard])
	var pressed := false
	for i in 60:
		var late: bool = d.state == Battle.St.BLOCKSTUN and d.parry_window == 0 and bt.hit_stop == 0 and not pressed
		bt.step([inp(), inp(false, false, false, false, true) if late else guard])
		pressed = pressed or late
	check(pressed, "受付時間後のガード硬直がない")
	check(a.crushed == 0, "受付時間を過ぎても崩れてしまう")


func guard_crush_not_on_beam_or_projectile() -> void:
	var beam := guard_then_press("okayaman", "yotan", 500.0, inp(false, false, false, false, false, true), 1)
	check(beam[2], "おかやまんのレーザーをガードできていない")
	check(beam[0].crushed == 0, "ビームを崩せてしまう")
	var proj := guard_then_press("yotan", "tokun", 500.0, inp(false, false, false, false, false, false, true), 1)
	check(proj[2], "よーたんの衝撃波をガードできていない")
	check(proj[0].crushed == 0, "飛び道具を崩せてしまう")
