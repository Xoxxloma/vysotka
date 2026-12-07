## Task 27, §7: the gallery's scaffolds are Soviet tubular ones (ScaffoldLook) - a
## span of 2.5 x 1.2 m at least, two lifts of decking, a ladder, a net over the top,
## a repair's corner beside; the obstacle's rect is their collision whole (no way
## under the lower lift).
extends TestCase


func test_the_gallery_s_scaffolds_are_big_and_solid() -> bool:
	for mirrored: bool in [false, true]:
		var layout := RoomTemplates.make(PlaceRooms.GALLERY, mirrored)
		var found := 0
		for index in layout.obstacles.size():
			if layout.obstacle_kind(index) != PlaceRooms.SCAFFOLD:
				continue
			found += 1
			var rect := layout.obstacles[index]
			var run := maxf(rect.size.x, rect.size.y)
			var depth := minf(rect.size.x, rect.size.y)
			check(run - ScaffoldLook.CORNER - ScaffoldLook.LADDER_ROOM >= 2.5 - 0.6 and depth >= 1.2 - 0.001,
				"§7 a span of 2.5 x 1.2 m at least, its corner beside: %s" % rect)
		check_eq(found, 2, "control: the gallery's two scaffolds (%s)" % ("mirrored" if mirrored else "as drawn"))
	return true


func test_a_scaffold_is_built_whole_and_its_rect_is_solid() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(PlaceRooms.GALLERY, false)
	add_node(arena)
	await frames(2)
	# ScaffoldLook's (another node of the room may share the name).
	var scaffolds := arena.find_children("Scaffold", "Node3D", true, false).filter(func(node: Node) -> bool: return node.has_node(^"Frame"))
	check_eq(scaffolds.size(), 2, "§7 both scaffolds built")
	if scaffolds.is_empty():
		return true
	var one := scaffolds[0] as Node3D
	var frame := one.get_node_or_null(^"Frame") as MeshInstance3D
	check(frame != null and frame.mesh.get_surface_count() >= 3, "§7 the tubes, couplers and boards in one mesh, a surface a material")
	check(one.get_node_or_null(^"Net") != null, "§7 the net over the top")
	check(one.find_children("Paint*", "MeshInstance3D", false, false).size() >= 5, "§7 paint spilt round it")
	check(one.find_children("*", "Node3D", false, false).any(func(node: Node) -> bool: return node.has_meta(&"prop")) or ObstacleLook.scene_of("sack") == null,
		"§7 the repair's props (the sacks, the buckets)")
	var top := 0.0
	for surface in frame.mesh.get_surface_count():
		var arrays := frame.mesh.surface_get_arrays(surface)
		for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			top = maxf(top, point.y)
	check(top >= ScaffoldLook.DECKS[1] + ScaffoldLook.RAIL_TOP - 0.05, "§7 two lifts with their guard rails: %.2f m" % top)
	# §7: no way under the lower lift - the rect's middle under the deck is solid.
	var space := arena.get_world_3d().direct_space_state
	for index in arena.layout.obstacles.size():
		if arena.layout.obstacle_kind(index) != PlaceRooms.SCAFFOLD:
			continue
		var rect := arena.layout.obstacles[index]
		var query := PhysicsPointQueryParameters3D.new()
		query.position = arena.to_global(Vector3(rect.get_center().x, 0.5, rect.get_center().y))
		check(not space.intersect_point(query, 1).is_empty(), "§7 solid under the lower lift: %s" % rect)
	return true
