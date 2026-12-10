## Acceptance, rules section 2.12-2.14: the lift shaft.
## Room 1·1 (the first room of every run): the shaft is x 7.5..10.5 (7.35..10.35 after the gaps
## by the pits, plan 26), z -7..-4,
## against the far (north) wall; a block stands at x 5..7, z -2.5..-0.5.
extends "res://tests/qa/qa_base.gd"

const START_PSYCHOSIS := 9.0
## The south edge of the shaft in room 1·1, and a point just in front of it.
const RIM_Z := -4.0
const RIM_X := 9.0

var grab: Grab


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	grab = player.weapon_mount.get_node(^"Grab") as Grab
	var shaft := arena.get_shaft()
	# What the test leans on: its south rim at z -4 and the line x 9 across it with a metre and
	# more of the pit either side (the shaft may move a little along the wall: game-developer2's
	# gaps by the pits, plan 26 - x 7.5 then 7.35).
	check(is_equal_approx(shaft.end.y, RIM_Z) and shaft.position.x <= RIM_X - 1.0 and shaft.end.x >= RIM_X + 1.0, "control: room 1·1 has its shaft where the test leans on it (rim z %.1f, x %.1f inside): %s" % [RIM_Z, RIM_X, shaft])


## Rules 2.12: the shaft is 3 x 3 m at the wall far from the entrance, black with
## a white-and-black rim, and there is no yellow (gold) in the room.
func test_shaft_is_3_by_3_m_at_the_far_wall_black_with_a_white_and_black_rim() -> bool:
	await _setup(1401)
	var shaft := arena.get_shaft()
	check_eq(shaft.size, Vector2(3.0, 3.0), "§2.12 the shaft is 3 x 3 m")
	var bounds := arena.get_bounds()
	var spawn_z := arena.get_player_spawn().z
	var far_z := bounds.position.y if spawn_z > bounds.get_center().y else bounds.end.y
	check(is_equal_approx(shaft.position.y, far_z) or is_equal_approx(shaft.end.y, far_z), "§2.12 it stands against the wall far from the entrance")
	var colours: Array[Color] = []
	for node in arena.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		# An empty ImmediateMesh (a telegraph at rest: the pipe's jet line) has no surface.
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var material := mesh.surface_get_material(0) as StandardMaterial3D
		if material == null:
			material = (node as MeshInstance3D).material_override as StandardMaterial3D
		if material != null:
			colours.append(material.albedo_color)
	var pit_black := false
	var rim_white := false
	for colour in colours:
		var yellow := colour.r > 0.6 and colour.g > 0.45 and colour.b < 0.3
		check(not yellow, "§2.12 nothing in the room is yellow or gold: %s" % colour)
		if colour.r < 0.05 and colour.g < 0.05 and colour.b < 0.05:
			pit_black = true
		if colour.r > 0.9 and colour.g > 0.9 and colour.b > 0.9:
			rim_white = true
	check(pit_black, "§2.12 the pit is black")
	check(rim_white, "§2.12 the rim has white in it")
	await finish()
	return true


## Rules 2.13 with task 41 (df33de95, 90557e69): walking, the rim holds him; the dash and the ram carry him over
## the pit and, each ending over it here, drop him at its end - never left standing in the shaft.
func test_hero_never_stands_in_the_shaft_walking_dashing_or_ramming() -> bool:
	await _setup(1402)
	spawn(&"creep", Vector3(-9.0, 0.0, 5.0))
	var over := 0
	var hero_falls := [0]
	var on_fell := func(_at: Vector3) -> void: hero_falls[0] = int(hero_falls[0]) + 1
	Events.player_fell.connect(on_fell)
	# Walking into it.
	place_player(Vector3(RIM_X, 0.0, -2.0))
	await physics_frames(2)
	hold(&"move_up")
	for i in 60:
		await physics_frames(1)
		if arena.shaft_at(player.global_position):
			over += 1
	release(&"move_up")
	check_eq(over, 0, "§2.13 walking: the rim holds the hero")
	check(player.global_position.z > RIM_Z, "§2.13 the hero stops at the rim: z %.2f" % player.global_position.z)
	# Dashing into it: 3.5 m from z -1 ends over the shaft - he falls (test_qa_fall, test_qa_fall41), never left
	# standing in it. Task 41 (df33de95): the dash carries him over the pit and the fall comes at its end, so
	# only the frames out of the dash count.
	place_player(Vector3(RIM_X, 0.0, -1.0))
	aim(Vector3.FORWARD)
	await game_seconds(0.7)
	hold(&"move_up")
	await tap(&"dash")
	for i in 30:
		await physics_frames(1)
		if arena.shaft_at(player.global_position) and not player.is_dashing():
			over += 1
	release(&"move_up")
	check_eq(over, 0, "§2.13 dashing: out of the dash he never stands in the shaft")
	check_eq(int(hero_falls[0]), 1, "§2.13 (task 41) the dash ends over the shaft: he falls")
	# Ramming into it: 7 m from z 1 end over the shaft (z -6 of its -7..-4) - carried as a dash (the lead's
	# [РЕШЕНИЕ], task 41), he falls at its end.
	place_player(Vector3(RIM_X, 0.0, 1.0))
	aim(Vector3.FORWARD)
	await physics_frames(2)
	effects.cast(&"ram")
	for i in 40:
		await physics_frames(1)
		if arena.shaft_at(player.global_position) and not player.is_launching():
			over += 1
	Events.player_fell.disconnect(on_fell)
	check_eq(over, 0, "§2.13 ramming: out of the ram he never stands in the shaft")
	check_eq(int(hero_falls[0]), 2, "§2.13 (task 41) the ram ends over the shaft: he falls")
	check(not player.health.is_dead(), "§2.13 two falls of 25: the hero lives")
	check(player.global_position.z > RIM_Z, "§2.13 back on the floor by the rim: z %.2f" % player.global_position.z)
	await finish()
	return true


func test_enemies_walk_round_the_shaft() -> bool:
	await _setup(1403)
	# The hero east of the shaft, a creep west of it: the straight line crosses the pit.
	place_player(Vector3(11.3, 0.0, -5.5))
	knob(&"creep/damage", 0.0)
	var creep := spawn(&"creep", Vector3(6.0, 0.0, -5.5), true)
	var over := 0
	var closest := INF
	for i in 300:
		await physics_frames(1)
		if not is_instance_valid(creep):
			break
		if arena.shaft_at(creep.global_position):
			over += 1
		closest = minf(closest, flat_distance(creep.global_position, player.global_position))
	check_eq(over, 0, "§2.13 a creep walking to the hero never steps into the shaft")
	check(closest < 2.5, "§2.13 it gets round the shaft to the hero: closest %.2f m" % closest)
	await finish()
	return true


func test_thrown_enemy_whose_flight_crosses_the_shaft_falls_and_dies() -> bool:
	await _setup(1404)
	place_player(Vector3(RIM_X, 0.0, -0.5))
	aim(Vector3.FORWARD)
	# An elite (60 health): the fall kills whatever the health.
	var thrown := spawn(&"creep", Vector3(RIM_X, 0.0, -2.0), false, true)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == thrown, "control: grabbed")
	await tap(&"grab")
	for i in 30:
		await physics_frames(1)
		if not is_instance_valid(thrown):
			break
	check(fell.has(thrown), "§2.14 the thrown enemy falls down the shaft")
	check(not is_instance_valid(thrown) or thrown.health.is_dead(), "§2.14 and dies")
	var death := _death_of(thrown)
	check(not death.is_empty() and death["tag"] == Enemy.SHAFT_TAG, "§2.14 the death is a fall down the shaft")
	check(not death.is_empty() and death["kind"] == HitInfo.KIND_THROW, "§2.14 blamed on the throw that sent it there")
	await finish()
	return true


func _death_of(enemy: Variant) -> Dictionary:
	for entry in deaths:
		if entry["enemy"] == enemy:
			return entry
	return {}


## Three punches from the south at a creep standing at the rim.
func test_light_punches_do_not_drop_an_enemy_the_finisher_does() -> bool:
	await _setup(1405, {&"creep/hp": 500.0})
	place_player(Vector3(RIM_X, 0.0, -1.95))
	aim(Vector3.FORWARD)
	var creep := spawn(&"creep", Vector3(RIM_X, 0.0, -3.55))
	await physics_frames(2)
	for i in 2:
		await tap(&"punch")
		await game_seconds(0.3)
	check(not fell.has(creep) and is_instance_valid(creep), "§2.14 two punches at 3 m/s push the creep against the rim, it does not fall")
	check(is_instance_valid(creep) and not arena.shaft_at(creep.global_position), "§2.14 the rim holds it")
	await tap(&"punch")
	await game_seconds(0.4)
	check(fell.has(creep), "§2.14 the finisher at 12 m/s sends it down the shaft")
	var death := _death_of(creep)
	check(not death.is_empty() and death["kind"] == HitInfo.KIND_MELEE, "§2.14 the fall is blamed on the punch")
	await finish()
	return true


func test_a_push_under_6_mps_never_drops_an_enemy() -> bool:
	# The first punch is pushed to 5.9 m/s for this test: just under the threshold.
	await _setup(1406, {&"fists/knockback": 5.9})
	place_player(Vector3(RIM_X, 0.0, -1.95))
	aim(Vector3.FORWARD)
	var creep := spawn(&"creep", Vector3(RIM_X, 0.0, -3.55))
	await physics_frames(2)
	await tap(&"punch")
	await game_seconds(0.4)
	check(not fell.has(creep) and is_instance_valid(creep), "§2.14 a push at 5.9 m/s does not drop the creep")
	# Above 6 m/s with the creep's centre 0.45 m from the edge (its body touches the rim).
	knob(&"fists/knockback", 8.0)
	creep.global_position = Vector3(RIM_X, 0.0, -3.55)
	creep.clear_knockback()
	await game_seconds(0.7)
	await tap(&"punch")
	await game_seconds(0.4)
	check(fell.has(creep), "§2.14 a push at 8 m/s from the rim drops it")
	await finish()
	return true


func test_a_push_of_7_mps_at_the_rim_does_not_drop() -> bool:
	# Rules 2.14 (question R-2 of the first pass, decided): what counts is the
	# speed when the enemy's centre crosses the edge. A creep whose body touches
	# the rim (centre 0.45 m from the edge) pushed at 7 m/s is down to 4.9 m/s by
	# then and stays.
	await _setup(1409, {&"fists/knockback": 7.0})
	place_player(Vector3(RIM_X, 0.0, -1.95))
	aim(Vector3.FORWARD)
	var creep := spawn(&"creep", Vector3(RIM_X, 0.0, -3.55))
	await physics_frames(2)
	await tap(&"punch")
	await game_seconds(0.4)
	check(not fell.has(creep) and is_instance_valid(creep), "§2.14 a creep at the rim pushed at 7 m/s slows under 6 before its centre crosses and does not fall")
	await finish()
	return true


## Rules 2.14: 6 m/s where the enemy's centre crosses the edge. A creep whose body
## touches the rim has its centre 0.45 m from the edge and slows by 30 m/s² on the
## way (Numbers: enemy/knockback_friction), half a metre a second every 1/60 s.
## Pushed at 7.3 m/s it crosses the edge at about 5.3 m/s (4.8 if the tick's
## slowing is counted first) and stays; pushed at 8.2 m/s it crosses at about
## 6.7 (6.2) and falls. Either way the threshold is held between 5.3 and 6.2.
func test_the_6_mps_of_the_shaft_are_counted_where_the_centre_crosses_the_edge() -> bool:
	for row: Array in [[7.3, false], [8.2, true]]:
		var push: float = row[0]
		await _setup(1410, {&"creep/hp": 500.0, &"fists/knockback": push})
		place_player(Vector3(RIM_X, 0.0, -1.95))
		aim(Vector3.FORWARD)
		var creep := spawn(&"creep", Vector3(RIM_X, 0.0, -3.55))
		await physics_frames(2)
		await tap(&"punch")
		await game_seconds(0.5)
		check(not hits_on(creep).is_empty(), "control: the punch at %.1f m/s landed" % push)
		check_eq(fell.has(creep), row[1], "§2.14 pushed at %.1f m/s from the rim, the creep %s" % [push, "falls: it crosses the edge faster than 6 m/s" if row[1] else "stays: it reaches the edge slower than 6 m/s"])
		await finish()
	return true


func test_wave_drops_a_creep_but_not_a_brute_at_the_rim() -> bool:
	# The creep must live through the wave's damage to be able to fall.
	await _setup(1407, {&"creep/hp": 200.0})
	place_player(Vector3(RIM_X, 0.0, -0.8))
	var creep := spawn(&"creep", Vector3(RIM_X - 0.9, 0.0, -3.55))
	var brute := spawn(&"brute", Vector3(RIM_X + 0.6, 0.0, -3.3))
	await physics_frames(2)
	effects.cast(&"wave")
	await game_seconds(0.6)
	check(fell.has(creep), "§2.14 the shock wave (14 m/s) sends a creep at the rim down the shaft")
	check(not fell.has(brute) and is_instance_valid(brute), "§2.14 a brute is pushed four times weaker (3.5 m/s): at today's numbers it never falls")
	check(is_instance_valid(brute) and not arena.shaft_at(brute.global_position), "§2.14 the brute stands at the rim")
	# The finisher on the brute at the rim: 3 m/s.
	place_player(Vector3(brute.global_position.x, 0.0, brute.global_position.z + 1.9))
	aim(Vector3.FORWARD)
	await physics_frames(2)
	for i in 3:
		await tap(&"punch")
		await game_seconds(0.3)
	await game_seconds(0.3)
	check(not fell.has(brute) and is_instance_valid(brute), "§2.14 a finisher does not drop the brute either")
	check_eq(hits_on(brute).size(), 4, "control: the wave and three punches landed on the brute")
	await finish()
	return true


func test_an_enemy_hit_by_a_thrown_one_at_the_rim_falls() -> bool:
	await _setup(1408)
	place_player(Vector3(RIM_X, 0.0, 1.0))
	aim(Vector3.FORWARD)
	var thrown := spawn(&"creep", Vector3(RIM_X, 0.0, -0.5))
	var victim := spawn(&"creep", Vector3(RIM_X + 0.3, 0.0, -3.58))
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == thrown, "control: grabbed")
	await tap(&"grab")
	await game_seconds(0.6)
	check(throw_hits.has(victim), "control: the thrown creep flew into the other")
	check(fell.has(victim), "§2.14 hit by a thrown enemy (8 m/s) at the rim, the creep falls")
	check(fell.has(thrown), "§2.14 and the thrown one, its flight over the shaft, falls too")
	await finish()
	return true
