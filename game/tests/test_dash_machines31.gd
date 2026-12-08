## Task 31.4 (rules §8ял.4: question 40's answer (в) in the author's words after
## task-30 - «рывок по-прежнему не проходит сквозь проп (пробовал через станок)»):
## `player/dash_through` 3 by default - the dash passes everything but the walls
## and the columns, the workshops' machines and their fittings too; his run as
## before; the pit's rail and the roof's edge as ever (§2.13). A dash ended
## inside a machine takes him out of it - ahead past the machines he passes
## when there is room, never over the pit.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const START := Vector3(0.0, 0.0, 4.0)
const LENGTH := 3.5
## The things of a room that are never passed: the floor, the walls (and the
## hero's walls of the roof, on their own layer).
const FRAME_BODIES: Array[String] = ["Floor", "WallNorth", "WallSouth", "WallWest", "WallEast"]


func _arena(layout: RoomLayout) -> Arena:
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	return arena


func _room(things: Array, shaft: Rect2 = Rect2()) -> Arena:
	var layout := RoomLayout.new()
	layout.id = &"dash_machines_room"
	layout.size = Vector2(24.0, 16.0)
	layout.player_spawn = Vector2(0.0, 6.0)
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
	return _arena(layout)


func _player(at: Vector3) -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(at)
	return player


## A dash from `from` along `direction`: where it left him.
func _dash(player: Player, direction: Vector3) -> Vector3:
	await physics_frames(2)
	if not player.dash_toward(direction):
		return Vector3.INF
	for i in 60:
		await physics_frames(1)
		if not player.is_dashing():
			break
	await physics_frames(2)
	return player.global_position


## Every body of the world layer in `node`'s tree.
func _world_bodies(node: Node, out: Array[CollisionObject3D]) -> Array[CollisionObject3D]:
	if node is CollisionObject3D and ((node as CollisionObject3D).collision_layer & Layers.WORLD) != 0:
		out.append(node)
	for child in node.get_children():
		_world_bodies(child, out)
	return out


func test_the_default_is_3() -> bool:
	check_eq(int(Player.TUNING_DEFAULTS[&"player/dash_through"]), Player.THROUGH_ALL, "§8ял.4 (в): player/dash_through 3 by default")
	var player := _player(START)
	await physics_frames(1)
	check_eq(roundi(Tuning.f(&"player/dash_through", -1.0)), Player.THROUGH_ALL, "the game's value")
	player.queue_free()
	return true


## Tier 2's rooms as the run lays them: every path's places, the rest (the
## hall as the workshops), the stairs, the Brigade's stand-in, plain and
## mirrored, with the run's assemblies (AssemblyPicks) and the machines of an
## odd fighting place.
func _tier2_rooms() -> Array[RoomLayout]:
	var ids: Array[StringName] = []
	for path: StringName in TierPlan.PATHS:
		ids.append_array(TierPlan.pool(path, 2))
	ids.append(StringName(RoomTemplates.T2_PREFIX + String(RoomTemplates.TIER_REST)))
	ids.append(RoomTemplates.TIER2_BOSS)
	var out: Array[RoomLayout] = []
	for id in ids:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), hash([id, mirrored]))
			Workshops.lay(layout, 1, hash([id, mirrored, &"machines"]))
			out.append(layout)
	out.append(RoomTemplates.make(RoomTemplates.STAIRWAY))
	return out


## Every room of tier 2 (_tier2_rooms): each body of the world layer but the
## floor, the walls and the columns is one the dash passes - nothing of the
## machines, the assemblies or their fittings stands outside what the knob
## lets him through - and his run passes none of them.
func test_every_body_of_tier_2_but_walls_and_columns_is_passed() -> bool:
	var player := _player(Vector3(0.0, 0.0, 200.0))
	var rooms := 0
	var machines := 0
	var columns := 0
	var kits := {}
	for layout in _tier2_rooms():
		var arena := _arena(layout)
		await physics_frames(1)
		var passed: Array = player.call(&"_passable", arena, true)
		var walked: Array = player.call(&"_passable", arena, false)
		for body in _world_bodies(arena, []):
			var name := String(body.name)
			if FRAME_BODIES.has(name):
				check(not passed.has(body), "%s: the %s never passed" % [layout.id, name])
				continue
			var index := name.trim_prefix("Obstacle").to_int() if name.begins_with("Obstacle") else -1
			var kind := layout.obstacle_kind(index) if index >= 0 else &""
			if index >= 0 and Player.SOLID_KINDS.has(kind):
				columns += 1
				check(not passed.has(body), "%s: a column/wall %s (%s) stops the dash" % [layout.id, name, kind])
				continue
			check(index >= 0, "%s: a body of the world layer outside the obstacles: %s (%s)" % [layout.id, body.get_path(), body.get_class()])
			check(passed.has(body), "%s: the dash passes %s (%s, %s)" % [layout.id, name, kind, layout.obstacle_break(index) if index >= 0 else &""])
			check(not walked.has(body), "%s: his run is stopped by %s (%s)" % [layout.id, name, kind])
			if index >= 0 and layout.obstacle_break(index) == RoomLayout.BREAK_BEARING:
				machines += 1
			kits[kind] = true
		rooms += 1
		arena.queue_free()
		await physics_frames(1)
	check(rooms >= 25, "control: tier 2's rooms looked at: %d" % rooms)
	check(machines >= 20, "control: bearing things (machines) among them: %d" % machines)
	check(columns >= 1, "control: columns among them: %d" % columns)
	for kit: StringName in [&"kit:store_aisle", &"kit:locker_row", &"kit:cnc_lathe"]:
		check(kits.has(kit), "control: %s among them" % kit)
	player.queue_free()
	return true


## The free start and landing of a dash across obstacle `index` of `arena`'s
## room along its thin side (QA's: from 1 m short, both points clear): [from,
## direction, far edge along it]; [] when the room gives none.
func _across(arena: Arena, player: Player, index: int) -> Array:
	var rect := arena.layout.obstacles[index]
	var centre := rect.get_center()
	var ways: Array[Vector2] = []
	ways.assign([Vector2(0.0, 1.0), Vector2(0.0, -1.0)] if rect.size.y <= rect.size.x else [Vector2(1.0, 0.0), Vector2(-1.0, 0.0)])
	for way in ways:
		var half := absf(rect.size.dot(way.abs())) * 0.5
		# Ended inside a deep thing, the step out looks this far ahead.
		if half * 2.0 + 1.0 - LENGTH > Player.STEP_OUT_AHEAD - 2.0 * Player.BODY_RADIUS:
			continue
		var from := centre - way * (half + 1.0)
		var to := from + way * maxf(LENGTH, half * 2.0 + 1.0 + Player.BODY_RADIUS + 0.15)
		var a := Vector3(from.x, 0.0, from.y)
		var b := Vector3(to.x, 0.0, to.y)
		if not arena.layout.bounds().grow(-Player.BODY_RADIUS).has_point(from) or not arena.layout.bounds().grow(-Player.BODY_RADIUS).has_point(to):
			continue
		if player.body_blocked_at(a) or player.body_blocked_at(b) or arena.over_pit(a, Player.BODY_RADIUS) or arena.over_pit(b, Player.BODY_RADIUS):
			continue
		var clear := true
		for other in arena.layout.obstacles.size():
			if Player.SOLID_KINDS.has(arena.layout.obstacle_kind(other)) and _crosses(arena.layout.obstacles[other].grow(Player.BODY_RADIUS), from, to):
				clear = false
		for step in 15:
			var at := a.lerp(b, step / 14.0)
			if arena.over_pit(at, Player.BODY_RADIUS):
				clear = false
		if clear:
			return [a, Vector3(way.x, 0.0, way.y), centre.dot(way) + half]
	return []


static func _crosses(rect: Rect2, from: Vector2, to: Vector2) -> bool:
	for step in 21:
		if rect.has_point(from.lerp(to, step / 20.0)):
			return true
	return false


## QA's real-room case (31.4, ahead of the commit: store_aisle and locker_row
## stopped him): across every thing but a wall or a column of tier 2's rooms,
## from 1 m short along its thin side, both ends clear - he ends past it, in no
## body (a thing deeper than the dash: the step out takes him on ahead, never back).
func test_the_dash_crosses_every_thing_of_tier_2() -> bool:
	var tried := 0
	var by_kind := {}
	var failed: Array[String] = []
	for layout in _tier2_rooms():
		var arena := _arena(layout)
		var player := _player(Vector3(0.0, 0.0, 200.0))
		await physics_frames(2)
		for index in layout.obstacles.size():
			if Player.SOLID_KINDS.has(layout.obstacle_kind(index)) or tried >= 400:
				continue
			var case := _across(arena, player, index)
			if case.is_empty():
				continue
			player.teleport(case[0])
			var at := await _dash(player, case[1])
			var gone := at.dot(case[1]) - float(case[2])
			tried += 1
			by_kind[layout.obstacle_kind(index)] = int(by_kind.get(layout.obstacle_kind(index), 0)) + 1
			if gone < Player.BODY_RADIUS * 0.5 or player.body_blocked_at(at):
				failed.append("%s #%d %s: %.2f m past" % [layout.id, index, layout.obstacle_kind(index), gone])
		player.queue_free()
		arena.queue_free()
		await physics_frames(1)
	check(failed.is_empty(), "§8ял.4 the dash crosses every thing (%d tried): %s" % [tried, ", ".join(failed)])
	check(tried >= 60, "control: dashes across things: %d" % tried)
	check(by_kind.size() >= 15, "control: kinds of things crossed: %d" % by_kind.size())
	return true


## The lathe across his way (its kit's block, z from 1.6): the dash goes
## through it its whole length; walking into it he stops.
func test_the_dash_through_a_lathe() -> bool:
	var block := Kit.block_of("cnc_lathe")
	check(block.x > 1.0 and block.y > 0.5, "control: the lathe's block %s" % block)
	var lathe := Rect2(Vector2(-block.x * 0.5, 1.6), block)
	var arena := _room([[lathe, StringName(PlaceRooms.KIT_PREFIX + "cnc_lathe"), Kit.break_class_of("cnc_lathe")]])
	check_eq(arena.layout.obstacle_break(0), RoomLayout.BREAK_BEARING, "control: the lathe is a bearing thing")
	var player := _player(START)
	var at := await _dash(player, Vector3.FORWARD)
	check(at.z < lathe.position.y - 0.3, "§8ял.4 through the lathe: z %.2f, the lathe %.2f-%.2f" % [at.z, lathe.position.y, lathe.end.y])
	check(not player.body_blocked_at(at), "not inside it")
	check(not (player.call(&"_passable", arena, false) as Array).has(arena.get_node(^"Geometry/Obstacle0")), "his run is stopped by it (no exception while not dashing)")
	check(not Player.passes(arena.layout, 0, Player.THROUGH_ALL, false), "walking, never passed")
	return true


## A dash ending inside a machine island (three lathes in a row along his way,
## tight as an island's): out of it ahead, past the others he passes, when
## there is room; never inside.
func test_a_dash_ended_inside_machines_takes_him_out_ahead() -> bool:
	var block := Kit.block_of("cnc_lathe")
	var depth := block.y
	var kind := StringName(PlaceRooms.KIT_PREFIX + "cnc_lathe")
	var things := []
	# Rows from z 2.0 up north, each `depth` deep, 0.05 apart.
	for i in 3:
		things.append([Rect2(-block.x * 0.5, 2.0 - (depth + 0.05) * (i + 1), block.x, depth), kind, RoomLayout.BREAK_BEARING])
	var arena := _room(things)
	var far: float = (things[2][0] as Rect2).position.y
	# From just short of the first so the dash ends in the second or third.
	var player := _player(Vector3(0.0, 0.0, 2.3))
	var at := await _dash(player, Vector3.FORWARD)
	check(not player.body_blocked_at(at), "§8ял.4 out of the machines: %s" % at.snappedf(0.01))
	check(at.z < far, "ahead, past the island (z %.2f, its far side %.2f)" % [at.z, far])
	arena.queue_free()
	return true


## The pit's rail as ever (§2.13) at the default: walking, it holds him; a cover
## at its edge the dash ends inside: out of it, never over the pit.
func test_the_pit_as_ever() -> bool:
	var shaft := Rect2(-1.5, -3.0, 3.0, 3.0)
	var arena := _room([[Rect2(-1.0, 0.0, 2.0, 2.4), StringName(PlaceRooms.KIT_PREFIX + "cnc_lathe"), RoomLayout.BREAK_BEARING]], shaft)
	var player := _player(Vector3(0.0, 0.0, 4.5))
	var at := await _dash(player, Vector3.FORWARD)
	check(not arena.over_pit(at, Player.BODY_RADIUS), "§2.13 out of the machine, not over the pit: %s" % at.snappedf(0.01))
	check(not player.body_blocked_at(at), "and not inside it")
	return true
