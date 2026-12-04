## The basement (rules §8з, task 15): its own template, no room of the house and
## no fight room - no enemies, ways in, hazards, shaft or holes; about 16 x 12 m;
## its one door in the north wall; its things by the author's concept (the
## ambulance in the middle against the far wall, the seat and the drip before
## it, the engineer's bench and power on the left, the teacher's desk and board
## on the right); its light calm - warm at the ambulance, green by the desk, no
## red at all - and none of the house's order (no eye, board, poster, hologram,
## no tubes or centre lamps of the house); the hero walks from his spawn to the
## door and to both places of purchase.
extends TestCase


func _layout() -> RoomLayout:
	return RoomTemplates.make(RoomTemplates.BASEMENT)


func _kit_at(layout: RoomLayout, kit: String) -> Rect2:
	for index in layout.obstacles.size():
		if layout.obstacle_kinds[index] == StringName(PlaceRooms.KIT_PREFIX + kit):
			return layout.obstacles[index]
	return Rect2()


func test_its_own_template_no_fight_room() -> bool:
	var layout := _layout()
	check_eq(layout.id, RoomTemplates.BASEMENT, "§8з.1 its template")
	check(layout.size.x >= 11.0 and layout.size.x <= 13.0 and layout.size.y >= 8.0 and layout.size.y <= 10.0, "the lead's density pass: about 12 x 9 m: %s" % layout.size)
	check(not RoomTemplates.FIGHT_IDS.has(RoomTemplates.BASEMENT) and not PlaceRooms.IDS.has(RoomTemplates.BASEMENT), "no fight room, no place of the tier")
	check(layout.enemy_spawns.is_empty() and layout.entry_points.is_empty(), "no enemies, no ways in")
	check(layout.panels.is_empty() and layout.pipes.is_empty() and layout.barrels.is_empty() and layout.gas.is_empty(), "no hazards")
	check(not layout.has_shaft() and layout.drops.is_empty() and layout.hatches.is_empty(), "no shaft, no holes")
	check_eq(layout.doors.size(), 1, "§8з.1 one way out")
	if layout.doors.size() == 1:
		check(layout.inward_normal(layout.doors[0]).is_equal_approx(Vector2(0.0, 1.0)), "in the north wall")
	check(layout.themes.has(RoomLook.BASEMENT_THEME), "its theme: the basement's light")
	check_eq(layout.surface, RoomLayout.SURFACE_CONCRETE, "a bare concrete floor")
	return true


func test_its_things_by_the_concept() -> bool:
	var layout := _layout()
	for kit: String in ["basement_clinic", "basement_seat", "basement_trolley", "basement_bench", "basement_generator", "basement_cabinet", "basement_desk", "basement_board", "junk_tyres", "junk_crates"]:
		check(_kit_at(layout, kit).has_area(), "§8з.1 %s stands" % kit)
	var clinic := _kit_at(layout, "basement_clinic")
	var seat := _kit_at(layout, "basement_seat")
	check(absf(clinic.get_center().x) < 2.0 and clinic.position.y < -layout.size.y * 0.5 + 0.2, "the ambulance in the middle, against the far wall: %s" % clinic)
	check(seat.position.y >= clinic.end.y and absf(seat.get_center().x - clinic.get_center().x) < 1.5, "the seat and the drip before it: %s" % seat)
	for kit: String in ["basement_bench", "basement_generator"]:
		check(_kit_at(layout, kit).get_center().x < -layout.size.x * 0.2, "%s on the left" % kit)
	for kit: String in ["basement_desk", "basement_board", "basement_cabinet", "junk_tyres"]:
		check(_kit_at(layout, kit).get_center().x > layout.size.x * 0.2, "%s on the right" % kit)
	check(_kit_at(layout, "basement_board").end.y <= _kit_at(layout, "basement_desk").position.y, "the board behind the teacher's desk, its face to the camera")
	var props := {}
	for kit: String in ["basement_clinic", "basement_seat", "basement_trolley", "basement_bench", "basement_generator", "basement_cabinet", "basement_desk", "basement_board"]:
		var made := Kit.make(kit, 0)
		check(made != null, "the kit %s is there" % kit)
		if made == null:
			continue
		for node in made.find_children("*", "Node3D", true, false):
			if node is KitItem and not (node as KitItem).prop.is_empty():
				props[(node as KitItem).prop] = true
		made.free()
	for prop: String in ["van_clinic", "car_seat_bench", "drip_stand", "aug_workbench", "engine_generator", "battery_bank", "server_cabinet", "teacher_desk", "chalkboard", "wall_monitor", "gas_cylinder"]:
		check(props.has(prop), "§8з.1 its %s" % prop)
		check(ObstacleLook.scene_of(prop) != null, "the model of %s in game/art/props" % prop)
	return true


func test_the_hero_reaches_the_door_and_the_places_of_purchase() -> bool:
	var layout := _layout()
	var nav := RoomNav.new(layout)
	var hero := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
	check(layout.is_free(layout.player_spawn, 0.6), "the spawn free")
	var front := layout.doors[0] + layout.inward_normal(layout.doors[0]) * 1.2
	for spot: Vector2 in [front, Basement.STALL_MODULE, Basement.STALL_HP]:
		var path := nav.find_path(hero, Vector3(spot.x, 0.0, spot.y))
		check(not path.is_empty() and Vector2(path[-1].x, path[-1].z).distance_to(spot) < 0.5, "the hero walks to %s" % spot)
	check(Basement.STALL_MODULE.distance_to(_kit_at(layout, "basement_bench").get_center()) < 2.2, "the module's place by the engineer's bench")
	check(Basement.STALL_HP.distance_to(_kit_at(layout, "basement_seat").get_center()) < 1.5, "the health's by the doctor's seat")
	return true


func test_its_light_calm_and_none_of_the_house() -> bool:
	var arena := Arena.new()
	arena.layout = _layout()
	add_node(arena)
	await physics_frames(3)
	var clinic := arena.find_child("Lamp_Clinic", true, false) as Node3D
	var desk := arena.find_child("Lamp_Desk", true, false) as Node3D
	check(clinic != null and desk != null, "§8з.2 the lamp at the ambulance and over the desk")
	if clinic != null and desk != null:
		var warm := (clinic.get_child(0) as Light3D).light_color
		var green := (desk.get_child(0) as Light3D).light_color
		check(warm.r > warm.g and warm.g > warm.b, "warm at the ambulance: %s" % warm)
		check(green.g > green.r and green.g > green.b, "green by the desk: %s" % green)
	for node in arena.find_children("*", "Light3D", true, false):
		var color := (node as Light3D).light_color
		check(not (color.r > 0.6 and color.g < 0.35 and color.b < 0.35), "§8з.2 no red light: %s %s" % [node.name, color])
	check(arena.find_children("*", "LedBoard", true, false).is_empty() and tree.get_nodes_in_group(LedBoard.GROUP).filter(func(n: Node) -> bool: return arena.is_ancestor_of(n)).is_empty(), "no board of the Housekeeper's")
	for name: String in ["CentreLamp0", "CentreLamp1"]:
		check(arena.find_child(name, true, false) == null, "no lamp of the house's middle: %s" % name)
	for node in arena.find_children("*", "", true, false):
		var lowered := String(node.name).to_lower()
		check(not lowered.contains("poster") and not lowered.contains("holo") and not lowered.contains("upravdom") and not lowered.contains("tube"), "none of the house's order: %s" % node.name)
	return true
