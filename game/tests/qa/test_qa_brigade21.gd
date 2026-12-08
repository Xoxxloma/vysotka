## Acceptance, rules 8u with the critic's 8u.13 (task 21, idea 5, D-062; game-developer2's
## f0dc0c3, 24319ea, 55bd096, 66ce128): the Brigade, the workshops' boss.
## 13: one action of the hero's takes from the one bar «Бригада» once - its most of the bodies
##     it touched; a new action takes again.
## 13 (changes 5): only a drum's shot (or a thrown enemy) stuns a worker; a strong blow only
##     pushes; two stunned at once tear the formation.
## 13 (changes 4): the plan +0.5 % a second, -5 % for every 150 of the bar taken.
## Mutations (the lead): the bar charged more than once an action; a strong blow (not the drum)
## stunning a worker; the plan not falling by 5 % a 150.
## The code by name: Brigade (group brigades: workers, health, plan, held, add_plan, torn),
## BrigadeWorker (hurtbox, stun, is_stunned, foreman); t2boss/brigade 1, boss2/intro 0.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name BrigadeWorker"
const AT_IT := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0,
	&"t2boss/brigade": 1.0, &"boss2/intro": 0.0, &"wave/spawn_telegraph": 0.0,
	&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0,
}
const PLAN_RATE := 0.5
const PLAN_CUT := 5.0
const PLAN_CUT_EVERY := 150.0


func _brigade() -> Node:
	for node in tree.get_nodes_in_group(&"brigades"):
		if main.is_ancestor_of(node):
			return node
	return null


## The Brigade's room of tier 2, the Brigade in; null without it.
func _to_it(run_seed: int) -> Node:
	MetaStore.reach_tier(2)
	await start_main(run_seed, AT_IT)
	no_hit_stop()
	player.health.invulnerable = true
	var brigade: Node = null
	var until := clock.now + 6.0
	while brigade == null and clock.now < until:
		await physics_frames(1)
		brigade = _brigade()
	if brigade != null:
		# Standing (its entrance's hold): its formation still, its plan waiting.
		brigade.set(&"held", true)
		await physics_frames(3)
	return brigade


func _workers(brigade: Node) -> Array:
	var out: Array = []
	for worker: Variant in brigade.get(&"workers"):
		if is_instance_valid(worker) and not bool((worker as Node).get(&"foreman")):
			out.append(worker)
	return out


func _bar(brigade: Node) -> float:
	return (brigade.get(&"health") as Health).hp


static func _blow(amount: float, kind: StringName, source: Node3D) -> HitInfo:
	return HitInfo.make(amount, kind, source)


## 13: one action on two workers takes once (its most), not twice; a later one takes again (M1).
func test_one_action_takes_from_the_bar_once() -> bool:
	if not awaits_text(MARK, "rules 8u.13: the bar once an action"):
		return true
	var brigade := await _to_it(21801)
	check(brigade != null, "control: the Brigade in its room")
	if brigade == null:
		await finish()
		return true
	var workers := _workers(brigade)
	check(workers.size() >= 2, "control: its workers: %d" % workers.size())
	var a: Node = workers[0]
	var b: Node = workers[1]
	var bar := _bar(brigade)
	(a.get(&"hurtbox") as Hurtbox).take_hit(_blow(40.0, HitInfo.KIND_MELEE, player))
	await physics_frames(3)
	var alone := bar - _bar(brigade)
	check(alone > 0.0, "control: a blow on a worker takes from the bar: %.1f" % alone)
	bar = _bar(brigade)
	# One action: the same blow on two of them in one physics frame.
	(a.get(&"hurtbox") as Hurtbox).take_hit(_blow(40.0, HitInfo.KIND_MELEE, player))
	(b.get(&"hurtbox") as Hurtbox).take_hit(_blow(40.0, HitInfo.KIND_MELEE, player))
	await physics_frames(3)
	var both := bar - _bar(brigade)
	check_near(both, alone, "§8у.13 (M1) one action on two workers takes once, its most: %.1f (one alone %.1f)" % [both, alone], 0.01)
	bar = _bar(brigade)
	(b.get(&"hurtbox") as Hurtbox).take_hit(_blow(40.0, HitInfo.KIND_MELEE, player))
	await physics_frames(3)
	check_near(bar - _bar(brigade), alone, "§8у.13 a new action takes again", 0.01)
	await finish()
	return true


## 13: a strong blow pushes a worker, it does not stun it; a drum's shot does; two stunned at
## once tear the formation (M2).
func test_only_the_drum_stuns_a_worker() -> bool:
	if not awaits_text(MARK, "rules 8u.13: the stun"):
		return true
	var brigade := await _to_it(21802)
	check(brigade != null, "control: the Brigade in its room")
	if brigade == null:
		await finish()
		return true
	var workers := _workers(brigade)
	var a: Node = workers[0]
	var b: Node = workers[1]
	# A blow of the fists' (a strong one's kind), then the stun a blow would put on it.
	(a.get(&"hurtbox") as Hurtbox).take_hit(_blow(10.0, HitInfo.KIND_MELEE, player))
	a.call(&"stun", 1.5)
	await physics_frames(2)
	check(not bool(a.call(&"is_stunned")), "§8у.13 (M2) a strong blow does not stun a worker")
	# The drum's shot does - while a formation runs (a break has nothing to tear).
	brigade.set(&"held", false)
	var until := clock.now + 12.0
	while clock.now < until and not (bool(brigade.get(&"running")) and int(brigade.get(&"form")) != 0):
		await physics_frames(1)
	check(bool(brigade.get(&"running")), "control: a formation runs: %d" % int(brigade.get(&"form")))
	var torn := int(brigade.get(&"torn"))
	for worker: Node in [a, b]:
		(worker.get(&"hurtbox") as Hurtbox).take_hit(_blow(10.0, HitInfo.KIND_DRUM, player))
		worker.call(&"stun", 1.5)
	await physics_frames(3)
	check(bool(a.call(&"is_stunned")) and bool(b.call(&"is_stunned")), "§8у.13 a drum's shot stuns a worker")
	check(int(brigade.get(&"torn")) > torn, "§8у.5 two stunned at once tear the formation: %d" % int(brigade.get(&"torn")))
	await finish()
	return true


## 14 (9fcc359; game-developer2's d84e9e7): the ring at its hold squeezes - a hero standing
## still in its middle loses health once, by the chain (M7 of the batch of 7-8).
func test_the_ring_squeezes_a_hero_standing_in_its_middle() -> bool:
	if not awaits_text("signal squeezed", "rules 8u.14: the ring's squeeze"):
		return true
	var brigade := await _to_it(21804)
	check(brigade != null, "control: the Brigade in its room")
	if brigade == null:
		await finish()
		return true
	player.health.invulnerable = false
	player.set_casing(0)
	var squeezes := [0]
	var squeezed_at := [-1.0]
	brigade.connect(&"squeezed", _on_squeezed.bind(squeezes, squeezed_at))
	# The ring next (Form.RING), the hero still where he stands.
	brigade.set(&"next_override", 2)
	brigade.set(&"held", false)
	var hits_at: Array[float] = []
	var seen := player_hits.size()
	var until := clock.now + 20.0
	while (squeezes[0] == 0 or clock.now < squeezed_at[0] + 0.5) and clock.now < until:
		await physics_frames(1)
		for i in range(seen, player_hits.size()):
			if player_hits[i].tag == &"brigade_chain":
				hits_at.append(clock.now)
		seen = player_hits.size()
	check(squeezes[0] >= 1, "control: the ring closed and held (squeezed)")
	var before := 0
	var at_it := 0
	var after := 0
	for t in hits_at:
		if t < squeezed_at[0] - 0.05:
			before += 1
		elif t <= squeezed_at[0] + 0.05:
			at_it += 1
		else:
			after += 1
	check_eq(before, 0, "§8у.14 standing still in the closing ring's middle: no chain before its squeeze (%s, squeeze at %.2f)" % [hits_at, squeezed_at[0]])
	check_eq(at_it, 1, "§8у.14 (M7) a hero standing still in the ring's middle: the squeeze strikes him")
	# The lead's «loses health once»: its push must not carry him into the chain's bite as well.
	check_eq(at_it + after, 1, "§8у.14 he loses health once - no chain's bite after the squeeze's push: %s, squeeze at %.2f" % [hits_at, squeezed_at[0]])
	await finish()
	return true


func _on_squeezed(count: Array, first_at: Array) -> void:
	count[0] = int(count[0]) + 1
	if float(first_at[0]) < 0.0:
		first_at[0] = clock.now


## 13: the plan -5 % for every 150 of the bar taken; +0.5 % a second (M3).
func test_the_plan_falls_by_5_a_150() -> bool:
	if not awaits_text(MARK, "rules 8u.13: the plan"):
		return true
	var brigade := await _to_it(21803)
	check(brigade != null, "control: the Brigade in its room")
	if brigade == null:
		await finish()
		return true
	brigade.call(&"add_plan", 30.0)
	await physics_frames(1)
	var plan := float(brigade.get(&"plan"))
	var bar := _bar(brigade)
	var workers := _workers(brigade)
	# Separate actions, one a frame apart each, till 300 or more of the bar is taken.
	var i := 0
	while bar - _bar(brigade) < 2.0 * PLAN_CUT_EVERY and i < 40:
		(workers[i % workers.size()].get(&"hurtbox") as Hurtbox).take_hit(_blow(30.0, HitInfo.KIND_MELEE, player))
		await physics_frames(2)
		i += 1
	var taken := bar - _bar(brigade)
	var cuts := floorf(taken / PLAN_CUT_EVERY)
	check(cuts >= 2.0, "control: the bar taken: %.0f" % taken)
	check_near(float(brigade.get(&"plan")), plan - PLAN_CUT * cuts, "§8у.13 (M3) the plan -5 %% for every 150 taken (%.0f taken)" % taken, 0.01)
	# Its rate: +0.5 % a second while it runs (the hero not hit). §8ял.8 (game-developer2): the hero 6 m and
	# more off its workers draws their billets - none thrown here (t2boss/throw_from out of reach).
	knob(&"t2boss/throw_from", 1000.0)
	brigade.set(&"held", false)
	place_player(arena.to_global(Vector3(0.0, 0.0, 7.0)))
	var hits := player_hits.size()
	var from := float(brigade.get(&"plan"))
	await game_seconds(4.0)
	if player_hits.size() == hits:
		check_near(float(brigade.get(&"plan")) - from, PLAN_RATE * 4.0, "§8у.13 the plan +0.5 %% a second", 0.2)
	else:
		print("NOTE §8у.13 the plan's rate not measured: the hero hit %d times" % (player_hits.size() - hits))
	unknob(&"t2boss/throw_from")
	await finish()
	return true
