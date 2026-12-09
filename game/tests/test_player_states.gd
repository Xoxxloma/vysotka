## The player's states that other systems drive: stun, speed scale, casing, launch.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"dash", &"punch",
	&"aim_left", &"aim_right", &"aim_up", &"aim_down",
]

var _stuns: Array[float] = []
var _casings: Array[int] = []


func pinned() -> Dictionary:
	# Task 32 (T1): its numbers are of a hero of 100 (the code's 120 now).
	return OLD_HERO


func _spawn(at: Vector3 = Vector3.ZERO) -> Player:
	Tuning.remove_modifiers(&"test")
	for action in ACTIONS:
		Input.action_release(action)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = at
	add_node(player)
	_stuns = []
	_casings = []
	if not Events.player_stunned.is_connected(_on_stunned):
		Events.player_stunned.connect(_on_stunned)
	if not Events.casing_changed.is_connected(_on_casing):
		Events.casing_changed.connect(_on_casing)
	return player


func _done() -> void:
	Events.player_stunned.disconnect(_on_stunned)
	Events.casing_changed.disconnect(_on_casing)
	for action in ACTIONS:
		Input.action_release(action)


func _on_stunned(seconds: float) -> void:
	_stuns.append(seconds)


func _on_casing(charges: int) -> void:
	_casings.append(charges)


func _wall(at: Vector3, size: Vector3, layer: int) -> Node:
	var wall := StaticBody3D.new()
	wall.collision_layer = layer
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = at
	add_node(wall)
	return wall


## The rail holds the walk; since D-040 (rules §2.13) a dash carries over it
## (the fall over a pit: test_hero_fall).
func test_body_is_stopped_by_the_rail_on_foot_a_dash_carries_over() -> bool:
	var player := _spawn()
	check_eq(player.collision_mask, Layers.WORLD | Layers.ENEMY_BODY | Layers.RAIL, "the rail is in the mask of the player's body")
	# A rail 2 m ahead.
	_wall(Vector3(0.0, 1.5, -2.5), Vector3(6.0, 3.0, 1.0), Layers.RAIL)
	await physics_frames(3)
	Input.action_press(&"move_up")
	await seconds(1.0)
	check(player.global_position.z > -1.7, "the rail holds the walking player, at z = %.2f" % player.global_position.z)
	check(player.global_position.z < -1.0, "control: the player did run up to it")
	Input.action_press(&"dash")
	await seconds(0.5)
	check(player.global_position.z < -3.0, "§2.13 a dash carries him over the rail, at z = %.2f" % player.global_position.z)
	_done()
	return true


func test_stun_takes_control_for_its_time() -> bool:
	var player := _spawn()
	await physics_frames(2)
	check(not player.is_stunned(), "not stunned at first")
	player.stun(0.5)
	check(player.is_stunned(), "stunned")
	check_eq(_stuns, [0.5] as Array[float], "Events.player_stunned carries the seconds")
	check(player.control_enabled, "the run's own switch is left alone")
	Input.action_press(&"move_right")
	Input.action_press(&"dash")
	await seconds(0.4)
	check_near(player.global_position.x, 0.0, "no walking and no dash while stunned", 0.01)
	check(not player.is_dashing(), "no dash")
	check_eq(player.get_dash_charges(), 1, "the charge is not spent")
	check(player.is_stunned(), "still stunned at 0.4 s")
	await seconds(0.2)
	check(not player.is_stunned(), "the stun of 0.5 s is over")
	await seconds(0.3)
	check(player.global_position.x > 1.0, "the held key moves the player again")
	check(not player.is_dashing() and player.get_dash_charges() == 1, "the dash pressed during the stun did not come out later")
	_done()
	return true


func test_second_stun_keeps_the_longer_time() -> bool:
	var player := _spawn()
	await physics_frames(2)
	player.stun(0.5)
	player.stun(0.1)
	await seconds(0.3)
	check(player.is_stunned(), "a shorter stun does not cut a longer one")
	player.stun(0.6)
	await seconds(0.4)
	check(player.is_stunned(), "a longer one takes over")
	await seconds(0.3)
	check(not player.is_stunned(), "and ends on its own time")
	player.stun(0.0)
	player.stun(-1.0)
	check(not player.is_stunned(), "a stun of nothing is nothing")
	check_eq(_stuns.size(), 3, "and is not announced")
	_done()
	return true


func test_stunned_player_does_not_punch_or_aim() -> bool:
	var player := _spawn()
	player.set_aim_override(Vector3.FORWARD)
	await physics_frames(2)
	var fists := player.weapon_mount.get_node(^"Fists") as Fists
	var swings := [0]
	fists.swing_started.connect(func() -> void: swings[0] += 1)
	player.stun(0.5)
	player.set_aim_override(Vector3.RIGHT)
	Input.action_press(&"punch")
	await physics_frames(4)
	Input.action_release(&"punch")
	await physics_frames(4)
	check_eq(swings[0], 0, "no punch while stunned")
	check(player.get_aim_direction().is_equal_approx(Vector3.FORWARD), "the aim stays where it was")
	await seconds(0.6)
	check_eq(swings[0], 0, "the press made then does not come out later")
	check(player.get_aim_direction().is_equal_approx(Vector3.RIGHT), "after the stun the aim follows again")
	_done()
	return true


func test_speed_scale_slows_the_walk() -> bool:
	var player := _spawn()
	await physics_frames(2)
	player.speed_scale = 0.7
	Input.action_press(&"move_right")
	await seconds(0.6)
	# Rules: 7 m/s, times 0.7 while an enemy is held.
	check_near(player.velocity.length(), 4.9, "walking speed is 7 x 0.7", 0.05)
	player.speed_scale = 1.0
	await seconds(0.4)
	check_near(player.velocity.length(), 7.0, "and 7 again without it", 0.05)
	_done()
	return true


func test_casing_absorbs_hits_whole_and_spends_charges() -> bool:
	var player := _spawn()
	await physics_frames(2)
	var hits := [0]
	var on_hit := func(_hit: HitInfo) -> void: hits[0] += 1
	Events.player_hit.connect(on_hit)
	check_eq(player.get_casing(), 0, "no casing at first")
	player.set_casing(2)
	check_eq(player.get_casing(), 2, "two charges")
	check(not player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA, null, Vector3.RIGHT, 8.0)), "the first hit is absorbed")
	check_near(player.health.hp, 100.0, "no health lost")
	check_eq(player.get_casing(), 1, "one charge left")
	# Rules §4: an absorbed hit gives 0.6 s of i-frames (player/casing_invuln), though
	# a landed hit gives none (D-039): two blows of one moment cost one charge.
	check_near(Tuning.default_of(&"player/hurt_invuln"), 0.0, "control: a landed hit gives no i-frames")
	check(player.is_hurt_invulnerable(), "an absorbed hit starts the i-frames of the casing")
	check_near(player.velocity.length(), 0.0, "and does not push", 0.001)
	check(not player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "a second blow of the same tick finds the i-frames")
	check_eq(player.get_casing(), 1, "and costs no charge")
	await seconds(0.5)
	check(player.is_hurt_invulnerable(), "0.5 s later the i-frames still run")
	await seconds(0.15)
	check(not player.is_hurt_invulnerable(), "after 0.6 s they are over")
	check(not player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "the next hit is absorbed")
	check_eq(player.get_casing(), 0, "no charges left")
	await seconds(0.65)
	check(player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "the third hit lands")
	check_near(player.health.hp, 92.0, "and takes its 8")
	check_eq(hits[0], 1, "player_hit only for the hit that landed")
	check_eq(_casings, [2, 1, 0] as Array[int], "Events.casing_changed after every change")
	player.set_casing(2)
	player.set_casing(2)
	check_eq(_casings, [2, 1, 0, 2] as Array[int], "the same count again is not announced")
	Events.player_hit.disconnect(on_hit)
	_done()
	return true


func test_true_damage_goes_past_the_casing() -> bool:
	var player := _spawn()
	await physics_frames(2)
	player.set_casing(2)
	var shock := HitInfo.make(10.0, HitInfo.KIND_GLITCH)
	shock.true_damage = true
	shock.non_lethal = true
	check(player.hurtbox.take_hit(shock), "the shock of a glitch lands")
	check_near(player.health.hp, 90.0, "exactly 10")
	check_eq(player.get_casing(), 2, "and the casing keeps its charges")
	_done()
	return true


func test_casing_is_not_spent_during_i_frames() -> bool:
	var player := _spawn()
	# The hurt i-frames are off by default (D-039): turned on to see how they work.
	Tuning.add_modifier(&"test", &"player/hurt_invuln", Tuning.Op.SET, 0.6)
	await physics_frames(2)
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT))
	player.set_casing(2)
	check(not player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "a hit in the i-frames is ignored")
	check_eq(player.get_casing(), 2, "and costs no charge")
	Tuning.remove_modifiers(&"test")
	_done()
	return true


func test_without_hurt_i_frames_the_next_blow_spends_a_charge() -> bool:
	var player := _spawn()
	await physics_frames(2)
	check(player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "control: a blow lands before the casing")
	player.set_casing(2)
	check(not player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "the next blow, right after it, is absorbed")
	check_eq(player.get_casing(), 1, "and costs a charge: a landed hit gives no i-frames (D-039)")
	_done()
	return true


func test_launch_flies_the_distance_and_stops() -> bool:
	var player := _spawn()
	await physics_frames(2)
	Input.action_press(&"move_left")
	await physics_frames(3)
	# The ram: 7 m in 0.27 s along the aim.
	player.launch(Vector3.FORWARD, 7.0, 0.27)
	check(player.is_launching(), "in flight")
	check(player.health.invulnerable, "nothing hurts the player in flight")
	check(not player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA)), "a hit in flight is ignored")
	var start_x := player.global_position.x
	await seconds(0.2)
	check(player.is_launching(), "still flying at 0.2 s")
	check_near(player.global_position.x, start_x, "the held key does not steer the flight", 0.01)
	await seconds(0.12)
	check(not player.is_launching(), "the flight of 0.27 s is over")
	check_near(player.global_position.z, -7.0, "it covered 7 m", 0.05)
	Input.action_release(&"move_left")
	await physics_frames(1)
	check(not player.health.invulnerable, "the i-frames end with the flight")
	check_eq(player.collision_layer, Layers.PLAYER_BODY, "the body is back on its layer")
	# Rules §8ф.2 (task 21): the roof's edge holds him always - on his body's mask.
	check_eq(player.collision_mask, Layers.WORLD | Layers.ENEMY_BODY | Layers.RAIL | Layers.EDGE, "and its mask")
	_done()
	return true


func test_launch_leaves_the_player_standing() -> bool:
	var player := _spawn()
	await physics_frames(2)
	player.launch(Vector3.RIGHT, 7.0, 0.27)
	await seconds(0.3)
	var rest := player.global_position
	check_near(player.velocity.length(), 0.0, "no speed is left after the flight", 0.001)
	await physics_frames(10)
	check(player.global_position.is_equal_approx(rest), "the player stands where the flight ended")
	_done()
	return true


func test_launch_passes_enemies_and_stops_at_walls_and_rails() -> bool:
	for layer: int in [Layers.WORLD, Layers.RAIL]:
		var player := _spawn()
		# An enemy body on the way, then a wall (or the rail of the shaft) 4 m ahead.
		var made: Array[Node] = [player]
		made.append(_wall(Vector3(0.0, 1.0, -2.0), Vector3(0.8, 2.0, 0.8), Layers.ENEMY_BODY))
		made.append(_wall(Vector3(0.0, 1.5, -5.0), Vector3(6.0, 3.0, 1.0), layer))
		await physics_frames(3)
		player.launch(Vector3.FORWARD, 7.0, 0.27)
		await seconds(0.4)
		check(player.global_position.z < -3.0, "layer %d: the flight went through the enemy body, z = %.2f" % [layer, player.global_position.z])
		check(player.global_position.z > -4.2, "layer %d: and stopped at the barrier, z = %.2f" % [layer, player.global_position.z])
		_done()
		for node in made:
			node.queue_free()
		await physics_frames(2)
	check(true, "both barriers were tried")
	return true


func test_launch_of_nothing_does_nothing() -> bool:
	var player := _spawn()
	await physics_frames(2)
	player.launch(Vector3.ZERO, 7.0, 0.27)
	player.launch(Vector3.FORWARD, 0.0, 0.27)
	player.launch(Vector3.FORWARD, 7.0, 0.0)
	check(not player.is_launching(), "no direction, no distance or no time: no flight")
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_AREA))
	player.launch(Vector3.FORWARD, 7.0, 0.27)
	check(not player.is_launching(), "the dead do not fly")
	_done()
	return true


func test_teleport_is_announced_and_ends_a_flight() -> bool:
	var player := _spawn()
	await physics_frames(2)
	var moved := [0]
	player.teleported.connect(func() -> void: moved[0] += 1)
	player.launch(Vector3.FORWARD, 7.0, 0.27)
	player.teleport(Vector3(5.0, 0.0, 5.0))
	check_eq(moved[0], 1, "teleported is emitted")
	check(not player.is_launching(), "the flight is over")
	check_eq(player.collision_layer, Layers.PLAYER_BODY, "the body is back on its layer")
	await physics_frames(3)
	check(player.global_position.is_equal_approx(Vector3(5.0, 0.0, 5.0)), "and the player stands where it was put")
	check(not player.health.invulnerable, "with no i-frames left over")
	_done()
	return true


func _stick(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func test_gamepad_aims_along_the_movement_and_the_right_stick_wins() -> bool:
	var player := _spawn()
	await physics_frames(2)
	# The left stick: the gamepad is in use and the aim follows the movement.
	_stick(JOY_AXIS_LEFT_X, 1.0)
	await physics_frames(3)
	check(player.get_aim_direction().is_equal_approx(Vector3.RIGHT), "aim along the movement, got %s" % player.get_aim_direction())
	# The right stick deflected: it aims, whatever the movement is.
	_stick(JOY_AXIS_RIGHT_Y, -1.0)
	await physics_frames(3)
	check(player.get_aim_direction().is_equal_approx(Vector3.FORWARD), "the right stick overrides, got %s" % player.get_aim_direction())
	check(player.velocity.x > 1.0, "while the player still walks right")
	_stick(JOY_AXIS_RIGHT_Y, 0.0)
	await physics_frames(3)
	check(player.get_aim_direction().is_equal_approx(Vector3.RIGHT), "stick released: back to the movement")
	_stick(JOY_AXIS_LEFT_X, 0.0)
	await physics_frames(3)
	check(player.get_aim_direction().is_equal_approx(Vector3.RIGHT), "standing still keeps the last aim")
	# The mouse moved: it is the master again.
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(4.0, 0.0)
	Input.parse_input_event(motion)
	_stick(JOY_AXIS_LEFT_X, -0.1)
	await physics_frames(3)
	Input.action_press(&"move_up")
	await physics_frames(3)
	check(player.get_aim_direction().is_equal_approx(Vector3.RIGHT), "with the mouse in charge the keys do not aim")
	_stick(JOY_AXIS_LEFT_X, 0.0)
	_done()
	return true
