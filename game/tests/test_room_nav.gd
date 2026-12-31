extends TestCase


func _layout_with_block() -> RoomLayout:
	var layout := RoomLayout.new()
	layout.size = Vector2(20.0, 12.0)
	layout.obstacles = [Rect2(-1.0, -4.0, 2.0, 8.0)]
	return layout


func _path_is_clear(nav: RoomNav, from: Vector3, path: PackedVector3Array) -> bool:
	var previous := from
	for point in path:
		if not nav.is_walkable_line(previous, point):
			return false
		previous = point
	return true


func test_open_line_is_one_waypoint() -> bool:
	var nav := RoomNav.new(_layout_with_block())
	var path := nav.find_path(Vector3(-8.0, 0.0, 5.0), Vector3(8.0, 0.0, 5.0))
	check_eq(path.size(), 1, "a clear straight line needs only the goal")
	if path.size() == 1:
		check(path[0].is_equal_approx(Vector3(8.0, 0.0, 5.0)), "the waypoint is the goal")
	return true


func test_path_goes_around_an_obstacle() -> bool:
	var nav := RoomNav.new(_layout_with_block())
	var from := Vector3(-6.0, 0.0, 0.0)
	var to := Vector3(6.0, 0.0, 0.0)
	check(not nav.is_walkable_line(from, to), "the block is in the way")
	var path := nav.find_path(from, to)
	check(path.size() >= 2, "the route needs intermediate waypoints, got %d" % path.size())
	check(_path_is_clear(nav, from, path), "every leg of the route is walkable")
	if not path.is_empty():
		check(path[path.size() - 1].is_equal_approx(to), "the route ends at the goal")
	return true


func test_blocked_goal_moves_to_nearest_open_spot() -> bool:
	var nav := RoomNav.new(_layout_with_block())
	var from := Vector3(-6.0, 0.0, 0.0)
	var inside_block := Vector3(0.0, 0.0, 0.0)
	var path := nav.find_path(from, inside_block)
	check(not path.is_empty(), "a goal inside an obstacle still yields a route")
	check(_path_is_clear(nav, from, path), "the route is walkable")
	if not path.is_empty():
		var last := path[path.size() - 1]
		check(last.distance_to(inside_block) < 2.5, "the route ends next to the blocked goal")
	var outside := nav.find_path(from, Vector3(-50.0, 0.0, 0.0))
	check(not outside.is_empty(), "a goal outside the room is clamped into it")
	return true


func test_same_inputs_give_the_same_path() -> bool:
	var first := RoomNav.new(_layout_with_block()).find_path(Vector3(-6.0, 0.0, 1.0), Vector3(6.0, 0.0, -1.0))
	var second := RoomNav.new(_layout_with_block()).find_path(Vector3(-6.0, 0.0, 1.0), Vector3(6.0, 0.0, -1.0))
	check_eq(first, second, "pathfinding is deterministic")
	check(not first.is_empty(), "route exists")
	return true


func test_wider_agent_gets_its_own_route() -> bool:
	var layout := RoomLayout.new()
	layout.size = Vector2(20.0, 12.0)
	# A 1.2 m gap between two blocks: a 0.45 m agent fits, a 0.7 m agent does not.
	layout.obstacles = [Rect2(-1.0, -6.0, 2.0, 5.4), Rect2(-1.0, 0.6, 2.0, 5.4)]
	var nav := RoomNav.new(layout, 0.45)
	var wide := nav.with_radius(0.7)
	check_eq(nav.bounds(), Rect2(-10.0, -6.0, 20.0, 12.0), "bounds are the room's inner rectangle")
	check_eq(nav.with_radius(0.7).bounds(), nav.bounds(), "navs of other sizes share the room bounds")
	check(nav.with_radius(0.45) == nav, "the same radius returns the same nav")
	check(nav.with_radius(0.7) == wide, "navs for other sizes are cached")
	var from := Vector3(-6.0, 0.0, 0.0)
	var to := Vector3(6.0, 0.0, 0.0)
	check(nav.is_walkable_line(from, to), "the small agent walks straight through the gap")
	check(not wide.is_walkable_line(from, to), "the wide agent does not fit the gap")
	check(wide.find_path(from, to).is_empty(), "and has no route when the gap is the only way")
	return true


## A judge of steps that lets none into `shut`.
func _past(shut: Rect2) -> Callable:
	return func(_here: Vector3, next: Vector3) -> bool: return not shut.has_point(Vector2(next.x, next.z))


## A way whose steps the caller judges: gone round what it refuses, none when there is no way round; the nav's own
## cells are as they were after it.
func test_a_refused_step_is_gone_round_or_shuts_the_way() -> bool:
	var layout := RoomLayout.new()
	layout.size = Vector2(20.0, 12.0)
	layout.obstacles = [Rect2(-1.0, -6.0, 2.0, 5.0), Rect2(-1.0, 1.0, 2.0, 5.0)]
	var nav := RoomNav.new(layout, 0.45)
	var from := Vector3(-6.0, 0.0, 0.0)
	var to := Vector3(6.0, 0.0, 0.0)
	var before := nav.find_path(from, to)
	check(nav.is_passable(from, to, 1.0, _past(Rect2())), "nothing refused: a way")
	check(nav.is_passable(from, to, 1.0, _past(Rect2(-5.0, -3.0, 2.0, 5.0))), "a thing in the open: gone round")
	check(not nav.is_passable(from, to, 1.0, _past(Rect2(-1.0, -1.0, 2.0, 2.0))), "the only gap shut: none")
	check(nav.is_passable(from, to, 1.0, _past(Rect2(5.6, -0.4, 0.8, 0.8))), "the goal's own spot refused: one within reach")
	check(not nav.is_passable(from, to, 1.0, func(_here: Vector3, _next: Vector3) -> bool: return false), "boxed in: none")
	check(nav.find_path(from, to) == before and not before.is_empty(), "the nav as it was")
	return true


func test_arena_exposes_nav_for_its_layout() -> bool:
	var arena := Arena.new()
	add_node(arena)
	check(arena.nav != null, "arena builds nav")
	var spawns := arena.get_enemy_spawns()
	var path := arena.nav.find_path(spawns[0], arena.get_player_spawn())
	check(not path.is_empty(), "enemy spawn can reach the player spawn")
	return true


func test_every_template_room_has_walkable_routes_to_the_player() -> bool:
	for id in RoomTemplates.IDS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			# The widest body of the game: the brute (0.65 m) plus its clearance.
			var nav := RoomNav.new(layout, 0.7)
			var to := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
			for post in layout.enemy_spawns:
				var from := Vector3(post.x, 0.0, post.y)
				var path := nav.find_path(from, to)
				check(not path.is_empty(), "%s: a route from %s to the player" % [layout.id, post])
				check(_path_is_clear(nav, from, path), "%s: every leg from %s is walkable" % [layout.id, post])
	return true


## RoomLayout.is_free_line looks at its rects once a segment: the same answer as is_free asked at every point of it.
func test_a_line_is_free_as_its_points_are() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 119
	var blocked := 0
	for id: StringName in [&"hall", &"t2_shaft_room", &"t2_foundry", &"t3_dept_hall", &"t4_gallery_v2"]:
		var layout := RoomTemplates.make(id)
		var half := layout.size * 0.5
		for i in 200:
			var a := Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
			var b := Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
			var radius := rng.randf_range(0.3, 0.9)
			var steps := maxi(ceili(a.distance_to(b) / 0.2), 1)
			var free := range(steps + 1).all(func(k: int) -> bool: return layout.is_free(a.lerp(b, float(k) / float(steps)), radius))
			blocked += 0 if free else 1
			check(layout.is_free_line(a, b, radius, 0.2) == free, "%s: %s to %s of %.2f" % [id, a, b, radius])
	check(blocked > 100 and blocked < 900, "control: some free, some not (%d of 1000 blocked)" % blocked)
	return true
