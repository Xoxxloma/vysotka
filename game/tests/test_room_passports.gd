## Rules §8г.20-21 (task 12, the author on the ventilation: «такие же двери -
## чего не может быть; появляются трубы; пол из плитки»): each place keeps to
## its passport (PlaceRooms.PASSPORTS) - its floor, exits, ways in, things,
## hazards, decor and decals - plain and mirrored; the ventilation's path gives
## only its places, their exits are grates, no pipes in the ducts, no patches.
extends TestCase


## What of `layout` falls outside `passport`, as lines ("" when nothing).
static func strangers(layout: RoomLayout, passport: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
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
		if not (passport["obstacles"] as Array).has(kind):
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
		if String(kind).begins_with(PlaceRooms.KIT_PREFIX) and not (passport["kits"] as Array).has(String(kind).trim_prefix(PlaceRooms.KIT_PREFIX)):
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
