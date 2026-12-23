## Acceptance, rules 2.13 (D-040): nobody walks into the shaft; a dash or a push that ends with his centre over a pit
## or stops at a wall over it costs 25 and puts him back by the edge (one landing past it: test_qa_fall41). Each dash
## and push here ends over the pit. The grey room: the shaft x 7.5..10.5, z -7..-4 (its south edge at z -4).
extends "res://tests/qa/qa_base.gd"

const RIM_Z := -4.0
const RIM_X := 9.0
const EXACT := {&"env/count_max": 0.0}
const FALL := 25.0
const SOFT_FALL := 10.0

var falls: Array = []


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, EXACT.merged(knobs, true))
	no_hit_stop()
	await stage()
	# The grey room (open_room): the scene measured on its floor, its block and its shaft.
	await open_room()
	falls = []
	if not Events.player_fell.is_connected(_on_fell):
		Events.player_fell.connect(_on_fell)
	await physics_frames(2)


## Rules §2.13: a fall costs 25; §8ят.2: 10 in a soft room of tier 1 (`tier/soft_fall`) - the run's first rooms,
## so the grey room staged over room 1 is one by the game's defaults.
func _fall_cost() -> float:
	return SOFT_FALL if director.room_info().get("soft", 0) == 1 else FALL


func _on_fell(at: Vector3) -> void:
	falls.append(at)


func _teardown() -> void:
	if Events.player_fell.is_connected(_on_fell):
		Events.player_fell.disconnect(_on_fell)
	await finish()


func _dash_north() -> void:
	aim(Vector3.FORWARD)
	await physics_frames(1)
	Input.action_press(&"dash")
	for i in 4:
		await physics_frames(1)
		if player.is_dashing():
			break
	Input.action_release(&"dash")
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var _cap_44 := clock.now + 10.0
	while (player.is_dashing()) and clock.now < _cap_44:
		await physics_frames(1)
	await physics_frames(3)


func test_walking_the_rim_holds_him() -> bool:
	await _setup(4401)
	place_player(Vector3(RIM_X, 0.0, RIM_Z + 2.0))
	var hp := player.health.hp
	hold(&"move_up")
	await game_seconds(2.0)
	release(&"move_up")
	check(player.global_position.z > RIM_Z - 0.05, "§2.13 walking at the shaft, the rim holds the hero: z %.2f" % player.global_position.z)
	check(falls.is_empty(), "§2.13 he does not fall walking")
	check_near(player.health.hp, hp, "§2.13 and takes nothing")
	await _teardown()
	return true


## A dash that ends over the shaft (3.5 m from 1.5 m short of its edge, z -6 of
## its -7..-4): 25 (through the dash's invulnerability) and back to the last
## safe point by the edge.
func test_a_dash_over_the_edge_costs_25_and_puts_him_back_by_it() -> bool:
	await _setup(4402)
	place_player(Vector3(RIM_X, 0.0, RIM_Z + 1.5))
	var hp := player.health.hp
	await _dash_north()
	check_eq(falls.size(), 1, "§2.13 a dash over the edge: the hero falls")
	check_near(hp - player.health.hp, _fall_cost(), "§2.13 for 25 (§8ят.2 10 in a soft room)", 0.001)
	check(not arena.shaft_at(player.global_position), "§2.13 he is back on the floor")
	check(player.global_position.z > RIM_Z and player.global_position.z < RIM_Z + 1.6, "§2.13 by the edge: z %.2f" % player.global_position.z)
	check(absf(player.global_position.x - RIM_X) < 0.5, "§2.13 where he went over: x %.2f" % player.global_position.x)
	await _teardown()
	return true


## A dash that ends short of the edge costs nothing.
func test_a_dash_that_stops_short_of_the_edge_costs_nothing() -> bool:
	await _setup(4403)
	place_player(Vector3(RIM_X, 0.0, RIM_Z + 4.5))
	var hp := player.health.hp
	await _dash_north()
	check(falls.is_empty(), "§2.13 a dash 3.5 m that ends 1 m short of the edge: no fall")
	check_near(player.health.hp, hp, "§2.13 and nothing taken")
	await _teardown()
	return true


## A push over the edge that ends over the shaft (14 m/s from 0.8 m short of
## it): the same 25 and back.
func test_a_push_over_the_edge_costs_25() -> bool:
	await _setup(4404)
	place_player(Vector3(RIM_X, 0.0, RIM_Z + 0.8))
	await physics_frames(2)
	var hp := player.health.hp
	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_AREA, null, Vector3.FORWARD, 14.0))
	await game_seconds(1.0)
	check_eq(falls.size(), 1, "§2.13 pushed over the edge at 14 m/s: the hero falls")
	check_near(hp - player.health.hp, 1.0 + _fall_cost(), "§2.13 for 25, §8ят.2 10 in a soft room (and the blow's 1)", 0.001)
	check(not arena.shaft_at(player.global_position), "§2.13 he is back on the floor")
	await _teardown()
	return true


## The same at a chute hatch (rules 2.16: like the shaft): at the wall, the dash
## stops over it.
func test_a_dash_over_a_hatch_costs_25() -> bool:
	var rect := Rect2()
	for run_seed in range(3810, 3850):
		await _setup(run_seed, {&"env/count_min": 4.0, &"env/count_max": 4.0})
		if not arena.layout.hatches.is_empty():
			rect = arena.layout.hatches[0]
			break
		await _teardown()
	check(rect.has_area(), "control: a room with a hatch")
	if not rect.has_area():
		return true
	var centre := arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y))
	var inward := flat(arena.to_global(Vector3.ZERO) - centre).normalized()
	place_player(centre + inward * 2.2)
	aim(-inward)
	await physics_frames(1)
	var hp := player.health.hp
	Input.action_press(&"dash")
	for i in 4:
		await physics_frames(1)
		if player.is_dashing():
			break
	Input.action_release(&"dash")
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var _cap_130 := clock.now + 10.0
	while (player.is_dashing()) and clock.now < _cap_130:
		await physics_frames(1)
	await physics_frames(3)
	check_eq(falls.size(), 1, "§2.13 a dash over the hatch: the hero falls")
	check_near(hp - player.health.hp, _fall_cost(), "§2.13 for 25 (§8ят.2 10 in a soft room)", 0.001)
	check(not EnvTargets.hatch_at(arena, player.global_position), "§2.13 he is back on the floor")
	await _teardown()
	return true
