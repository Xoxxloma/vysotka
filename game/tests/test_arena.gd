extends TestCase


func _make_arena() -> Arena:
	var arena := Arena.new()
	add_node(arena)
	return arena


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	return tree.root.get_world_3d().direct_space_state.intersect_ray(query)


func test_default_layout_spawns_are_free() -> bool:
	var layout := Arena.default_layout()
	check(layout.is_free(layout.player_spawn, 0.5), "player spawn is inside and clear")
	check(layout.enemy_spawns.size() >= 1, "has enemy spawns")
	for point in layout.enemy_spawns:
		check(layout.is_free(point, 0.5), "enemy spawn %s is inside and clear" % point)
	return true


func test_is_free_rejects_walls_and_obstacles() -> bool:
	var layout := RoomLayout.new()
	layout.size = Vector2(10.0, 10.0)
	layout.obstacles = [Rect2(-1.0, -1.0, 2.0, 2.0)]
	check(not layout.is_free(Vector2(0.0, 0.0), 0.4), "inside an obstacle")
	check(not layout.is_free(Vector2(1.2, 0.0), 0.4), "touching an obstacle")
	check(not layout.is_free(Vector2(4.8, 0.0), 0.4), "touching a wall")
	check(not layout.is_free(Vector2(9.0, 0.0), 0.4), "outside the room")
	check(layout.is_free(Vector2(3.0, 3.0), 0.4), "open floor")
	return true


func test_walls_floor_and_obstacles_collide_on_world_layer() -> bool:
	var arena := _make_arena()
	await physics_frames(2)
	var half := arena.get_bounds().size * 0.5

	var east := _ray(Vector3(0.0, 1.0, 5.0), Vector3(50.0, 1.0, 5.0))
	check(not east.is_empty(), "east wall stops a ray")
	if not east.is_empty():
		check_near((east["position"] as Vector3).x, half.x, "east wall is at the room edge", 0.01)

	var south := _ray(Vector3(0.0, 1.0, 0.0), Vector3(0.0, 1.0, 50.0))
	check(not south.is_empty(), "near (south) wall collides at full height although it is drawn low")
	if not south.is_empty():
		check_near((south["position"] as Vector3).z, half.y, "south wall is at the room edge", 0.01)

	var floor_hit := _ray(Vector3(3.0, 5.0, 3.0), Vector3(3.0, -5.0, 3.0))
	check(not floor_hit.is_empty(), "floor collides")
	if not floor_hit.is_empty():
		check_near((floor_hit["position"] as Vector3).y, 0.0, "floor top is at y = 0", 0.01)

	var obstacle := arena.layout.obstacles[0]
	var centre := obstacle.get_center()
	var block := _ray(Vector3(centre.x, 1.0, 6.0), Vector3(centre.x, 1.0, -6.0))
	check(not block.is_empty(), "obstacle stops a ray")
	if not block.is_empty():
		check_near((block["position"] as Vector3).z, obstacle.end.y, "ray stops at the obstacle face", 0.01)
	return true


func test_rebuild_replaces_geometry() -> bool:
	var arena := _make_arena()
	var small := RoomLayout.new()
	small.size = Vector2(8.0, 6.0)
	arena.build(small)
	await physics_frames(2)
	check_eq(arena.get_bounds(), Rect2(-4.0, -3.0, 8.0, 6.0), "bounds follow the new layout")
	var east := _ray(Vector3(0.0, 1.0, 0.0), Vector3(50.0, 1.0, 0.0))
	check(not east.is_empty(), "rebuilt wall collides")
	if not east.is_empty():
		check_near((east["position"] as Vector3).x, 4.0, "old walls are gone, new wall is at 4 m", 0.01)
	return true
