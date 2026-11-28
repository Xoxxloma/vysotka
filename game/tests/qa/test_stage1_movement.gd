## Stage 1 acceptance: movement in the real main scene, driven by key events.
## Rules: docs/features/movement/design.md (numbers in the labels are rule numbers).
extends "res://tests/qa/stage1_case.gd"

const OPEN_X := 2.0
const OPEN_Z := 2.0


func _is_clear_of_obstacles(position: Vector3) -> bool:
	var point := flat(position)
	for obstacle in arena.layout.obstacles:
		# Distance from the body centre to the rectangle (zero when inside it).
		var nearest := point.clamp(obstacle.position, obstacle.end)
		if point.distance_to(nearest) < BODY_RADIUS - WALL_SLACK:
			return false
	return true


func test_each_move_action_follows_its_world_axis() -> bool:
	if not await start_game():
		return true
	var axes: Dictionary[StringName, Vector2] = {
		&"move_up": Vector2(0.0, -1.0),
		&"move_down": Vector2(0.0, 1.0),
		&"move_left": Vector2(-1.0, 0.0),
		&"move_right": Vector2(1.0, 0.0),
	}
	for action: StringName in axes:
		await place_player(OPEN_X, OPEN_Z)
		var from := flat(player.global_position)
		press(action)
		await physics_frames(30)
		check_near(player.velocity.length(), tuned(&"player/speed"), "rule 1: %s reaches player/speed" % action, 0.01)
		release(action)
		var moved := flat(player.global_position) - from
		check(moved.length() > 2.0, "rule 1: %s moves the player" % action)
		check(moved.normalized().dot(axes[action]) > 0.9999, "rule 1: %s goes along %s" % [action, axes[action]])
		check_near(player.global_position.y, 0.0, "%s keeps the player on the floor plane" % action)
		await physics_frames(30)
		check_near(player.velocity.length(), 0.0, "player stops after %s is released" % action)
	return true


func test_diagonal_is_not_faster_and_opposites_cancel() -> bool:
	if not await start_game():
		return true
	await place_player(OPEN_X, OPEN_Z)
	press(&"move_up")
	press(&"move_right")
	await physics_frames(30)
	check_near(player.velocity.length(), tuned(&"player/speed"), "rule 1: diagonal speed equals player/speed", 0.01)
	check(player.velocity.x > 1.0 and player.velocity.z < -1.0, "diagonal goes up and right")
	release_all()
	await physics_frames(30)

	var from := player.global_position
	press(&"move_left")
	press(&"move_right")
	await physics_frames(30)
	check_near(player.global_position.distance_to(from), 0.0, "left + right together: the player stays put", 0.01)
	release_all()
	return true


func test_walls_stop_the_player_on_every_side() -> bool:
	if not await start_game():
		return true
	var bounds := arena.get_bounds()
	var expected: Dictionary[StringName, float] = {
		&"move_up": bounds.position.y + BODY_RADIUS,
		&"move_down": bounds.end.y - BODY_RADIUS,
		&"move_left": bounds.position.x + BODY_RADIUS,
		&"move_right": bounds.end.x - BODY_RADIUS,
	}
	for action: StringName in expected:
		await place_player(OPEN_X, OPEN_Z)
		press(action)
		await physics_frames(240)
		var position := player.global_position
		var along := position.z if action == &"move_up" or action == &"move_down" else position.x
		check_near(along, expected[action], "%s ends against the wall" % action, WALL_SLACK)
		check(is_inside_room(position), "%s: the player is inside the room, at %s" % [action, position])
		# A dash into the same wall must not get through either.
		await tap(&"dash")
		await physics_frames(30)
		check(is_inside_room(player.global_position), "%s + dash: still inside the room, at %s" % [action, player.global_position])
		check(not player.health.invulnerable, "%s + dash into the wall: invulnerability ended" % action)
		release(action)
		await physics_frames(10)
	return true


func test_corners_hold_the_player() -> bool:
	if not await start_game():
		return true
	var bounds := arena.get_bounds()
	await place_player(-9.0, 4.0)
	press(&"move_left")
	press(&"move_down")
	await physics_frames(180)
	check_near(player.global_position.x, bounds.position.x + BODY_RADIUS, "south-west corner: x", WALL_SLACK)
	check_near(player.global_position.z, bounds.end.y - BODY_RADIUS, "south-west corner: z", WALL_SLACK)
	for i in 3:
		await tap(&"dash")
		await physics_frames(ticks_for(tuned(&"player/dash_cooldown") + tuned(&"player/dash_duration")) + 4)
		check(is_inside_room(player.global_position), "dash %d into the corner: inside the room, at %s" % [i, player.global_position])
	release_all()

	await place_player(9.0, -4.0)
	press(&"move_right")
	press(&"move_up")
	await physics_frames(180)
	check_near(player.global_position.x, bounds.end.x - BODY_RADIUS, "north-east corner: x", WALL_SLACK)
	check_near(player.global_position.z, bounds.position.y + BODY_RADIUS, "north-east corner: z", WALL_SLACK)
	release_all()
	return true


func test_obstacles_stop_walk_and_dash() -> bool:
	if not await start_game():
		return true
	# The east obstacle covers x 5..7, z -2.5..-0.5.
	var obstacle := arena.layout.obstacles[1]
	await place_player(obstacle.position.x - 3.0, obstacle.get_center().y)
	press(&"move_right")
	await physics_frames(120)
	check_near(player.global_position.x, obstacle.position.x - BODY_RADIUS, "walk east ends against the obstacle", WALL_SLACK)
	await tap(&"dash")
	await physics_frames(30)
	check_near(player.global_position.x, obstacle.position.x - BODY_RADIUS, "rule 9: dash does not go through the obstacle", WALL_SLACK)
	check(not player.health.invulnerable, "dash into the obstacle: invulnerability ended")
	release_all()

	await place_player(obstacle.get_center().x, obstacle.position.y - 3.0)
	press(&"move_down")
	await physics_frames(120)
	check_near(player.global_position.z, obstacle.position.y - BODY_RADIUS, "walk south ends against the obstacle", WALL_SLACK)
	release_all()
	return true


func test_player_and_weapon_face_the_cursor_while_moving() -> bool:
	if not await start_game():
		return true
	await place_player(OPEN_X, OPEN_Z)
	if not await aim_at(Vector3(-6.0, 0.0, 3.0)):
		return true
	var pivot := player.get_node(^"AimPivot") as Node3D
	press(&"move_right")
	for i in 40:
		await physics_frames(1)
		var aim := player.get_aim_direction()
		var to_cursor := player.get_aim_point() - player.global_position
		to_cursor.y = 0.0
		check_near(aim.length(), 1.0, "aim direction is normalized", 0.0001)
		check_near(aim.y, 0.0, "aim direction is flat")
		check(aim.dot(to_cursor.normalized()) > 0.9999, "rule 2: aim points at the cursor while running")
		check((-pivot.global_basis.z).dot(aim) > 0.9999, "rule 2: the body faces the aim")
		check((-player.weapon_mount.global_basis.z).dot(aim) > 0.9999, "WeaponMount turns with the aim")
	check(player.velocity.x > 1.0, "the player was running east while looking west")
	check(player.get_aim_direction().x < -0.5, "and kept looking west")
	release_all()
	return true


func test_aim_survives_the_cursor_on_top_of_the_player() -> bool:
	if not await start_game():
		return true
	await place_player(OPEN_X, OPEN_Z)
	await aim_at(dummies[1].global_position)
	var camera := tree.root.get_camera_3d()
	for i in 60:
		move_mouse(camera.unproject_position(player.global_position))
		await physics_frames(1)
		var aim := player.get_aim_direction()
		check(aim.is_finite(), "aim direction stays finite with the cursor on the player")
		check_near(aim.length(), 1.0, "aim direction stays normalized with the cursor on the player", 0.0001)
		check_near(aim.y, 0.0, "aim direction stays flat")
	check_near(player.get_aim_point().y, 0.0, "aim point is on the floor plane")
	return true


## A scripted random session: whatever the player presses, the body stays in the
## room, on the floor and outside the obstacles.
func test_random_input_never_leaves_the_room() -> bool:
	if not await start_game():
		return true
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128
	var moves: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
	var worst := ""
	var lingering := 0
	for tick in 2400:
		if tick % 12 == 0:
			for action in moves:
				if rng.randf() < 0.45:
					press(action)
				else:
					release(action)
			move_mouse(Vector2(rng.randf_range(0.0, 1600.0), rng.randf_range(0.0, 900.0)))
		if tick % 23 == 0:
			press(&"dash")
		if tick % 23 == 2:
			release(&"dash")
		await physics_frames(1)
		var position := player.global_position
		# The dash i-frames may cover the tick the dash ends in, but nothing after it.
		if player.health.invulnerable and not player.is_dashing():
			lingering += 1
		else:
			lingering = 0
		if worst == "":
			if not is_inside_room(position):
				worst = "tick %d: outside the room at %s" % [tick, position]
			elif not _is_clear_of_obstacles(position):
				worst = "tick %d: inside an obstacle at %s" % [tick, position]
			elif absf(position.y) > 0.001:
				worst = "tick %d: left the floor plane, y = %s" % [tick, position.y]
			elif player.is_dashing() and not player.health.invulnerable:
				worst = "tick %d: dashing but vulnerable" % tick
			elif lingering > 1:
				worst = "tick %d: still invulnerable %d ticks after the dash ended" % [tick, lingering]
	check(worst == "", "random session keeps every invariant (%s)" % worst)
	release_all()
	return true
