## Acceptance, rules 8g.9 as task 30.9 and 8yal.4 have them (question 40; the author's «в»: «рывок по-прежнему не
## проходит сквозь проп, пробовал через станок»): the dash passes all but walls and columns - the covers, the
## small breakables, the workshops' machines and their dressing; his run as before; the pit's rail and the
## roof's edge as ever (§2.13, D-040). The tech pass's T4: by behaviour only - the variants' knob
## (player/dash_through) goes in game-developer2's A2.
## In the game (main.tscn), a room laid by hand into the arena (the waves stopped, the room cleared): the hero
## dashes by the keys (a move key held, Space) from 2 m short of a thing 0.8 m deep set across his way - a
## cover passed whole, a column stops him, a machine passed; walking into the cover stops him; the pit: walking,
## the rail holds him; dashing over it, he falls; a cover at its edge the dash ends inside - out, never over the
## pit. In a real room of tier 2 (test_the_dash_passes_the_workshops_machines): across its machines from 1 m
## short of each, along the machine's thin side where his start and the floor past it are free - out past it
## every time (a dash ended inside is pushed on out, 30.9), nothing of him in a body; his walk stops.
extends "res://tests/qa/qa_base.gd"

## The kinds of the walls and the columns the dash never passes (RoomMounts.WALLS_OF's names).
const NOT_PASSED: Array[String] = ["pillar", "column", "wall", "duct"]
const T2_AT := {&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0}
## The thing across his way (z 2.0-2.8), the hero from z 4.0 dashing north (-z), 3.5 m.
const THING := Rect2(-2.0, 2.0, 4.0, 0.8)
const FROM := Vector3(0.0, 0.0, 4.0)
const DASH := 3.5
const SHAFT := Rect2(-1.5, -3.0, 3.0, 3.0)
const KNOBS := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
}

var _fell: int = 0


## §8ял.4 (the author's «в»): the dash passes a cover and a machine (bearing), never a column; his walk at a
## cover stops (the rule only, not a knob: game-developer2's A2 drops player/dash_through).
func test_the_dash_passes_all_but_walls_and_columns() -> bool:
	await _start()
	# A cover across his way: passed, its whole length.
	var cover := await _dash_at([[THING, &"", RoomLayout.BREAK_COVER]])
	check(cover.z < THING.position.y - 0.4, "§8ял.4 the dash passes a cover: z %.2f, the cover %.1f-%.1f" % [cover.z, THING.position.y, THING.end.y])
	check(cover.z < FROM.z - DASH + 0.4, "§8ял.4 its whole length through the cover: z %.2f" % cover.z)
	# A column: never passed.
	var column := await _dash_at([[THING, RoomTemplates.PILLAR, RoomLayout.BREAK_BEARING]])
	check(column.z > THING.end.y, "§8ял.4 a column stops the dash: z %.2f" % column.z)
	# A machine (bearing): passed.
	var machine := await _dash_at([[THING, &"", RoomLayout.BREAK_BEARING]])
	check(machine.z < THING.position.y - 0.4, "§8ял.4 the dash passes a machine: z %.2f" % machine.z)
	# His walk into the cover: stopped.
	var walked := await _walk_at([[THING, &"", RoomLayout.BREAK_COVER]])
	check(walked.z > THING.end.y, "§8ял.4 walking, a cover stops him: z %.2f" % walked.z)
	await finish()
	return true


## The pit as before (§2.13, D-040): the rail holds his walk; a dash over it and he falls; a cover at its
## edge the dash ends inside - out of it, never over the pit.
func test_the_pit_s_edge_as_before() -> bool:
	await _start()
	# Walking north from 2 m short of the shaft's rail: it holds him.
	var walked := await _walk_at([], SHAFT, Vector3(0.0, 0.0, 2.0))
	check(_fell == 0 and walked.z > SHAFT.end.y, "§2.13 walking, the rail holds him: z %.2f, fell %d" % [walked.z, _fell])
	# Dashing over it: he falls.
	await _dash_at([], SHAFT, Vector3(0.0, 0.0, 2.0))
	check(_fell == 1, "§2.13 the dash over the rail: he falls (%d)" % _fell)
	await _recover()
	# A cover at the edge, the dash ending inside it: out of it, not over the pit.
	await _dash_at([[Rect2(-1.0, 0.0, 2.0, 2.4), &"", RoomLayout.BREAK_COVER]], SHAFT, Vector3(0.0, 0.0, 4.5))
	var out := player.global_position
	check(_fell == 0, "§8ял.4 a dash ended in a cover at the pit's edge: no fall")
	check(not arena.over_pit(out, Player.BODY_RADIUS) and not player.body_blocked_at(out), "§8ял.4 out of the cover, clear of the pit: %s" % out.snappedf(0.01))
	await _recover()
	await finish()
	return true


## 8yal.4: in tier 2's rooms as the game builds them (walked from room 1 by the fight's door, each
## cleared): dashes across up to 5 machines - out past each, in no body; his walk at the first stopped.
func test_the_dash_passes_the_workshops_machines() -> bool:
	MetaStore.reach_tier(2)
	var dashes: Array[String] = []
	var problems: Array[String] = []
	var machines := 0
	var walked := false
	# The author's own case first: a workshop's machine (a lathe and the like) - seeds walked till one is met.
	for run_seed: int in [31401, 31402, 31403]:
		if dashes.size() >= 5 and machines >= 1:
			break
		await start_main(run_seed, KNOBS.merged(T2_AT, true))
		no_hit_stop()
		keyboard_device()
		await physics_frames(5)
		check(await _up_the_stairs(), "control: tier 2's room 1 (seed %d)" % run_seed)
		for step in 8:
			await clear_room()
			await physics_frames(10)
			_fell = 0
			if not Events.player_fell.is_connected(_on_fell):
				Events.player_fell.connect(_on_fell)
			var room := "%s (seed %d room %d)" % [String(arena.layout.id), run_seed, int(director.run.room)]
			# The room's bearing things, the machines first; two dashes a room at most.
			var order: Array[int] = []
			for index in arena.layout.obstacles.size():
				if arena.layout.obstacle_break(index) != RoomLayout.BREAK_BEARING or _never_passed(arena.layout.obstacle_kind(index)):
					continue
				if _is_machine(arena.layout.obstacle_kind(index)):
					order.push_front(index)
				else:
					order.append(index)
			var here := 0
			for index in order:
				if here >= 2 or (dashes.size() >= 5 and (machines >= 1 or not _is_machine(arena.layout.obstacle_kind(index)))):
					break
				var line := _line_across(arena.layout.obstacles[index])
				if line.is_empty():
					continue
				here += 1
				var kind_name := arena.layout.obstacle_kind(index)
				var tag := "%s %s #%d" % [room, kind_name, index]
				var out := await _dash_along(line)
				var past: float = (out - (line["far"] as Vector3)).dot(line["dir"] as Vector3)
				dashes.append("%s %.2f" % [tag, past])
				if _is_machine(kind_name):
					machines += 1
				if past < -0.05 or player.body_blocked_at(arena.to_global(out)) or _fell > 0:
					problems.append("%s: the dash left him %.2f m short of its far side (in a body: %s, fell %d)" % [tag, -past, player.body_blocked_at(arena.to_global(out)), _fell])
				if not walked and _is_machine(kind_name):
					walked = true
					var stood := await _walk_along(line)
					var short: float = ((line["near"] as Vector3) - stood).dot(line["dir"] as Vector3)
					check(short > 0.0, "§8ял.4 walking at %s: it stops him in front (%.2f m short)" % [tag, short])
			if dashes.size() >= 5 and machines >= 1:
				break
			var kind := &""
			for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_REST, Door.KIND_STAIRS]:
				if door_of(k) != null:
					kind = k
					break
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
	check(dashes.size() >= 3, "control: dashes across at least 3 bearing things of tier 2's rooms: %s" % [dashes])
	check(machines >= 1, "control: a workshop's machine among them (the author's «пробовал через станок»): %s" % [dashes])
	check(problems.is_empty(), "§8ял.4 the dash passes the workshops' machines and their dressing: %s" % [problems])
	print("NOTE §8ял.4 dashes (m past the far side), %d machines: %s" % [machines, dashes])
	return true


## A workshop's machine by its kind's name (the numbered machines of the workshops: lathes, the machine rows,
## sewing and mould rows, the assembly line, the cupola, the cutting table, the winch).
const MACHINES: Array[String] = ["lathe", "machine", "sewing", "mould", "assembly", "cupola", "cutting", "winch"]


static func _is_machine(kind: StringName) -> bool:
	for name in MACHINES:
		if String(kind).contains(name):
			return true
	return false


static func _never_passed(kind: StringName) -> bool:
	for name in NOT_PASSED:
		if String(kind).contains(name):
			return true
	return false


## A dash's line across `rect` along its thin side (the room's coordinates): {from, dir, near, far},
## the hero 1 m short of it, his start and the floor 0.8 and 1.6 m past it free; empty with none.
func _line_across(rect: Rect2) -> Dictionary:
	var along_z := rect.size.y <= rect.size.x
	var middle := rect.get_center()
	for side: float in [1.0, -1.0]:
		for offset: float in [0.0, 0.6, -0.6]:
			var dir := Vector3(0.0, 0.0, -side) if along_z else Vector3(-side, 0.0, 0.0)
			var cross := Vector3(offset, 0.0, 0.0) if along_z else Vector3(0.0, 0.0, offset)
			var near_edge := (rect.end.y if side > 0.0 else rect.position.y) if along_z else (rect.end.x if side > 0.0 else rect.position.x)
			var far_edge := (rect.position.y if side > 0.0 else rect.end.y) if along_z else (rect.position.x if side > 0.0 else rect.end.x)
			var base := Vector3(middle.x, 0.0, middle.y) + cross
			var near := Vector3(base.x, 0.0, near_edge) if along_z else Vector3(near_edge, 0.0, base.z)
			var far := Vector3(base.x, 0.0, far_edge) if along_z else Vector3(far_edge, 0.0, base.z)
			var from := near - dir * (1.0 + Player.BODY_RADIUS)
			var free := true
			# Inside the room (game-developer-3: past its outer wall body_blocked_at sees nothing - a
			# machine by the wall has no dash across its thin side).
			var room := arena.layout.bounds().grow(-Player.BODY_RADIUS)
			for point: Vector3 in [from, far + dir * (0.8 + Player.BODY_RADIUS), far + dir * (1.6 + Player.BODY_RADIUS)]:
				var global := arena.to_global(point)
				free = free and room.has_point(Vector2(point.x, point.z)) and not player.body_blocked_at(global) and not arena.over_pit(global, Player.BODY_RADIUS + 0.3)
			if free:
				return {"from": from, "dir": dir, "near": near, "far": far}
	return {}


## The hero at the line's start, his dashes back; the dash along it by the keys: where it left him.
func _dash_along(line: Dictionary) -> Vector3:
	var dir: Vector3 = line["dir"]
	place_player(arena.to_global(line["from"]))
	aim(dir)
	await game_seconds(1.5)
	var key := move_action(dir)
	hold(key)
	await physics_frames(2)
	await press_key(KEY_SPACE)
	var dashed := false
	for i in 60:
		await physics_frames(1)
		dashed = dashed or player.is_dashing()
		if dashed and not player.is_dashing():
			break
	release(key)
	await physics_frames(5)
	check(dashed, "control: Space dashed")
	return arena.to_local(player.global_position)


## His walk along the line for 1.5 s: where it left him.
func _walk_along(line: Dictionary) -> Vector3:
	var dir: Vector3 = line["dir"]
	place_player(arena.to_global(line["from"]))
	await physics_frames(3)
	var key := move_action(dir)
	hold(key)
	await game_seconds(1.5)
	release(key)
	await physics_frames(3)
	return arena.to_local(player.global_position)


## From the basement's stairs to tier 2's room 1 (as test_qa_enemies21).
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


## The game, its waves stopped and its room cleared; the falls counted.
func _start() -> void:
	await start_main(30901, KNOBS)
	no_hit_stop()
	keyboard_device()
	await stage()
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(10)
	_fell = 0
	if not Events.player_fell.is_connected(_on_fell):
		Events.player_fell.connect(_on_fell)


func _on_fell(_from: Vector3) -> void:
	_fell += 1


func finish() -> void:
	if Events.player_fell.is_connected(_on_fell):
		Events.player_fell.disconnect(_on_fell)
	await super.finish()


## A room of `things` ([rect, kind, break class]) and `shaft` laid into the arena; the hero at
## `from`, facing north, his dashes back.
func _lay(things: Array, shaft: Rect2, from: Vector3) -> void:
	var layout := RoomLayout.new()
	layout.id = &"qa_dash_through"
	layout.size = Vector2(24.0, 16.0)
	layout.player_spawn = Vector2(from.x, from.z)
	var rects: Array[Rect2] = []
	var kinds: Array[StringName] = []
	var breaks: Array[StringName] = []
	for thing: Array in things:
		rects.append(thing[0])
		kinds.append(thing[1])
		breaks.append(thing[2])
	layout.obstacles = rects
	layout.obstacle_kinds = kinds
	layout.obstacle_breaks = breaks
	layout.shaft = shaft
	# At his start before the room changes round him: where a fall put him back (his last safe
	# point) may be inside the new room's thing, and its body would push him off it - into the pit.
	place_player(arena.to_global(from))
	await physics_frames(1)
	arena.build(layout)
	await physics_frames(3)
	place_player(arena.to_global(from))
	aim(Vector3.FORWARD)
	# His dashes back (charges) before each case; the falls counted from here.
	await game_seconds(1.5)
	_fell = 0


## The dash north by the keys (move up held, Space): where it left him.
func _dash_at(things: Array, shaft: Rect2 = Rect2(), from: Vector3 = FROM) -> Vector3:
	await _lay(things, shaft, from)
	hold(&"move_up")
	await physics_frames(2)
	await press_key(KEY_SPACE)
	var dashed := false
	for i in 60:
		await physics_frames(1)
		dashed = dashed or player.is_dashing()
		if dashed and not player.is_dashing():
			break
	release(&"move_up")
	await physics_frames(3)
	check(dashed, "control: Space dashed")
	return arena.to_local(player.global_position)


## The walk north by the keys for 1.5 s: where it left him.
func _walk_at(things: Array, shaft: Rect2 = Rect2(), from: Vector3 = FROM) -> Vector3:
	await _lay(things, shaft, from)
	hold(&"move_up")
	await game_seconds(1.5)
	release(&"move_up")
	await physics_frames(3)
	return arena.to_local(player.global_position)


## After a fall: his control back (the fall's own time) before the next case.
func _recover() -> void:
	var until := clock.now + 6.0
	while not player.has_control() and clock.now < until:
		await physics_frames(1)
	await physics_frames(5)
