extends TestCase
## The look of the rooms (game/art/room_look.gd, D-037): it changes what is
## drawn and nothing else. Without the art the room is the grey room it was;
## with it the bodies, their shapes and layers, the doors, the shaft and the
## routes are exactly the same; nothing in it is a signal colour.
## A clone without Git LFS has no art: the checks of the dressed room are skipped.

## What a signal colour is: the palette of the acceptance (test_qa_colors.gd,
## signal_of(): red, turquoise, violet and the elite's gold), so the two checks
## never disagree (Q-8).
const QaColors := preload("res://tests/qa/test_qa_colors.gd")
## The share of a prop's picture that may come out of the compression near red.
const SPECKS_SHARE := 0.0005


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
	return QaColors.signal_of(colour) != &""


func test_without_the_art_the_room_is_the_grey_room() -> bool:
	var arena := _arena(&"open", false, false)
	await physics_frames(1)
	var geometry := arena.get_node(^"Geometry")
	check(geometry.get_node_or_null(NodePath(RoomLook.LOOK_NAME)) == null, "nothing is added")
	for door in arena.get_doors():
		check(door.get_node_or_null(NodePath(DoorLook.NAME)) == null, "the doors stay plain")
	var pit := geometry.get_node(^"Shaft/Pit") as MeshInstance3D
	check(pit.visible, "the shaft stays a black sheet")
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
	# Q-34: each tube's light on the room and its twin on the figures alone.
	var all_lights := look.find_children("*", "OmniLight3D", false, false)
	var lights := all_lights.filter(func(light: Node) -> bool: return (light as Light3D).light_cull_mask != RoomLook.FIGURES_ONLY)
	var twins := all_lights.filter(func(light: Node) -> bool: return (light as Light3D).light_cull_mask == RoomLook.FIGURES_ONLY)
	var tubes := look.find_children("NeonTube*", "MeshInstance3D", false, false)
	check(tubes.size() >= 2 and tubes.size() == lights.size(), "a light to every neon tube, two at least: %d, %d" % [tubes.size(), lights.size()])
	check_eq(twins.size(), lights.size(), "Q-34 a twin on the figures to every tube's light")
	check(lights.all(func(light: Node) -> bool: return (light as Light3D).light_cull_mask & RoomLook.FIGURES_ONLY == 0), "Q-34 the tubes' own light on the room, not the figures")
	var shadowed := 0
	for node in lights:
		if (node as Light3D).shadow_enabled:
			shadowed += 1
	check(shadowed <= RoomLook.SHADOWED_TUBES, "few lights cast shadows: %d" % shadowed)
	# The tubes and the cut of the walls cast no shadow (the junk on the obstacles does).
	for node in look.find_children("*", "MeshInstance3D", false, false):
		var mesh := node as MeshInstance3D
		check(mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s casts no shadow" % mesh.name)
	var stage := Node3D.new()
	add_node(stage)
	check(RoomLook.add_lighting(stage), "with the art the light is the flat's")
	var world := stage.get_node(^"WorldEnvironment") as WorldEnvironment
	check_eq(world.environment.ambient_light_color, RoomLook.COLOR_AMBIENT, "cold and dark")
	var directional := stage.find_children("*", "DirectionalLight3D", false, false)
	check_eq(directional.filter(func(node: Node) -> bool: return node.is_in_group(RoomLook.MOON_GROUP)).size(), 1, "one moonlight")
	# Q-34: the moon on the room, the figures' own moon a share of it; the floor's
	# fill from above on no figure, its energy the F1 knob's, live.
	var moon := stage.get_node_or_null(^"KeyLight") as DirectionalLight3D
	check(moon != null and moon.light_cull_mask & RoomLook.FIGURES_ONLY == 0, "Q-34 the moon lights the room, not the figures")
	var figure_moon := stage.get_node_or_null(^"FigureMoon") as DirectionalLight3D
	check(figure_moon != null and figure_moon.light_cull_mask == RoomLook.FIGURES_ONLY, "Q-34 the figures' moon lights them alone")
	if moon != null and figure_moon != null:
		check(is_equal_approx(figure_moon.light_energy, moon.light_energy * Tuning.f(RoomLook.FIGURE_MOON_KEY, RoomLook.FIGURE_MOON)), "Q-34 the figures' moon light/figure_moon of the moon")
	var fill := stage.get_node_or_null(^"FloorFill") as TunedLight
	check(fill != null and fill.light_cull_mask & RoomLook.FIGURES_ONLY == 0, "Q-34 the floor's fill lights no figure")
	if fill != null:
		var was := Tuning.base(RoomLook.FLOOR_FILL_KEY, RoomLook.FLOOR_FILL_ENERGY)
		Tuning.set_value(RoomLook.FLOOR_FILL_KEY, 0.25)
		check(is_equal_approx(fill.light_energy, 0.25), "the floor's fill follows light/floor_fill live: %.2f" % fill.light_energy)
		Tuning.set_value(RoomLook.FLOOR_FILL_KEY, was)
		fill.set_share(0.0)
		check(not fill.visible, "none of it where the room has none (the ventilation)")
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


## D-037, piece 3: every obstacle of every template is a plinth of its exact
## footprint with junk on it, no wider than the footprint and lower than the
## obstacle; the grey box is hidden, the body stays (see the test of the bodies).
func test_the_obstacles_are_junk_on_a_plinth() -> bool:
	if not RoomLook.available() or ObstacleLook.available_props().is_empty():
		check(true, "no art in this clone: the obstacles stay grey boxes")
		return true
	check_eq(ObstacleLook.available_props().size(), ObstacleLook.PROPS.size(), "every prop of the junk loads")
	for id in RoomTemplates.IDS:
		var arena := _arena(id, false, true)
		await physics_frames(1)
		var layout := arena.layout
		var look := arena.get_node(^"Geometry").get_node(NodePath(RoomLook.LOOK_NAME))
		for index in layout.obstacles.size():
			var rect := layout.obstacles[index]
			var label := "%s obstacle %d" % [id, index]
			var body := arena.get_node(^"Geometry").get_node(NodePath("Obstacle%d" % index))
			var holder := look.get_node_or_null(NodePath("Obstacle%d" % index)) as Node3D
			check(holder != null, "%s: dressed" % label)
			if holder == null:
				continue
			if layout.obstacle_kind(index) == CorridorTemplate.WALL and minf(rect.size.x, rect.size.y) >= ObstacleLook.ROOF_FROM:
				# Task 5, the author: a block of the flats is the flats in a cut.
				for node in body.find_children("*", "MeshInstance3D", false, false):
					check(not (node as MeshInstance3D).visible, "%s: the block's box is hidden" % label)
				check(holder.get_node_or_null(^"FlatWalls") != null and holder.get_node_or_null(^"FlatCuts") != null, "%s: the flats' walls and their cut" % label)
				check(not holder.find_children("FlatFloor*", "", false, false).is_empty(), "%s: the flats' floors" % label)
				continue
			if layout.obstacle_kind(index) in [PlaceRooms.DUCT_WALL, PlaceRooms.DUCT]:
				# Task 10, the vents' net: the steel between the ducts in a cut, low;
				# task 13 (§8д.8): the chambers' concrete ducts as well, at vent/mass_height.
				for node in body.find_children("*", "MeshInstance3D", false, false):
					check(not (node as MeshInstance3D).visible, "%s: the box is hidden" % label)
				var sides := holder.get_node_or_null(^"DuctWall") as MeshInstance3D
				check(sides != null and sides.material_override == RoomLook.wall_material_of(layout), "%s: the duct's riveted sheet" % label)
				if sides != null:
					var drawn := sides.global_transform * sides.get_aabb()
					check_near(drawn.end.y, ObstacleLook.mass_height(), "%s: cut %.1f m high" % [label, ObstacleLook.mass_height()], 0.01)
					check(rect.grow(0.01).encloses(Rect2(drawn.position.x, drawn.position.z, drawn.size.x, drawn.size.z)), "%s: as wide as its body" % label)
				# The author after task 12: the dark of the cut read as holes - a slab of the concrete on it.
				var cut := holder.get_node_or_null(^"Cut") as MeshInstance3D
				check(cut != null and (cut.mesh as PlaneMesh).material == DuctSurfaces.concrete(), "%s: the concrete on the cut, not a hole's dark" % label)
				if cut != null:
					check_near((cut.mesh as PlaneMesh).size.x * (cut.mesh as PlaneMesh).size.y, rect.get_area(), "%s: all over its top" % label, 0.01)
				continue
			if layout.obstacle_kind(index) == RoomTemplates.PILLAR:
				# Task 27, §5: a column of the house - its base wider, its chamfered shaft
				# as its body, its cornice up to the walls' top, of the walls' material;
				# its body's grey box hidden.
				for node in body.find_children("*", "MeshInstance3D", false, false):
					check(not (node as MeshInstance3D).visible, "%s: the column's body box hidden" % label)
				var column := holder.get_node_or_null(^"Column")
				check(column != null, "%s: a column" % label)
				if column != null:
					var shaft := column.get_node_or_null(^"Shaft") as MeshInstance3D
					var base := column.get_node_or_null(^"Base") as MeshInstance3D
					var cornice := column.get_node_or_null(^"Cornice") as MeshInstance3D
					var cut := column.get_node_or_null(^"Cut") as MeshInstance3D
					check(shaft != null and base != null, "%s: base, shaft" % label)
					if shaft != null and base != null:
						check(shaft.material_override == RoomLook.wall_material_of(layout), "%s: the shaft of the walls' material" % label)
						var drawn := shaft.global_transform * shaft.get_aabb()
						check_near(drawn.size.x, rect.size.x, "%s: the shaft as wide as its body" % label, 0.01)
						var wide := base.global_transform * base.get_aabb()
						check_near(wide.size.x - rect.size.x, ObstacleLook.COLUMN_PLINTH_OUT * 2.0, "%s: the base wider" % label, 0.01)
						if rect.get_center().y > 0.0:
							# The author (7 December, the critic): south of the middle cut, the
							# ducts' concrete on it (the walls' dark read a hole); its body whole.
							check(cornice == null and cut != null, "%s: south of the middle - cut, no cornice" % label)
							check_near(drawn.end.y, ObstacleLook.COLUMN_CUT, "%s: cut %.1f m high" % [label, ObstacleLook.COLUMN_CUT], 0.01)
							check(cut != null and cut.material_override == DuctSurfaces.concrete(), "%s: the concrete on the cut, not a hole's dark" % label)
							var whole := (body.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D).shape as BoxShape3D
							check(whole != null and whole.size.y >= layout.obstacle_height - 0.01, "%s: its body whole (%.1f m), not cut" % [label, layout.obstacle_height])
						else:
							check(cornice != null and cut == null, "%s: north of the middle - its cornice" % label)
							if cornice != null:
								var cap := cornice.global_transform * cornice.get_aabb()
								check_near(cap.end.y, Arena.WALL_HEIGHT, "%s: up to the walls' top" % label, 0.01)
				continue
			if layout.obstacle_kind(index) == CorridorTemplate.WALL:
				# Task 3: the corridor's walls, up to the ceiling (task 10: the vents'
				# net's of its steel).
				for node in body.find_children("*", "MeshInstance3D", false, false):
					var box := node as MeshInstance3D
					check(box.visible and box.material_override == RoomLook.wall_material_of(layout), "%s: a column of the walls' concrete" % label)
				var column := holder.get_node_or_null(^"Column") as MeshInstance3D
				check(column != null, "%s: up to the ceiling" % label)
				if column != null:
					var drawn := column.global_transform * column.get_aabb()
					check(rect.grow(0.01).encloses(Rect2(drawn.position.x, drawn.position.z, drawn.size.x, drawn.size.z)), "%s: as wide as its body" % label)
					check_near(drawn.end.y, ObstacleLook.PILLAR_HEIGHT, "%s: %.0f m high" % [label, ObstacleLook.PILLAR_HEIGHT], 0.01)
				continue
			for node in body.find_children("*", "MeshInstance3D", false, false):
				check(not (node as MeshInstance3D).visible, "%s: the grey box is hidden" % label)
			var kind := String(layout.obstacle_kind(index))
			if kind.begins_with(ObstacleLook.KIT_PREFIX):
				# Task 5: a kit of things, no plinth.
				check(holder.get_node_or_null(^"Plinth") == null, "%s: no plinth under a kit" % label)
				check(holder.find_children("*", "Kit", true, false).size() + holder.get_children().filter(func(n: Node) -> bool: return n is Kit).size() >= 1, "%s: the kit is there" % label)
				continue
			if kind.begins_with(ObstacleLook.THINGS_PREFIX) or kind == String(PlaceRooms.SCAFFOLD) or kind == String(PlaceRooms.MAINS):
				# Task 4: a thing of the place (or the scaffolding; task 6: the mains) stands on the floor, no plinth.
				check(holder.get_node_or_null(^"Plinth") == null, "%s: no plinth under a thing of the place" % label)
				check(holder.find_children("*", "MeshInstance3D", true, false).size() >= 1, "%s: the thing is there" % label)
				continue
			var plinth := holder.get_node(^"Plinth") as MeshInstance3D
			var slab := plinth.mesh as BoxMesh
			check(slab.size.x == rect.size.x and slab.size.z == rect.size.y, "%s: the plinth is the footprint" % label)
			check(Vector2(plinth.global_position.x, plinth.global_position.z).is_equal_approx(rect.get_center()), "%s: and lies on it" % label)
			var props := 0
			for node in holder.find_children("*", "MeshInstance3D", true, false):
				if node == plinth:
					continue
				var mesh := node as MeshInstance3D
				var drawn := mesh.global_transform * mesh.get_aabb()
				var footprint := Rect2(drawn.position.x, drawn.position.z, drawn.size.x, drawn.size.z)
				check(rect.grow(0.05).encloses(footprint), "%s: %s keeps within the footprint" % [label, mesh.name])
				check(drawn.end.y <= layout.obstacle_height + 0.01, "%s: and below the top of the obstacle" % label)
				props += 1
			check(props >= 1, "%s: junk on it" % label)
		arena.queue_free()
		await physics_frames(1)
	return true


func test_the_junk_wears_no_signal_colour() -> bool:
	for name: String in ObstacleLook.available_props():
		var scene := load(ObstacleLook.model_path(name)) as PackedScene
		var root := scene.instantiate() as Node3D
		var signals := 0
		var looked := 0
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			for surface in mesh.get_surface_count():
				var material := mesh.surface_get_material(surface) as BaseMaterial3D
				if material == null or material.albedo_texture == null:
					continue
				check(not _is_signal(material.albedo_color), "%s: no signal tint" % name)
				var image := material.albedo_texture.get_image()
				if image.is_compressed():
					image.decompress()
				for y in range(0, image.get_height(), 8):
					for x in range(0, image.get_width(), 8):
						looked += 1
						if _is_signal(image.get_pixel(x, y)):
							signals += 1
		# Its red was dulled to rust; the block compression of the import leaves a
		# speck or two near the line, never an area.
		check(signals <= looked * SPECKS_SHARE, "%s: no signal colour in its picture: %d of %d points" % [name, signals, looked])
		root.free()
	check(true, "control: the props were looked at")
	return true


## D-037, piece 4: a closed door is a pair of iron leaves in its doorway; open,
## they are gone and the lit doorway and its sign show. The door itself (its
## panel, sign and trigger) is untouched.
func test_the_doors_are_iron_leaves_until_they_open() -> bool:
	if not RoomLook.available() or ObstacleLook.scene_of(DoorLook.MODELS[0]) == null:
		check(true, "no art in this clone: the doors stay plain")
		return true
	var arena := _arena(&"open", false, true)
	await physics_frames(1)
	var doors := arena.get_doors()
	check(doors.size() >= 1, "control: the room has doors")
	for door in doors:
		var look := door.get_node_or_null(NodePath(DoorLook.NAME)) as DoorLook
		check(look != null, "%s is dressed" % door.name)
		if look == null:
			continue
		var leaves := look.find_children("Leaf*", "", true, false)
		check_eq(leaves.size(), 2, "%s: two leaves" % door.name)
		check(look.is_shut(), "%s: closed, the leaves stand in the doorway" % door.name)
		for leaf: Node in leaves:
			for node in leaf.find_children("*", "MeshInstance3D", true, false):
				var mesh := node as MeshInstance3D
				var drawn := door.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
				check(absf(drawn.position.x) <= Door.WIDTH * 0.5 + 0.01 and drawn.end.x <= Door.WIDTH * 0.5 + 0.01, "%s: the leaves stay in the doorway's width" % door.name)
				check(drawn.end.y <= Door.HEIGHT + 0.01, "%s: and its height" % door.name)
	doors[0].open(Door.KIND_REST, "ОТДЫХ")
	await frames(2)
	var opened := doors[0].get_node(NodePath(DoorLook.NAME)) as DoorLook
	check(not opened.is_shut(), "open: the leaves are gone")
	check((doors[0].get_node(^"Label") as Label3D).visible, "and the sign shows")
	check((doors[0].get_node(^"Panel") as MeshInstance3D).visible, "over the lit doorway")
	doors[0].close()
	await frames(2)
	check(opened.is_shut(), "closed again: the leaves are back")
	return true


## D-037, piece 4: the shaft is a dark well through a hole in the drawn floor;
## the floor round it is whole, the black sheet hidden, the edge as it was.
func test_the_shaft_is_a_well_through_the_floor() -> bool:
	if not RoomLook.available():
		check(true, "no art in this clone: the shaft stays a black sheet")
		return true
	for id in RoomTemplates.FIGHT_IDS:
		var arena := _arena(id, false, true)
		await physics_frames(1)
		var layout := arena.layout
		var geometry := arena.get_node(^"Geometry")
		var hole := layout.shaft
		check((geometry.get_node(^"Shaft/Pit") as MeshInstance3D).visible == false, "%s: the black sheet is hidden" % id)
		# Task 4 (rule 5): no white and black edge; a steel one, a fence, a cable, a light.
		check(not (geometry.get_node(^"Shaft/Rail") as Node3D).visible, "%s: the striped edge is gone" % id)
		var steel := geometry.get_node(NodePath(RoomLook.LOOK_NAME)).get_node_or_null(NodePath(ShaftLook.EDGE_NAME))
		if layout.railings:
			check(steel != null and steel.get_node_or_null(^"Cable") != null and steel.get_node_or_null(^"Glow") != null, "%s: the steel edge, the cable, the light from below" % id)
		else:
			# Rules §8г.20: the ventilation's shaft torn in the sheet steel, dark inside.
			check(steel != null and steel.get_node_or_null(^"Cable") != null and steel.get_node_or_null(^"Glow") == null, "%s: the torn edge, the cable, no light" % id)
		var floor_body := geometry.get_node(^"Floor")
		check(not (floor_body.find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D).visible, "%s: the floor's box is hidden" % id)
		var around := floor_body.get_node_or_null(NodePath(ShaftLook.FLOOR_NAME))
		check(around != null, "%s: the floor is drawn round the hole" % id)
		if around != null:
			var area := 0.0
			for node in around.find_children("*", "MeshInstance3D", false, false):
				var mesh := node as MeshInstance3D
				var drawn := mesh.global_transform * mesh.get_aabb()
				var piece := Rect2(drawn.position.x, drawn.position.z, drawn.size.x, drawn.size.z)
				check(not piece.intersects(hole.grow(-0.001)), "%s: no slab over the hole" % id)
				for hatch in layout.hatches:
					check(not piece.intersects(hatch.grow(-0.001)), "%s: no slab over a hatch (task 27, §6)" % id)
				check_near(drawn.end.y, 0.0, "%s: the slabs are the floor's top" % id, 0.001)
				area += piece.get_area()
			var floor_area := (layout.size.x + Arena.WALL_THICKNESS * 2.0) * (layout.size.y + Arena.WALL_THICKNESS * 2.0)
			var holes_area := hole.get_area()
			for hatch in layout.hatches:
				holes_area += hatch.get_area()
			check_near(area, floor_area - holes_area, "%s: and cover all of it but the hole and the hatches" % id, 0.01)
		var well := geometry.get_node(NodePath(RoomLook.LOOK_NAME)).get_node_or_null(NodePath(ShaftLook.WELL_NAME)) as MeshInstance3D
		check(well != null, "%s: the well goes down" % id)
		if well != null:
			var depth := well.get_aabb()
			check_near(depth.position.y, -ShaftLook.PIT_DEPTH, "%s: %.0f m down" % [id, ShaftLook.PIT_DEPTH], 0.01)
			check(Rect2(depth.position.x, depth.position.z, depth.size.x, depth.size.z).is_equal_approx(hole), "%s: as wide as the shaft" % id)
		arena.queue_free()
		await physics_frames(1)
	return true


## Task 13 (the lead on the sheet of the assemblies): from the camera at 55°
## a lamp's shade 2.6 m up lay on the thing under it - dark a hole in the floor
## (in the ducts a real danger), light a plate on the thing. Every lamp of every
## place draws no body, only its light.
func test_a_lamp_is_its_light_alone() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: no lamps to look at")
		return true
	var lamps := 0
	for id: StringName in PlaceRooms.IDS + [PlaceRooms.BOSS] as Array[StringName]:
		var arena := _arena(id, false, true)
		await physics_frames(1)
		for node in arena.find_children("Lamp*", "Node3D", true, false):
			if node.get_node_or_null(^"LampLight") == null:
				continue
			lamps += 1
			check(node.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s %s: no body over the thing under it" % [id, node.name])
			check(node.get_node(^"LampLight") is SpotLight3D, "%s %s: its light" % [id, node.name])
		arena.queue_free()
		await physics_frames(1)
	check(lamps >= PlaceRooms.IDS.size(), "the places' lamps were looked at: %d" % lamps)
	return true


## R-69: the north wall's tube a neon assembly took the place of
## (layout.taken_tube, an index of RoomLook.tube_places()) comes down with its
## light; the other tubes stay. -1 takes nothing.
func test_a_taken_tube_comes_down() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: no tubes to look at")
		return true
	var layout := RoomTemplates.make(&"corridor_t", false)
	var far := RoomLook.tube_places(layout).filter(func(tube: Dictionary) -> bool: return tube["far"]).size()
	check(far >= 2, "control: corridor_t's north tubes: %d" % far)
	for taken: int in [-1, 1]:
		layout.taken_tube = taken
		var arena := Arena.new()
		arena.layout = layout
		add_node(arena)
		await physics_frames(1)
		var look := arena.get_node(^"Geometry").get_node_or_null(NodePath(RoomLook.LOOK_NAME))
		for index in far:
			var there := look.get_node_or_null(NodePath("NeonTube%d" % index)) != null and look.get_node_or_null(NodePath("NeonLight%d" % index)) != null
			check(there == (index != taken), "R-69 taken %d: the tube %d %s" % [taken, index, "there" if index != taken else "down"])
		arena.queue_free()
		await physics_frames(1)
	return true
