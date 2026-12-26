## Rules §8б.19: a door's sign painted on the floor before it (DoorStencil) with its decrees and a
## maintenance cross; its line in the muted ochre only while the hero is at the door; a flat's
## doorways cut through the walls' look, an open door showing its way beyond.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const BEYOND := preload("res://art/door_beyond.gd")
const STENCIL := preload("res://rooms/door_stencil.gd")
const SOURCE := &"test_door_signs47"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _arena(id: StringName) -> Arena:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id)
	add_node(arena)
	return arena


func _hero() -> Node3D:
	var hero := HeroStub.new()
	hero.add_to_group(Groups.PLAYER)
	add_node(hero)
	return hero


func test_a_fork_s_sign_is_painted_on_the_floor() -> bool:
	var arena := _arena(&"kitchen_v2")
	var hero := _hero()
	await physics_frames(2)
	var doors := arena.get_doors()
	check_eq(doors.size(), 3, "control: three doors")
	var hints: Array[String] = [Strings.of(&"ROUTE_STAIRS"), Strings.of(&"ROUTE_VENT"), Strings.of(&"ROUTE_FLATS")]
	for index in 3:
		doors[index].open(Door.PATHS[index], hints[index])
	doors[0].set_decrees([&"crowding"])
	hero.global_position = Vector3(0.0, 0.0, 30.0)
	await frames(2)
	for index in 3:
		var door := doors[index]
		check_eq(door.get_sign(), Door.PATHS[index], "§8б.19 %s: its way's pictogram" % door.name)
		var stencil := door.get_node_or_null(NodePath(STENCIL.NAME)) as Node3D
		check(stencil != null and stencil.visible, "§8б.19 %s: painted on the floor" % door.name)
		if stencil == null:
			continue
		check(stencil.get_node_or_null(^"Icon") != null and stencil.get_node_or_null(^"Word") != null, "its pictogram and its word")
		check_eq(String(stencil.get(&"word")), hints[index].split(":")[0].to_upper(), "the word the line's head")
		var icon := stencil.get_node(^"Icon") as MeshInstance3D
		check(absf(icon.global_position.y) < 0.05, "on the floor")
		check((icon.global_position - door.global_position).dot(door.global_basis.z) > 0.3, "before the doorway, in the room")
		# An open door's paint is the interface's ochre, lit.
		var paint := (icon.material_override as StandardMaterial3D).albedo_color
		var ochre := Vector2(paint.g / paint.r, paint.b / paint.r).is_equal_approx(Vector2(Palette.UI_HEAD.g / Palette.UI_HEAD.r, Palette.UI_HEAD.b / Palette.UI_HEAD.r))
		check(ochre and not paint.is_equal_approx(Palette.WHITE), "the interface's ochre, lit - not white")
		check(not door.is_hint_shown(), "§8б.19 the hero far off: no line")
	check(doors[0].get_node(NodePath(STENCIL.NAME)).get_node_or_null(NodePath("Decree_%s" % &"crowding")) != null, "§8б.19 the decree on the same sign")
	check_eq(doors[0].get_decrees(), [&"crowding"] as Array[StringName], "the decree kept")
	# The hero at the stairs' door: its line, in our own ochre; the others' not.
	hero.global_position = doors[0].get_entry_point()
	await frames(2)
	check(doors[0].is_hint_shown(), "§8б.19 at the door: its line")
	var label := doors[0].get_node(^"Label") as Label3D
	check_eq(label.text.replace(Door.NBSP, " "), hints[0], "what the way gives")
	check(Color(label.modulate, 1.0).is_equal_approx(Palette.UI_HEAD), "§8б.19 the interface's muted ochre, no white")
	check(not doors[1].is_hint_shown() and not doors[2].is_hint_shown(), "the next doors' lines stay hidden (3.5 m off)")
	doors[0].close()
	await frames(1)
	check_eq(doors[0].get_sign(), &"", "closed: no sign")
	check(not (doors[0].get_node(NodePath(STENCIL.NAME)) as Node3D).visible, "the paint gone with it")
	return true


## Engineering §11: the frame a room is won in opens every door - each sign built once in it, however many times the
## door says it (its line, its decrees, its scouting); a sign that changed is painted anew.
func test_a_sign_is_painted_once_till_it_changes() -> bool:
	var arena := _arena(&"kitchen_v2")
	await physics_frames(2)
	var door := arena.get_doors()[0]
	var added: Array[Node] = []
	var note := func(node: Node) -> void: added.append(node)
	tree.node_added.connect(note)
	door.open(Door.PATHS[0], Strings.of(&"ROUTE_STAIRS"))
	door.set_scout([Tiers.SKIRMISH, Tiers.FIGHT])
	door.set_decrees([])
	tree.node_added.disconnect(note)
	check_eq(added.filter(func(node: Node) -> bool: return node.name == "Icon").size(), 1, "one pictogram made")
	check_eq(added.filter(func(node: Node) -> bool: return node is OmniLight3D).size(), 1, "one light made")
	var stencil := door.get_node(NodePath(STENCIL.NAME))
	var icon := stencil.get_node(^"Icon")
	door.close()
	door.open(Door.PATHS[0], Strings.of(&"ROUTE_STAIRS"))
	check((stencil as Node3D).visible and stencil.get_node(^"Icon") == icon, "shut and open again: the same paint shown")
	door.set_decrees([&"crowding"])
	check(stencil.get_node_or_null(NodePath("Decree_%s" % &"crowding")) != null, "a decree more: painted anew")
	door.lock(Door.PATHS[0], Strings.of(&"ROUTE_STAIRS"))
	check(stencil.get_node_or_null(^"Cross") != null and stencil.get_node_or_null(NodePath(STENCIL.GLOW_NAME)) == null, "shut for maintenance: crossed, no glow")
	return true


func test_a_way_shut_for_maintenance_is_crossed() -> bool:
	var arena := _arena(&"kitchen_v2")
	await physics_frames(2)
	var door := arena.get_doors()[1]
	door.lock(Door.KIND_VENT, "Вентиляция: НА ПРОФИЛАКТИКЕ")
	await frames(1)
	check_eq(door.get_sign(), Door.SIGN_LOCKED, "§8ц.7 its sign: shut")
	var stencil := door.get_node(NodePath(STENCIL.NAME)) as Node3D
	check(stencil.visible and stencil.get_node_or_null(^"Cross") != null, "§8б.19 the way's pictogram crossed")
	check_eq(String(stencil.get(&"icon")), "vent", "the way's own pictogram under the cross")
	return true


func test_tier_2_s_ways_and_the_boss_s_door_have_their_own() -> bool:
	var director := RunDirector.new()
	director.run = RunState.new()
	director.run.level = 2
	var doors_part := director.services.doors
	check_eq(doors_part.sign_of(Door.KIND_STAIRS), Door.SIGN_WORKSHOP, "§8б.19 tier 2's stairs: the workshop")
	check_eq(doors_part.sign_of(Door.KIND_FLATS), Door.SIGN_STORE, "the flats: the store")
	check_eq(doors_part.sign_of(Door.KIND_VENT), Door.KIND_VENT, "the cable tunnel: the vent's")
	director.run.level = 1
	check_eq(doors_part.sign_of(Door.KIND_STAIRS), Door.KIND_STAIRS, "tier 1: the stairs'")
	director.free()
	for sign: String in ["stairs", "vent", "flats", "workshop", "store", "next", "rest", "fight", "boss", "cross"]:
		check(ResourceLoader.exists(STENCIL.PATH % sign), "§8б.19 the pictogram `%s` is there" % sign)
	var arena := _arena(&"kitchen_v2")
	await physics_frames(2)
	var door := arena.get_doors()[0]
	door.open(Door.KIND_NEXT, Strings.of(TierPlan.BOSS_SIGN), Door.SIGN_BOSS)
	await frames(1)
	check_eq(door.get_sign(), Door.SIGN_BOSS, "the boss's door: its own")
	check_eq(String((door.get_node(NodePath(STENCIL.NAME))).get(&"word")), "БОСС", "its word the sign's first line")
	return true


func test_the_doorways_are_cut_through_the_walls() -> bool:
	var arena := _arena(&"kitchen_v2")
	await physics_frames(2)
	var wall := arena.get_node(^"Geometry/WallNorth") as StaticBody3D
	var shape := (wall.get_child(0) as CollisionShape3D).shape as BoxShape3D
	check(shape.size.is_equal_approx(Vector3(arena.layout.size.x + Arena.WALL_THICKNESS * 2.0, Arena.WALL_HEIGHT, Arena.WALL_THICKNESS)), "§8б.19 the wall's body whole")
	var shown := wall.get_child(1) as MeshInstance3D
	check(shown.mesh is ArrayMesh, "its look cut")
	for door in arena.get_doors():
		check(door.through, "%s: its doorway through the wall" % door.name)
		# Straight through the doorway's middle, 1.3 m up: no face of the wall's look.
		var faces := shown.mesh.get_faces()
		var into := door.global_transform * Vector3(0.0, 1.3, 0.5)
		var out := door.global_transform * Vector3(0.0, 1.3, -Arena.WALL_THICKNESS - 0.5)
		var crossed := false
		for index in range(0, faces.size(), 3):
			var a := shown.global_transform * faces[index]
			var b := shown.global_transform * faces[index + 1]
			var c := shown.global_transform * faces[index + 2]
			if Geometry3D.segment_intersects_triangle(into, out, a, b, c) != null:
				crossed = true
		check(not crossed, "%s: the wall's look open in its doorway" % door.name)
	# A room of a duct's grates keeps its walls whole.
	var vent := _arena(RoomTemplates.tier_pool(Tiers.VENT)[0])
	await physics_frames(2)
	for door in vent.get_doors():
		check(not door.through, "the ventilation's %s: no doorway cut" % door.name)
	return true


func test_an_open_doorway_shows_its_way_lit_on_its_own() -> bool:
	var before := RoomLook.enabled
	RoomLook.enabled = true
	var arena := _arena(&"kitchen_v2")
	RoomLook.enabled = before
	await physics_frames(2)
	var doors := arena.get_doors()
	var look := doors[2].get_node_or_null(NodePath(DoorLook.NAME)) as DoorLook
	if not RoomLook.available() or look == null:
		check(not RoomLook.available(), "the doors dressed where the art is")
		return true
	check(not look.shows_beyond(), "closed: nothing beyond")
	doors[2].open(Door.KIND_FLATS, Strings.of(&"ROUTE_FLATS"))
	await frames(2)
	check(look.shows_beyond(), "§8б.19 open: its way beyond, no dark")
	check(not look.is_dark(), "no black doorway")
	check(not (doors[2].get_node(^"Panel") as Node3D).visible, "the door's panel off the doorway")
	var beyond := look.get_node_or_null(^"Beyond_Flats") as Node3D
	check(beyond != null, "the flat's corridor")
	if beyond != null:
		for light in beyond.find_children("*", "Light3D", true, false):
			check_eq((light as Light3D).light_cull_mask, 1 << (BEYOND.LAYER - 1), "§8б.19 its lamp lights its own layer alone (no room burnt white)")
		var meshes := beyond.find_children("*", "MeshInstance3D", true, false)
		check(not meshes.is_empty(), "control: it is drawn")
		for mesh in meshes:
			check_eq((mesh as MeshInstance3D).layers, 1 << (BEYOND.LAYER - 1), "%s on that layer" % mesh.name)
	doors[2].close()
	await frames(2)
	check(not look.shows_beyond() and look.is_shut(), "closed again: the leaves in the doorway")
	return true


## The words painted before a room's doors lie apart, each off every pictogram too, on the room's floor: in every room
## of every tier, its mirror and its fork spread over the walls, whatever its doors say - the shortest word or the longest.
func test_a_room_s_painted_words_lie_apart() -> bool:
	var next: Array[StringName] = [&"RUN_LABEL_NEXT", &"RUN_LABEL_NEXT", &"RUN_LABEL_NEXT"]
	var long: Array[StringName] = [&"ROUTE_T4_PARADE", &"ROUTE_T3_TUBE", &"ROUTE_VENT"]
	var seen: Dictionary[String, bool] = {}
	var pairs := 0
	for layout in _all_layouts():
		# Doors placed alike paint alike: one arena for each arrangement.
		var key := str([layout.doors, layout.doors.size(), layout.size, layout.get_meta(Door.SIGNS_META, []), layout.exit_look])
		if seen.has(key):
			continue
		seen[key] = true
		var arena := Arena.new()
		arena.layout = layout
		add_node(arena)
		await physics_frames(1)
		for keys: Array[StringName] in [next, long, [long[1], long[2], long[0]] as Array[StringName], [long[2], long[0], long[1]] as Array[StringName]]:
			var doors := arena.get_doors()
			for index in doors.size():
				doors[index].open(Door.PATHS[index % 3] if keys != next else Door.KIND_NEXT, Strings.world(keys[index % 3]))
			var words: Array[Rect2] = []
			var icons: Array[Rect2] = []
			for door in doors:
				words.append(_lies_on(door.get_node(NodePath(STENCIL.NAME)).get_node(^"Word") as Node3D))
				icons.append(_lies_on(door.get_node(NodePath(STENCIL.NAME)).get_node(^"Icon") as Node3D))
			for index in words.size():
				check(layout.bounds().grow(0.01).encloses(words[index]), "%s door %d: its word on the floor: %s" % [layout.id, index, words[index]])
				for other in words.size():
					if other == index:
						continue
					pairs += 1
					check(other < index or not words[index].intersects(words[other]), "%s doors %d, %d (%s): their words apart: %s %s" % [layout.id, index, other, keys[index % 3], words[index], words[other]])
					check(not words[index].intersects(icons[other]), "%s door %d's word (%s) off door %d's pictogram" % [layout.id, index, keys[index % 3], other])
		arena.queue_free()
		await physics_frames(1)
	check(pairs > 0, "control: pairs of words: %d" % pairs)
	return true


## §8щ.1: the trophy is laid off the floor Door.sign_floor() tells of before anything is painted there; the signs then
## painted in each boss's room, its mirror's too, lie on it.
func test_a_boss_s_room_s_signs_lie_where_the_door_tells() -> bool:
	for tier in range(1, 5):
		var id := Tiers.def(tier).boss.arena
		for mirrored: bool in [false, true]:
			var arena := Arena.new()
			arena.layout = RoomTemplates.make(id, mirrored and RoomTemplates.can_mirror(id))
			add_node(arena)
			await physics_frames(1)
			var told: Array[Rect2] = []
			for door in arena.get_doors():
				told.append(door.sign_floor())
			check(not told.is_empty(), "control: %s has a door" % id)
			for door in arena.get_doors():
				door.open(Door.KIND_NEXT, Strings.world(&"RUN_LABEL_NEXT"))
			for index in told.size():
				for part: String in ["Icon", "Word"]:
					var painted := _lies_on(arena.get_doors()[index].get_node(NodePath(STENCIL.NAME)).get_node(part) as Node3D)
					check(told[index].grow(0.05).encloses(painted), "%s door %d: its %s where it told: %s in %s" % [id, index, part, painted, told[index]])
			arena.queue_free()
			await physics_frames(1)
	return true


func _all_layouts() -> Array[RoomLayout]:
	var ids: Array[StringName] = EventRoom.ids()
	ids.append_array([RoomTemplates.TIER_BOSS, AssemblyHall.ID, StudioRoom.ID, &"t4_auditorium"] as Array[StringName])
	for tier in range(1, 5):
		for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT, RoomTemplates.PATH_FLATS]:
			for id: StringName in RoomTemplates.tier_pool(path, tier):
				if not ids.has(id):
					ids.append(id)
	var out: Array[RoomLayout] = []
	for id in ids:
		for mirrored: bool in [false, true]:
			for spread: bool in [false, true]:
				out.append(RoomTemplates.make(id, mirrored and RoomTemplates.can_mirror(id), AssemblyPicks.new(), 1, spread))
	return out


## The floor what is painted under `node` lies on.
func _lies_on(node: Node3D) -> Rect2:
	var out := Rect2()
	for mesh: MeshInstance3D in [node] + node.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		var box := mesh.global_transform * mesh.mesh.get_aabb()
		var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		out = flat if out.size == Vector2.ZERO else out.merge(flat)
	return out
