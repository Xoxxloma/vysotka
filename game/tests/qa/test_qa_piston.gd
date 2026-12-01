## Acceptance, rules 7 (D-038): the brute's piston. From 3 to 7 m: a windup of
## 0.9 s, a strip of 1.6 x 7 m toward the hero, 20 damage and a push of 14 m/s to
## everybody in the strip, then the piston is jammed 1 s (D-041; 1.4 before) - the main window.
## Closer than 3 m: the circle. On the Bottom the piston hurts the brute's own too
## (rules 7.4, `enemy/friendly_fire` = 1).
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-6.0, 0.0, 2.0)
## psychosis/bonus_max 0: the hero takes the numbers of the rules exactly.
## brute/charge_length 0: a brute walking in from 7 m and more would charge first
## (rules 7, D-040); the charge has its own suite.
const EXACT := {&"psychosis/bonus_max": 0.0, &"brute/hp": 5000.0, &"creep/hp": 500.0, &"brute/charge_length": 0.0}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, EXACT.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## Waits for the brute to reach `wanted`; false after `limit` ticks.
func _until(brute: Brute, wanted: Brute.State, limit: int = 240) -> bool:
	for i in limit:
		if brute.state == wanted:
			return true
		await physics_frames(1)
	return brute.state == wanted


func _strip_drawn(brute: Brute) -> bool:
	var mesh := brute.telegraph.mesh
	return mesh != null and mesh.get_surface_count() > 0


func test_from_7_m_a_0_9_s_windup_20_and_14_mps_then_stuck_1_s() -> bool:
	await _setup(3101)
	var brute := spawn(&"brute", HERO + Vector3(9.0, 0.0, 0.0), true) as Brute
	check(await _until(brute, Brute.State.PISTON), "control: the brute winds up its piston")
	var started := clock.now
	var from_hero := flat_distance(brute.global_position, player.global_position)
	check(from_hero <= 7.05 and from_hero > 6.4, "§7 walking in, the brute winds up the piston from 7 m: %.2f m" % from_hero)
	check(_strip_drawn(brute), "§7.2 the windup shows its strip on the floor")
	var hp := player.health.hp
	var hits := player_hits.size()
	while brute.state == Brute.State.PISTON:
		await physics_frames(1)
	check_near(clock.now - started, 0.9, "§7 the windup lasts 0.9 s", 2.0 * TICK)
	check_eq(brute.state, Brute.State.JAMMED, "§7 after the blow the piston is jammed")
	var jammed := clock.now
	await physics_frames(2)
	check_near(hp - player.health.hp, 20.0, "§7 the hero in the strip takes 20", 0.001)
	check(player_hits.size() == hits + 1 and is_equal_approx(player_hits[hits].knockback, 14.0), "§7 and is pushed at 14 m/s")
	if player_hits.size() > hits:
		var along := flat(player_hits[hits].direction).normalized()
		check(along.dot(Vector3.LEFT) > 0.95, "§7 along the strip, away from the brute: %s" % along)
	check(not _strip_drawn(brute), "§7.2 the strip is gone once the blow has landed")
	while brute.state == Brute.State.JAMMED:
		await physics_frames(1)
	check_near(clock.now - jammed, 1.0, "§7.4 D-041: the rebar stuck 1 s (brute/piston_stuck, was piston_jam 1.4)", 2.0 * TICK)
	await finish()
	return true


## The boundaries: 3.3 m off the piston, 2.7 m the circle; at 7.5 m he walks.
func test_from_3_to_7_m_the_piston_closer_the_circle() -> bool:
	for row: Array in [[3.3, Brute.State.PISTON], [2.7, Brute.State.TELEGRAPH]]:
		await _setup(3102)
		var brute := spawn(&"brute", HERO + Vector3(float(row[0]), 0.0, 0.0), true) as Brute
		var seen := -1
		for i in 60:
			await physics_frames(1)
			if brute.state == Brute.State.PISTON or brute.state == Brute.State.TELEGRAPH:
				seen = brute.state
				break
		check_eq(seen, row[1], "§7 a brute %.1f m from the hero winds up %s" % [row[0], "the piston" if row[1] == Brute.State.PISTON else "the circle"])
		await finish()
	await _setup(3103)
	var far := spawn(&"brute", HERO + Vector3(7.5, 0.0, 0.0), true) as Brute
	var from := far.global_position
	await game_seconds(0.05)
	check_eq(far.state, Brute.State.CHASE, "§7 at 7.5 m the brute walks in")
	check(flat_distance(far.global_position, from) > 0.05, "§7 it walks toward the hero")
	await finish()
	return true


## The strip is laid toward where the hero stood when the windup began: stepping
## out of it saves him; whoever is in it - the brute's own too - takes 20 and 14.
func test_the_strip_is_1_6_by_7_m_and_hits_everybody_in_it() -> bool:
	await _setup(3104)
	var brute := spawn(&"brute", HERO + Vector3(5.0, 0.0, 0.0), true) as Brute
	check(await _until(brute, Brute.State.PISTON, 30), "control: the brute winds up its piston")
	var root := brute.global_position
	var way := flat(HERO - root).normalized()
	var side := way.cross(Vector3.UP).normalized()
	# Creeps, standing still, placed during the windup: along the strip, across it.
	var cases: Array[Array] = [
		[6.3, 0.4, true], [2.0, -0.4, true], [7.6, 0.0, false], [3.0, 1.5, false], [-1.2, 0.0, false],
	]
	var creeps: Array[Enemy] = []
	for row: Array in cases:
		var creep := spawn(&"creep", root + way * float(row[0]) + side * float(row[1]))
		creeps.append(creep)
	# The hero steps 2.5 m to the side, out of the strip.
	place_player(HERO + side * 2.5)
	var hp := player.health.hp
	var from: Array[Vector3] = []
	for creep in creeps:
		from.append(creep.global_position)
	while brute.state == Brute.State.PISTON:
		await physics_frames(1)
	await game_seconds(0.6)
	check_near(player.health.hp, hp, "§7 the strip stays where it was laid: the hero who stepped aside is not hit")
	for index in cases.size():
		var row: Array = cases[index]
		var creep := creeps[index]
		var label := "§7/§7.4 a creep %.1f m along the strip, %.1f m across" % [row[0], row[1]]
		if row[2]:
			check_near(damage_on(creep), 20.0, "%s takes 20" % label, 0.001)
			var moved := flat(creep.global_position - from[index])
			check_near(moved.length(), 14.0 * 14.0 / 60.0, "%s is pushed at 14 m/s (3.3 m)" % label, 0.3)
			check(moved.normalized().dot(way) > 0.9, "%s along the strip" % label)
		else:
			check(hits_on(creep).is_empty(), "%s is outside: untouched" % label)
	check(hits_on(brute).is_empty(), "§7 the brute does not hit itself")
	await finish()
	return true


## A stun in the windup drops the blow: the chain stuns (rules 4: 0.3 s) and
## modules stun the brute (rules 7).
func test_a_stun_in_the_windup_drops_the_piston() -> bool:
	await _setup(3105)
	var brute := spawn(&"brute", HERO + Vector3(4.0, 0.0, 0.0), true) as Brute
	check(await _until(brute, Brute.State.PISTON, 30), "control: the brute winds up its piston")
	await game_seconds(0.4)
	var hp := player.health.hp
	effects.cast(&"chain")
	await physics_frames(2)
	check(brute.is_stunned(), "control: the chain stunned the brute")
	check(brute.state != Brute.State.PISTON, "§7 the stun drops the windup")
	check(not _strip_drawn(brute), "§7.2 and its strip")
	# The blow was due 0.5 s after the chain; a new windup would take 0.3 + 0.9 s.
	await game_seconds(0.8)
	check_near(player.health.hp, hp, "§7 the dropped piston never lands")
	await finish()
	return true


## The friendly fire switched off (rules 7.4: up above, where the enemies are in
## step): the piston spares the brute's own.
func test_without_friendly_fire_the_piston_spares_its_own() -> bool:
	await _setup(3106, {&"enemy/friendly_fire": 0.0})
	var brute := spawn(&"brute", HERO + Vector3(5.0, 0.0, 0.0), true) as Brute
	check(await _until(brute, Brute.State.PISTON, 30), "control: the brute winds up its piston")
	var root := brute.global_position
	var creep := spawn(&"creep", root + flat(HERO - root).normalized() * 2.0)
	while brute.state == Brute.State.PISTON:
		await physics_frames(1)
	await game_seconds(0.3)
	check(hits_on(creep).is_empty(), "§7.4 with friendly fire 0 the creep in the strip is untouched")
	await finish()
	return true
