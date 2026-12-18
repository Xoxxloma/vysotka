## Acceptance, rules 7 «Громила задания 60», p. 2 and 6 (task 60.1-60.2, 5f3718a3; the author on build
## task-59: «громилы на первом уровне нерабочие, разгон очень долгий»; «скорее всего френдли файер их
## можно убрать»): the brute's charge across the room on the loader's numbers. From 6 to 11 m with a
## clear line, no more often than once in 2.5 s from the end of the last run, the brute hunches for
## 0.7 s (79.2; was 1); its path follows the hero the first 0.4 s (was 0.7) and stands still after (a step aside gets away);
## it runs 14 m/s for 10 m. Through the hero: 20 and a push of 10 m/s (R-28: he is not knocked down);
## into a wall or a column it is stunned 1.75 s; its own on the way it never hurts (p. 6). A module
## stuns it. Before task 60 (D-040): from beyond 7 m, once in 6 s from its start, at where the hero
## stood when it began, 12 m/s for 14 m, its own knocked down too - those checks are gone with it.
## The lane: z 0.75 of room 1·1, free between the blocks. The brute at the size the acceptance
## before measured (qa_base LEGACY_14: x1); his size has test_qa_brute14.
extends "res://tests/qa/qa_base.gd"

const LANE := 0.75
const EXACT := {&"psychosis/bonus_max": 0.0, &"brute/hp": 5000.0, &"creep/hp": 500.0, &"brute/damage": 0.0, &"env/count_max": 0.0}
## «Громила задания 60», p. 2.
const FROM := 6.0
const UP_TO := 11.0
const EVERY := 2.5
## Task 79.2 (the author: «их разбег слишком долго»): the hunch 0.7 s (was 1), its aim 0.4 s (was 0.7).
const WINDUP := 0.7
const AIM := 0.4
const SPEED := 14.0
const LENGTH := 10.0
const DAMAGE := 20.0
const PUSH := 10.0
const STUN := 1.75


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, EXACT.merged(knobs, true))
	no_hit_stop()
	await stage()
	await physics_frames(2)


func _until(brute: Brute, wanted: Brute.State, limit: float) -> bool:
	var until := clock.now + limit
	while clock.now < until and brute.state != wanted:
		await physics_frames(1)
	return brute.state == wanted


## The way its charge's path (the red strip on the floor) points now.
static func _aimed(brute: Brute) -> Vector3:
	var outline := brute.charge_outline()
	if outline.size() < 4:
		return Vector3.ZERO
	var from := (outline[0] + outline[1]) * 0.5
	var to := (outline[2] + outline[3]) * 0.5
	return flat(to - from).normalized()


static func _degrees(a: Vector3, b: Vector3) -> float:
	return rad_to_deg(flat(a).angle_to(flat(b)))


## A 1 s windup, then 14 m/s for 10 m along its path as it stood at the end of its aim: the hero
## who steps aside after the aim has stopped is not hit.
func test_a_1_s_hunch_then_14_mps_for_10_m_along_its_aim() -> bool:
	await _setup(4201)
	place_player(Vector3(0.0, 0.0, LANE))
	var brute := spawn(&"brute", Vector3(9.0, 0.0, LANE), true) as Brute
	check(await _until(brute, Brute.State.CHARGE_WINDUP, 2.0), "§7/60 p. 2: 9 m off, the brute hunches for a charge")
	var began := clock.now
	var from := brute.global_position
	var stood := player.global_position
	check(not brute.charge_outline().is_empty(), "§7 its path shows on the floor")
	# Past its aim (0.4 s, 79.2) the hero steps aside: the charge goes where the path stood.
	await game_seconds(AIM + 0.1)
	place_player(stood + Vector3(0.0, 0.0, 3.5))
	var hp := player.health.hp
	check(await _until(brute, Brute.State.CHARGE, 2.0), "control: it charges")
	check_near(clock.now - began, WINDUP, "§7/60 p. 2 (79.2): after a hunch of 0.7 s", 2.0 * TICK)
	await game_seconds(0.1)
	var a := brute.global_position
	await game_seconds(0.25)
	check_near(flat_distance(brute.global_position, a) / 0.25, SPEED, "§7/60 p. 2: it runs 14 m/s (was 12)", 0.6)
	# Its own limit (10 m at 14 m/s is 0.71 s): a charge that never ends fails here.
	var charge_until := clock.now + 3.0
	while brute.state == Brute.State.CHARGE and clock.now < charge_until:
		place_player(stood + Vector3(0.0, 0.0, 3.5))
		await physics_frames(1)
	check(brute.state != Brute.State.CHARGE, "§7 the charge ends within 3 s")
	var run := flat(brute.global_position - from)
	check_near(run.length(), LENGTH, "§7/60 p. 2: for 10 m (was 14)", 0.6)
	check(run.normalized().dot(flat(stood - from).normalized()) > 0.99, "§7/60 p. 2: straight along its path as its aim stopped")
	check_near(player.health.hp, hp, "§7/60 p. 2: the hero who stepped aside after the aim stopped is not hit")
	await finish()
	return true


## Its path follows the hero the first 0.4 s (79.2) of the windup (he walks across its line at 2 m/s), then
## stands still while he walks on; the run goes along the path as it stood.
func test_its_aim_follows_him_0_7_s_then_stands() -> bool:
	await _setup(4207)
	place_player(Vector3(0.0, 0.0, LANE))
	var brute := spawn(&"brute", Vector3(9.0, 0.0, LANE), true) as Brute
	# Across the lane: whichever side has open floor for him (2 m).
	var side := Vector3.BACK
	for way: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
		var end := arena.to_local(Vector3(0.0, 0.0, LANE) + way * 2.2)
		if arena.layout.is_free(Vector2(end.x, end.z), 0.5):
			side = way
			break
	check(await _until(brute, Brute.State.CHARGE_WINDUP, 2.0), "control: the brute hunches")
	var began := clock.now
	var from := brute.global_position
	var rows: Array[Array] = []
	while brute.state == Brute.State.CHARGE_WINDUP and clock.now - began < 2.0:
		var t := clock.now - began
		place_player(Vector3(0.0, 0.0, LANE) + side * 2.0 * t)
		await physics_frames(1)
		if brute.state == Brute.State.CHARGE_WINDUP:
			rows.append([clock.now - began, _aimed(brute), flat(player.global_position - brute.global_position).normalized()])
	var following := rows.filter(func(r: Array) -> bool: return float(r[0]) > 0.1 and float(r[0]) < AIM - 2.0 * TICK)
	var still := rows.filter(func(r: Array) -> bool: return float(r[0]) > AIM + 2.0 * TICK)
	# Task 79.2: 0.1-0.4 s following (~16 ticks), 0.4-0.7 s still (~15).
	check(following.size() >= 12 and still.size() >= 10, "control: the windup seen: %d ticks following, %d still" % [following.size(), still.size()])
	var worst := 0.0
	for r: Array in following:
		worst = maxf(worst, _degrees(r[1], r[2]))
	check(worst < 1.5, "§7/60 p. 2: the first 0.4 s (79.2) its path follows him: at most %.2f° off him" % worst)
	if still.is_empty():
		await finish()
		return true
	var frozen: Vector3 = still[0][1]
	var moved := 0.0
	for r: Array in still:
		moved = maxf(moved, _degrees(r[1], frozen))
	check(moved < 0.3, "§7/60 p. 2: after 0.7 s it stands still: it turned %.2f° more" % moved)
	var off := _degrees(still[-1][1], still[-1][2])
	check(off > 2.0, "control: the hero walked on off its path: %.2f° by the windup's end" % off)
	check(await _until(brute, Brute.State.CHARGE, 1.0), "control: it charges")
	await game_seconds(0.3)
	var run := flat(brute.global_position - from)
	check(_degrees(run, frozen) < 1.0, "§7/60 p. 2: it runs along its path as it stood: %.2f° off it" % _degrees(run, frozen))
	await finish()
	return true


## On its way: the hero takes 20 and a push of 10 m/s and stays up (R-28); a creep on its way - its
## own - is not hit, not knocked down (p. 6, task 60.2), with the friendly fire of §7.4 on.
func test_through_him_20_and_a_push_its_own_untouched() -> bool:
	await _setup(4202)
	check(Tuning.f(&"enemy/friendly_fire", -1.0) > 0.0, "control: §7.4 the friendly fire on (the Bottom)")
	place_player(Vector3(0.0, 0.0, LANE))
	var brute := spawn(&"brute", Vector3(9.0, 0.0, LANE), true) as Brute
	check(await _until(brute, Brute.State.CHARGE_WINDUP, 2.0), "control: the brute hunches")
	var creep := spawn(&"creep", Vector3(5.0, 0.0, LANE + 0.3))
	var creep_at := creep.global_position
	var hp := player.health.hp
	var hero_hits := player_hits.size()
	check(await _until(brute, Brute.State.CHARGE, 2.0), "control: it charges")
	var until := clock.now + 2.0
	var passed := false
	while clock.now < until and brute.state == Brute.State.CHARGE:
		await physics_frames(1)
		passed = passed or brute.global_position.x < creep_at.x - 1.0
	check(passed, "control: it ran past the creep: x %.2f" % brute.global_position.x)
	check(hits_on(creep).is_empty(), "§7/60 p. 6: its own on its way is not hit: %s" % [hits_on(creep)])
	check(not creep.is_stunned(), "§7/60 p. 6: nor knocked down")
	check_near(hp - player.health.hp, DAMAGE, "§7 the hero on its way takes 20", 0.001)
	check(not player.is_stunned(), "§7 (R-28, 901096d) the hero is not knocked down")
	check(player_hits.size() > hero_hits, "control: the hero's hit counted")
	if player_hits.size() > hero_hits:
		check_near(player_hits[hero_hits].knockback, PUSH, "§7 and a push of 10 m/s")
	await finish()
	return true


## Into a wall: stunned 1.75 s. The hero 7 m off by the west wall steps aside; the brute runs its
## 10 m into the wall (x -12).
func test_into_a_wall_it_is_stunned_1_75_s() -> bool:
	await _setup(4203)
	place_player(Vector3(-9.5, 0.0, LANE))
	var brute := spawn(&"brute", Vector3(-2.5, 0.0, LANE), true) as Brute
	check(await _until(brute, Brute.State.CHARGE_WINDUP, 2.0), "control: the brute hunches")
	await game_seconds(AIM + 0.1)
	place_player(Vector3(-9.5, 0.0, LANE + 4.0))
	check(await _until(brute, Brute.State.CHARGE, 2.0), "control: it charges")
	var until := clock.now + 2.0
	while clock.now < until and brute.state == Brute.State.CHARGE:
		await physics_frames(1)
	var crashed := clock.now
	check(brute.global_position.x < -10.5, "control: it ran into the west wall: x %.2f" % brute.global_position.x)
	check(brute.is_stunned(), "§7 into the wall, it is stunned")
	while brute.is_stunned() and clock.now - crashed < 3.0:
		await physics_frames(1)
	check_near(clock.now - crashed, STUN, "§7 for 1.75 s", 3.0 * TICK)
	await finish()
	return true


## No more often than once in 2.5 s from the end of its last run (and not held to 6 s from its
## start any more); from 6 to 11 m: at 6.5 and 10.5 m it charges, at 5.5 and 11.5 m not.
func test_once_in_2_5_s_after_its_run_from_6_to_11_m() -> bool:
	await _setup(4204)
	place_player(Vector3(0.0, 0.0, LANE))
	var brute := spawn(&"brute", Vector3(9.0, 0.0, LANE), true) as Brute
	check(await _until(brute, Brute.State.CHARGE_WINDUP, 2.0), "control: the first charge")
	var first := clock.now
	check(await _until(brute, Brute.State.CHARGE, 2.0), "control: it runs")
	place_player(Vector3(0.0, 0.0, LANE + 4.0))
	var until := clock.now + 2.0
	while clock.now < until and brute.state == Brute.State.CHARGE:
		await physics_frames(1)
	var ended := clock.now
	var second := -1.0
	until = clock.now + 8.0
	while clock.now < until:
		# The hero keeps 9 m off along the lane, the way clear.
		var at := brute.global_position + Vector3(9.0 if brute.global_position.x < 0.0 else -9.0, 0.0, 0.0)
		place_player(Vector3(at.x, 0.0, LANE))
		await physics_frames(1)
		if brute.state == Brute.State.CHARGE_WINDUP:
			second = clock.now
			break
	check(second > 0.0, "control: a second charge comes")
	check(second - ended >= EVERY - TICK, "§7/60 p. 2: no more often than once in 2.5 s from the run's end: the next %.2f s after it" % (second - ended))
	check(second - first < 6.0, "§7/60 p. 2: the old 6 s from its start gone: the next %.2f s after the first began" % (second - first))
	await finish()
	# Standing (it cannot walk), the piston off: does it hunch from this far?
	for row: Array in [[5.5, false], [6.5, true], [10.5, true], [11.5, false]]:
		await _setup(4205, {&"brute/piston_range_max": 0.0, &"brute/speed": 0.0})
		place_player(Vector3(-6.0, 0.0, LANE))
		var standing := spawn(&"brute", Vector3(-6.0 + float(row[0]), 0.0, LANE), true) as Brute
		var charged := false
		for i in 90:
			place_player(Vector3(-6.0, 0.0, LANE))
			await physics_frames(1)
			charged = charged or standing.state == Brute.State.CHARGE_WINDUP
		check_eq(charged, bool(row[1]), "§7/60 p. 2: %.1f m off: %s" % [row[0], "a charge" if row[1] else "no charge"])
		await finish()
	return true


## A module stuns it: the hunch is dropped, no charge follows.
func test_a_module_drops_the_charge() -> bool:
	await _setup(4206)
	place_player(Vector3(0.0, 0.0, LANE))
	var brute := spawn(&"brute", Vector3(10.0, 0.0, LANE), true) as Brute
	check(await _until(brute, Brute.State.CHARGE_WINDUP, 2.0), "control: the brute hunches")
	# Into the chain's reach (7 m) and stun it.
	place_player(brute.global_position + Vector3(-5.0, 0.0, 0.0))
	await physics_frames(1)
	effects.cast(&"chain")
	await physics_frames(1)
	check(brute.is_stunned(), "control: the chain stunned it")
	var charged := false
	for i in 60:
		await physics_frames(1)
		if brute.state == Brute.State.CHARGE:
			charged = true
	check(not charged, "§7 the stun drops the charge")
	await finish()
	return true
