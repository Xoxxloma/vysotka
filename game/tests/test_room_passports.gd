## Rules §8г.20-21 (task 12, the author on the ventilation: «такие же двери -
## чего не может быть; появляются трубы; пол из плитки»): each place keeps to
## its passport (PlaceRooms.PASSPORTS) - its floor, exits, ways in, things,
## hazards, decor and decals - plain and mirrored; the ventilation's path gives
## only its places, their exits are grates, no pipes in the ducts, no patches.
extends TestCase


## Task 13 (R-68 п. 27): the assemblies a place may be set with - of its
## passport's themes and its "also".
static func assemblies_of(passport: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for theme: StringName in passport.get("themes", []):
		out.append_array(Assemblies.of_theme(theme))
	for name: String in passport.get("also", []):
		if not out.has(name):
			out.append(name)
	return out


## What of `layout` falls outside `passport`, as lines ("" when nothing). An
## obstacle of an assembly of the place's themes (Assemblies.PREFIX + its
## name) is the place's own.
static func strangers(layout: RoomLayout, passport: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var assemblies := assemblies_of(passport)
	var of_assembly := func(kind: StringName) -> bool:
		return String(kind).begins_with(Assemblies.PREFIX) and assemblies.has(String(kind).trim_prefix(Assemblies.PREFIX))
	if not (passport["surfaces"] as Array).has(layout.surface):
		out.append("floor %s" % layout.surface)
	for patch in layout.floor_patches:
		if not (passport["patches"] as Array).has(patch.get("surface", "")):
			out.append("patch %s" % patch.get("surface", ""))
	if layout.exit_look != passport["exits"]:
		out.append("exits %s" % layout.exit_look)
	for kind in layout.entry_kinds:
		if not (passport["ways"] as Array).has(kind):
			out.append("way in %s" % kind)
	for kind in layout.obstacle_kinds:
		if not (passport["obstacles"] as Array).has(kind) and not of_assembly.call(kind):
			out.append("obstacle %s" % kind)
	for item in layout.decor:
		var kind := String(item.get("kind", ""))
		if not (passport["decor"] as Array).has(kind):
			out.append("decor %s" % kind)
		if kind == "kit" and not (passport["kits"] as Array).has(String(item.get("kit", ""))):
			out.append("kit %s" % item.get("kit", ""))
		if kind == "model" and not (passport["models"] as Array).has(String(item.get("model", ""))):
			out.append("model %s" % item.get("model", ""))
	for kind in layout.obstacle_kinds:
		if String(kind).begins_with(PlaceRooms.KIT_PREFIX) and not (passport["kits"] as Array).has(String(kind).trim_prefix(PlaceRooms.KIT_PREFIX)) and not of_assembly.call(kind):
			out.append("kit %s" % kind)
	var hazards := {"panels": layout.panels.size(), "pipes": layout.pipes.size(), "hatches": layout.hatches.size(), "barrels": layout.barrels.size()}
	for list: String in hazards:
		if int(hazards[list]) > 0 and not (passport["hazards"] as Array).has(list):
			out.append("hazard %s" % list)
	for decal in layout.decals:
		if not (passport["decals"] as Array).has(String(decal.get("kind", ""))):
			out.append("decal %s" % decal.get("kind", ""))
	return out


func test_every_place_with_a_passport_keeps_to_it() -> bool:
	check(not PlaceRooms.PASSPORTS.is_empty(), "control: passports")
	for id: StringName in PlaceRooms.PASSPORTS:
		check(RoomTemplates.IDS.has(id), "%s is a template" % id)
		var passport := PlaceRooms.passport(id)
		for key: String in ["surfaces", "patches", "exits", "ways", "obstacles", "kits", "models", "hazards", "decor", "decals"]:
			check(passport.has(key), "%s: the passport says %s" % [id, key])
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var found := strangers(layout, passport)
			check(found.is_empty(), "§8г.21 %s: nothing of another place: %s" % [label, ", ".join(found)])
	return true


func test_the_ventilation_is_its_own_places() -> bool:
	var pool := RoomTemplates.tier_pool(RoomTemplates.PATH_VENT)
	check_eq(pool, PlaceRooms.VENTS, "§8г.20 R-57: the vents' path gives only its places")
	check(not pool.has(&"corridor_l"), "no L corridor with its flats' doors")
	for id: StringName in PlaceRooms.VENTS:
		check(PlaceRooms.PASSPORTS.has(id), "%s has its passport" % id)
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			check_eq(layout.exit_look, RoomLayout.EXIT_GRATE, "§8г.20 %s: its ways out a duct's grates" % label)
			check(not layout.entry_kinds.has(EntryPoint.KIND_DOOR) and not layout.entry_kinds.has(EntryPoint.KIND_FRONT), "%s: no flat's door in" % label)
			check(layout.surface != RoomLayout.SURFACE_TILES and layout.floor_patches.is_empty(), "§8г.20 %s: no tiles, no patches" % label)
			check(not layout.decor.any(func(item: Dictionary) -> bool: return item.get("kit", "") == "wall_neon"), "%s: no neon sign" % label)
			check(not layout.decor.any(func(item: Dictionary) -> bool: return item.get("kit", "") == "wall_notice"), "§8г.20 R-59 %s: no screen of the house's notices" % label)
			if id != PlaceRooms.TECH_FLOOR:
				check(layout.pipes.is_empty(), "§8г.20 %s: no steam main in a duct" % label)
				check(not layout.decor.any(func(item: Dictionary) -> bool: return item.get("kit", "") == "wall_pipes"), "§8г.20 %s: no pipes on its walls" % label)
				check(not layout.obstacle_kinds.has(PlaceRooms.MAINS), "%s: no mains" % label)
	# The pipes stay where they can be: the technical floor.
	var tech := RoomTemplates.make(PlaceRooms.TECH_FLOOR, false)
	check(tech.obstacle_kinds.has(PlaceRooms.MAINS) and not tech.pipes.is_empty(), "the technical floor keeps its mains")
	return true


func test_a_stranger_is_found() -> bool:
	var layout := RoomTemplates.make(PlaceRooms.VENT_DUCTS, false)
	var passport := PlaceRooms.passport(PlaceRooms.VENT_DUCTS)
	check(strangers(layout, passport).is_empty(), "control: clean")
	layout.decor.append({"kind": "kit", "kit": "wall_pipes", "at": Vector2.ZERO, "yaw": 0.0})
	layout.pipes.append(Vector2(-13.0, 4.5))
	layout.exit_look = RoomLayout.EXIT_DOOR
	layout.floor_patches.append({"rect": Rect2(0.0, 0.0, 2.0, 2.0), "surface": "parquet"})
	var found := strangers(layout, passport)
	for line: String in ["kit wall_pipes", "hazard pipes", "exits door", "patch parquet"]:
		check(found.has(line), "found: %s in %s" % [line, found])
	return true


func test_the_door_out_of_a_duct_is_a_grate() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(PlaceRooms.VENT_DUCTS, false)
	add_node(arena)
	await physics_frames(2)
	var doors := arena.get_doors()
	check_eq(doors.size(), 3, "control: three ways out")
	for door in doors:
		var look := door.get_node_or_null(NodePath(DoorLook.NAME)) as DoorLook
		check(look != null and look.is_grate(), "§8г.20 a duct's grate, no flat's door")
		if look == null:
			continue
		check(look.find_children("Leaf*", "", true, false).is_empty(), "no leaves of a door")
		check(look.is_shut(), "shut while the door is")
		door.open(Door.KIND_FIGHT, "БОЙ")
		look._update()
		check(not look.is_shut() and look.is_dark(), "open: swung up, the duct's dark")
	var flat := Arena.new()
	flat.layout = RoomTemplates.make(&"kitchen_v2", false)
	add_node(flat)
	await physics_frames(2)
	for door in flat.get_doors():
		var look := door.get_node_or_null(NodePath(DoorLook.NAME)) as DoorLook
		check(look == null or not look.is_grate(), "control: a flat's door elsewhere")
	return true


## Rules §8г.20 (Q-28, the author: «иногда дверь вместо решётки»): every way
## out of every vent place, plain and mirrored, is a grate, whatever it opens
## to - the next room, a fight, a rest, or a fork's way up (the stairs, the
## vent, the flats): open, the duct's dark behind it, nothing of the building
## beyond (no flat's door ajar, no flight of stairs); its sign says where.
func test_every_way_out_of_a_vent_place_a_grate_whatever_it_opens_to() -> bool:
	var kinds: Array[StringName] = [Door.KIND_NEXT, Door.KIND_FIGHT, Door.KIND_REST, Door.KIND_STAIRS, Door.KIND_VENT, Door.KIND_FLATS]
	for id: StringName in PlaceRooms.VENTS:
		for mirrored: bool in [false, true]:
			var arena := Arena.new()
			arena.layout = RoomTemplates.make(id, mirrored)
			add_node(arena)
			await physics_frames(2)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var doors := arena.get_doors()
			check(not doors.is_empty(), "control: %s has ways out" % label)
			for door in doors:
				var look := door.get_node_or_null(NodePath(DoorLook.NAME)) as DoorLook
				check(look != null and look.is_grate(), "§8г.20 %s: %s a grate" % [label, door.name])
				if look == null:
					continue
				for kind in kinds:
					door.open(kind, String(kind))
					look._update()
					check(look.is_dark(), "§8г.20 %s: %s open to %s - the duct's dark" % [label, door.name, kind])
					var beyond := look.find_children("Way_*", "", false, false).filter(func(way: Node) -> bool: return (way as Node3D).visible)
					check(beyond.is_empty(), "Q-28 %s: nothing of the building beyond the grate to %s: %s" % [label, kind, beyond])
					door.close()
					look._update()
			arena.queue_free()
			await physics_frames(1)
	return true


## Rules §8г.20 (the author: «перил в вентиляции нет совсем»): the vent places
## say so in their passports, and none of their things is a railing - not by
## the shaft (a hole torn in the sheet steel, dark inside: no fence, no light
## from below), not by a hole, not by a way out. The flats keep theirs.
func test_no_railings_in_the_ventilation() -> bool:
	for id: StringName in PlaceRooms.VENTS:
		check(PlaceRooms.passport(id).get("railings", true) == false, "§8г.20 %s: its passport says no railings" % id)
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			check(not layout.railings, "%s: none laid" % label)
			var arena := Arena.new()
			arena.layout = layout
			add_node(arena)
			await physics_frames(2)
			var rails: Array[String] = []
			for node in arena.find_children("*", "Node3D", true, false):
				var name := String(node.name)
				if (node as Node3D).is_visible_in_tree() and (name.contains("Railing") or name.contains("Fence") or node.scene_file_path.contains("railing")):
					rails.append(String(arena.get_path_to(node)))
			check(rails.is_empty(), "§8г.20 %s: no railing: %s" % [label, rails])
			if layout.has_shaft():
				var edge := arena.find_child(ShaftLook.EDGE_NAME, true, false)
				check(edge != null and not edge.find_children("Tongue", "", true, false).is_empty(), "%s: the shaft torn in the sheet steel" % label)
				check(edge != null and edge.find_children("*", "Light3D", true, false).is_empty(), "%s: dark inside, no light from below" % label)
			arena.queue_free()
			await physics_frames(1)
	var flat := RoomTemplates.make(&"kitchen_v2", false)
	check(flat.railings, "control: the flats keep their railings")
	return true
