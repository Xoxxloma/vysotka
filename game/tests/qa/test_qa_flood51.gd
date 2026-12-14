## Acceptance, task 51 points 4 and 5 (docs/tasks/51_playtest_task50.md; rules §8ям.9's line of task
## 51, §13's line of task 51), the author on build task-50: «в уровне где пол в воде рывки вроде бы
## восстанавливались просто так»; «в комнатах соседей почему то звук бега как по воде, так же по
## движущимся лентам на заводе». The rules:
## - the water acts while the room stands, past its fight too: the run x0.8, the dashes back at
##   `decree/flood_water_recharge` 0.25 of their pace; on an island no charge at once
##   (`decree/flood_island_refill` 0) - that one is test_qa_decree_flood31's;
## - the water's loop (`flood_loop`) is the water's own: it goes with the flooded room - in the rooms
##   after it nothing laps, and the hero's steps there are no water's steps;
## - a belt sounds as the workshop's floor: a hero the belt carries makes no step of it (standing on it
##   he «walked» at its 4 m/s), walking he steps as on the floor - never a water's step.
## In the real game (main.tscn, tier 2), the rooms left by their doors with the keys.
## Read by the code's names: director.decree() (islands, in_water), the hero's get_dash_charges();
## AudioDirector.files (SfxPlayer: looping(id), play_count(id)); Conveyor (group, rect, direction()).
extends "res://tests/qa/qa_base.gd"

const SLOW := 0.8
const WATER_RECHARGE := 0.25
const STEPS: Array[StringName] = [&"step_concrete", &"step_wood", &"step_metal", &"step_grate", &"step_water"]
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"t2/enemy_dmg": 0.0, &"wave/spawn_telegraph": 0.0,
	&"psychosis/bonus_max": 0.0, &"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0,
}
## No hazard of the room in the way of the flood's test (a belt or a press is one: the belt's test keeps them).
const NO_HAZARDS := {&"env/count_max": 0.0}


func _fresh_meta() -> void:
	MetaStore.path = qa_meta_path("flood51")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.add_story_return()
	MetaStore.reach_tier(2)


func _done() -> void:
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


func _files() -> SfxPlayer:
	return (main.get_node(^"AudioDirector") as AudioDirector).files


## The steps' sounds played so far: id -> count.
func _steps() -> Dictionary:
	var out := {}
	for id in STEPS:
		out[id] = _files().play_count(id)
	return out


## The steps played since `before` (_steps()): id -> how many, only those that played.
func _steps_since(before: Dictionary) -> Dictionary:
	var out := {}
	for id in STEPS:
		var more := _files().play_count(id) - int(before[id])
		if more > 0:
			out[id] = more
	return out


## The players of the water's loop alive anywhere in the scene.
func _loop_players() -> int:
	var count := 0
	for node in tree.root.find_children("Loop_flood_loop*", "", true, false):
		if not node.is_queued_for_deletion():
			count += 1
	return count


func _a_door() -> StringName:
	for kind: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
		if door_of(kind) != null:
			return kind
	return &""


## Up the stairs (E at the way up) to tier 2's room 1.
func _up_the_stairs() -> bool:
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return int(director.run.room) == 1


## The hero's run from `at` along `way`, m/s (the keys held; the first frames of the start left out).
func _run_speed(at: Vector3, way: Vector3) -> float:
	place_player(at)
	await physics_frames(3)
	var key := move_action(way)
	hold(key)
	await physics_frames(4)
	var from := player.global_position
	await physics_frames(8)
	var speed := flat_distance(player.global_position, from) / (8.0 * TICK)
	release(key)
	await physics_frames(3)
	return speed


## A point of open water with `clear` m of it to the right, off the islands; INF with none.
func _water_point(flood: Object, islands: Array, clear: float) -> Vector3:
	var size: Vector2 = arena.layout.size
	var x := -size.x / 2.0 + 1.0
	while x <= size.x / 2.0 - 1.0 - clear:
		var z := -size.y / 2.0 + 1.5
		while z <= size.y / 2.0 - 1.5:
			var ok := true
			var step := 0.0
			while ok and step <= clear:
				var at := arena.to_global(Vector3(x + step, 0.0, z))
				ok = bool(flood.call(&"in_water", at)) and not player.body_blocked_at(at) and not arena.over_pit(at, 0.6)
				for rect: Rect2 in islands:
					ok = ok and not rect.grow(0.6).has_point(Vector2(x + step, z))
				step += 0.5
			if ok:
				return arena.to_global(Vector3(x, 0.0, z))
			z += 1.0
		x += 1.0
	return Vector3.INF


## The hero runs to and fro (right, left) `seconds` from where he stands.
func _run_about(seconds: float) -> void:
	var left := seconds
	var turn := 0
	while left > 0.0:
		var key := &"move_right" if turn % 2 == 0 else &"move_left"
		hold(key)
		await game_seconds(minf(0.5, left))
		release(key)
		left -= 0.5
		turn += 1
	await physics_frames(2)


## Out of the room by an open door into the next one: no flood there, no water's loop, no player of
## it left in the scene, and the hero's run does not sound as through water. False with no way on.
func _a_room_on_is_dry() -> bool:
	var kind := _a_door()
	check(kind != &"", "control: an open door out of room %s" % room_label())
	if kind == &"" or not await walk_through(kind):
		return false
	await physics_frames(8)
	var here := room_label()
	check(StringName(director.call(&"decree_id")) != &"flood", "control: room %s has no flood" % here)
	check_eq(_files().looping(&"flood_loop"), 0, "task 51.5 the room after the flood's (%s): the water's loop is silent" % here)
	check_eq(_loop_players(), 0, "task 51.5 room %s: no player of the water's loop left in the scene" % here)
	if director.state == RunDirector.State.FIGHT:
		await clear_room(120.0)
		await physics_frames(8)
	var steps := _steps()
	await _run_about(2.5)
	var heard := _steps_since(steps)
	check(not heard.is_empty(), "control: room %s - his steps heard: %s" % [here, heard])
	check(not heard.has(&"step_water"), "task 51.5 room %s: his run does not sound as through water: %s" % [here, heard])
	check_eq(_files().looping(&"flood_loop"), 0, "task 51.5 room %s: still no water's loop" % here)
	return true


## The flood's room (decree/force) of tier 2: the water laps and the hero's steps in it are the
## water's; the fight over, the room still standing - the water still slows his run and his dashes;
## out by its door: in the two rooms after it no water's loop and no water's step.
func test_the_water_acts_past_the_fight_and_its_loop_goes_with_the_room() -> bool:
	_fresh_meta()
	await start_main(51401, KNOBS.merged(NO_HAZARDS, true).merged({&"decree/force": float(Decree.ORDER.find(&"flood") + 1)}, true))
	no_hit_stop()
	keyboard_device()
	await physics_frames(5)
	if int(director.run.room) == 0:
		await _up_the_stairs()
	check_eq(StringName(director.call(&"decree_id")), &"flood", "control: the flood in tier 2's room %d" % int(director.run.room))
	var flood: Object = director.call(&"decree")
	var until := clock.now + 6.0
	while flood != null and (flood.get(&"islands") as Array).is_empty() and clock.now < until:
		await physics_frames(1)
	if flood == null or (flood.get(&"islands") as Array).is_empty():
		check(false, "control: the flood's islands")
		await _done()
		return true
	var islands: Array = flood.get(&"islands")
	check_eq(_files().looping(&"flood_loop"), 1, "§13 the water laps while the flooded room stands (its loop)")
	check_near(Tuning.default_of(&"decree/flood_island_refill"), 0.0, "task 51.4 `decree/flood_island_refill` 0 by default")
	var wet_at := _water_point(flood, islands, 6.0)
	check(wet_at.is_finite(), "control: open water 6 m clear of the islands")
	if not wet_at.is_finite():
		await _done()
		return true
	# The fight over (the room cleared), the room still standing.
	await clear_room(120.0)
	await physics_frames(8)
	check(director.state != RunDirector.State.FIGHT, "control: the flooded room cleared")
	check_eq(_files().looping(&"flood_loop"), 1, "task 51.4 past the fight the water still stands: its loop laps on")
	var island: Rect2 = islands[0]
	var dry := await _run_speed(arena.to_global(Vector3(island.position.x + 0.2, 0.0, island.get_center().y)), Vector3.RIGHT)
	var wet := await _run_speed(wet_at, Vector3.RIGHT)
	check(dry > 0.0 and absf(wet / dry - SLOW) <= 0.05, "task 51.4 past the fight the water slows his run still, x0.8: %.2f against %.2f m/s on an island" % [wet, dry])
	# His steps in the water are the water's.
	place_player(wet_at)
	await physics_frames(3)
	var steps := _steps()
	await _run_about(2.0)
	var in_water := _steps_since(steps)
	check(int(in_water.get(&"step_water", 0)) >= 2, "control: in the flood's water his steps are the water's: %s" % [in_water])
	# A dash in the water past the fight: back at a quarter of its pace, not at once and not at the usual one.
	place_player(wet_at)
	await game_seconds(game_knob(&"player/dash_cooldown") / WATER_RECHARGE * float(player.get_max_dash_charges()) + 1.0)
	var full := player.get_dash_charges()
	check_eq(full, player.get_max_dash_charges(), "control: his dashes full before the dash")
	hold(&"move_right")
	await physics_frames(2)
	var dashed := clock.now
	await press_key(KEY_SPACE)
	await physics_frames(20)
	release(&"move_right")
	var after := player.get_dash_charges()
	check(after < full, "control: the dash took a charge: %d -> %d" % [full, after])
	check(bool(flood.call(&"in_water", player.global_position)), "control: he is in the water after the dash")
	var back := game_knob(&"player/dash_duration") + game_knob(&"player/dash_cooldown") / WATER_RECHARGE
	await game_seconds(maxf(dashed + back - 0.3 - clock.now, 0.0))
	check_eq(player.get_dash_charges(), after, "task 51.4 past the fight in the water no charge back before %.1f s (a quarter of the pace)" % back)
	await game_seconds(0.6)
	check_eq(player.get_dash_charges(), after + 1, "task 51.4 ... and back after it")
	# Out by a door: the rooms after the flood's (F1's force taken off: the plan lays no decree in them).
	unknob(&"decree/force")
	for room in 2:
		if not await _a_room_on_is_dry():
			break
	await _done()
	return true


func _belts() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in tree.get_nodes_in_group(Conveyor.GROUP):
		if node is Node3D and main.is_ancestor_of(node) and not node.is_queued_for_deletion():
			out.append(node)
	return out


## Tier 2 walked from its room 1 till a room with a belt (its fight stopped); seeds tried in turn.
func _to_a_room_with_a_belt(first_seed: int) -> bool:
	for attempt in 6:
		_fresh_meta()
		await start_main(first_seed + attempt, KNOBS)
		no_hit_stop()
		await physics_frames(5)
		if int(director.run.room) == 0 and not await _up_the_stairs():
			await _done()
			continue
		for room in 6:
			await physics_frames(3)
			await clear_room(120.0)
			await physics_frames(5)
			if not _belts().is_empty():
				return true
			var kind := _a_door()
			if kind == &"" or not await walk_through(kind):
				break
		await _done()
	return false


## A belt of tier 2: the hero standing on it is carried and makes no step; running along it and on
## the floor beside it he steps as on the workshop's floor - never a water's step.
func test_a_belt_s_carry_is_no_step_and_sounds_as_the_floor() -> bool:
	check(await _to_a_room_with_a_belt(51501), "control: a room of tier 2 with a belt")
	var belts := _belts()
	if belts.is_empty():
		return true
	var belt := belts[0]
	var rect: Rect2 = belt.get(&"rect")
	var middle := arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y))
	var way: Vector3 = belt.call(&"direction")
	var length := float(belt.call(&"length"))
	# Standing on it: carried along, no stride of his own.
	place_player(middle - way * length * 0.35)
	await physics_frames(3)
	var from := player.global_position
	var steps := _steps()
	await game_seconds(0.6)
	var rode := flat_distance(player.global_position, from)
	check(rode > 1.6, "control: the belt carried him %.2f m in 0.6 s (a stride of the run is 1.6 m)" % rode)
	check(_steps_since(steps).is_empty(), "task 51.5 carried standing on a belt: no step of his: %s" % [_steps_since(steps)])
	# Running along it: his own steps, the workshop's floor's, never the water's.
	place_player(middle - way * length * 0.4)
	await physics_frames(3)
	steps = _steps()
	var key := move_action(way)
	hold(key)
	await game_seconds(0.5)
	release(key)
	await physics_frames(2)
	var on_it := _steps_since(steps)
	check(not on_it.has(&"step_water"), "task 51.5 running along a belt: no water's step: %s" % [on_it])
	check(on_it.size() <= 1 and not on_it.is_empty(), "task 51.5 running along a belt: steps of one floor, the workshop's: %s" % [on_it])
	# The floor beside it sounds the same.
	var beside := Vector3.INF
	for side: float in [3.0, -3.0, 4.0, -4.0]:
		var at := middle + way.cross(Vector3.UP) * side
		if not player.body_blocked_at(at) and not arena.over_pit(at, 0.6) and not bool(belt.call(&"carries_at", at)):
			beside = at
			break
	if beside.is_finite():
		place_player(beside)
		await physics_frames(3)
		steps = _steps()
		await _run_about(2.0)
		var floor_steps := _steps_since(steps)
		check(not floor_steps.is_empty() and not floor_steps.has(&"step_water"), "task 51.5 the workshop's floor: no water's step: %s" % [floor_steps])
		if not on_it.is_empty() and not floor_steps.is_empty():
			check(floor_steps.has(on_it.keys()[0]), "task 51.5 a belt sounds as the workshop's floor: %s on it, %s beside it" % [on_it, floor_steps])
	await _done()
	return true
