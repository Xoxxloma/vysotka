## Acceptance, rules §8яу.20 «Вечный двигатель» (task 60.8, 5436458a; the author: «думаю что у вечного
## двигателя должно быть что то типа урон всем кто попал под рывок + время восстановления рывка -50%»):
## the crossing held, at psychosis 60 and over his dash hurts every enemy his body passes through for 15
## (the hero's damage, `player/damage_scale`, as «Замыкание»), once a dash, no push, no stun; his dash
## comes back in half its time (0.6 -> 0.3 s, §1.2). At 59 none of it.
## The real game on the drum's loop (qa_fight51), the card taken as the card screen gives it
## (Upgrades.apply), the dash on the real keys (a move key and the dash).
extends "res://tests/qa/qa_fight51.gd"

const FROM := 60.0
const DAMAGE := 15.0
## §1.2: a dash's charge back in 0.6 s.
const RECHARGE := 0.6
const SCALE := 0.5


func _done() -> void:
	Upgrades.clear()
	await finish()


## Psychosis held at `total` for `seconds`.
func _hold(total: float, seconds: float) -> void:
	var until := clock.now + seconds
	while clock.now < until:
		drum.set_psychosis_total(total)
		await physics_frames(1)


## A dash along `way` on the keys at psychosis `total`; [began, the time its charge came back after
## the dash ended (-1: never in 2 s)].
func _dash(way: Vector3, total: float) -> Array:
	var before := player.get_dash_charges()
	var action := move_action(way)
	aim(way)
	hold(action)
	Input.action_press(&"dash")
	var until := clock.now + 0.3
	while not player.is_dashing() and clock.now < until:
		drum.set_psychosis_total(total)
		await physics_frames(1)
	Input.action_release(&"dash")
	var began := player.is_dashing()
	until = clock.now + 1.0
	while player.is_dashing() and clock.now < until:
		drum.set_psychosis_total(total)
		await physics_frames(1)
	release(action)
	var ended := clock.now
	var back := -1.0
	until = clock.now + 2.0
	while clock.now < until:
		drum.set_psychosis_total(total)
		await physics_frames(1)
		if player.get_dash_charges() >= before:
			back = clock.now - ended
			break
	return [began, back]


func _stage(run_seed: int, total: float) -> Array:
	await _setup(run_seed)
	Upgrades.apply({&"mania": 1})
	await _hold(total, 0.3)
	check(Tuning.f(&"psy/mania", 0.0) >= 0.5, "control: «Вечный двигатель» held")
	var way := _open_way(5.0, 90)
	check(way != Vector3.ZERO, "control: 5 m of open floor along a key's way")
	if way == Vector3.ZERO:
		return []
	var side := way.cross(Vector3.UP)
	var near := await _enemy(&"creep", _centre + way * 1.3)
	var far := await _enemy(&"creep", _centre + way * 2.6 + side * 0.25)
	var aside := await _enemy(&"creep", _centre + way * 1.5 + side * 3.0)
	place_player(_centre)
	await _hold(total, 0.8)
	return [way, near, far, aside]


func test_at_59_nothing() -> bool:
	var staged := await _stage(60801, FROM - 1.0)
	if staged.is_empty():
		await _done()
		return true
	var from := enemy_hits.size()
	var dash := await _dash(staged[0], FROM - 1.0)
	check(dash[0], "control: he dashed")
	check(flat(player.global_position - _centre).dot(staged[0]) > 2.8, "control: through both: %.2f m along" % flat(player.global_position - _centre).dot(staged[0]))
	for creep: Enemy in [staged[1], staged[2]]:
		check(hits_on(creep, from).is_empty(), "§8яу.20 at 59 the dash hurts nobody it passes through: %s" % [hits_on(creep, from)])
	check_near(float(dash[1]), RECHARGE, "§8яу.20 at 59 the dash comes back in 0.6 s as ever (§1.2)", 2.0 * TICK)
	await _done()
	return true


func test_at_60_each_passed_through_takes_15_once_and_the_dash_comes_back_twice_as_fast() -> bool:
	var staged := await _stage(60802, FROM)
	if staged.is_empty():
		await _done()
		return true
	var from := enemy_hits.size()
	var dash := await _dash(staged[0], FROM)
	check(dash[0], "control: he dashed")
	var want := DAMAGE * Tuning.f(&"player/damage_scale", 1.0)
	for creep: Enemy in [staged[1], staged[2]]:
		var hits := hits_on(creep, from)
		check_eq(hits.size(), 1, "§8яу.20 at 60 each one passed through is hurt once a dash")
		if hits.size() == 1:
			check_near(float(hits[0]["amount"]), want, "§8яу.20 for 15 (x the hero's damage scale %.2f)" % Tuning.f(&"player/damage_scale", 1.0), 0.01)
			check_near(float(hits[0]["knockback"]), 0.0, "§8яу.20 no push")
		check(not creep.is_stunned(), "§8яу.20 no stun")
	check(hits_on(staged[3], from).is_empty(), "§8яу.20 the one 3 m aside of his way is not hurt")
	check_near(float(dash[1]), RECHARGE * SCALE, "§8яу.20 at 60 the dash comes back in 0.3 s", 2.0 * TICK)
	# A second dash back through them: each hurt again, once.
	from = enemy_hits.size()
	var back := await _dash(-staged[0], FROM)
	check(back[0], "control: the dash back")
	for creep: Enemy in [staged[1], staged[2]]:
		check_eq(hits_on(creep, from).size(), 1, "§8яу.20 a new dash - a new blow to each it passes through")
	await _done()
	return true
