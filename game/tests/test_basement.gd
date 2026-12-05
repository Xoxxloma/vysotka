## The shelter, the basement (rules §8з, §8к; tasks 15 and 16): its own template,
## no room of the house and no fight room - no enemies, ways in, hazards, shaft
## or holes; about 14 x 10 m (§8к.3); its one door in the north wall, the blast
## door (§8к.5); every corner somebody's place and the middle not empty - the
## engineer north-west, the half car against the north wall with the doctor's
## seat brought out before it, the teacher south-east with his big bookcase by
## his desk on the right wall (§8к.10), everyday life south-west, the stores
## along the walls; the power cables from the car to the bench, the cabinet and the heater; the screens of
## the plan on the teacher's desk (§8к.4); the new models in their places, no gas
## cylinder; its light calm - a cold lamp on the right wall, no warm one of the
## car's, no green or red - and none of the house's order; the hero walks from his spawn to
## the door and to where he talks to each of the three.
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
	check(layout.size.x >= 13.0 and layout.size.x <= 15.0 and layout.size.y >= 9.0 and layout.size.y <= 11.0, "§8к.3 about 14 x 10 m: %s" % layout.size)
	check(not RoomTemplates.FIGHT_IDS.has(RoomTemplates.BASEMENT) and not PlaceRooms.IDS.has(RoomTemplates.BASEMENT), "no fight room, no place of the tier")
	check(layout.enemy_spawns.is_empty() and layout.entry_points.is_empty(), "no enemies, no ways in")
	check(layout.panels.is_empty() and layout.pipes.is_empty() and layout.barrels.is_empty() and layout.gas.is_empty(), "no hazards")
	check(not layout.has_shaft() and layout.drops.is_empty() and layout.hatches.is_empty(), "no shaft, no holes")
	check_eq(layout.doors.size(), 1, "§8з.1 one way out")
	if layout.doors.size() == 1:
		check(layout.inward_normal(layout.doors[0]).is_equal_approx(Vector2(0.0, 1.0)), "§8к.3 in the north wall")
	check_eq(layout.exit_look, RoomLayout.EXIT_BLAST, "§8к.5 the blast door")
	check(layout.themes.has(RoomLook.BASEMENT_THEME), "its theme: the basement's light")
	check_eq(layout.surface, RoomLayout.SURFACE_CONCRETE, "a bare concrete floor")
	return true


## §8к.3: every corner somebody's, the middle not empty, the stores along the walls.
func test_every_corner_somebodys() -> bool:
	var layout := _layout()
	var half := layout.size * 0.5
	var kits := ["basement_clinic", "basement_seat", "basement_trolley", "basement_bench", "basement_generator",
		"basement_cabinet", "basement_desk", "basement_board", "basement_archive", "basement_crates", "basement_water",
		"basement_table", "basement_pile", "basement_files", "basement_stores", "basement_bed", "basement_heater", "basement_radio"]
	for kit: String in kits:
		check(_kit_at(layout, kit).has_area(), "§8к.3 %s stands" % kit)
	# The engineer's corner, north-west: his bench on the west wall, the generator by it.
	var bench := _kit_at(layout, "basement_bench")
	check(bench.position.x <= -half.x + 0.1 and bench.get_center().y < 0.0, "the bench on the west wall, north: %s" % bench)
	check(_kit_at(layout, "basement_generator").get_center().x < -half.x * 0.4 and _kit_at(layout, "basement_generator").get_center().y < -half.y * 0.5, "the generator by it, north-west")
	# The doctor's: the half car against the north wall, the seat brought out before it to the middle.
	var car := _kit_at(layout, "basement_clinic")
	var seat := _kit_at(layout, "basement_seat")
	check(car.position.y <= -half.y + 0.1 and absf(car.get_center().x) < 2.5, "the car against the north wall, in the middle: %s" % car)
	check(seat.position.y >= car.end.y and seat.get_center().length() < 1.5, "the seat before it, out to the middle: %s" % seat)
	check(_kit_at(layout, "basement_trolley").get_center().distance_to(seat.get_center()) < 2.6, "the monitor and the injectors by the seat")
	# The teacher's corner, south-east: the desk, the board behind it, the cabinet on the right wall.
	var desk := _kit_at(layout, "basement_desk")
	var cabinet := _kit_at(layout, "basement_cabinet")
	check(desk.get_center().x > half.x * 0.4 and desk.get_center().y > half.y * 0.3, "the desk south-east: %s" % desk)
	check(_kit_at(layout, "basement_board").end.y <= desk.position.y, "the board behind the desk, its face to the camera")
	check(cabinet.end.x >= half.x - 0.1, "the cabinet on the right wall: %s" % cabinet)
	# Everyday life, south-west; its hearth out south of the middle (the lead).
	for kit: String in ["basement_bed", "basement_radio"]:
		var place := _kit_at(layout, kit)
		check(place.get_center().x < -half.x * 0.4 and place.get_center().y > 0.0, "%s south-west: %s" % [kit, place])
	var hearth := _kit_at(layout, "basement_heater")
	check(hearth.get_center().y > 0.0 and hearth.get_center().length() < 3.5, "the hearth south of the middle: %s" % hearth)
	# Each corner somebody's: a kit within 3 m of each.
	for corner: Vector2 in [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(-half.x, half.y), Vector2(half.x, half.y)]:
		var near := ""
		for kit: String in kits:
			var place := _kit_at(layout, kit)
			if place.has_area() and Vector2(clampf(corner.x, place.position.x, place.end.x), clampf(corner.y, place.position.y, place.end.y)).distance_to(corner) < 3.0:
				near = kit
		check(not near.is_empty(), "§8к.3 the corner %s somebody's" % corner)
	# The middle not empty: a place within 2 m of it, the south half too (the hearth).
	var middle := false
	for kit: String in kits:
		var place := _kit_at(layout, kit)
		if Vector2(clampf(0.0, place.position.x, place.end.x), clampf(0.0, place.position.y, place.end.y)).length() < 2.0:
			middle = true
	check(middle, "§8к.3 the middle not empty")
	# The stores along the walls, the teacher's archive by his desk on the right wall.
	for kit: String in ["basement_stores", "basement_crates", "basement_water", "basement_archive", "basement_table", "basement_pile"]:
		var place := _kit_at(layout, kit)
		var to_wall := minf(minf(place.position.x + half.x, half.x - place.end.x), minf(place.position.y + half.y, half.y - place.end.y))
		check(to_wall < 0.3, "%s along a wall: %.2f m" % [kit, to_wall])
	# The door in the north wall right of the car, clear of it.
	check(layout.doors[0].x - Door.WIDTH * 0.5 > car.end.x, "the door right of the car")
	return true


## §8к.10 (the author, 5 December): the teacher's cabinet a big bookcase by his
## desk, not behind him - its kit flush with the desk's east side at the right
## wall, the bookcase in it beside the desk (south of the board's line), taller
## than a man and wider than the old 1.28 m, turned to the room; the board right
## behind him; the cable from the car's cut at its back.
func test_the_bookcase_by_the_desk() -> bool:
	var layout := _layout()
	var desk := _kit_at(layout, "basement_desk")
	var cabinet := _kit_at(layout, "basement_cabinet")
	var board := _kit_at(layout, "basement_board")
	check(absf(cabinet.position.x - desk.end.x) <= 0.05 and cabinet.end.x >= layout.size.x * 0.5 - 0.05, "§8к.10 the bookcase's kit between the desk and the right wall: %s, the desk %s" % [cabinet, desk])
	check(cabinet.position.y <= board.end.y + 0.05 and cabinet.end.y >= desk.end.y, "§8к.10 from the board's line past the desk's front: %s" % cabinet)
	var made := Kit.make("basement_cabinet", 0)
	var bookcase: KitItem = null
	for node in made.find_children("*", "Node3D", true, false):
		if node is KitItem and (node as KitItem).prop == "teacher_cabinet":
			bookcase = node
	check(bookcase != null, "§8к.10 the bookcase (teacher_cabinet) in its kit")
	if bookcase != null:
		check(bookcase.size.y >= 2.3 and bookcase.size.x >= 1.41, "§8к.10 a big bookcase: %s" % bookcase.size)
		var at := cabinet.get_center() + Vector2(bookcase.position.x, bookcase.position.z)
		check(at.y >= desk.position.y and at.y <= desk.end.y, "§8к.10 beside the desk, not behind him: %s, the desk %s" % [at, desk])
		var front := Vector2(sin(deg_to_rad(bookcase.rotation_degrees.y)), cos(deg_to_rad(bookcase.rotation_degrees.y)))
		check(front.x < -0.5 and front.y > 0.2, "§8к.10 its face to the room and the camera (west-south-west): %s" % front)
	made.free()
	return true


## §8к.10 (the author's «да», 5 December): the half car the doctor's former
## ambulance - its nose (the model's -X) with the open battery bay, no hood lid
## over it (§8к.11), to the middle and the camera (south-east), its welded back
## with the hatch to the north-west corner; its own picture, not lifted; the
## cables out of the hatch.
func test_the_ambulance_nose_to_the_middle() -> bool:
	var made := Kit.make("basement_clinic", 0)
	var van: KitItem = null
	for node in made.find_children("*", "Node3D", true, false):
		if node is KitItem and (node as KitItem).prop == "van_half":
			van = node
	check(van != null, "§8к.10 the ambulance (van_half) in its kit")
	if van != null:
		var yaw := deg_to_rad(van.rotation_degrees.y)
		var nose := Vector2(-cos(yaw), sin(yaw))
		check(nose.x > 0.5 and nose.y > 0.5, "§8к.10 its nose to the middle and the camera (south-east): %s" % nose)
		check(not van.lifted, "§8к.10 its own picture, not lifted")
	made.free()
	var layout := _layout()
	var car := _kit_at(layout, "basement_clinic")
	var back := car.get_center() + Vector2(-1.0, -1.0)
	for item: Dictionary in layout.decor:
		if item.get("kind", "") == "floor_cable":
			var start: Vector2 = (item["points"] as PackedVector2Array)[0]
			check(start.distance_to(back) < 1.6, "§8к.10 a cable out of the hatch (the car's north-west end): %s" % start)
	return true


## §8к.2-4: the shelter's models in their kits - the half car, the medical monitor
## and the injectors, the manipulator's arm and the oscilloscope on the bench, the
## teacher's cabinet, the cots, the heater, the radio; the stand-ins of the
## stores; no gas cylinder (a danger); the blast door's model.
func test_its_models() -> bool:
	var props := {}
	for kit: String in ["basement_clinic", "basement_seat", "basement_trolley", "basement_bench", "basement_generator",
			"basement_cabinet", "basement_desk", "basement_board", "basement_stores", "basement_bed", "basement_heater",
			"basement_radio", "basement_archive", "basement_crates", "basement_water", "basement_table", "basement_pile", "basement_files"]:
		var made := Kit.make(kit, 0)
		check(made != null, "the kit %s is there" % kit)
		if made == null:
			continue
		for node in made.find_children("*", "Node3D", true, false):
			if node is KitItem and not (node as KitItem).prop.is_empty():
				props[(node as KitItem).prop] = true
		made.free()
	for prop: String in ["van_half", "car_seat_bench", "drip_stand", "med_monitor", "autoinjector_rack", "aug_workbench",
			"manipulator_arm", "oscilloscope", "battery_bank", "engine_generator", "teacher_cabinet", "teacher_desk",
			"chalkboard", "cot", "stool", "cookware", "server_heater", "radio_dish", "fridge_old", "cans", "sack",
			"crate_scrap", "aug_scrap_crate", "table_communal", "cardboard_stack", "wall_shelf", "wall_clock",
			"electrical_panel", "trash_bags", "bottles", "shoes", "bucket"]:
		check(props.has(prop), "§8к its %s" % prop)
		var flat := ResourceLoader.exists(ObstacleLook.PROPS_DIR.path_join(prop).path_join(KitItem.FLAT_FILE))
		check(ObstacleLook.scene_of(prop) != null or flat, "the model (or the flat picture) of %s in game/art/props" % prop)
	for prop: String in ["van_clinic", "server_cabinet", "gas_cylinder", "wall_monitor"]:
		check(not props.has(prop), "§8к no %s in its kits" % prop)
	check(ObstacleLook.scene_of(DoorLook.BLAST_MODEL) != null, "§8к.5 the blast door's model")
	check(ResourceLoader.exists(ObstacleLook.PROPS_DIR.path_join("server_heater").path_join(KitItem.FLAT_FILE)), "the heater's grille and coils (front_glow.png)")
	return true


## §8к.3: the power cables from the car's batteries to the bench, the teacher's
## cabinet and the heater; §8к.4: the screens of the plan on the
## teacher's desk.
func test_the_cables_and_the_plan() -> bool:
	var layout := _layout()
	var car := _kit_at(layout, "basement_clinic")
	var ends: Dictionary[String, bool] = {}
	var cables := 0
	for item: Dictionary in layout.decor:
		if item.get("kind", "") != "floor_cable":
			continue
		cables += 1
		var points: PackedVector2Array = item["points"]
		var start := points[0]
		check(car.grow(0.4).has_point(start), "a cable from the car: %s" % start)
		for kit: String in ["basement_bench", "basement_cabinet", "basement_heater"]:
			if _kit_at(layout, kit).grow(0.4).has_point(points[points.size() - 1]):
				ends[kit] = true
	check_eq(cables, 3, "three cables")
	check_eq(ends.size(), 3, "§8к.3 to the bench, the cabinet and the heater: %s" % [ends.keys()])
	var desk := _kit_at(layout, "basement_desk")
	var archive := _kit_at(layout, "basement_archive")
	var screens := 0
	var on_desk := 0
	for item: Dictionary in layout.decor:
		if item.get("kind", "") == "plan_screen":
			screens += 1
			on_desk += 1 if desk.has_point(item["at"]) else 0
			check(desk.has_point(item["at"]) or archive.has_point(item["at"]), "§8к.4 a screen of the plan on the desk or the archive by it: %s" % [item["at"]])
	check(screens >= 2 and screens <= 3 and on_desk >= 2, "§8к.4 two or three screens, two on the desk: %d, %d" % [screens, on_desk])
	return true


## Rules §8и: the hero walks to the door and to where he talks to each of the
## three; each at its work by its place - the engineer at the bench, the doctor
## by the car's seat, the teacher at the desk.
func test_the_hero_reaches_the_door_and_the_three() -> bool:
	var layout := _layout()
	var nav := RoomNav.new(layout)
	var hero := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
	check(layout.is_free(layout.player_spawn, 0.6), "the spawn free")
	var front := layout.doors[0] + layout.inward_normal(layout.doors[0]) * Door.DEPTH * 0.5
	var spots: Array[Vector2] = [front]
	var whos: Array[StringName] = []
	for place: Array in Basement.ALLIES:
		whos.append(place[0])
		var at: Vector2 = place[1]
		var talk: Vector2 = place[3]
		check(at.distance_to(talk) < BasementTalk.END_REACH, "%s: talked to from near it (the teacher across the desk)" % place[0])
		check(talk.distance_to(front) > BasementTalk.REACH * 2.0, "%s: its reach apart from the door's" % place[0])
		spots.append(talk)
	check_eq(whos, [BasementAlly.ENGINEER, BasementAlly.DOCTOR, BasementAlly.TEACHER] as Array[StringName], "§8и.1 all three")
	for spot in spots:
		var path := nav.find_path(hero, Vector3(spot.x, 0.0, spot.y))
		check(not path.is_empty() and Vector2(path[-1].x, path[-1].z).distance_to(spot) < BasementTalk.REACH * 0.5, "the hero walks to %s" % spot)
	check(_ally_at(BasementAlly.ENGINEER).distance_to(_kit_at(layout, "basement_bench").get_center()) < 2.0, "the engineer at his bench (his machine on the floor before it)")
	check(_ally_at(BasementAlly.DOCTOR).distance_to(_kit_at(layout, "basement_seat").get_center()) < 1.8, "the doctor by the seat")
	check(_ally_at(BasementAlly.TEACHER).distance_to(_kit_at(layout, "basement_desk").get_center()) < 1.2, "the teacher at the desk")
	return true


func _ally_at(who: StringName) -> Vector2:
	for place: Array in Basement.ALLIES:
		if place[0] == who:
			return place[1]
	return Vector2.INF


## §8з.2, §8к.6: the cold lamp on the right wall, no warm one at the car (its own
## colours, the author), the teacher's green gone (his own lamp, AllyFigure's),
## no red; none of the house's order.
## Built: the blast door in the north wall, the door's own frame and panel hidden;
## the plan's screens, amber on black; the heater's coils glowing.
func test_its_light_and_look() -> bool:
	var arena := Arena.new()
	arena.layout = _layout()
	add_node(arena)
	await physics_frames(3)
	var cage := arena.find_child("Lamp_Cage", true, false) as Node3D
	check(cage != null, "§8з.2 the cold lamp")
	if cage != null:
		check(arena.to_local(cage.global_position).x >= arena.layout.size.x * 0.5 - 1.5, "on the right wall")
	check(arena.find_child("Lamp_Desk", true, false) == null, "§8к.6 no green lamp over the desk")
	check(arena.find_child("Lamp_Clinic", true, false) == null, "no warm lamp of the car's: its own colours (the author)")
	for node in arena.find_children("*", "Light3D", true, false):
		var color := (node as Light3D).light_color
		check(not (color.r > 0.6 and color.g < 0.35 and color.b < 0.35), "§8з.2 no red light: %s %s" % [node.name, color])
		check(not (color.g > color.r + 0.1 and color.g > color.b + 0.1), "§8к.6 no green light: %s %s" % [node.name, color])
	check(arena.find_children("*", "LedBoard", true, false).is_empty() and tree.get_nodes_in_group(LedBoard.GROUP).filter(func(n: Node) -> bool: return arena.is_ancestor_of(n)).is_empty(), "no board of the Housekeeper's")
	for name: String in ["CentreLamp0", "CentreLamp1"]:
		check(arena.find_child(name, true, false) == null, "no lamp of the house's middle: %s" % name)
	for node in arena.find_children("*", "", true, false):
		var lowered := String(node.name).to_lower()
		check(not lowered.contains("poster") and not lowered.contains("holo") and not lowered.contains("upravdom") and not lowered.contains("tube"), "none of the house's order: %s" % node.name)
	# The blast door.
	var door := arena.get_doors()[0]
	var look := door.get_node_or_null(NodePath(DoorLook.NAME)) as DoorLook
	check(look != null and look.is_blast() and look.is_shut(), "§8к.5 the blast door in the doorway")
	for part: String in ["Frame", "Panel"]:
		var node := door.get_node_or_null(part) as Node3D
		check(node != null and not node.visible, "its own %s hidden" % part)
	# The plan's screens: amber on black, no red.
	var screens := tree.get_nodes_in_group(PlanScreen.GROUP).filter(func(n: Node) -> bool: return arena.is_ancestor_of(n))
	check(screens.size() >= 2, "§8к.4 the plan's screens built: %d" % screens.size())
	for node: Node in screens:
		var screen := node as PlanScreen
		check(screen.glass() != null, "its glass")
		var image := screen.picture().get_image()
		var lit := 0
		var black := 0
		for y in range(0, image.get_height(), 2):
			for x in range(0, image.get_width(), 2):
				var pixel := image.get_pixel(x, y)
				if pixel.v < 0.05:
					black += 1
					continue
				lit += 1
				check(pixel.h > 0.05 and pixel.h < 0.12, "amber, no red: %s" % pixel)
		check(lit > 60 and black > lit * 3, "lines on black: %d lit, %d black" % [lit, black])
	# The heater's coils.
	var coils := arena.find_child("Coils", true, false) as KitItem
	check(coils != null, "the heater's coils")
	if coils != null:
		var plane := coils.find_children("*", "MeshInstance3D", true, false)
		var material: StandardMaterial3D = null
		if not plane.is_empty():
			material = ((plane[0] as MeshInstance3D).mesh as QuadMesh).material as StandardMaterial3D
		check(material != null and material.emission_enabled and material.emission_texture != null, "they glow by their picture")
	return true
