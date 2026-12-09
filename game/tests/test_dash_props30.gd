## Task 30.9 (question 40, the author: «сделать так, чтобы можно было
## проскальзывать сквозь пропы - это сделает драку динамичнее») and 31.4 (§8ял.4,
## his answer (в)): the hero's dash passes every prop but the walls and the
## columns - the machines too; his run is stopped as before; a dash ended inside
## a prop finishes clear of it ahead along the dash; the enemies, the shots and
## the routes as they were (collision exceptions of his body alone). The pit
## (§2.13, D-040): a step out of a prop never lands over it. Task 32, T3 (A2):
## the knob player/dash_through and its turned-down values (а), (б) and off gone,
## with their tests (the rail at every value, his run at (б), the small things
## at (а)); §8г.10's hundred dashes in the lathe hall at the rule (в).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LENGTH := 3.5
const START := Vector3(0.0, 0.0, 4.0)
## The bearing machines of the workshops (their kits' themes machines, boiler,
## scrapyard): passed by the dash (в), never by his run.
const MACHINES: Array[String] = ["assembly_line", "boiler_unit", "cnc_lathe", "cupola", "factory_gates", "machine_stub", "mould_row", "pouring_robot", "sewing_row", "sewing_row_fallen", "shop_machine_row", "winch"]


func cleanup() -> void:
	Tuning.remove_modifiers(DashCheck.SOURCE)
	super.cleanup()


## A room of `things`: [rect, kind, break class].
func _arena(things: Array, shaft: Rect2 = Rect2()) -> Arena:
	var layout := RoomLayout.new()
	layout.id = &"dash_props_room"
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
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	return arena


func _player(at: Vector3) -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(at)
	return player


func _dash(player: Player, direction: Vector3) -> bool:
	await physics_frames(2)
	if not player.dash_toward(direction):
		return false
	for i in 60:
		await physics_frames(1)
		if not player.is_dashing():
			return true
	return false


## The dash from START forward with a thing of `kind` and `breaks` across its
## way (z 2.0-2.8): where it left him.
func _through(kind: StringName, breaks: StringName) -> Vector3:
	var arena := _arena([[Rect2(-2.0, 2.0, 4.0, 0.8), kind, breaks]])
	var player := _player(START)
	var ran: bool = await _dash(player, Vector3.FORWARD)
	check(ran, "control: the dash ran")
	var at := player.global_position
	check(not player.body_blocked_at(at), "not inside anything: %s" % at.snappedf(0.01))
	player.queue_free()
	arena.queue_free()
	await physics_frames(2)
	return at


func test_columns_and_walls_still_stop_it_the_rest_not() -> bool:
	# A column, a wall, a duct stop it (a cover's break class: a small thing the
	# dash breaks as it comes - Breakables, by its reach).
	for case: Array in [[RoomTemplates.PILLAR, RoomLayout.BREAK_BEARING], [&"wall", RoomLayout.BREAK_COVER], [&"duct", RoomLayout.BREAK_COVER]]:
		var at := await _through(case[0], case[1])
		check(at.z > 2.8 + 0.3, "§30.9 a %s (%s) stops the dash: z %.2f" % [case[0], case[1], at.z])
	# (в): all the rest - a bearing thing, a cover, a small one - its whole length.
	for breaks: StringName in [RoomLayout.BREAK_BEARING, RoomLayout.BREAK_COVER, RoomLayout.BREAK_SMALL]:
		var at := await _through(&"", breaks)
		check(at.z < 2.0 - 0.4, "§8ял.4 (в) the dash through a %s thing: z %.2f" % [breaks, at.z])
		check(absf(at.z - (START.z - LENGTH)) < 0.05, "its whole length: z %.2f" % at.z)
	return true


## The names the obstacles' kinds go by.
func test_the_solid_kinds_are_the_rooms_columns_and_walls() -> bool:
	for kind: StringName in [RoomTemplates.PILLAR, PlaceRooms.WALL, CorridorTemplate.WALL, PlaceRooms.DUCT, PlaceRooms.DUCT_WALL]:
		check(Player.SOLID_KINDS.has(kind), "§30.9 %s is a wall or a column" % kind)
	return true


## The machines, columns and walls of the workshops: the columns never passed,
## the machines by the dash (в) only, never by his run.
func test_the_workshops_columns_never_passed_their_machines_by_the_dash() -> bool:
	for name in MACHINES:
		check_eq(Kit.break_class_of(name), RoomLayout.BREAK_BEARING, "§30.9 the machine %s bearing" % name)
	var machines := 0
	var columns := 0
	var passed := 0
	for form: StringName in Workshops.FACTORY_FORMS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(StringName(RoomTemplates.T2_PREFIX + String(form)), mirrored, null, 1)
			for index in layout.obstacles.size():
				var kind := String(layout.obstacle_kind(index))
				var kit := kind.trim_prefix(ObstacleLook.KIT_PREFIX) if kind.begins_with(ObstacleLook.KIT_PREFIX) else ""
				var machine := MACHINES.has(kit)
				var column := layout.obstacle_kind(index) == RoomTemplates.PILLAR
				machines += 1 if machine else 0
				columns += 1 if column else 0
				check(not Player.passes(layout, index, false), "§30.9 %s: his run never passes its %s" % [layout.id, kind])
				if column:
					check(not Player.passes(layout, index, true), "§30.9 %s: its column never passed" % layout.id)
				elif machine:
					check(Player.passes(layout, index, true), "§8ял.4 (в) %s: the dash passes its %s" % [layout.id, kind])
				if Player.passes(layout, index, true):
					passed += 1
	check(machines >= 10 and columns >= 10, "control: the workshops' machines %d, columns %d" % [machines, columns])
	check(passed >= machines, "control: their machines and the rest passed by the dash: %d" % passed)
	return true


## A dash that ends inside a long cover along it finishes clear of it ahead.
func test_a_dash_ended_inside_a_prop_finishes_ahead_clear_of_it() -> bool:
	_arena([[Rect2(-0.6, -1.5, 1.2, 4.0), &"", RoomLayout.BREAK_COVER]])
	var player := _player(START)
	check(await _dash(player, Vector3.FORWARD), "the dash ran")
	var at := player.global_position
	check(not player.body_blocked_at(at), "§30.9 not stuck inside the cover: %s" % at.snappedf(0.01))
	check(at.z < -1.5 - 0.35 and absf(at.x) < 0.05, "§30.9 out ahead along the dash: %s" % at.snappedf(0.01))
	await physics_frames(3)
	check(not player.body_blocked_at(player.global_position), "and still clear a moment later")
	check(player.passing().is_empty(), "§30.9 the dash over: the cover solid for him again")
	return true


## His body's exceptions alone: the enemies are stopped by the cover, the rays
## of shots and sight hit it, while he dashes through.
func test_the_enemies_and_the_shots_see_the_props_as_ever() -> bool:
	var arena := _arena([[Rect2(-2.0, 2.0, 4.0, 0.8), &"", RoomLayout.BREAK_COVER]])
	var player := _player(START)
	var creep := CREEP_SCENE.instantiate() as CharacterBody3D
	creep.process_mode = Node.PROCESS_MODE_DISABLED
	add_node(creep)
	creep.global_position = Vector3(1.5, 0.0, 4.5)
	await physics_frames(2)
	check(player.dash_toward(Vector3.FORWARD), "the dash started")
	await physics_frames(2)
	var cover := arena.get_node(^"Geometry/Obstacle0") as StaticBody3D
	check(player.passing().has(cover), "§30.9 dashing: the cover passed by him")
	check(cover.collision_layer & Layers.WORLD != 0, "§30.9 the cover on the world's layer as ever")
	check(creep.get_collision_exceptions().is_empty(), "§30.9 no exception for an enemy")
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0.0, 1.0, 4.5), Vector3(0.0, 1.0, 0.0), Layers.WORLD)
	var hit := arena.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty() and hit.get("collider") == cover, "§30.9 a shot's or sight's ray stopped by the cover")
	creep.process_mode = Node.PROCESS_MODE_INHERIT
	var moved := creep.test_move(creep.global_transform, Vector3(0.0, 0.0, -3.0))
	check(moved, "§30.9 an enemy's body stopped by it")
	check(not arena.nav.is_walkable_line(Vector3(0.0, 0.0, 4.5), Vector3(0.0, 0.0, 0.0)), "§30.9 the enemies' routes go round it as ever")
	return true


## A cover at the pit's edge, the dash ending inside it: out of it, never over
## the pit (no fall), never across its rail.
func test_a_step_out_of_a_prop_never_lands_over_the_pit() -> bool:
	var shaft := Rect2(-1.5, -3.0, 3.0, 3.0)
	var arena := _arena([[Rect2(-1.0, 0.0, 2.0, 2.4), &"", RoomLayout.BREAK_COVER]], shaft)
	var player := _player(Vector3(0.0, 0.0, 4.5))
	var fell: Array = []
	var on_fell := func(_from: Vector3) -> void: fell.append(true)
	Events.player_fell.connect(on_fell)
	check(await _dash(player, Vector3.FORWARD), "the dash ran")
	await physics_frames(3)
	Events.player_fell.disconnect(on_fell)
	var at := player.global_position
	check(fell.is_empty(), "§30.9 no fall: the step out never over the pit")
	check(not arena.over_pit(at, Player.BODY_RADIUS), "§30.9 clear of the pit: %s" % at.snappedf(0.01))
	check(not player.body_blocked_at(at), "§30.9 out of the cover: %s" % at.snappedf(0.01))
	check(at.z > shaft.end.y, "this side of the rail: z %.2f" % at.z)
	return true


## §8г.10's autotest in a workshop full of machines, small things and covers, at
## the rule (в) - the dash passing all but the walls and the columns, so out of a
## prop more often than at (а): not one stuck (game-developer-3 on 67c6cebc: the
## one random hundred in a real workshop - test_dash_machines31's dashes run
## straight across things, no crowd).
func test_a_hundred_dashes_in_the_lathe_hall_never_stick() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"t2_lathe_hall", false, null, 1)
	add_node(arena)
	var home := arena.to_global(Vector3(arena.layout.player_spawn.x, 0.0, arena.layout.player_spawn.y))
	var player := _player(home)
	await physics_frames(2)
	var report: Dictionary = await DashCheck.new().run(player, DashCheck.COUNT, 11)
	check_eq(int(report["dashes"]), DashCheck.COUNT, "§8г.10 a hundred dashes")
	check_eq(int(report["stuck"]), 0, "§8ял.4 not one stuck passing props: %s" % report["text"])
	return true
