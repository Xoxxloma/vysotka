## Rules §8г.1 (task 12): the props larger - `props/scale` times the knob of
## their category (furniture, appliances, junk); not the walls, columns,
## ducts, mains, stage, nor the litter; the hazards with their bodies and
## reach; a room reads the knobs when it is made. Till the islands (§8г.2-5)
## the default is 1.0 (the lead); the ventilation's places already hold their
## rules grown to the rules' 1.3.
extends TestCase

const SOURCE := &"test_prop_scale"
const RULES_SCALE := 1.3


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)


func _grown(factor: float) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"props/scale", Tuning.Op.SET, factor)


func test_the_knobs_and_the_categories() -> bool:
	for key: StringName in PropScale.TUNING:
		check_near(PropScale.tuned(key), PropScale.TUNING[key], "%s at its default" % key, 0.0001)
	check_near(PropScale.TUNING[&"props/scale"], 1.0, "1.0 till the islands (the lead)", 0.0001)
	for key: StringName in [&"props/scale_furniture", &"props/scale_appliance", &"props/scale_junk"]:
		check_near(PropScale.TUNING[key], 1.0, "%s 1" % key, 0.0001)
	# Every kit has its category said (NONE too): a new kit cannot slip by.
	for file in DirAccess.get_files_at(Kit.DIR):
		if file.ends_with(".tscn"):
			check(PropScale.KITS.has(file.get_basename()), "the kit %s has its category" % file.get_basename())
	# And every model a room puts by itself.
	for id in RoomTemplates.IDS:
		var layout := RoomTemplates.make(id)
		for item in layout.decor:
			if item.get("kind") == "model":
				check(PropScale.MODELS.has(String(item["model"])), "%s: the model %s has its category" % [id, item["model"]])
		for kind in layout.obstacle_kinds:
			if String(kind).begins_with(ObstacleLook.THINGS_PREFIX):
				for name in String(kind).trim_prefix(ObstacleLook.THINGS_PREFIX).split(","):
					if name != "":
						check(PropScale.MODELS.has(name), "%s: the prop %s has its category" % [id, name])
	_grown(RULES_SCALE)
	check_near(PropScale.of(PropScale.FURNITURE), 1.3, "a prop x props/scale", 0.0001)
	check_near(PropScale.of(PropScale.NONE), 1.0, "not a prop: as it is", 0.0001)
	Tuning.add_modifier(SOURCE, &"props/scale_junk", Tuning.Op.SET, 1.5)
	check_near(PropScale.of(PropScale.JUNK), 1.95, "times its category's knob", 0.0001)
	check_near(PropScale.of_kit("stage"), 1.0, "the stage is no prop")
	check_near(PropScale.of_kit("wall_pipes"), 1.0, "nor the house's pipes")
	return true


func test_a_room_grows_its_props_not_its_walls() -> bool:
	var plain := RoomTemplates.make(PlaceRooms.VENT_BOX)
	_grown(RULES_SCALE)
	var grown := RoomTemplates.make(PlaceRooms.VENT_BOX)
	check_eq(grown.obstacles.size(), plain.obstacles.size(), "control: the same things")
	var half := grown.size * 0.5
	for index in grown.obstacles.size():
		var kind := grown.obstacle_kind(index)
		var before := plain.obstacles[index]
		var after := grown.obstacles[index]
		var factor := PropScale.of_obstacle(kind)
		check_near(grown.obstacle_scale(index), factor, "%s: its scale kept for its look" % kind, 0.0001)
		check(after.size.is_equal_approx(before.size * factor), "%s: %s -> %s" % [kind, before.size, after.size])
		if factor == 1.0:
			check(after.is_equal_approx(before), "%s stays as it was" % kind)
			continue
		check(Rect2(-half, grown.size).grow(0.001).encloses(after), "%s stays in the room" % kind)
		for side: Array in [[before.position.x + half.x, after.position.x + half.x], [half.x - before.end.x, half.x - after.end.x], [before.position.y + half.y, after.position.y + half.y], [half.y - before.end.y, half.y - after.end.y]]:
			if float(side[0]) < PropScale.WALL_TOUCH:
				check(float(side[1]) < PropScale.WALL_TOUCH, "%s: against its wall still" % kind)
	check(grown.obstacle_kinds.has(&"kit:junk") and PropScale.of_kit("junk") > 1.2, "control: a kit grew")
	return true


func test_a_room_reads_the_knobs_when_it_is_made() -> bool:
	_grown(RULES_SCALE)
	var made := RoomTemplates.make(PlaceRooms.VENT_BOX)
	var index := made.obstacle_kinds.find(&"kit:junk")
	var size := made.obstacles[index].size
	_grown(1.0)
	check(made.obstacles[index].size.is_equal_approx(size), "a room made keeps its things")
	var next := RoomTemplates.make(PlaceRooms.VENT_BOX)
	check(next.obstacles[index].size.is_equal_approx(size / RULES_SCALE), "the next room as the knob says now")
	return true


func test_a_kit_grows_but_its_litter() -> bool:
	var plain := Kit.make("junk", 7)
	var grown := Kit.make("junk", 7, RULES_SCALE)
	add_node(plain)
	add_node(grown)
	check(grown.scale.is_equal_approx(Vector3.ONE * RULES_SCALE), "a kit on the floor grows whole")
	for node in grown.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item != null and PropScale.is_litter(item.size):
			check(item.global_transform.basis.get_scale().is_equal_approx(Vector3.ONE), "its litter keeps its size: %s" % item.name)
	var table := Kit.make("dining_table", 7, RULES_SCALE)
	add_node(table)
	var litter := 0
	for node in table.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item != null and PropScale.is_litter(item.size):
			litter += 1
			check(item.global_transform.basis.get_scale().is_equal_approx(Vector3.ONE), "the table's papers keep their size: %s" % item.name)
	check(litter > 0, "control: the table has its papers")
	var eye := Kit.make("upravdom_eye", 7)
	var big_eye := Kit.make("upravdom_eye", 7, RULES_SCALE)
	add_node(eye)
	add_node(big_eye)
	check(big_eye.scale.is_equal_approx(Vector3.ONE), "a kit on a wall is not scaled whole")
	var body := eye.find_child("Body", true, false) as KitItem
	var big_body := big_eye.find_child("Body", true, false) as KitItem
	check(big_body.size.is_equal_approx(body.size * RULES_SCALE), "its things grow")
	check(big_body.position.is_equal_approx(body.position), "where they hang")
	return true


func test_a_hazard_grows_with_its_reach() -> bool:
	var plain := EnvTarget.new()
	plain.kind = EnvTarget.KIND_BARREL
	plain.point = Vector2(0.0, 0.0)
	add_node(plain)
	_grown(RULES_SCALE)
	var grown := EnvTarget.new()
	grown.kind = EnvTarget.KIND_BARREL
	grown.point = Vector2(4.0, 0.0)
	add_node(grown)
	await frames(1)
	check_near(grown._scale, PropScale.of_model("barrel"), "a barrel is a prop", 0.0001)
	check(grown._size.is_equal_approx(plain._size * RULES_SCALE), "its body: %s -> %s" % [plain._size, grown._size])
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	creep.setup(null, null)
	add_node(creep)
	var reach := EnvTarget.BARREL_REACH * RULES_SCALE
	creep.global_position = Vector3(4.0 + creep.body_radius + reach - 0.05, 0.0, 0.0)
	await physics_frames(1)
	check(grown.touches(creep), "its reach grew with it")
	creep.global_position = Vector3(creep.body_radius + reach - 0.05, 0.0, 0.0)
	await physics_frames(1)
	check(not plain.touches(creep), "control: the plain one's did not")
	return true


## §8г.5: no islands in the ventilation - its places hold their rules grown.
func test_the_ventilation_holds_its_rules_grown() -> bool:
	_grown(RULES_SCALE)
	for id: StringName in PlaceRooms.VENTS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var half := layout.size * 0.5
			for index in layout.obstacles.size():
				var rect := layout.obstacles[index]
				check(not layout.has_shaft() or not rect.intersects(layout.shaft), "%s: %s off the shaft" % [label, layout.obstacle_kind(index)])
				if PropScale.of_obstacle(layout.obstacle_kind(index)) == 1.0:
					continue
				for gap: float in [rect.position.x + half.x, half.x - rect.end.x, rect.position.y + half.y, half.y - rect.end.y]:
					check(gap < 0.5 or gap >= 1.6, "%s: %s leaves no trap to a wall: %.2f" % [label, layout.obstacle_kind(index), gap])
			for index in layout.entry_points.size():
				var at := layout.entry_points[index]
				check(layout.is_free(at + layout.inward_normal(at) * EntryPoint.DEPTH, 0.45), "%s: the floor before %s free" % [label, at])
			for at in layout.barrels:
				check(layout.is_free(at, 0.5), "%s: the barrel %s off the things" % [label, at])
			var nav := RoomNav.new(layout)
			for spawn in layout.enemy_spawns:
				check(layout.is_free(spawn, 0.7), "%s: the spawn %s free" % [label, spawn])
				var route := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
				check(not route.is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
	return true
