## Acceptance, rules section 2.1-2.4: the series of punches.
extends "res://tests/qa/qa_base.gd"

## The hero stands here and aims along +X; the floor ahead is open in the grey room (open_room).
const HERO := Vector3(-3.0, 0.0, 2.0)
## Section 5.2: the starting drum gives psychosis 9.
const START_PSYCHOSIS := 9.0


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	# The grey room (open_room): the scene measured on its floor, its block and its shaft.
	await open_room()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## A point `distance` m from the hero, `degrees` off the aim (+X), on the floor.
static func _ahead(distance: float, degrees: float) -> Vector3:
	return HERO + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


## Taps the punch and waits until the blow has landed (or not).
func _punch() -> void:
	await tap(&"punch")
	await physics_frames(6)


func test_series_deals_10_10_15_with_the_psychosis_bonus() -> bool:
	await _setup(1201)
	var bag := without_armour(spawn(&"brute", _ahead(1.5, 0.0)))
	await physics_frames(2)
	var scale := 1.0  # §8в.12: no bonus of psychosis.
	var wanted: Array[float] = [10.0 * scale, 10.0 * scale, 15.0 * scale, 10.0 * scale]
	var tags: Array[StringName] = [&"", &"", Fists.FINISHER_TAG, &""]
	for i in 3:
		await _punch()
		await game_seconds(0.3)
	# After the third punch the series starts over (0.45 s later).
	await game_seconds(0.3)
	await _punch()
	var hits := hits_on(bag)
	check_eq(hits.size(), 4, "§2.1 four punches land")
	for i in mini(hits.size(), 4):
		check_near(hits[i]["amount"], wanted[i], "§2.1/§1.5 punch %d deals %s x (1 + bonus of psychosis 9)" % [i + 1, [10, 10, 15, 10][i]], 0.01)
		check_eq(hits[i]["kind"], HitInfo.KIND_MELEE, "§2.1 punch %d is a melee hit" % (i + 1))
		check_eq(hits[i]["tag"], tags[i], "§2.1 punch %d: only the third is the finisher" % (i + 1))
		check_near(hits[i]["knockback"], [3.0, 3.0, 12.0, 3.0][i], "§2.2 punch %d pushes at %s m/s" % [i + 1, [3, 3, 12, 3][i]])
	await finish()
	return true


func test_series_without_the_drum_is_exactly_10_10_15() -> bool:
	# Section 3.8: no drum, no psychosis, no bonus.
	await _setup(1202, {&"drum/enabled": 0.0})
	var bag := without_armour(spawn(&"brute", _ahead(1.5, 0.0)))
	await physics_frames(2)
	for i in 3:
		await _punch()
		await game_seconds(0.3)
	var hits := hits_on(bag)
	check_eq(hits.size(), 3, "§2.1 three punches land")
	for i in mini(hits.size(), 3):
		check_near(hits[i]["amount"], [10.0, 10.0, 15.0][i], "§2.1/§3.8 punch %d deals exactly %s" % [i + 1, [10, 10, 15][i]], 0.0001)
	check_near(hp_of(bag), 120.0 - 35.0, "§2.1 the brute has lost 35 of 120")
	await finish()
	return true


func test_first_punches_push_3_mps_the_third_sends_a_creep_2_4_m() -> bool:
	# The creep must live through the series: its health is raised for this test only.
	await _setup(1203, {&"creep/hp": 500.0})
	var creep := spawn(&"creep", _ahead(1.5, 0.0))
	await physics_frames(2)
	var slides: Array[float] = []
	for i in 3:
		var before := creep.global_position
		await _punch()
		# The next punch must come within 0.6 s; a 3 m/s push is over in 0.1 s,
		# a 12 m/s one in 0.4 s.
		await game_seconds(0.25 if i < 2 else 0.6)
		slides.append(flat_distance(creep.global_position, before))
	check_eq(hits_on(creep).size(), 3, "§2.1 the series lands three times")
	check_eq(hits_on(creep)[2]["tag"] if hits_on(creep).size() == 3 else &"", Fists.FINISHER_TAG, "control: the third punch is the finisher")
	# v^2 / (2 * friction): 3 m/s slides 0.15 m, 12 m/s about 2.4 m.
	check_near(slides[0], 0.15, "§2.2 the first punch pushes slightly (3 m/s, 0.15 m)", 0.06)
	check_near(slides[1], 0.15, "§2.2 the second punch pushes slightly (3 m/s, 0.15 m)", 0.06)
	check_near(slides[2], 2.4, "§2.2 the third punch throws a creep back about 2.4 m", 0.2)
	await finish()
	return true


func test_brute_is_pushed_four_times_weaker() -> bool:
	await _setup(1204)
	var brute := spawn(&"brute", _ahead(1.6, 0.0))
	await physics_frames(2)
	for i in 2:
		await _punch()
		await game_seconds(0.3)
	var before := brute.global_position
	await _punch()
	await game_seconds(0.5)
	# 12 m/s / 4 = 3 m/s: 3^2 / 60 = 0.15 m.
	check_near(flat_distance(brute.global_position, before), 0.15, "§7/§2.14 a finisher pushes the brute 3 m/s (0.15 m)", 0.06)
	await finish()
	return true


func test_series_keeps_0_28_s_between_punches_0_6_s_window_0_45_s_pause() -> bool:
	# The bag must outlive some twenty punches: its health is raised for this test only.
	await _setup(1205, {&"brute/hp": 5000.0})
	var bag := without_armour(spawn(&"brute", _ahead(1.5, 0.0)))
	await physics_frames(2)
	# The key hammered every other tick for 3 s.
	var start_hits := enemy_hits.size()
	var end := clock.now + 3.0
	var tick := 0
	while clock.now < end:
		if tick % 2 == 0:
			Input.action_press(&"punch")
		else:
			Input.action_release(&"punch")
		tick += 1
		await physics_frames(1)
	release(&"punch")
	await physics_frames(8)
	var hits := hits_on(bag, start_hits)
	check(hits.size() >= 6, "§2.3 the hammered key throws punch after punch: %d" % hits.size())
	for i in range(1, hits.size()):
		var gap: float = hits[i]["t"] - hits[i - 1]["t"]
		var after_finisher: bool = hits[i - 1]["tag"] == Fists.FINISHER_TAG
		var least := 0.45 if after_finisher else 0.28
		check(gap >= least - TICK, "§2.3 punch %d comes %.3f s after the last (at least %s)" % [i + 1, gap, least])
		check(gap <= least + 3.0 * TICK, "§2.3 a hammered key punches as soon as allowed: %.3f s (%s)" % [gap, least])
		check_eq(hits[i]["tag"], Fists.FINISHER_TAG if i % 3 == 2 else &"", "§2.3 punch %d of a non-stop series is %s" % [i + 1, "the finisher" if i % 3 == 2 else "an ordinary one"])

	# The window: the next press within 0.6 s goes on with the series.
	await game_seconds(1.0)
	var from := enemy_hits.size()
	var swing_from := swings.size()
	await _punches_at([0.0, 0.55, 1.1])
	var windowed := hits_on(bag, from)
	check_eq(windowed.size(), 3, "§2.3 three punches 0.55 s apart land")
	_check_gaps(swing_from, 0.55)
	if windowed.size() == 3:
		check_eq(windowed[2]["tag"], Fists.FINISHER_TAG, "§2.3 punches 0.55 s apart stay one series: the third is the finisher")

	# Past the window the series starts over.
	await game_seconds(1.0)
	from = enemy_hits.size()
	swing_from = swings.size()
	await _punches_at([0.0, 0.7, 1.1, 1.5])
	var restarted := hits_on(bag, from)
	check_eq(restarted.size(), 4, "§2.3 four punches land")
	if restarted.size() == 4:
		check_eq(restarted[2]["tag"], &"", "§2.3 a press 0.7 s after a punch starts the series over: the next but one is no finisher")
		check_eq(restarted[3]["tag"], Fists.FINISHER_TAG, "§2.3 the new series ends with its own third punch")
	await finish()
	return true


## Presses the punch at these game times from now and waits for the last blow.
func _punches_at(times: Array[float]) -> void:
	var zero := clock.now
	for at in times:
		while clock.now < zero + at - 0.0001:
			await physics_frames(1)
		await tap(&"punch")
	await physics_frames(6)


## The punches thrown since `from` came `gap` s apart (the press timing is right).
func _check_gaps(from: int, gap: float) -> void:
	for i in range(from + 1, swings.size()):
		check_near(swings[i] - swings[i - 1], gap, "control: punches thrown %.2f s apart" % gap, 2.0 * TICK)


func test_arc_is_110_deg_and_reach_2_2_m() -> bool:
	await _setup(1206)
	var probe := without_armour(spawn(&"brute", _ahead(1.5, 0.0)))
	await physics_frames(2)
	# Distance to the centre of the target, degrees off the aim, expected hit.
	var cases: Array[Array] = [
		[1.0, 0.0, true], [2.1, 0.0, true], [2.1, 50.0, true], [2.1, -50.0, true],
		[1.5, 60.0, false], [1.5, -60.0, false], [1.5, 120.0, false], [1.5, 180.0, false],
	]
	for row: Array in cases:
		probe.global_position = _ahead(row[0], row[1])
		probe.clear_knockback()
		await physics_frames(2)
		var from := enemy_hits.size()
		await _punch()
		var landed := not hits_on(probe, from).is_empty()
		check_eq(landed, row[2], "§2.1 a target %.1f m away %+.0f deg off the aim is %s" % [row[0], row[1], "hit" if row[2] else "missed"])
		await game_seconds(0.5)
	await finish()
	return true


func test_reach_is_measured_to_the_body_not_the_centre() -> bool:
	# Rules 2.1 (question R-1 of the first pass, decided): the punch reaches a
	# target whose body is within 2.2 m, not its centre. A creep (radius 0.4) is
	# hit with its centre 2.5 m away, missed at 2.7 m; the grab measures to the centre.
	await _setup(1207)
	var creep := spawn(&"creep", _ahead(2.5, 0.0))
	await physics_frames(2)
	await _punch()
	check(not hits_on(creep).is_empty(), "§2.1 a creep 2.5 m away (body edge 2.1 m) is reached by the punch")
	await game_seconds(0.6)
	creep.global_position = _ahead(2.7, 0.0)
	creep.clear_knockback()
	await physics_frames(2)
	var from := enemy_hits.size()
	await _punch()
	check(hits_on(creep, from).is_empty(), "§2.1 a creep 2.7 m away (body edge 2.3 m) is out of reach")
	await finish()
	return true


func test_punch_breaks_a_creep_windup_and_stuns_it_0_3_s() -> bool:
	await _setup(1208)
	var creep := spawn(&"creep", _ahead(4.0, 0.0), true)
	var waited := 0
	while creep.state != Creep.State.WINDUP and waited < 180:
		aim_at(creep.global_position)
		await physics_frames(1)
		waited += 1
	check_eq(creep.state, Creep.State.WINDUP, "control: the creep winds up its attack")
	# It winds up 3.5 m away (rules 7, D-036): the hero steps in, inside its zone.
	var toward := flat(player.global_position - creep.global_position).normalized()
	place_player(creep.global_position + toward * 1.5)
	var hp := player.health.hp
	aim_at(creep.global_position)
	await tap(&"punch")
	var hit_at := -1.0
	for i in 10:
		await physics_frames(1)
		if not hits_on(creep).is_empty():
			hit_at = hits_on(creep)[0]["t"]
			break
	check(hit_at >= 0.0, "§2.4 the punch lands during the windup")
	check(creep.state != Creep.State.WINDUP and creep.state != Creep.State.LUNGE, "§2.4 the punch breaks the creep's attack")
	check(creep.is_stunned(), "§2.4/§7 the creep is stunned")
	var stunned_until := clock.now
	while creep.is_stunned() and clock.now - hit_at < 1.0:
		await physics_frames(1)
		stunned_until = clock.now
	check_near(stunned_until - hit_at, 0.3, "§7 the stagger lasts 0.3 s", 2.0 * TICK)
	await game_seconds(0.1)
	check_near(player.health.hp, hp, "§2.4 the broken attack never lands")
	await finish()
	return true


func test_punch_does_not_reach_through_a_wall() -> bool:
	# The grey room (open_room) has a block at x 5..7, z -2.5..-0.5: the hero west of it, the creep
	# north of it, 1.45 m apart, the corner of the block between them.
	await start_main(1209)
	no_hit_stop()
	await stage()
	await open_room()
	place_player(Vector3(4.55, 0.0, -2.0))
	var creep := spawn(&"creep", Vector3(5.6, 0.0, -3.0))
	await physics_frames(2)
	aim_at(creep.global_position)
	await physics_frames(1)
	await _punch()
	check(hits_on(creep).is_empty(), "§2.4 the punch does not reach through the corner of a block")
	check_near(hp_of(creep), 30.0, "§2.4 the creep behind the wall keeps its health")
	# Control: the same distance with nothing in between.
	await game_seconds(0.6)
	creep.global_position = Vector3(3.6, 0.0, -3.0)
	await physics_frames(2)
	aim_at(creep.global_position)
	await physics_frames(1)
	await _punch()
	check(not hits_on(creep).is_empty(), "control: in the open the same punch lands")
	await finish()
	return true
