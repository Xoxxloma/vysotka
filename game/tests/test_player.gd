extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"dash",
]
const MAX_DASH_TICKS := 240


func _release_all() -> void:
	for action in ACTIONS:
		Input.action_release(action)


## A body on the enemy layers with Health and a Hurtbox: enough for dash and shockwave rules.
class TargetDummy:
	extends StaticBody3D

	var health: Health
	var knockbacks: Array[Vector3] = []
	var hits: Array[HitInfo] = []

	func apply_knockback(impulse: Vector3) -> void:
		knockbacks.append(impulse)


## Runs a callable from _physics_process. Added after the player, it acts after
## the player in every tick, like an enemy further down the tree.
class AfterPlayerProbe:
	extends Node

	var on_tick: Callable

	func _physics_process(_delta: float) -> void:
		on_tick.call()


func _spawn_enemy(at: Vector3) -> TargetDummy:
	var enemy := TargetDummy.new()
	enemy.collision_layer = Layers.ENEMY_BODY
	enemy.collision_mask = 0
	enemy.add_to_group(&"enemies")
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var body_shape := CollisionShape3D.new()
	body_shape.shape = capsule
	body_shape.position.y = 0.98
	enemy.add_child(body_shape)
	enemy.health = Health.new()
	enemy.health.name = "Health"
	enemy.health.max_hp = 10.0
	enemy.add_child(enemy.health)
	var hurtbox := Hurtbox.new()
	hurtbox.name = "Hurtbox"
	hurtbox.health = enemy.health
	hurtbox.collision_layer = Layers.ENEMY_HURTBOX
	hurtbox.collision_mask = 0
	var hurt_shape := CollisionShape3D.new()
	hurt_shape.shape = capsule
	hurt_shape.position.y = 0.9
	hurtbox.add_child(hurt_shape)
	enemy.add_child(hurtbox)
	enemy.health.damaged.connect(func(hit: HitInfo) -> void: enemy.hits.append(hit))
	enemy.position = at
	add_node(enemy)
	return enemy


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _spawn() -> Player:
	Tuning.remove_modifiers(&"test")
	_release_all()
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	return player


## A Tuning value the player has already registered. Never registers a default itself.
func _tuned(key: StringName) -> float:
	if not Tuning.has_key(key):
		failures.append("Tuning key `%s` was never read by the player" % key)
		return 0.0
	return Tuning.f(key, 0.0)


func _ticks(duration: float) -> int:
	return ceili(duration * Engine.physics_ticks_per_second - 0.0001)


## Waits for a dash to start and then to end. Returns the number of physics ticks it
## lasted, or -1 on timeout. Resumes at the start of the tick right after the last dash tick.
func _await_dash_end(player: Player) -> int:
	var dash_ticks := 0
	for i in MAX_DASH_TICKS:
		await physics_frames(1)
		if player.is_dashing():
			dash_ticks += 1
		elif dash_ticks > 0:
			return dash_ticks
	return -1


func test_scene_matches_the_actor_contract() -> bool:
	var player := _spawn()
	check(player.is_in_group(&"player"), "player is in the `player` group")
	check_eq(player.collision_layer, Layers.PLAYER_BODY, "body layer")
	check_eq(player.collision_mask, Layers.WORLD | Layers.ENEMY_BODY, "body mask")
	check_eq(player.hurtbox.collision_layer, Layers.PLAYER_HURTBOX, "hurtbox layer")
	check_eq(player.hurtbox.collision_mask, 0, "hurtbox mask")
	check(player.hurtbox.health == player.health, "hurtbox is wired to the player's Health")
	check_near(player.health.max_hp, 6.0, "max hp")
	check_near(player.health.hp, 6.0, "starts at full hp")
	check_near(player.weapon_mount.position.y, 1.0, "weapon mount height")
	check(player.control_enabled, "control is enabled at start")
	return true


func test_walk_reaches_run_speed_and_stops() -> bool:
	var player := _spawn()
	Input.action_press(&"move_right")
	await physics_frames(30)
	var speed := _tuned(&"player/speed")
	check_near(player.velocity.length(), speed, "speed while holding move_right", 0.01)
	check(player.velocity.x > 0.0, "move_right moves along +X")
	check_near(player.velocity.z, 0.0, "no sideways drift")
	check(player.global_position.x > 2.0, "the body actually moved")
	check_near(player.global_position.y, 0.0, "stays on the floor plane")
	Input.action_release(&"move_right")
	await physics_frames(30)
	check_near(player.velocity.length(), 0.0, "friction stops the player")
	_release_all()
	return true


func test_move_up_is_minus_z() -> bool:
	var player := _spawn()
	Input.action_press(&"move_up")
	await physics_frames(20)
	check(player.velocity.z < 0.0, "move_up moves along -Z")
	check_near(player.velocity.x, 0.0, "no sideways drift")
	_release_all()
	return true


func test_diagonal_is_not_faster() -> bool:
	var player := _spawn()
	Input.action_press(&"move_right")
	Input.action_press(&"move_up")
	await physics_frames(30)
	var speed := _tuned(&"player/speed")
	check_near(player.velocity.length(), speed, "diagonal speed equals straight speed", 0.01)
	check_near(player.velocity.x, speed / sqrt(2.0), "x half of the diagonal", 0.01)
	check_near(player.velocity.z, -speed / sqrt(2.0), "z half of the diagonal", 0.01)
	_release_all()
	return true


func test_dash_distance_and_invulnerability() -> bool:
	var player := _spawn()
	await physics_frames(2)
	check(not player.health.invulnerable, "vulnerable before the dash")
	var start := player.global_position
	Input.action_press(&"dash")
	var waited := 0
	while not player.is_dashing() and waited < 5:
		await physics_frames(1)
		waited += 1
	check(player.is_dashing(), "dash starts within a few ticks of the press")
	# Seen right after the first dash tick: the body has moved by exactly one tick of dash.
	var first_tick := _tuned(&"player/dash_speed") / Engine.physics_ticks_per_second
	check_near(start.z - player.global_position.z, first_tick, "observed after one dash tick", 0.001)
	check(player.health.invulnerable, "invulnerable from the first dash tick")
	var blocked := player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check(not blocked, "a hit during the dash is ignored")
	check_near(player.health.hp, 6.0, "hp untouched during the dash")
	var ended := await _await_dash_end(player)
	check(ended > 0, "dash ends")
	var expected := _tuned(&"player/dash_speed") * _tuned(&"player/dash_duration")
	var travelled := player.global_position - start
	# No movement input and no camera: the dash follows the default aim, -Z.
	check_near(travelled.z, -expected, "dash distance = dash_speed * dash_duration", 0.01)
	check_near(travelled.x, 0.0, "dash goes straight")
	await physics_frames(1)
	check(not player.health.invulnerable, "vulnerable again one tick after the dash")
	check(player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE)), "hits land after the dash")
	_release_all()
	return true


func test_dash_follows_move_input() -> bool:
	var player := _spawn()
	await physics_frames(2)
	var start := player.global_position
	Input.action_press(&"move_right")
	Input.action_press(&"dash")
	var ended := await _await_dash_end(player)
	check(ended > 0, "dash ends")
	var travelled := player.global_position - start
	var expected := _tuned(&"player/dash_speed") * _tuned(&"player/dash_duration")
	# One walking tick may pass before the engine reports the press, hence the tolerance.
	check_near(travelled.x, expected, "dash goes along the held direction", 0.05)
	check_near(travelled.z, 0.0, "not along the aim")
	_release_all()
	return true


func test_dash_cooldown_and_buffer() -> bool:
	var player := _spawn()
	await physics_frames(2)
	Input.action_press(&"dash")
	check(await _await_dash_end(player) > 0, "first dash ends")
	# Now at the start of tick E+1, where E is the last dash tick.
	var cooldown_ticks := _ticks(_tuned(&"player/dash_cooldown"))
	var buffer_ticks := _ticks(_tuned(&"player/dash_buffer"))
	check(cooldown_ticks > buffer_ticks * 2 + 6, "defaults leave room for this test")
	check(buffer_ticks >= 5, "buffer is long enough for this test")

	# A press early in the cooldown is forgotten once the buffer runs out.
	Input.action_release(&"dash")
	Input.action_press(&"dash")
	var waited := 0
	var dashed_early := false
	while waited < buffer_ticks * 2:
		await physics_frames(1)
		waited += 1
		dashed_early = dashed_early or player.is_dashing()
	check(not dashed_early, "no dash during the cooldown")

	# A press just before the cooldown ends is remembered and fires when it ends.
	Input.action_release(&"dash")
	var press_at := cooldown_ticks - 3
	await physics_frames(press_at - waited)
	waited = press_at
	Input.action_press(&"dash")
	await physics_frames(2)
	waited += 2
	check(not player.is_dashing(), "still on cooldown right after the buffered press")
	await physics_frames(5)
	check(player.is_dashing(), "the buffered press fires as soon as the cooldown ends")
	_release_all()
	return true


func test_ray_to_floor() -> bool:
	var straight := Player.ray_to_floor(Vector3(2.0, 10.0, -3.0), Vector3.DOWN)
	check(straight.is_equal_approx(Vector3(2.0, 0.0, -3.0)), "straight down hits under the origin")
	var slanted := Player.ray_to_floor(Vector3(0.0, 10.0, 10.0), Vector3(0.0, -1.0, -1.0).normalized())
	check(slanted.is_equal_approx(Vector3.ZERO), "45 degree ray lands 10 m ahead")
	var raised := Player.ray_to_floor(Vector3(1.0, 5.0, 0.0), Vector3(1.0, -1.0, 0.0).normalized(), 2.0)
	check(raised.is_equal_approx(Vector3(4.0, 2.0, 0.0)), "custom floor height")
	check(not Player.ray_to_floor(Vector3(0.0, 5.0, 0.0), Vector3.RIGHT).is_finite(), "parallel ray misses")
	check(not Player.ray_to_floor(Vector3(0.0, 5.0, 0.0), Vector3.UP).is_finite(), "ray pointing away misses")
	return true


func test_aim_without_camera_is_never_zero() -> bool:
	var player := _spawn()
	check(tree.root.get_camera_3d() == null, "this test runs without a camera")
	await physics_frames(3)
	var direction := player.get_aim_direction()
	check_near(direction.length(), 1.0, "aim direction is normalized")
	check_near(direction.y, 0.0, "aim direction is flat")
	check(player.get_aim_point().is_finite(), "aim point is finite")
	var mount_forward := -player.weapon_mount.global_basis.z
	check(mount_forward.is_equal_approx(direction), "weapon mount -Z follows the aim")
	return true


func test_aim_follows_the_camera_ray() -> bool:
	var camera := Camera3D.new()
	add_node(camera)
	camera.global_position = Vector3(0.0, 20.0, 0.0)
	camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	camera.make_current()
	var player := _spawn()
	player.global_position = Vector3(1.0, 0.0, 2.0)
	await physics_frames(3)
	var mouse := tree.root.get_mouse_position()
	var expected := Player.ray_to_floor(
		camera.project_ray_origin(mouse), camera.project_ray_normal(mouse)
	)
	check(expected.is_finite(), "the camera ray hits the floor")
	check(player.get_aim_point().distance_to(expected) < 0.001, "aim point is the ray hit")
	var to_point := expected - player.global_position
	to_point.y = 0.0
	check(to_point.length() > 0.1, "the cursor is not on top of the player")
	var direction := player.get_aim_direction()
	check(direction.is_equal_approx(to_point.normalized()), "aim direction points at the cursor")
	check_near(direction.y, 0.0, "aim direction is flat")
	var mount_forward := -player.weapon_mount.global_basis.z
	check(mount_forward.is_equal_approx(direction), "weapon mount -Z follows the aim")
	return true


func test_hits_reach_the_event_bus() -> bool:
	var player := _spawn()
	var hit_count := [0]
	var died_count := [0]
	var on_hit := func(_hit: HitInfo) -> void: hit_count[0] += 1
	var on_died := func(_hit: HitInfo) -> void: died_count[0] += 1
	Events.player_hit.connect(on_hit)
	Events.player_died.connect(on_died)
	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_BULLET))
	check_eq(hit_count[0], 1, "player_hit emitted for a hit")
	check_eq(died_count[0], 0, "not dead yet")
	check(player.control_enabled, "control stays on after a non-lethal hit")
	await physics_frames(_ticks(_tuned(&"player/hurt_invuln")) + 2)
	player.hurtbox.take_hit(HitInfo.make(99.0, HitInfo.KIND_BULLET))
	check_eq(died_count[0], 1, "player_died emitted once")
	check(not player.control_enabled, "death disables control")
	Events.player_hit.disconnect(on_hit)
	Events.player_died.disconnect(on_died)

	Input.action_press(&"move_right")
	Input.action_press(&"dash")
	await physics_frames(10)
	check_near(player.velocity.length(), 0.0, "a dead player ignores movement input")
	check(not player.is_dashing(), "a dead player cannot dash")
	_release_all()
	return true


func test_knockback() -> bool:
	var player := _spawn()
	await physics_frames(2)
	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 6.0))
	check_near(player.velocity.x, 6.0, "a hit pushes along its direction")
	await physics_frames(2)
	check(player.global_position.x > 0.0, "knockback moves the body")
	await physics_frames(30)
	check_near(player.velocity.length(), 0.0, "knockback dies out")
	player.apply_knockback(Vector3(0.0, 5.0, 0.0))
	check_near(player.velocity.y, 0.0, "knockback never lifts the player")
	return true


func test_tuning_keys_are_registered_on_ready() -> bool:
	var player := _spawn()
	for key: StringName in Player.TUNING_DEFAULTS:
		check(Tuning.has_key(key), "`%s` is registered in _ready" % key)
	check(player.is_inside_tree(), "checked right after spawn, before any frame")
	return true


func test_hurt_invulnerability_after_a_hit() -> bool:
	var player := _spawn()
	await physics_frames(2)
	check(player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT)), "the first hit lands")
	check(player.health.invulnerable, "invulnerable right after the hit")
	check(player.is_hurt_invulnerable(), "the hurt i-frames are running")
	check(not player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT)), "a second hit is ignored")
	check_near(player.health.hp, 5.0, "only one hit counted")
	var invuln_ticks := _ticks(_tuned(&"player/hurt_invuln"))
	await physics_frames(invuln_ticks - 3)
	check(player.health.invulnerable, "still invulnerable just before the time is up")
	await physics_frames(6)
	check(not player.health.invulnerable, "vulnerable again after player/hurt_invuln")
	check(player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT)), "the next hit lands")
	return true


func test_dash_end_keeps_hurt_invulnerability() -> bool:
	var player := _spawn()
	await physics_frames(2)
	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT))
	Input.action_press(&"dash")
	var dash_ticks := await _await_dash_end(player)
	check(dash_ticks > 0, "the dash ran inside the hurt i-frames")
	check(player.is_hurt_invulnerable(), "the hurt i-frames outlast the dash")
	check(player.health.invulnerable, "the end of the dash does not switch them off")
	check(not player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT)), "hits are still ignored")
	await physics_frames(_ticks(_tuned(&"player/hurt_invuln")))
	check(not player.health.invulnerable, "vulnerable once the hurt i-frames end")
	_release_all()
	return true


func test_hurt_invulnerability_end_keeps_dash_invulnerability() -> bool:
	var player := _spawn()
	await physics_frames(2)
	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT))
	var invuln_ticks := _ticks(_tuned(&"player/hurt_invuln"))
	var dash_ticks := _ticks(_tuned(&"player/dash_duration"))
	check(dash_ticks >= 6, "the default dash is long enough for this test")
	# Start the dash so the hurt i-frames run out in the middle of it.
	await physics_frames(invuln_ticks - dash_ticks / 2 - 2)
	Input.action_press(&"dash")
	var waited := 0
	while player.is_hurt_invulnerable() and waited < 60:
		await physics_frames(1)
		waited += 1
	check(not player.is_hurt_invulnerable(), "the hurt i-frames have ended")
	check(player.is_dashing(), "the dash is still going")
	check(player.health.invulnerable, "the end of the hurt i-frames does not switch the dash i-frames off")
	check(await _await_dash_end(player) > 0, "the dash ends")
	await physics_frames(1)
	check(not player.health.invulnerable, "vulnerable after both have ended")
	_release_all()
	return true


func test_aim_plane_height_is_tunable() -> bool:
	var camera := Camera3D.new()
	add_node(camera)
	camera.global_position = Vector3(0.0, 20.0, 12.0)
	camera.rotation_degrees = Vector3(-55.0, 0.0, 0.0)
	camera.make_current()
	var player := _spawn()
	var key := &"player/aim_plane_height"
	Tuning.set_value(key, 1.0)
	await physics_frames(3)
	var mouse := tree.root.get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var normal := camera.project_ray_normal(mouse)
	var raised := Player.ray_to_floor(origin, normal, 1.0)
	var on_floor := Player.ray_to_floor(origin, normal, 0.0)
	check(raised.is_finite() and on_floor.is_finite(), "the camera ray hits both planes")
	check(Vector2(raised.x, raised.z).distance_to(Vector2(on_floor.x, on_floor.z)) > 0.3, "the two planes give different points under a tilted camera")
	var aim_point := player.get_aim_point()
	check_near(aim_point.y, 0.0, "the aim point is reported on the floor")
	check_near(aim_point.x, raised.x, "x comes from the raised plane", 0.001)
	check_near(aim_point.z, raised.z, "z comes from the raised plane", 0.001)
	Tuning.set_value(key, Tuning.default_of(key))
	await physics_frames(2)
	check_near(player.get_aim_point().z, on_floor.z, "back on the floor plane with the default", 0.001)
	return true


func test_teleport_moves_and_stops_the_body() -> bool:
	var player := _spawn()
	Input.action_press(&"move_right")
	await physics_frames(10)
	_release_all()
	player.teleport(Vector3(-5.0, 3.0, 2.0))
	check(player.global_position.is_equal_approx(Vector3(-5.0, 0.0, 2.0)), "teleport lands on the floor plane")
	check_near(player.velocity.length(), 0.0, "teleport stops the body")
	await physics_frames(2)
	check(player.global_position.is_equal_approx(Vector3(-5.0, 0.0, 2.0)), "and it stays there")
	return true


func test_hurt_blink_never_hides_the_body() -> bool:
	var player := _spawn()
	var body := player.get_node(^"Body") as MeshInstance3D
	await physics_frames(2)
	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT))
	var looks: Dictionary[int, bool] = {}
	var hidden := false
	while player.is_hurt_invulnerable():
		await frames(1)
		hidden = hidden or not body.visible or not body.is_visible_in_tree()
		var material := body.material_override
		looks[material.get_instance_id() if material != null else 0] = true
	check(not hidden, "the body stays visible through the whole hurt invulnerability")
	check(looks.size() >= 3, "it flashes and then blinks between two looks (%d looks seen)" % looks.size())
	await frames(2)
	check(body.material_override == null, "the normal look is back afterwards")
	return true


func test_max_hp_follows_tuning() -> bool:
	var player := _spawn()
	await physics_frames(2)
	check_near(player.health.max_hp, _tuned(&"player/max_hp"), "max hp comes from Tuning")
	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT))
	check_near(player.health.hp, 5.0, "one hit taken")
	Tuning.add_modifier(&"test", &"player/max_hp", Tuning.Op.ADD, 2.0)
	check_near(player.health.max_hp, 8.0, "a higher maximum applies at once")
	check_near(player.health.hp, 7.0, "and heals by the gain")
	Tuning.remove_modifiers(&"test")
	check_near(player.health.max_hp, 6.0, "the maximum goes back")
	check_near(player.health.hp, 6.0, "hp is cut to the lower maximum")
	return true


func test_dash_emits_player_dashed_once() -> bool:
	var player := _spawn()
	var dashed := [0]
	var on_dashed := func() -> void: dashed[0] += 1
	Events.player_dashed.connect(on_dashed)
	await physics_frames(2)
	Input.action_press(&"dash")
	check(await _await_dash_end(player) > 0, "the dash ran")
	Events.player_dashed.disconnect(on_dashed)
	check_eq(dashed[0], 1, "player_dashed is emitted once per dash")
	_release_all()
	return true


func test_dash_charges_recharge_one_at_a_time() -> bool:
	var player := _spawn()
	var seen: Array[Vector2i] = []
	player.dash_charges_changed.connect(
		func(current: int, maximum: int) -> void: seen.append(Vector2i(current, maximum))
	)
	await physics_frames(2)
	check_eq(player.get_max_dash_charges(), 1, "one charge by default")
	Tuning.add_modifier(&"test", &"player/dash_charges", Tuning.Op.ADD, 1.0)
	await physics_frames(2)
	check_eq(player.get_max_dash_charges(), 2, "the implant gives a second charge")
	check_eq(player.get_dash_charges(), 2, "and it arrives full")
	check_eq(str(seen), str([Vector2i(2, 2)]), "the HUD is told about the new maximum")

	Input.action_press(&"dash")
	check(await _await_dash_end(player) > 0, "first dash")
	Input.action_release(&"dash")
	Input.action_press(&"dash")
	var waited := 0
	while not player.is_dashing() and waited < 5:
		await physics_frames(1)
		waited += 1
	check(player.is_dashing(), "the second charge dashes without waiting for the cooldown")
	check(await _await_dash_end(player) >= 0, "second dash")
	check_eq(player.get_dash_charges(), 0, "both charges are spent")

	Input.action_release(&"dash")
	Input.action_press(&"dash")
	await physics_frames(6)
	check(not player.is_dashing(), "no third dash without a charge")
	Input.action_release(&"dash")

	var cooldown_ticks := _ticks(_tuned(&"player/dash_cooldown"))
	await physics_frames(cooldown_ticks)
	check_eq(player.get_dash_charges(), 1, "one charge is back after one cooldown, not both")
	await physics_frames(cooldown_ticks + 2)
	check_eq(player.get_dash_charges(), 2, "the second one takes another cooldown")
	Tuning.remove_modifiers(&"test")
	await physics_frames(2)
	check_eq(player.get_dash_charges(), 1, "without the implant the extra charge is gone")
	_release_all()
	return true


func test_plain_dash_is_blocked_by_an_enemy() -> bool:
	var player := _spawn()
	var enemy := _spawn_enemy(Vector3(0.0, 0.0, -1.6))
	await physics_frames(3)
	Input.action_press(&"dash")
	check(await _await_dash_end(player) > 0, "the dash ran")
	check(player.global_position.z > -0.9, "an enemy body stops a normal dash")
	check_near(enemy.health.hp, 10.0, "and it deals no damage")
	_release_all()
	return true


func test_cutting_dash_passes_through_and_hits_once() -> bool:
	var player := _spawn()
	var enemy := _spawn_enemy(Vector3(0.0, 0.0, -1.6))
	var far_enemy := _spawn_enemy(Vector3(3.0, 0.0, -1.6))
	Tuning.add_modifier(&"test", &"dash/damage", Tuning.Op.SET, 2.0)
	await physics_frames(3)
	var layer_before := player.collision_layer
	var mask_before := player.collision_mask
	Input.action_press(&"dash")
	check(await _await_dash_end(player) > 0, "the dash ran")
	var expected := _tuned(&"player/dash_speed") * _tuned(&"player/dash_duration")
	check(player.global_position.z < -expected + 0.05, "the dash went through the enemy")
	check_near(enemy.health.hp, 8.0, "the enemy on the path takes dash/damage once")
	check_eq(enemy.hits.size(), 1, "one hit per enemy per dash")
	if enemy.hits.size() == 1:
		check_eq(enemy.hits[0].kind, HitInfo.KIND_DASH, "the hit is a dash hit")
		check(enemy.hits[0].source == player, "its source is the player")
	check_near(far_enemy.health.hp, 10.0, "an enemy off the path is untouched")
	check_eq(player.collision_layer, layer_before, "the body layer is restored")
	check_eq(player.collision_mask, mask_before, "the body mask is restored")
	await physics_frames(1)
	check(not player.health.invulnerable, "the dash i-frames are over")
	Tuning.remove_modifiers(&"test")
	_release_all()
	return true


func test_cutting_dash_does_not_end_inside_an_enemy() -> bool:
	var player := _spawn()
	var reach := 22.0 * 0.16
	# Right where a default dash would stop.
	var enemy := _spawn_enemy(Vector3(0.0, 0.0, -reach))
	Tuning.add_modifier(&"test", &"dash/damage", Tuning.Op.SET, 2.0)
	await physics_frames(3)
	Input.action_press(&"dash")
	check(await _await_dash_end(player) > 0, "the dash ran")
	var gap := _flat_distance(player.global_position, enemy.global_position)
	check(gap >= 0.78, "the player ends clear of the enemy body (%.2f m apart)" % gap)
	check_near(enemy.health.hp, 8.0, "and the enemy was cut on the way")
	Tuning.remove_modifiers(&"test")
	_release_all()
	return true


func test_hurt_shockwave_pushes_nearby_enemies() -> bool:
	var player := _spawn()
	var near := _spawn_enemy(Vector3(2.0, 0.0, 0.0))
	var far := _spawn_enemy(Vector3(0.0, 0.0, 7.0))
	await physics_frames(2)
	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT))
	check_eq(near.knockbacks.size(), 0, "no shockwave without the implant")
	await physics_frames(_ticks(_tuned(&"player/hurt_invuln")) + 2)

	Tuning.add_modifier(&"test", &"player/hurt_shockwave", Tuning.Op.SET, 1.0)
	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT))
	check_eq(near.knockbacks.size(), 1, "an enemy inside the radius is pushed")
	if near.knockbacks.size() == 1:
		var push := near.knockbacks[0]
		check_near(push.length(), _tuned(&"player/shockwave_knockback"), "with the tuned force")
		check(push.normalized().is_equal_approx(Vector3.RIGHT), "away from the player")
	check_eq(far.knockbacks.size(), 0, "an enemy outside the radius is not")
	check_near(near.health.hp, 10.0, "the shockwave deals no damage")
	Tuning.remove_modifiers(&"test")
	return true


func test_aim_override_replaces_the_mouse() -> bool:
	var camera := Camera3D.new()
	add_node(camera)
	camera.global_position = Vector3(0.0, 20.0, 0.0)
	camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	camera.make_current()
	var player := _spawn()
	await physics_frames(3)
	var mouse_direction := player.get_aim_direction()

	player.set_aim_override(Vector3(3.0, 5.0, 4.0))
	var expected := Vector3(0.6, 0.0, 0.8)
	check(player.has_aim_override(), "the override is on")
	check(player.get_aim_direction().is_equal_approx(expected), "the aim is the override, flat and normalized")
	await physics_frames(3)
	check(player.get_aim_direction().is_equal_approx(expected), "the mouse no longer changes it")
	check((-player.weapon_mount.global_basis.z).is_equal_approx(expected), "the weapon mount follows the override")
	var point := player.get_aim_point()
	check(point.is_equal_approx(player.global_position + expected * Player.AIM_OVERRIDE_REACH), "the aim point is 5 m ahead")

	player.clear_aim_override()
	await physics_frames(3)
	check(not player.has_aim_override(), "the override is off")
	check(player.get_aim_direction().is_equal_approx(mouse_direction), "the mouse aims again")
	player.set_aim_override(Vector3.BACK)
	player.set_aim_override(Vector3.ZERO)
	check(not player.has_aim_override(), "a zero direction clears the override")
	return true


func test_dash_iframes_cover_its_last_tick() -> bool:
	var player := _spawn()
	# One entry per tick, taken AFTER the player has moved: [dashing, invulnerable, hit landed].
	var ticks: Array[Array] = []
	var probe := AfterPlayerProbe.new()
	var dash_seen := [false]
	probe.on_tick = func() -> void:
		dash_seen[0] = dash_seen[0] or player.is_dashing()
		# Hit only from the dash on: an earlier hit would start the hurt i-frames instead.
		var landed := false
		if dash_seen[0]:
			landed = player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT))
		ticks.append([player.is_dashing(), player.health.invulnerable, landed])
	await physics_frames(2)
	add_node(probe)
	Input.action_press(&"dash")
	var last_dash_tick := -1
	for i in 60:
		await physics_frames(1)
		for index in ticks.size():
			if index > 0 and ticks[index - 1][0] and not ticks[index][0]:
				last_dash_tick = index
		if last_dash_tick >= 0 and ticks.size() > last_dash_tick + 1:
			break
	probe.on_tick = func() -> void: pass
	_release_all()
	check(last_dash_tick > 0, "the probe saw the tick in which the dash ended")
	if last_dash_tick <= 0 or ticks.size() <= last_dash_tick + 1:
		return true
	var landed_during := 0
	for index in last_dash_tick + 1:
		if ticks[index][2] and (ticks[index][0] or index == last_dash_tick):
			landed_during += 1
	check_eq(landed_during, 0, "no hit lands in any dash tick, the last one included")
	check(ticks[last_dash_tick][1], "still invulnerable after the player's own step of the last tick")
	check(ticks[last_dash_tick + 1][2], "the first tick after the dash is vulnerable again")
	return true


func test_granted_invulnerability_lasts_its_time() -> bool:
	var player := _spawn()
	await physics_frames(2)
	check(not player.is_granted_invulnerable(), "nothing is granted at first")
	player.grant_invulnerability(0.5)
	check(player.is_granted_invulnerable(), "the grant is running")
	check(player.health.invulnerable, "invulnerable at once")
	check(not player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT)), "a hit is ignored")
	check_near(player.health.hp, 6.0, "no health is lost")
	check(not player.is_hurt_invulnerable(), "these are not the i-frames of a hit")
	await physics_frames(_ticks(0.5) - 3)
	check(player.health.invulnerable, "still invulnerable just before the time is up")
	await physics_frames(6)
	check(not player.is_granted_invulnerable(), "the grant is over")
	check(not player.health.invulnerable, "vulnerable again")
	check(player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT)), "the next hit lands")
	return true


func test_granted_invulnerability_keeps_the_longer_time() -> bool:
	var player := _spawn()
	await physics_frames(2)
	player.grant_invulnerability(0.5)
	player.grant_invulnerability(0.1)
	await physics_frames(_ticks(0.3))
	check(player.health.invulnerable, "a shorter grant does not cut a longer one")
	player.grant_invulnerability(0.0)
	player.grant_invulnerability(-1.0)
	check(player.health.invulnerable, "a grant of nothing changes nothing")
	await physics_frames(_ticks(0.2) + 3)
	check(not player.health.invulnerable, "vulnerable after the longer time")
	player.grant_invulnerability(0.0)
	check(not player.health.invulnerable, "a grant of zero seconds grants nothing")
	return true


func test_granted_invulnerability_blinks_the_body() -> bool:
	var player := _spawn()
	await physics_frames(2)
	await frames(1)
	var body := player.get_node(^"Body") as MeshInstance3D
	check(body.material_override == null, "the body looks normal")
	player.grant_invulnerability(0.5)
	var dimmed := false
	for i in _ticks(0.5) - 2:
		await physics_frames(1)
		await frames(1)
		dimmed = dimmed or body.material_override != null
	check(dimmed, "the body blinks while the grant runs")
	await physics_frames(6)
	await frames(1)
	check(body.material_override == null, "and looks normal afterwards")
	return true


## The grant and the i-frames of a hit or a dash do not switch each other off.
func test_granted_invulnerability_outlasts_a_dash() -> bool:
	var player := _spawn()
	await physics_frames(2)
	player.grant_invulnerability(1.5)
	Input.action_press(&"dash")
	check(await _await_dash_end(player) > 0, "the dash ran inside the grant")
	await physics_frames(2)
	check(player.health.invulnerable, "the end of the dash does not end the grant")
	_release_all()
	return true


func test_granted_invulnerability_is_not_for_the_dead() -> bool:
	var player := _spawn()
	await physics_frames(2)
	player.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_CONTACT))
	check(player.health.is_dead(), "the player is dead")
	player.grant_invulnerability(1.0)
	check(not player.is_granted_invulnerable(), "nothing is granted to the dead")
	return true
