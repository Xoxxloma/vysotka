extends TestCase
## The look of the rooms (game/art/room_look.gd, D-037): it changes what is
## drawn and nothing else. Without the art the room is the grey room it was;
## with it the bodies, their shapes and layers, the doors, the shaft and the
## routes are exactly the same; nothing in it is a signal colour.
## A clone without Git LFS has no art: the checks of the dressed room are skipped.

## The hues of the signals (art bible, section 2): red, turquoise, violet.
const SIGNAL_HUES: Array[float] = [0.0, 0.5, 0.78]
const HUE_WIDTH := 0.06
const SIGNAL_SATURATION := 0.45


func _arena(id: StringName, mirrored: bool, dressed: bool) -> Arena:
	var before := RoomLook.enabled
	RoomLook.enabled = dressed
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id, mirrored)
	add_node(arena)
	RoomLook.enabled = before
	return arena


## Every body of the room: its path, layers and its shapes where they are.
func _bodies(arena: Arena) -> PackedStringArray:
	var out := PackedStringArray()
	for node in arena.find_children("*", "CollisionObject3D", true, false):
		var body := node as CollisionObject3D
		var line := "%s layer %d mask %d at %s" % [arena.get_path_to(body), body.collision_layer, body.collision_mask, body.global_position.snappedf(0.001)]
		for child in body.find_children("*", "CollisionShape3D", false, false):
			var shape := child as CollisionShape3D
			var box := shape.shape as BoxShape3D
			line += " | %s %s" % [shape.global_position.snappedf(0.001), box.size.snappedf(0.001) if box != null else shape.shape.get_class()]
		out.append(line)
	out.sort()
	return out


static func _is_signal(colour: Color) -> bool:
	if colour.s < SIGNAL_SATURATION or colour.v < 0.2:
		return false
	for hue in SIGNAL_HUES:
		if absf(fposmod(colour.h - hue + 0.5, 1.0) - 0.5) < HUE_WIDTH:
			return true
	return false


func test_without_the_art_the_room_is_the_grey_room() -> bool:
	var arena := _arena(&"open", false, false)
	await physics_frames(1)
	var geometry := arena.get_node(^"Geometry")
	check(geometry.get_node_or_null(NodePath(RoomLook.LOOK_NAME)) == null, "nothing is added")
	check(geometry.get_node_or_null(^"AccentWest") != null and geometry.get_node_or_null(^"AccentEast") != null, "the two lamps of the grey room stay")
	var floor_mesh := geometry.get_node(^"Floor").find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D
	check(floor_mesh.material_override == null, "the floor keeps its own grey")
	check_eq((floor_mesh.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color, Palette.FLOOR, "of the palette")
	var before := RoomLook.enabled
	RoomLook.enabled = false
	var stage := Node3D.new()
	add_node(stage)
	Stage.add_lighting(stage)
	RoomLook.enabled = before
	var world := stage.get_node(^"WorldEnvironment") as WorldEnvironment
	check_eq(world.environment.ambient_light_color, Stage.COLOR_AMBIENT, "and the light is the grey room's")
	return true


func test_the_look_changes_no_body_door_shaft_or_route() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: nothing to compare")
		return true
	for id in RoomTemplates.IDS:
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var grey := _arena(id, mirrored, false)
			var dressed := _arena(id, mirrored, true)
			await physics_frames(1)
			check_eq(_bodies(dressed), _bodies(grey), "%s: the same bodies, layers and shapes" % label)
			check_eq(dressed.get_doors().size(), grey.get_doors().size(), "%s: the same doors" % label)
			check_eq(dressed.get_shaft(), grey.get_shaft(), "%s: the same shaft" % label)
			var spots := grey.get_enemy_spawns()
			for spot in spots:
				check_eq(dressed.nav.find_path(spot, dressed.get_player_spawn()), grey.nav.find_path(spot, grey.get_player_spawn()), "%s: the same route from %s" % [label, spot])
			grey.queue_free()
			dressed.queue_free()
			await physics_frames(1)
	return true


func test_the_dressed_room() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: the room stays grey")
		return true
	var arena := _arena(&"courtyard", false, true)
	await physics_frames(1)
	var geometry := arena.get_node(^"Geometry")
	var look := geometry.get_node_or_null(NodePath(RoomLook.LOOK_NAME))
	check(look != null, "the look is added")
	if look == null:
		return true
	check(geometry.get_node_or_null(^"AccentWest") == null or geometry.get_node(^"AccentWest").is_queued_for_deletion(), "the lamps of the grey room give way")
	var floor_mesh := geometry.get_node(^"Floor").find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D
	var tiles := floor_mesh.material_override as StandardMaterial3D
	check(tiles != null and tiles.albedo_texture != null and tiles.uv1_world_triplanar, "the floor is tiles, laid by the world")
	var wall := geometry.get_node(^"WallNorth").find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D
	var paint := wall.material_override as StandardMaterial3D
	check(paint != null and paint.albedo_texture != null, "the walls are painted with the picture")
	var lights := look.find_children("*", "OmniLight3D", false, false)
	var tubes := look.find_children("NeonTube*", "MeshInstance3D", false, false)
	check(tubes.size() >= 2 and tubes.size() == lights.size(), "a light to every neon tube, two at least: %d, %d" % [tubes.size(), lights.size()])
	var shadowed := 0
	for node in lights:
		if (node as Light3D).shadow_enabled:
			shadowed += 1
	check(shadowed <= RoomLook.SHADOWED_TUBES, "few lights cast shadows: %d" % shadowed)
	for node in look.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		check(mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s casts no shadow" % mesh.name)
	var stage := Node3D.new()
	add_node(stage)
	check(RoomLook.add_lighting(stage), "with the art the light is the flat's")
	var world := stage.get_node(^"WorldEnvironment") as WorldEnvironment
	check_eq(world.environment.ambient_light_color, RoomLook.COLOR_AMBIENT, "cold and dark")
	check_eq(stage.find_children("*", "DirectionalLight3D", false, false).size(), 1, "one moonlight")
	return true


func test_nothing_of_the_look_is_a_signal_colour() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	var arena := _arena(&"block", false, true)
	await physics_frames(1)
	var geometry := arena.get_node(^"Geometry")
	for node in geometry.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var material := mesh.material_override as StandardMaterial3D
		if material == null:
			continue
		check(not _is_signal(material.albedo_color), "%s is no signal colour: %s" % [mesh.name, material.albedo_color])
	for node in geometry.find_children("*", "Light3D", true, false):
		check(not _is_signal((node as Light3D).light_color), "%s is no signal light" % node.name)
	# The picture of the wall: no pixel of a signal colour.
	var image := (load(RoomLook.WALL_TEXTURE_PATH) as Texture2D).get_image()
	if image.is_compressed():
		image.decompress()
	var signals := 0
	for y in range(0, image.get_height(), 16):
		for x in range(0, image.get_width(), 16):
			if _is_signal(image.get_pixel(x, y)):
				signals += 1
	check_eq(signals, 0, "the wall has no signal colour in it")
	return true
