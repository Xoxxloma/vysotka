## Rules §8с.4 with §8с.12 (task 21, idea 3, slice C): tier 2's places - the
## forms of tier 1's and the workshops' own two (the shop hall, the cable
## tunnel) set as the workshops: their path's themes and only the workshops'
## assemblies, the flats' wall things swapped, bare concrete in the workshops'
## shade, the lamps (cold white since task 24, §8яв.6), the aisles' lines (the
## vents' ducts none since §8яв.2г), the halls hazy; each a fight
## room as the rules ask (its shaft, its doors, its ways in, its spawns free and
## reaching the hero, the same every time); the new forms keep their ways
## (flush or 2.5 m, R-55); the workshops' sixteen assemblies of ready props.
extends TestCase


func _places() -> Array[StringName]:
	var out: Array[StringName] = []
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.tier_pool(path, 2):
			out.append(id)
	out.append(RoomTemplates.TIER2_BOSS)
	# Tier 2's rests (the rest room set as the workshops).
	out.append(StringName(RoomTemplates.T2_PREFIX + String(RoomTemplates.TIER_REST)))
	return out


func test_every_place_of_tier_two_is_a_workshop() -> bool:
	for id in _places():
		check(String(id).begins_with(RoomTemplates.T2_PREFIX), "%s: a place of tier 2" % id)
		var rest := RoomTemplates.form_of(id) == RoomTemplates.TIER_REST
		check(RoomTemplates.is_fight_id(id) != rest, "%s: a fight room (the rest none)" % id)
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), hash([id, mirrored]))
			check(String(layout.id).begins_with(RoomTemplates.T2_PREFIX), "%s: its id %s" % [label, layout.id])
			check(not layout.themes.is_empty() and Assemblies.T2_THEMES.has(layout.themes[0]), "%s: §8с.4 a workshops' theme first: %s" % [label, layout.themes])
			for theme in layout.themes:
				check(Assemblies.T2_THEMES.has(theme), "%s: no tier 1 theme: %s" % [label, theme])
			for row: Dictionary in layout.assemblies:
				check(Assemblies.T2_NAMES.has(String(row["name"])), "%s: §8с.4 only the workshops' assemblies: %s" % [label, row["name"]])
			check(layout.surface != RoomLayout.SURFACE_TILES, "%s: §8с.4 no tiles: the workshops' concrete" % label)
			check(not layout.floor_tint.is_equal_approx(Color.WHITE), "%s: §8с.4 the floors in another shade" % label)
			var lamps := 0
			var lines := 0
			var duct := Workshops.VENT_FORMS.has(RoomTemplates.form_of(id))
			for item: Dictionary in layout.decor:
				match String(item.get("kind", "")):
					"lamp":
						lamps += 1
						check_eq(String(item.get("color", "")), Workshops.LAMP_COLOR, "%s: §8яв.6 the workshops' lamps cold white" % label)
					"aisle_line":
						lines += 1
					"kit":
						check(not Workshops.WALL_SWAPS.has(String(item.get("kit", ""))), "%s: no flat's thing on its walls: %s" % [label, item.get("kit")])
			check(lamps >= 1, "%s: lit" % label)
			check(lines >= 2 or duct, "%s: §8с.12 the aisles' lines: %d" % [label, lines])
			check(layout.has_shaft() or rest, "%s: the lift shaft" % label)
			check(layout.doors.size() >= 2, "%s: its doors: %d" % [label, layout.doors.size()])
			check(layout.entry_points.size() >= 3, "%s: 3 ways in or more: %d" % [label, layout.entry_points.size()])
			check(layout.is_free(layout.player_spawn, 0.7), "%s: the hero's way in free" % label)
			var nav := RoomNav.new(layout)
			for spawn in layout.enemy_spawns:
				check(layout.is_free(spawn, 0.7), "%s: the spawn %s is free" % [label, spawn])
				var route := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
				check(not route.is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
			var again := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), hash([id, mirrored]))
			check(again.obstacles == layout.obstacles and again.entry_points == layout.entry_points, "%s: the same in every run" % label)
	return true


func test_the_halls_are_hazy() -> bool:
	for id: StringName in [&"t2_shop_hall", &"t2_pillar_hall_v2", &"t2_kitchen_v2"]:
		check_near(RoomTemplates.make(id).haze, 1.0, "§8с.12 %s: hazy" % id)
	for id: StringName in [&"t2_cable_tunnel", &"t2_corridor_t"]:
		check_near(RoomTemplates.make(id).haze, 0.0, "%s: no haze" % id)
	check_near(RoomTemplates.make(&"kitchen_v2").haze, 0.0, "tier 1's kitchen as before")
	check(RoomTemplates.make(&"kitchen_v2").floor_tint.is_equal_approx(Color.WHITE), "tier 1's floor as before")
	return true


func test_the_new_forms_keep_their_ways() -> bool:
	for id: StringName in [&"t2_shop_hall", &"t2_cable_tunnel"]:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var solids := Assemblies.solids_of(layout)
			for index in solids.size():
				var others := solids.duplicate()
				others.remove_at(index)
				check(Assemblies.keeps_the_ways(solids[index], layout, others), "%s%s: R-55 %s flush or a way off the rest" % [id, " mirrored" if mirrored else "", solids[index]])
	# §8с.12: the shop hall about 20 x 14 m with its rows; the tunnel long.
	var hall := RoomTemplates.make(&"t2_shop_hall")
	check(hall.size.x >= 18.0 and hall.size.x <= 26.0 and hall.size.y >= 12.0 and hall.size.y <= 16.0, "§8с.12 the hall about 20 x 14: %s" % hall.size)
	var rows := 0
	for index in hall.obstacles.size():
		if String(hall.obstacle_kind(index)) == Assemblies.PREFIX + "shop_machine_row":
			rows += 1
	check(rows >= 4, "§8с.12 its rows of machines: %d" % rows)
	var tunnel := RoomTemplates.make(&"t2_cable_tunnel")
	check(tunnel.size.x >= 3.0 * tunnel.size.y, "§8с.12 the tunnel long: %s" % tunnel.size)
	return true


func test_the_workshops_assemblies() -> bool:
	for name in Assemblies.T2_NAMES:
		var record := Assemblies.info(name)
		check(not record.is_empty(), "§8с.4 %s is a kit" % name)
		check(Assemblies.T2_THEMES.has(record.get("theme", &"")), "%s: a workshops' theme: %s" % [name, record.get("theme")])
		check([Kit.SIZE_SMALL, Kit.SIZE_MEDIUM, Kit.SIZE_LARGE].has(record.get("size", &"")), "%s: its size" % name)
		check(PropScale.KITS.has(name), "%s: its props' category" % name)
		check(not Assemblies.NAMES.has(name), "%s: out of §8д.6's 27" % name)
		var kit := Kit.make(name, 7)
		for node in kit.find_children("*", "Node3D", true, false):
			var item := node as KitItem
			if item == null or item.prop == "":
				continue
			if item.flat:
				# A flat thing's picture (KitItem.FLAT_FILE).
				check(ResourceLoader.exists(ObstacleLook.PROPS_DIR.path_join(item.prop).path_join(KitItem.FLAT_FILE)), "§8с.4 %s: %s's picture is there" % [name, item.prop])
			else:
				check(ObstacleLook.scene_of(item.prop) != null, "§8с.4 %s: %s is a ready prop" % [name, item.prop])
		kit.free()
	for theme in Assemblies.T2_THEMES:
		check(not Assemblies.of_theme(theme).is_empty(), "%s has assemblies" % theme)
	check_eq(Assemblies.NAMES.size(), 27, "§8д.6's 27 as they were")
	check(PropScale.KITS.has("stair_flight"), "the stairs' flight has its category")
	return true


func test_tier_one_places_take_no_workshops_assembly() -> bool:
	for id: StringName in PlaceRooms.IDS:
		var layout := RoomTemplates.make(id, false, AssemblyPicks.new(), hash([id, 1]))
		for row: Dictionary in layout.assemblies:
			check(not Assemblies.T2_NAMES.has(String(row["name"])), "%s: %s is tier 2's" % [id, row["name"]])
	return true
