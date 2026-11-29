extends TestCase

const MINIBOSS_SCENE := preload("res://enemies/miniboss.tscn")

const SETTLE_FRAMES := 3
const TARGET_HP := 6.0


## Stand-in for the player: a solid body with Health and a Hurtbox on `player_hurtbox`.
class TargetStub:
	extends StaticBody3D

	var health: Health
	var hurtbox: Hurtbox

	func _init() -> void:
		add_to_group(&"player")
		collision_layer = Layers.PLAYER_BODY
		collision_mask = 0
		add_child(_capsule())
		health = Health.new()
		health.name = "Health"
		health.max_hp = TARGET_HP
		add_child(health)
		hurtbox = Hurtbox.new()
		hurtbox.name = "Hurtbox"
		hurtbox.health = health
		hurtbox.collision_layer = Layers.PLAYER_HURTBOX
		hurtbox.collision_mask = 0
		hurtbox.add_child(_capsule())
		add_child(hurtbox)

	func _capsule() -> CollisionShape3D:
		var shape := CapsuleShape3D.new()
		shape.radius = 0.4
		shape.height = 1.8
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.9
		return collider


## Everything a test spawns lives here, projectiles and summons included.
var _world: Node3D


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


func _make_target(at: Vector3, hp: float = TARGET_HP) -> TargetStub:
	var stub := TargetStub.new()
	stub.health.max_hp = hp
	stub.position = at
	_world.add_child(stub)
	return stub


func _spawn_boss(at: Vector3, target: Node3D, nav: RoomNav = null) -> Miniboss:
	var boss := MINIBOSS_SCENE.instantiate() as Miniboss
	boss.setup(target, nav)
	boss.position = at
	_world.add_child(boss)
	return boss


func _make_wall(at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = at
	_world.add_child(wall)


func _projectiles() -> Array[EnemyProjectile]:
	var out: Array[EnemyProjectile] = []
	for node: Node in tree.get_nodes_in_group(EnemyProjectile.GROUP):
		if node is EnemyProjectile and not node.is_queued_for_deletion():
			out.append(node)
	return out


func _wait_until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frames(1)
	return condition.call()


func _bullet_hit(amount: float) -> HitInfo:
	return HitInfo.make(amount, HitInfo.KIND_BULLET, null, Vector3.ZERO, 0.0)


func test_boss_follows_enemy_contract() -> bool:
	_begin()
	var layout := RoomLayout.new()
	layout.size = Vector2(30.0, 30.0)
	var room_nav := RoomNav.new(layout)
	var boss := _spawn_boss(Vector3.ZERO, null, room_nav)
	check(boss.is_in_group(&"enemies"), "in group `enemies`")
	check_near(boss.health.hp, 90.0, "boss/hp")
	check_eq(boss.display_name, "Управдом", "name for the death screen")
	check_near(boss.nav.agent_radius, 0.9, "routes on a grid for its wide body")
	check_eq((boss.get_node(^"HpLabel") as Label3D).text, "Управдом  90/90", "hp is shown above the head")
	boss.hurtbox.take_hit(_bullet_hit(3.0))
	check_eq((boss.get_node(^"HpLabel") as Label3D).text, "Управдом  87/90", "the label follows the hp")
	for key: StringName in Miniboss.TUNING:
		check(Tuning.has_key(key), "boss key `%s` registered in _ready" % key)
	return true


func test_attack_is_chosen_by_distance_without_repeats() -> bool:
	_begin()
	var boss := _spawn_boss(Vector3.ZERO, null)
	check_eq(boss.choose_attack(2.0), Miniboss.Attack.SLAM, "close: slam")
	check_eq(boss.choose_attack(7.0), Miniboss.Attack.CHARGE, "middle: charge")
	check_eq(boss.choose_attack(14.0), Miniboss.Attack.VOLLEY, "far: volley")
	boss.last_attack = Miniboss.Attack.SLAM
	check_eq(boss.choose_attack(2.0), Miniboss.Attack.CHARGE, "no second slam in a row: the neighbour by distance")
	boss.last_attack = Miniboss.Attack.VOLLEY
	check_eq(boss.choose_attack(14.0), Miniboss.Attack.CHARGE, "no second volley in a row")
	boss.last_attack = Miniboss.Attack.CHARGE
	check_eq(boss.choose_attack(5.0), Miniboss.Attack.SLAM, "no second charge: slam on the near side")
	check_eq(boss.choose_attack(9.0), Miniboss.Attack.VOLLEY, "no second charge: volley on the far side")
	return true


func test_boss_never_repeats_an_attack_in_a_fight() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -3.0), 100.0)
	var boss := _spawn_boss(Vector3.ZERO, target)
	var attacks: Array[Miniboss.Attack] = []
	boss.attack_started.connect(func(started: Miniboss.Attack) -> void: attacks.append(started))
	check(await _wait_until(func() -> bool: return attacks.size() >= 4, 900), "four attacks in 15 s, got %d" % attacks.size())
	if attacks.size() >= 2:
		check_eq(attacks[0], Miniboss.Attack.SLAM, "opens with a slam on a close target")
		check_eq(attacks[1], Miniboss.Attack.CHARGE, "then the neighbour: a charge")
	var repeated := false
	for i in range(1, attacks.size()):
		repeated = repeated or attacks[i] == attacks[i - 1]
	check(not repeated, "no attack twice in a row: %s" % [attacks])
	return true


func test_slam_hits_only_inside_its_circle() -> bool:
	_begin()
	var shakes: Array[float] = []
	var on_shake := func(trauma: float) -> void: shakes.append(trauma)
	Events.camera_shake_requested.connect(on_shake)
	var target := _make_target(Vector3(0.0, 0.0, -3.0))
	var outside := _make_target(Vector3(0.0, 0.0, 4.5))
	var boss := _spawn_boss(Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.SLAM)
	var centre := boss.slam_centre()
	check(centre.is_equal_approx(Enemy.flat(boss.global_position)), "the circle is centred on the boss")
	check(boss.telegraph.visible, "the circle is telegraphed")
	await seconds(0.7)
	check_near(target.health.hp, TARGET_HP, "no damage before boss/slam_telegraph ends")
	check(boss.slam_centre().is_equal_approx(centre), "the circle does not move")
	check(await _wait_until(func() -> bool: return boss.state == Miniboss.State.RECOVERY, 12), "slams, then recovers")
	check_near(target.health.hp, TARGET_HP - 2.0, "target inside the circle took boss/slam_damage")
	check_near(outside.health.hp, TARGET_HP, "target outside boss/slam_radius is safe")
	check_eq(shakes.size(), 1, "the slam shakes the camera")
	check(not boss.telegraph.visible, "the telegraph is gone")
	Events.camera_shake_requested.disconnect(on_shake)
	return true


func test_slam_misses_target_that_stepped_out() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -3.0))
	var boss := _spawn_boss(Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.SLAM)
	await seconds(0.4)
	target.global_position = Vector3(0.0, 0.0, -4.6)
	check(await _wait_until(func() -> bool: return boss.state == Miniboss.State.RECOVERY, 40), "slams")
	check_near(target.health.hp, TARGET_HP, "a target that left the circle takes no damage")
	return true


func test_charge_hits_only_inside_its_lane() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -6.0))
	var beside := _make_target(Vector3(2.5, 0.0, -5.0))
	var behind := _make_target(Vector3(0.0, 0.0, 2.0))
	var boss := _spawn_boss(Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.CHARGE)
	var start := boss.global_position
	var planned_end := boss.charge_end()
	check(boss.telegraph.visible, "the lane is telegraphed")
	check_near(start.distance_to(planned_end), 14.0, "an open lane is boss/charge_length long", 0.05)
	await seconds(0.6)
	check_eq(boss.state, Miniboss.State.TELEGRAPH, "stands for boss/charge_telegraph")
	check(boss.global_position.is_equal_approx(start), "does not move while telegraphing")
	check_near(target.health.hp, TARGET_HP, "no damage during the telegraph")
	check(await _wait_until(func() -> bool: return boss.state == Miniboss.State.RECOVERY, 80), "charges, then recovers")
	check_near(boss.global_position.distance_to(planned_end), 0.0, "stops at the end of the lane", 0.1)
	check_near(target.health.hp, TARGET_HP - 2.0, "the target in the lane took boss/charge_damage once")
	check_near(beside.health.hp, TARGET_HP, "a target beside the lane is safe")
	check_near(behind.health.hp, TARGET_HP, "a target behind the boss is safe")
	await seconds(1.2)
	check_eq(boss.collision_mask, Layers.WORLD | Layers.PLAYER_BODY | Layers.ENEMY_BODY, "collisions are back once the boss is clear of the actors it ran through")
	check_eq(boss.state, Miniboss.State.RECOVERY, "the long recovery lasts boss/charge_recovery")
	return true


func test_charge_misses_target_that_left_the_lane() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -6.0))
	var boss := _spawn_boss(Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.CHARGE)
	var planned_end := boss.charge_end()
	await seconds(0.4)
	target.global_position = Vector3(2.0, 0.0, -6.0)
	check(await _wait_until(func() -> bool: return boss.state == Miniboss.State.RECOVERY, 80), "charges")
	check_near(target.health.hp, TARGET_HP, "a sidestep out of the lane avoids the charge")
	check_near(boss.global_position.distance_to(planned_end), 0.0, "the lane did not follow the target", 0.1)
	return true


func test_charge_stops_at_wall() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -9.0))
	_make_wall(Vector3(0.0, 1.5, -6.0), Vector3(20.0, 3.0, 1.0))
	var boss := _spawn_boss(Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.CHARGE)
	var lane := boss.global_position.distance_to(boss.charge_end())
	check(lane > 3.5 and lane < 5.0, "the telegraphed lane ends at the wall, length %s" % lane)
	check(await _wait_until(func() -> bool: return boss.state == Miniboss.State.RECOVERY, 80), "charges, then recovers")
	var stopped_z := boss.global_position.z
	check(stopped_z < -4.3 and stopped_z > -4.8, "the boss stopped against the wall face at z -5.5, got %s" % stopped_z)
	check_near(target.health.hp, TARGET_HP, "the target behind the wall is safe")
	return true


func test_charge_crosses_a_real_arena_floor() -> bool:
	_begin()
	# The stage 1 room: a physical floor under the boss and walls 12 m to each side.
	var arena := Arena.new()
	_world.add_child(arena)
	await physics_frames(SETTLE_FRAMES)
	var target := _make_target(Vector3(2.0, 0.0, 3.0))
	var boss := _spawn_boss(Vector3(-9.0, 0.0, 3.0), target, arena.nav)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.CHARGE)
	var start := boss.global_position
	var planned_end := boss.charge_end()
	check_near(start.distance_to(planned_end), 14.0, "the floor does not shorten the lane", 0.05)
	check(await _wait_until(func() -> bool: return boss.state == Miniboss.State.RECOVERY, 100), "charges, then recovers")
	check_near(boss.global_position.distance_to(planned_end), 0.0, "runs the whole lane over the floor", 0.1)
	check_near(boss.global_position.y, 0.0, "stays on the floor plane", 0.01)
	check_near(target.health.hp, TARGET_HP - 2.0, "the target in the lane was hit")

	# Second charge from the same spot runs into the east wall (inner face at x = 12).
	target.global_position = Vector3(11.0, 0.0, 3.0)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.CHARGE)
	check(await _wait_until(func() -> bool: return boss.state == Miniboss.State.RECOVERY, 100), "charges again")
	var stopped_x := boss.global_position.x
	check(stopped_x > 10.9 and stopped_x < 11.3, "stops against the arena wall, x %s" % stopped_x)
	# The target is pinned between the boss and the wall: the boss must not be shoved into the wall.
	await seconds(1.0)
	check_near(boss.global_position.x, stopped_x, "stays out of the wall while standing over the target", 0.05)
	check_eq(boss.collision_mask, Layers.WORLD, "stays passable while it overlaps the target")
	return true


func test_volley_fires_a_fan_of_projectiles() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -12.0))
	var boss := _spawn_boss(Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.VOLLEY)
	check(boss.telegraph.visible, "the fan is telegraphed")
	await seconds(0.6)
	check_eq(_projectiles().size(), 0, "no shot before boss/volley_telegraph ends")
	check(await _wait_until(func() -> bool: return boss.state == Miniboss.State.RECOVERY, 12), "fires, then recovers")
	var shots := _projectiles()
	check_eq(shots.size(), 5, "boss/volley_count projectiles")
	if shots.size() == 5:
		var widest := 0.0
		for shot in shots:
			widest = maxf(widest, rad_to_deg(shots[0].direction.angle_to(shot.direction)))
			check_near(shot.speed, 14.0, "the shooter's projectile speed")
		check_near(widest, 50.0, "the fan spans boss/volley_spread_deg", 0.5)
	await seconds(1.5)
	check_near(target.health.hp, TARGET_HP - 1.0, "only the middle projectile reaches a target 12 m away")
	return true


func test_volley_locks_direction_before_firing() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -12.0))
	var boss := _spawn_boss(Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.VOLLEY)
	await seconds(0.3)
	target.global_position = Vector3(-12.0, 0.0, 0.0)
	await seconds(0.25)
	# Locked 0.2 s before the shot: this last move is not followed.
	target.global_position = Vector3(0.0, 0.0, 12.0)
	check(await _wait_until(func() -> bool: return not _projectiles().is_empty(), 12), "fires")
	var middle := boss.volley_directions()[2]
	# The boss took a step while stalking, so the direction is LEFT only to a fraction of a degree.
	check(middle.dot(Vector3.LEFT) > 0.999, "aimed where the target was at the lock, got %s" % middle)
	return true


func test_volley_dies_on_cover() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -12.0))
	_make_wall(Vector3(0.0, 1.5, -6.0), Vector3(30.0, 3.0, 1.0))
	var boss := _spawn_boss(Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.VOLLEY)
	check(await _wait_until(func() -> bool: return _projectiles().size() == 5, 60), "fires")
	await seconds(1.5)
	check_eq(_projectiles().size(), 0, "every projectile died on the wall")
	check_near(target.health.hp, TARGET_HP, "the target behind cover is safe")
	return true


func test_boss_does_not_volley_at_a_target_behind_cover() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -16.0), 100.0)
	_make_wall(Vector3(0.0, 1.5, -13.0), Vector3(40.0, 3.0, 1.0))
	var boss := _spawn_boss(Vector3.ZERO, target)
	var attacks: Array[Miniboss.Attack] = []
	boss.attack_started.connect(func(started: Miniboss.Attack) -> void: attacks.append(started))
	await seconds(1.5)
	check_eq(attacks.size(), 0, "far away and no clear line: it keeps walking instead of firing into the wall")
	check(boss.global_position.z < -3.0, "it closes in, z %s" % boss.global_position.z)
	check(await _wait_until(func() -> bool: return not attacks.is_empty(), 240), "it attacks once it is near enough")
	if not attacks.is_empty():
		check_eq(attacks[0], Miniboss.Attack.CHARGE, "the first attack is the charge, not a volley")
	return true


func test_phase_two_summons_once() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -30.0), 100.0)
	var boss := _spawn_boss(Vector3.ZERO, target)
	var called: Array[Enemy] = []
	var outside_tree_at_signal := [true]
	boss.summoned.connect(func(enemy: Enemy) -> void:
		called.append(enemy)
		outside_tree_at_signal[0] = outside_tree_at_signal[0] and not enemy.is_inside_tree()
	)
	await physics_frames(SETTLE_FRAMES)
	boss.hurtbox.take_hit(_bullet_hit(44.0))
	await physics_frames(SETTLE_FRAMES)
	check_eq(called.size(), 0, "no summons above boss/phase2_at")
	check_eq(boss.phase, 1, "still phase one at 46/90")
	check_near(boss.recovery_scale(), 1.0, "normal recoveries in phase one")

	boss.hurtbox.take_hit(_bullet_hit(1.0))
	await physics_frames(SETTLE_FRAMES)
	check_eq(boss.phase, 2, "phase two at half hp")
	check_eq(called.size(), 2, "boss/phase2_summons raiders are called in")
	check(outside_tree_at_signal[0], "summoned is emitted before the raider enters the tree")
	check_near(boss.recovery_scale(), 0.7, "recoveries are shorter in phase two")
	for raider in called:
		check(raider is Raider, "the summon is a raider")
		check(raider.is_inside_tree() and raider.is_in_group(&"enemies"), "the raider is in the room")
		check(raider.target == target, "it hunts the boss's target")
		check(not raider.is_active(), "it arrives with a spawn mark")
		check(raider.global_position.distance_to(boss.global_position) > 2.0, "it appears beside the boss, not inside it")

	boss.hurtbox.take_hit(_bullet_hit(10.0))
	await seconds(1.0)
	check_eq(called.size(), 2, "phase two happens once")
	for raider in called:
		check(raider.is_active(), "the raiders are active after the mark")
	return true


func test_boss_resists_knockback_and_stagger() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -3.0))
	var boss := _spawn_boss(Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.SLAM)
	await seconds(0.3)
	boss.hurtbox.take_hit(HitInfo.make(2.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 6.0))
	check_near(boss.knockback_velocity().length(), 0.6, "knockback is scaled by boss/knockback_scale")
	check_eq(boss.state, Miniboss.State.TELEGRAPH, "a melee hit does not stagger the boss")
	check(await _wait_until(func() -> bool: return boss.state == Miniboss.State.RECOVERY, 40), "the slam still lands")
	check_near(target.health.hp, TARGET_HP - 2.0, "and deals its damage")
	return true


func test_boss_killed_during_telegraph_deals_no_damage() -> bool:
	_begin()
	var shakes: Array[float] = []
	var on_shake := func(trauma: float) -> void: shakes.append(trauma)
	Events.camera_shake_requested.connect(on_shake)
	var target := _make_target(Vector3(0.0, 0.0, -3.0))
	var boss := _spawn_boss(Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	for attack: Miniboss.Attack in [Miniboss.Attack.SLAM, Miniboss.Attack.CHARGE, Miniboss.Attack.VOLLEY]:
		if not is_instance_valid(boss):
			boss = _spawn_boss(Vector3.ZERO, target)
			await physics_frames(SETTLE_FRAMES)
		boss.begin_attack(attack)
		await seconds(0.4)
		boss.hurtbox.take_hit(_bullet_hit(99.0))
		await seconds(1.5)
		check(not is_instance_valid(boss), "the dead boss is removed with its telegraph")
		check_near(target.health.hp, TARGET_HP, "no damage after the boss died mid-telegraph (attack %d)" % attack)
		check_eq(_projectiles().size(), 0, "no projectiles from a dead boss (attack %d)" % attack)
	check_eq(shakes.size(), 0, "no slam, no shake")
	Events.camera_shake_requested.disconnect(on_shake)
	return true


func test_boss_stands_when_target_is_dead() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -6.0))
	var boss := _spawn_boss(Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.CHARGE)
	await seconds(0.3)
	target.health.apply_hit(_bullet_hit(99.0))
	await physics_frames(SETTLE_FRAMES)
	check_eq(boss.state, Miniboss.State.IDLE, "the attack is dropped when the target dies")
	check(not boss.telegraph.visible, "the telegraph is gone")
	var stopped_at := boss.global_position
	await seconds(1.0)
	check(boss.global_position.is_equal_approx(stopped_at), "the boss stands")
	return true


# --- on a floor of rooms and corridors (stage 9) ----------------------------------

func test_boss_arriving_through_a_spawn_mark_reads_its_hp_then() -> bool:
	_begin()
	# The level sets the boss's hit points just before it steps out of the lift.
	Tuning.add_modifier(&"test_enemy_miniboss", &"boss/hp", Tuning.Op.SET, 60.0)
	var target := _make_target(Vector3(0.0, 0.0, -6.0), 100.0)
	var boss := _spawn_boss(Vector3.ZERO, target)
	boss.spawn_in(0.5)
	check_near(boss.health.max_hp, 60.0, "boss/hp is read when the boss appears, not when its scene loads")
	check_near(boss.health.hp, 60.0, "and it has all of them")
	check(not boss.is_active(), "it arrives with a spawn mark")
	check(not boss.hurtbox.take_hit(_bullet_hit(5.0)), "and cannot be hurt in it")
	await physics_frames(20)
	check_eq(boss.state, Miniboss.State.IDLE, "it does nothing in its spawn mark")
	check(boss.global_position.is_equal_approx(Vector3.ZERO), "and does not move")
	check_near(target.health.hp, 100.0, "the target is not hurt")
	await physics_frames(20)
	check(boss.is_active(), "after the mark it is active")
	check(await _wait_until(func() -> bool: return boss.state == Miniboss.State.TELEGRAPH, 120), "and starts an attack")

	# Phase two comes at half of the hit points it really has.
	boss.hurtbox.take_hit(_bullet_hit(29.0))
	await physics_frames(SETTLE_FRAMES)
	check_eq(boss.phase, 1, "31 of 60 is still phase one")
	boss.hurtbox.take_hit(_bullet_hit(1.0))
	await physics_frames(SETTLE_FRAMES)
	check_eq(boss.phase, 2, "30 of 60 is phase two")
	Tuning.remove_modifiers(&"test_enemy_miniboss")
	return true


func test_summons_do_not_appear_behind_a_wall() -> bool:
	_begin()
	var layout := RoomLayout.new()
	layout.size = Vector2(40.0, 20.0)
	# A corridor 4 m wide along X. To the north a thick wall; to the south a thin
	# one with a room behind it.
	layout.obstacles = [Rect2(-20.0, -10.0, 40.0, 8.0), Rect2(-20.0, 2.0, 40.0, 0.5)]
	var room_nav := RoomNav.new(layout)
	var target := _make_target(Vector3(10.0, 0.0, 0.0), 100.0)
	var boss := _spawn_boss(Vector3.ZERO, target, room_nav)
	var called: Array[Enemy] = []
	boss.summoned.connect(func(enemy: Enemy) -> void: called.append(enemy))
	await physics_frames(SETTLE_FRAMES)
	check(absf(boss.facing.dot(Vector3.RIGHT)) > 0.9, "control: the boss looks along the corridor, its sides are the walls")
	var from := boss.global_position
	boss.hurtbox.take_hit(_bullet_hit(45.0))
	await physics_frames(SETTLE_FRAMES)
	check_eq(called.size(), 2, "control: two raiders are called in")
	for raider in called:
		var at := raider.global_position
		check(absf(at.z) < 2.0 - 0.4, "the raider appears in the corridor, at z = %.2f" % at.z)
		check(room_nav.is_walkable_line(from, at), "with a straight walk between it and the boss")
		check(Enemy.flat_distance(at, from) > 1.0, "and still beside the boss, not inside it")
	if called.size() == 2:
		check(called[0].global_position.z * called[1].global_position.z < 0.0, "one on each side")
	return true


func test_summons_keep_their_distance_in_the_open() -> bool:
	_begin()
	var layout := RoomLayout.new()
	layout.size = Vector2(40.0, 20.0)
	var room_nav := RoomNav.new(layout)
	var target := _make_target(Vector3(10.0, 0.0, 0.0), 100.0)
	var boss := _spawn_boss(Vector3.ZERO, target, room_nav)
	var called: Array[Enemy] = []
	boss.summoned.connect(func(enemy: Enemy) -> void: called.append(enemy))
	await physics_frames(SETTLE_FRAMES)
	var from := boss.global_position
	boss.hurtbox.take_hit(_bullet_hit(45.0))
	await physics_frames(SETTLE_FRAMES)
	for raider in called:
		check_near(Enemy.flat_distance(raider.global_position, from), Miniboss.SUMMON_DISTANCE, "with room around it a raider appears at the full distance", 0.2)
	return true


func test_boss_is_not_the_colour_of_a_way_out() -> bool:
	_begin()
	var boss := _spawn_boss(Vector3.ZERO, null)
	await physics_frames(SETTLE_FRAMES)
	var body := boss.flash_mesh as MeshInstance3D
	var colour := (body.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color
	check(colour.r > 0.8 and colour.g < 0.3 and colour.b < 0.5, "the manager's body is crimson, got %s" % colour)
	check(colour.g < Lift.EXIT_COLOR.g * 0.5, "green is left to the way out")
	return true
