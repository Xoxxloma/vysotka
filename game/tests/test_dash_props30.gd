## Task 30.9 (question 40, the author: «сделать так, чтобы можно было
## проскальзывать сквозь пропы - это сделает драку динамичнее»; the lead's
## default (а)): `player/dash_through` 1 - the hero's dash passes the small
## breakables and the covers, never a bearing thing (the machines), a column or
## a wall; his run is stopped as before; a dash ended inside a prop finishes
## clear of it ahead along the dash; the enemies, the shots and the routes as
## they were (collision exceptions of his body alone). 0 as before; 2 his run
## passes the small ones too; 3 the dash passes all but the walls and the
## columns. The pit (§2.13, D-040, the lead: as ever): the rail does the same at
## every value, and a step out of a prop never lands over the pit.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LENGTH := 3.5
const START := Vector3(0.0, 0.0, 4.0)
const SOURCE := &"test_dash_props30"
## The bearing machines of the workshops (their kits' themes machines, boiler,
## scrapyard): never passed but at THROUGH_ALL.
const MACHINES: Array[String] = ["assembly_line", "boiler_unit", "cnc_lathe", "cupola", "factory_gates", "machine_stub", "mould_row", "pouring_robot", "sewing_row", "sewing_row_fallen", "shop_machine_row", "winch"]


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(DashCheck.SOURCE)
	super.cleanup()


func _level(value: int) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/dash_through", Tuning.Op.SET, float(value))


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
func _through(level: int, kind: StringName, breaks: StringName) -> Vector3:
	_level(level)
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


func test_the_dash_passes_the_small_things_and_the_covers() -> bool:
	check_eq(int(Player.TUNING_DEFAULTS[&"player/dash_through"]), Player.THROUGH_DASH, "§30.9 (а) by default")
	for breaks: StringName in [RoomLayout.BREAK_SMALL, RoomLayout.BREAK_COVER]:
		var at := await _through(Player.THROUGH_DASH, &"", breaks)
		check(at.z < 2.0 - 0.4, "§30.9 the dash through a %s thing: z %.2f" % [breaks, at.z])
		check(absf(at.z - (START.z - LENGTH)) < 0.05, "its whole length: z %.2f" % at.z)
	return true


func test_bearing_things_columns_and_walls_still_stop_it() -> bool:
	for level in [Player.THROUGH_DASH, Player.THROUGH_RUN]:
		# (A small thing the dash breaks as it comes - Breakables, by its reach - and
		# then nothing of it is in the way at any value: so covers here.)
		for case: Array in [[&"", RoomLayout.BREAK_BEARING], [RoomTemplates.PILLAR, RoomLayout.BREAK_BEARING], [&"wall", RoomLayout.BREAK_COVER], [&"duct", RoomLayout.BREAK_COVER]]:
			var at := await _through(level, case[0], case[1])
			check(at.z > 2.8 + 0.3, "§30.9 level %d: a %s (%s) stops the dash: z %.2f" % [level, case[0], case[1], at.z])
	# (в): all but the walls and the columns.
	var bearing := await _through(Player.THROUGH_ALL, &"", RoomLayout.BREAK_BEARING)
	check(bearing.z < 2.0 - 0.4, "§30.9 (в) through a bearing thing: z %.2f" % bearing.z)
	var pillar := await _through(Player.THROUGH_ALL, RoomTemplates.PILLAR, RoomLayout.BREAK_BEARING)
	check(pillar.z > 2.8 + 0.3, "§30.9 (в) a column stops it: z %.2f" % pillar.z)
	# Off: as before - a cover stops it.
	var off := await _through(Player.THROUGH_OFF, &"", RoomLayout.BREAK_COVER)
	check(off.z > 2.8 + 0.3, "§30.9 off: a cover stops it as before: z %.2f" % off.z)
	return true


## The names the obstacles' kinds go by.
func test_the_solid_kinds_are_the_rooms_columns_and_walls() -> bool:
	for kind: StringName in [RoomTemplates.PILLAR, PlaceRooms.WALL, CorridorTemplate.WALL, PlaceRooms.DUCT, PlaceRooms.DUCT_WALL]:
		check(Player.SOLID_KINDS.has(kind), "§30.9 %s is a wall or a column" % kind)
	return true


## The machines, columns and walls of the workshops (the lead: pinned): none
## passed at (а) or (б); their small things and covers are.
func test_the_workshops_machines_columns_and_walls_are_never_passed() -> bool:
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
				for level in [Player.THROUGH_DASH, Player.THROUGH_RUN]:
					for dashing: bool in [true, false]:
						if machine or column:
							check(not Player.passes(layout, index, level, dashing), "§30.9 %s: its %s never passed (level %d)" % [layout.id, kind, level])
				if Player.passes(layout, index, Player.THROUGH_DASH, true):
					passed += 1
					check(layout.obstacle_break(index) in [RoomLayout.BREAK_SMALL, RoomLayout.BREAK_COVER], "§30.9 %s: a passed %s small or a cover" % [layout.id, kind])
	check(machines >= 10 and columns >= 10, "control: the workshops' machines %d, columns %d" % [machines, columns])
	check(passed >= 5, "control: their small things and covers passed: %d" % passed)
	return true


## A dash that ends inside a long cover along it finishes clear of it ahead.
func test_a_dash_ended_inside_a_prop_finishes_ahead_clear_of_it() -> bool:
	_level(Player.THROUGH_DASH)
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


## His run is stopped as before (а); (б) lets it through the small ones, not covers.
func test_his_run_passes_nothing_but_at_level_two_the_small_things() -> bool:
	_level(Player.THROUGH_DASH)
	var arena := _arena([[Rect2(-2.0, 2.0, 4.0, 0.8), &"", RoomLayout.BREAK_SMALL], [Rect2(-2.0, -2.0, 4.0, 0.8), &"", RoomLayout.BREAK_COVER]])
	var player := _player(START)
	await physics_frames(3)
	check(player.passing().is_empty(), "§30.9 (а) running: nothing passed")
	_level(Player.THROUGH_RUN)
	await physics_frames(2)
	var small := arena.get_node(^"Geometry/Obstacle0")
	var cover := arena.get_node(^"Geometry/Obstacle1")
	check(player.passing().has(small) and not player.passing().has(cover), "§30.9 (б) running: the small thing passed, the cover not")
	_level(Player.THROUGH_OFF)
	await physics_frames(2)
	check(player.passing().is_empty(), "§30.9 off: nothing")
	return true


## His body's exceptions alone: the enemies are stopped by the cover, the rays
## of shots and sight hit it, while he dashes through.
func test_the_enemies_and_the_shots_see_the_props_as_ever() -> bool:
	_level(Player.THROUGH_DASH)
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


## §2.13 as ever (the lead): walking, the rail holds him; dashing from the open
## floor he goes over it and falls - at every value of the knob.
func test_the_rail_does_the_same_at_every_value() -> bool:
	var shaft := Rect2(-1.5, -3.0, 3.0, 3.0)
	for level in [Player.THROUGH_OFF, Player.THROUGH_DASH, Player.THROUGH_RUN, Player.THROUGH_ALL]:
		_level(level)
		var arena := _arena([], shaft)
		var player := _player(Vector3(0.0, 0.0, 2.0))
		await physics_frames(2)
		var moved := player.test_move(player.global_transform, Vector3(0.0, 0.0, -2.0))
		check(moved, "§2.13 level %d: walking, the rail holds him" % level)
		var fell: Array = []
		var on_fell := func(_from: Vector3) -> void: fell.append(true)
		Events.player_fell.connect(on_fell)
		check(await _dash(player, Vector3.FORWARD), "the dash ran")
		await physics_frames(2)
		Events.player_fell.disconnect(on_fell)
		check_eq(fell.size(), 1, "§2.13 level %d: the dash over the edge, the fall as ever" % level)
		player.queue_free()
		arena.queue_free()
		await physics_frames(2)
	return true


## A cover at the pit's edge, the dash ending inside it: out of it, never over
## the pit (no fall), never across its rail.
func test_a_step_out_of_a_prop_never_lands_over_the_pit() -> bool:
	_level(Player.THROUGH_DASH)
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


## §8г.10's autotest in a workshop full of small things and covers: not one stuck.
func test_a_hundred_dashes_in_the_lathe_hall_never_stick() -> bool:
	_level(Player.THROUGH_DASH)
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"t2_lathe_hall", false, null, 1)
	add_node(arena)
	var home := arena.to_global(Vector3(arena.layout.player_spawn.x, 0.0, arena.layout.player_spawn.y))
	var player := _player(home)
	await physics_frames(2)
	var report: Dictionary = await DashCheck.new().run(player, DashCheck.COUNT, 11)
	check_eq(int(report["dashes"]), DashCheck.COUNT, "§8г.10 a hundred dashes")
	check_eq(int(report["stuck"]), 0, "§30.9 not one stuck passing props: %s" % report["text"])
	return true
