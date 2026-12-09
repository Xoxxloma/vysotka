## Grab and throw (rules, section 2.5-2.11). Metres, seconds and damage are the rules' own.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"dash", &"punch", &"grab",
]

var _player: Player
var _grab: Grab
var _log: PackedStringArray = []
var _throw_hits: Array[Node3D] = []
var _refused: Array[Node3D] = []


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	# Task 32 (T1): its numbers are of a hero of 100 (the code's 120 now).
	return OLD_PRESETS.merged(OLD_HERO)


func _begin() -> void:
	Tuning.remove_modifiers(&"test")
	for action in ACTIONS:
		Input.action_release(action)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(Vector3.FORWARD)
	_grab = _player.weapon_mount.get_node(^"Grab") as Grab
	_log = PackedStringArray()
	_throw_hits = []
	_refused = []
	Events.grab_started.connect(_on_started)
	Events.grab_ended.connect(_on_ended)
	Events.grab_refused.connect(_on_refused)
	Events.enemy_thrown.connect(_on_thrown)
	Events.throw_hit.connect(_on_throw_hit)


func _end() -> void:
	Events.grab_started.disconnect(_on_started)
	Events.grab_ended.disconnect(_on_ended)
	Events.grab_refused.disconnect(_on_refused)
	Events.enemy_thrown.disconnect(_on_thrown)
	Events.throw_hit.disconnect(_on_throw_hit)
	Tuning.remove_modifiers(&"test")
	for action in ACTIONS:
		Input.action_release(action)


func _on_started(_enemy: Node3D) -> void:
	_log.append("started")


func _on_ended(_enemy: Node3D, reason: StringName) -> void:
	_log.append("ended:%s" % reason)


func _on_refused(enemy: Node3D) -> void:
	_refused.append(enemy)


func _on_thrown(_enemy: Node3D) -> void:
	_log.append("thrown")


func _on_throw_hit(victim: Node3D, _thrown: Node3D) -> void:
	_throw_hits.append(victim)


## An enemy that stands where it is put: it has nobody to fight.
func _enemy(scene: PackedScene, at: Vector3, target: Node3D = null) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	enemy.position = at
	add_node(enemy)
	return enemy


func _wall(at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = at
	add_node(wall)


func _at_angle(degrees: float, distance: float) -> Vector3:
	var angle := deg_to_rad(degrees)
	return Vector3(sin(angle) * distance, 0.0, -cos(angle) * distance)


func test_numbers_come_from_the_rules() -> bool:
	_begin()
	_enemy(CREEP_SCENE, Vector3(0.0, 0.0, -8.0))
	await physics_frames(2)
	var expected: Dictionary[StringName, float] = {
		&"grab/range": 2.2, &"grab/arc_deg": 160.0, &"grab/miss_cooldown": 0.4,
		&"grab/move_scale": 0.7, &"grab/hold_max": 2.5, &"grab/break_cooldown": 1.0,
		&"grab/break_push": 6.0, &"grab/break_open": 0.4, &"grab/cooldown": 3.0, &"grab/hold_bar": 1.0,
		&"throw/damage": 25.0, &"throw/distance": 6.0, &"throw/speed": 18.0,
		&"throw/hit_knockback": 8.0, &"throw/knockdown": 1.0,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	check(InputMap.has_action(&"grab"), "the grab has its action")
	_end()
	return true


func test_grab_takes_the_nearest_enemy_in_reach() -> bool:
	_begin()
	var far := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -2.0))
	var near := _enemy(CREEP_SCENE, Vector3(0.6, 0.0, -1.4))
	var behind := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 1.0))
	await physics_frames(3)
	check(not _grab.is_holding(), "hands are empty at first")
	check(_grab.held_enemy() == null, "nobody is held")
	check(_grab.try_grab(), "the grab acts")
	check(_grab.is_holding(), "an enemy is in the hands")
	check(_grab.held_enemy() == near, "the nearest one in front, not the one behind the back")
	check(near.is_held() and not far.is_held() and not behind.is_held(), "only it is held")
	check_eq(_log, PackedStringArray(["started"]), "Events.grab_started")
	await physics_frames(3)
	var hang := Enemy.flat(near.global_position)
	check_near(hang.x, 0.0, "the held enemy hangs straight in front of the aim", 0.05)
	check(hang.z < -0.8 and hang.z > -1.4, "about a metre ahead, at z = %.2f" % hang.z)
	_player.set_aim_override(Vector3.RIGHT)
	await physics_frames(3)
	check(near.global_position.x > 0.8 and absf(near.global_position.z) < 0.1, "and turns with the aim, at %s" % near.global_position)
	_end()
	return true


func test_reach_is_2_2_metres_in_an_arc_of_160_degrees() -> bool:
	_begin()
	# 2.4 m ahead: out of reach.
	var too_far := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -2.4))
	# 85 degrees off the aim at 1.5 m: outside the half arc of 80.
	var too_wide := _enemy(CREEP_SCENE, _at_angle(85.0, 1.5))
	await physics_frames(3)
	check(_grab.try_grab(), "the grab acts")
	check(not _grab.is_holding(), "neither is in reach: a miss")
	check(not too_far.is_held() and not too_wide.is_held(), "nobody is held")
	too_far.queue_free()
	too_wide.queue_free()
	# 75 degrees off the aim at 2.1 m: inside both.
	var in_reach := _enemy(CREEP_SCENE, _at_angle(-75.0, 2.1))
	await seconds(0.5)
	check(_grab.try_grab(), "the grab acts again")
	check(_grab.held_enemy() == in_reach, "75 degrees off the aim at 2.1 m is taken")
	_end()
	return true


func test_a_miss_costs_0_4_seconds() -> bool:
	_begin()
	await physics_frames(3)
	check(_grab.try_grab(), "a grab at nobody")
	check(not _grab.is_holding(), "takes nobody")
	check_near(_grab.cooldown_left(), 0.4, "and the grab is away for 0.4 s", 0.02)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await seconds(0.3)
	check(not _grab.try_grab(), "0.3 s after the miss the grab does not act")
	check(not creep.is_held(), "nobody is taken")
	await seconds(0.15)
	check(_grab.try_grab(), "0.45 s after the miss it does")
	check(creep.is_held(), "and takes the creep")
	check_eq(_refused.size(), 0, "a miss is not a refusal")
	_end()
	return true


func test_brute_cannot_be_taken() -> bool:
	_begin()
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -1.6))
	await physics_frames(3)
	check(not brute.can_be_grabbed(), "a brute cannot be grabbed")
	check(_grab.try_grab(), "the grab acts")
	check(not _grab.is_holding(), "and takes nobody")
	check_eq(_refused, [brute] as Array[Node3D], "Events.grab_refused names the brute")
	var label := brute.get_node_or_null(^"Refusal") as Label3D
	check(label != null and label.visible, "a label appears above the brute")
	if label != null:
		check_eq(label.text, "НЕ ВЗЯТЬ", "it says НЕ ВЗЯТЬ")
	check_near(_grab.cooldown_left(), 0.4, "a refusal costs what a miss costs", 0.02)
	check_eq(_log.size(), 0, "nothing was started")
	await seconds(1.2)
	check(label != null and not label.visible, "the label goes away")
	_end()
	return true


func test_enemy_under_its_spawn_mark_is_not_taken() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	creep.spawn_in(0.7)
	await physics_frames(3)
	check(not creep.can_be_grabbed(), "not while it appears")
	_grab.try_grab()
	check(not _grab.is_holding(), "the grab goes through it")
	check_eq(_refused.size(), 0, "without a refusal")
	_end()
	return true


func test_wall_covers_an_enemy_from_the_grab() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.8))
	_wall(Vector3(0.0, 1.0, -0.9), Vector3(3.0, 3.0, 0.2))
	await physics_frames(3)
	_grab.try_grab()
	check(not creep.is_held(), "an enemy behind a wall is not taken")
	_end()
	return true


func test_held_enemy_does_nothing_and_only_damage_reaches_it() -> bool:
	_begin()
	# This creep wants the player: in reach it would wind up at once.
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.6), _player) as Creep
	await physics_frames(2)
	_grab.try_grab()
	check(creep.is_held(), "the creep is in the hands")
	check_eq(creep.state, Creep.State.IDLE, "its attack is dropped")
	await seconds(1.0)
	check_eq(creep.state, Creep.State.IDLE, "held, it does not attack")
	check_near(_player.health.hp, 100.0, "and the player is not hurt")
	creep.stun(1.0)
	check(not creep.is_stunned(), "it is not stunned")
	creep.apply_knockback(Vector3(12.0, 0.0, 0.0))
	check_near(creep.knockback_velocity().length(), 0.0, "it is not pushed")
	check(creep.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_DRUM, _player, Vector3.RIGHT, 14.0)), "a hit lands on it")
	check_near(creep.health.hp, 20.0, "and takes its damage")
	await physics_frames(3)
	check(creep.is_held() and absf(creep.global_position.x) < 0.05, "the hit did not knock it out of the hands")
	check_eq(creep.collision_layer, 0, "its body is in nobody's way")
	_end()
	return true


func test_enemy_that_dies_in_the_hands_frees_them() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	_grab.try_grab()
	check_near(_player.speed_scale, 0.7, "holding slows the player")
	creep.hurtbox.take_hit(HitInfo.make(999.0, HitInfo.KIND_DRUM))
	check(not _grab.is_holding(), "the hands are free")
	check_eq(_log, PackedStringArray(["started", "ended:died"]), "Events.grab_ended says died")
	check_near(_player.speed_scale, 1.0, "the speed is back")
	check_near(_grab.cooldown_left(), 0.0, "and the grab is ready", 0.001)
	_end()
	return true


func test_holding_slows_the_walk_and_stops_the_fists() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	var fists := _player.weapon_mount.get_node(^"Fists") as Fists
	var swings := [0]
	fists.swing_started.connect(func() -> void: swings[0] += 1)
	_grab.try_grab()
	Input.action_press(&"move_right")
	await seconds(0.6)
	# Rules: speed x0.7 with an enemy in the hands.
	check_near(_player.velocity.length(), 4.9, "walking at 7 x 0.7", 0.05)
	Input.action_press(&"punch")
	await physics_frames(4)
	Input.action_release(&"punch")
	await physics_frames(4)
	check_eq(swings[0], 0, "no punch with an enemy in the hands")
	check(not fists.try_swing(), "not even asked directly")
	# The dash works and the enemy rides along.
	Input.action_press(&"dash")
	await seconds(0.3)
	Input.action_release(&"dash")
	Input.action_release(&"move_right")
	check(_player.global_position.x > 5.0, "the dash carried the player on")
	check(creep.is_held(), "the enemy is still in the hands")
	check(Enemy.flat_distance(creep.global_position, _player.global_position) < 1.4, "and came along")
	_grab.try_grab()
	await seconds(0.7)
	check_near(_player.speed_scale, 1.0, "after the throw the speed is back")
	check(fists.try_swing(), "and the fists punch again")
	check_eq(swings[0], 1, "the punch pressed while holding did not come out by itself")
	_end()
	return true


func test_a_hit_on_the_player_does_not_break_the_hold() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	_grab.try_grab()
	check(_player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA, null, Vector3.BACK, 8.0)), "the player is hit")
	await physics_frames(5)
	check(_grab.is_holding() and creep.is_held(), "and still holds the enemy")
	_end()
	return true


func test_hold_breaks_on_stun_launch_teleport_and_death() -> bool:
	for cause: String in ["stun", "launch", "teleport", "death"]:
		_begin()
		var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5), _player) as Creep
		await physics_frames(2)
		_grab.try_grab()
		check(creep.is_held(), "%s: held" % cause)
		match cause:
			"stun":
				_player.stun(0.5)
			"launch":
				_player.launch(Vector3.RIGHT, 7.0, 0.27)
			"teleport":
				_player.teleport(Vector3(8.0, 0.0, 0.0))
			"death":
				_player.health.invulnerable = false
				_player.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_AREA))
		await physics_frames(3)
		check(not _grab.is_holding(), "%s: the hands are empty" % cause)
		check(not creep.is_held(), "%s: the enemy is free" % cause)
		check_eq(_log, PackedStringArray(["started", "ended:broken"]), "%s: Events.grab_ended says broken" % cause)
		check(not creep.is_stunned(), "%s: it stands and can act at once" % cause)
		check_eq(creep.collision_layer, Layers.ENEMY_BODY, "%s: its body is solid again" % cause)
		check_near(_player.speed_scale, 1.0, "%s: the player's speed is back" % cause)
		check_near(_grab.cooldown_left(), 0.0, "%s: no cooldown after a break" % cause, 0.05)
		if cause == "stun":
			check(await _becomes(func() -> bool: return creep.state == Creep.State.WINDUP, 20), "stun: the freed creep attacks at once")
		_end()
		_player.queue_free()
		creep.queue_free()
		await physics_frames(2)
	return true


func _becomes(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frames(1)
	return condition.call()


func test_hold_runs_out_after_two_and_a_half_seconds() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	_grab.try_grab()
	await seconds(2.4)
	check(_grab.is_holding(), "still held at 2.4 s")
	await seconds(0.2)
	check(not _grab.is_holding(), "let go at 2.5 s")
	check(not creep.is_held() and not creep.is_thrown(), "the enemy stands where it broke free")
	check_eq(_log, PackedStringArray(["started", "ended:timeout"]), "Events.grab_ended says timeout")
	# Rules 2.9: after a hold that ran out the grab is away for grab/cooldown, 3 s.
	check(not _grab.try_grab(), "the grab does not act right after")
	await seconds(2.7)
	check(not _grab.try_grab(), "nor 2.8 s after")
	await seconds(0.3)
	check(_grab.cooldown_left() <= 0.0, "3.1 s after it is ready")
	_end()
	return true


func test_throw_flies_six_metres_hurts_and_knocks_down() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	_grab.try_grab()
	await physics_frames(3)
	var from := creep.global_position
	check(_grab.try_grab(), "the second press throws")
	check(not _grab.is_holding(), "the hands are empty")
	check(creep.is_thrown() and not creep.is_held(), "the enemy is in the air")
	check_eq(_log, PackedStringArray(["started", "ended:throw", "thrown"]), "Events.grab_ended(throw) and Events.enemy_thrown")
	check_near(creep.health.hp, 30.0, "no damage yet")
	# Rules: 6 m at 18 m/s is a third of a second.
	await seconds(0.2)
	check(creep.is_thrown(), "still flying at 0.2 s")
	check_near(Enemy.flat_distance(creep.global_position, from), 3.6, "3.6 m covered at 18 m/s", 0.5)
	await seconds(0.2)
	check(not creep.is_thrown(), "landed by 0.4 s")
	check_near(Enemy.flat_distance(creep.global_position, from), 6.0, "after 6 m", 0.1)
	check_near(creep.global_position.x, 0.0, "straight along the aim", 0.05)
	check_near(creep.health.hp, 5.0, "the thrown one takes 25 at the end")
	check(creep.is_stunned(), "and lies")
	check(creep.can_be_grabbed(), "it can be taken while it lies")
	check_eq(creep.collision_layer, Layers.ENEMY_BODY, "its body is solid again")
	await seconds(0.8)
	check(creep.is_stunned(), "still down 0.8 s after landing")
	await seconds(0.3)
	check(not creep.is_stunned(), "up again after 1 s")
	_end()
	return true


func test_throw_goes_through_enemies_and_strikes_each_once() -> bool:
	_begin()
	var thrown := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	var one := _enemy(CREEP_SCENE, Vector3(0.2, 0.0, -3.5))
	var two := _enemy(CREEP_SCENE, Vector3(-0.2, 0.0, -5.5))
	var aside := _enemy(CREEP_SCENE, Vector3(3.0, 0.0, -4.0))
	await physics_frames(3)
	var hits: Array[HitInfo] = []
	one.hurtbox.hit_received.connect(func(hit: HitInfo) -> void: hits.append(hit))
	_grab.try_grab()
	check(_grab.held_enemy() == thrown, "the nearest one is taken")
	await physics_frames(2)
	_grab.try_grab()
	await seconds(0.6)
	check_near(one.health.hp, 5.0, "the first one on the way takes 25")
	check_near(two.health.hp, 5.0, "so does the second")
	check_near(aside.health.hp, 30.0, "the one beside the path is untouched")
	check_eq(_throw_hits, [one, two] as Array[Node3D], "Events.throw_hit once for each, in the order of the flight")
	check_eq(hits.size(), 1, "each is struck once")
	if hits.size() == 1:
		check_eq(hits[0].kind, HitInfo.KIND_THROW, "the kind of the hit is a throw")
		check(hits[0].source == _player, "the player is its source")
		check_near(hits[0].amount, 25.0, "25 damage")
		check_near(hits[0].knockback, 8.0, "and a push of 8 m/s")
	check(one.global_position.z < -3.6, "the struck one was pushed along the flight, to z = %.2f" % one.global_position.z)
	check(thrown.global_position.z < -6.5, "the flight went on through them, to z = %.1f" % thrown.global_position.z)
	_end()
	return true


func test_throw_damage_is_made_by_player_damage() -> bool:
	_begin()
	# The bonus of psychosis: everything the player deals, the throw too.
	Tuning.add_modifier(&"test", &"player/damage_scale", Tuning.Op.MUL, 1.2)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -4.5))
	await physics_frames(3)
	creep.health.set_max_hp(60.0)
	_grab.try_grab()
	await physics_frames(2)
	_grab.try_grab()
	await seconds(0.5)
	check_near(brute.health.hp, 90.0, "the one struck takes 25 x 1.2")
	check_near(creep.health.hp, 30.0, "and so does the thrown one at the end")
	_end()
	return true


func test_throw_stops_at_a_brute() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -4.5))
	await physics_frames(3)
	_grab.try_grab()
	await physics_frames(2)
	_grab.try_grab()
	await seconds(0.5)
	check_near(brute.health.hp, 95.0, "the brute takes 25")
	check_eq(_throw_hits, [brute] as Array[Node3D], "Events.throw_hit names it")
	check(not creep.is_thrown(), "the flight is over")
	check(creep.global_position.z > -4.6, "the thrown one stopped at the brute, at z = %.1f" % creep.global_position.z)
	check_near(creep.health.hp, 5.0, "and took its own 25")
	check(creep.is_stunned(), "and lies")
	_end()
	return true


func test_throw_stops_at_a_wall() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	_wall(Vector3(0.0, 1.5, -4.5), Vector3(8.0, 3.0, 1.0))
	await physics_frames(3)
	_grab.try_grab()
	await physics_frames(2)
	_grab.try_grab()
	await seconds(0.5)
	check(not creep.is_thrown(), "the flight is over")
	check(creep.global_position.z > -4.0, "the wall stopped it, at z = %.1f" % creep.global_position.z)
	check_near(creep.health.hp, 5.0, "and it took its 25")
	_end()
	return true


func test_thrown_enemy_can_die_of_the_landing() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	creep.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, _player))
	var deaths: Array[HitInfo] = []
	var on_died := func(enemy: Node3D, hit: HitInfo) -> void:
		if enemy == creep:
			deaths.append(hit)
	Events.enemy_died.connect(on_died)
	_grab.try_grab()
	await physics_frames(2)
	_grab.try_grab()
	await seconds(0.5)
	Events.enemy_died.disconnect(on_died)
	check_eq(deaths.size(), 1, "20 hp left, 25 at the landing: dead")
	if deaths.size() == 1:
		check_eq(deaths[0].kind, HitInfo.KIND_THROW, "killed by the throw")
		check(deaths[0].source == _player, "by the player")
	_end()
	return true


func test_grab_action_grabs_and_throws() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	Input.action_press(&"grab")
	await physics_frames(3)
	Input.action_release(&"grab")
	check(creep.is_held(), "the grab action takes the enemy")
	await physics_frames(3)
	Input.action_press(&"grab")
	await physics_frames(3)
	Input.action_release(&"grab")
	check(creep.is_thrown(), "pressed again, it throws")
	_end()
	return true


# --- the author's choice of the grab, behind knobs (neutral by default) ----------------

## The grab before D-040, for a session that compares: the knobs at 3, 0, 0, 0, 0.
func test_the_knobs_at_their_old_values_give_the_old_grab() -> bool:
	_begin()
	for knob: Array in [[&"grab/hold_max", 3.0], [&"grab/break_push", 0.0], [&"grab/break_open", 0.0], [&"grab/cooldown", 0.0], [&"grab/hold_bar", 0.0]]:
		Tuning.add_modifier(&"test", knob[0], Tuning.Op.SET, knob[1])
	# The hold runs out as it did: no push, not open, 1 s to the next grab.
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	check(_grab.try_grab(), "control: the creep is taken")
	await physics_frames(2)
	check(not (_grab.get_node(^"HoldFill") as Node3D).visible, "no bar over the held one")
	check(await _becomes(func() -> bool: return not _grab.is_holding(), 200), "the hold runs out")
	await physics_frames(1)
	check_near(_player.velocity.length(), 0.0, "the owner is not pushed", 0.01)
	check(not _player.is_open(), "nor open")
	var fists := _player.weapon_mount.get_node(^"Fists") as Fists
	check(fists.is_ready_to_swing(), "he punches at once")
	check_near(_grab.cooldown_left(), 1.0 - 1.0 / 60.0, "the next grab waits grab/break_cooldown, as before", 0.02)
	# After a throw the next grab comes at once, as before.
	await seconds(1.1)
	var other := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.4))
	await physics_frames(2)
	check(_grab.try_grab(), "control: taken again")
	check(_grab.try_grab(), "and thrown")
	check_near(_grab.cooldown_left(), 0.0, "no wait after a throw")
	check_near(_grab.readiness(), 1.0, "the grab is ready")
	creep.queue_free()
	other.queue_free()
	_end()
	return true


## Rules 2.9 (D-040): the limits of the grab by default.
func test_the_limits_of_the_grab_by_default() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	check(_grab.try_grab(), "control: the creep is taken")
	await physics_frames(2)
	var fill := _grab.get_node(^"HoldFill") as MeshInstance3D
	check(fill.visible, "a bar over the held one")
	var full := (fill.mesh as QuadMesh).size.x
	await seconds(1.25)
	check_near((fill.mesh as QuadMesh).size.x, full * 0.5, "half of the 2.5 s gone: half the bar", 0.06)
	check(await _becomes(func() -> bool: return not _grab.is_holding(), 120), "the hold runs out at 2.5 s")
	await physics_frames(1)
	check(not fill.visible, "the bar goes with it")
	check(_player.velocity.z > 4.0, "the creep shoves the owner away (it stood ahead, along -Z): %.2f m/s" % _player.velocity.z)
	check(_player.is_open(), "the owner is open")
	var fists := _player.weapon_mount.get_node(^"Fists") as Fists
	check(not fists.is_ready_to_swing(), "no punch")
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	check(not _player.is_dashing(), "no dash")
	await seconds(0.45)
	check(not _player.is_open(), "open for grab/break_open only")
	check(fists.is_ready_to_swing(), "he punches again")
	check_near(_grab.cooldown_left(), 3.0 - 0.5, "after the hold ran out the grab waits grab/cooldown (3 s, more than break_cooldown)", 0.1)
	check(_grab.readiness() > 0.1 and _grab.readiness() < 0.3, "readiness fills as it waits: %.2f" % _grab.readiness())
	await seconds(2.6)
	var other := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.4))
	await physics_frames(2)
	check(_grab.try_grab(), "control: taken again")
	check(_grab.try_grab(), "and thrown")
	check_near(_grab.cooldown_left(), 3.0, "a throw too makes the next grab wait grab/cooldown")
	check(not _grab.try_grab(), "no grab meanwhile")
	creep.queue_free()
	other.queue_free()
	_end()
	return true


func test_the_hud_shows_the_grab_only_with_its_cooldown_on() -> bool:
	var hud := GameHud.new()
	add_node(hud)
	await frames(1)
	check_near(hud.get_grab_readiness(), -1.0, "the grab row is hidden at first")
	hud.set_grab_readiness(0.3, true)
	check_near(hud.get_grab_readiness(), 0.3, "shown, with its readiness")
	hud.set_grab_readiness(1.0, false)
	check_near(hud.get_grab_readiness(), -1.0, "hidden again")
	_begin()
	var overlay := RunOverlay.new()
	add_node(overlay)
	await frames(1)
	overlay.bind_player(_player)
	await frames(2)
	check_near(overlay.hud.get_grab_readiness(), 1.0, "grab/cooldown on by default: the row, the grab ready")
	Tuning.add_modifier(&"test", &"grab/cooldown", Tuning.Op.SET, 0.0)
	await frames(2)
	check_near(overlay.hud.get_grab_readiness(), -1.0, "grab/cooldown 0: the overlay shows no grab row")
	_end()
	return true
