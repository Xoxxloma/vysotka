extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")

const SETTLE_FRAMES := 3
const TARGET_HP := 100.0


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


## Everything a test spawns lives here and dies with the test.
var _world: Node3D


func _begin() -> void:
	Tuning.remove_modifiers(&"test")
	_world = Node3D.new()
	add_node(_world)


func cleanup() -> void:
	Tuning.remove_modifiers(SLAM_SOURCE)
	Tuning.remove_modifiers(&"test")
	super.cleanup()


## The brute walks in from afar instead of charging: for the tests of its walk,
## the circle and the piston (the charge is tested on its own).
func _no_charge() -> void:
	Tuning.add_modifier(&"test", &"brute/charge_length", Tuning.Op.SET, 0.0)


func _make_target(at: Vector3) -> TargetStub:
	var stub := TargetStub.new()
	stub.position = at
	_world.add_child(stub)
	return stub


func _spawn(scene: PackedScene, at: Vector3, target: Node3D, nav: RoomNav = null) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, nav)
	enemy.position = at
	_world.add_child(enemy)
	return enemy


func _make_wall(at: Vector3, size: Vector3) -> StaticBody3D:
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
	return wall


## Steps physics until `condition` is true. False when it never became true.
func _wait_until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frames(1)
	return condition.call()


func _melee_hit(amount: float) -> HitInfo:
	return HitInfo.make(amount, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0)


## A hit of the player that is not a punch: a throw.
func _other_hit(amount: float) -> HitInfo:
	return HitInfo.make(amount, HitInfo.KIND_THROW, null, Vector3.ZERO, 0.0)


# --- base contract -----------------------------------------------------------

func test_archetypes_follow_enemy_contract() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, 40.0))
	var expected_hp: Dictionary[PackedScene, float] = {CREEP_SCENE: 30.0, BRUTE_SCENE: 120.0}
	var x := 0.0
	for scene: PackedScene in expected_hp:
		var enemy := _spawn(scene, Vector3(x, 0.0, 0.0), target)
		x += 5.0
		var label := scene.resource_path.get_file()
		check(enemy.is_in_group(&"enemies"), "%s: in group `enemies`" % label)
		check_eq(enemy.collision_layer, Layers.ENEMY_BODY, "%s: body layer" % label)
		check_eq(enemy.hurtbox.collision_layer, Layers.ENEMY_HURTBOX, "%s: hurtbox layer" % label)
		check_near(enemy.health.hp, expected_hp[scene], "%s: hp from Tuning" % label)
		check(enemy.is_active(), "%s: active at once without spawn_in()" % label)
		check(enemy.visual != null and enemy.flash_mesh != null, "%s: visual nodes are wired" % label)
	for key: StringName in Creep.TUNING:
		check(Tuning.has_key(key), "creep key `%s` registered in _ready" % key)
	for key: StringName in Brute.TUNING:
		check(Tuning.has_key(key), "brute key `%s` registered in _ready" % key)
	return true


func test_archetypes_have_names_and_fitting_route_grids() -> bool:
	_begin()
	var layout := RoomLayout.new()
	layout.size = Vector2(20.0, 12.0)
	var room_nav := RoomNav.new(layout)
	var creep := _spawn(CREEP_SCENE, Vector3(-4.0, 0.0, 0.0), null, room_nav)
	var brute := _spawn(BRUTE_SCENE, Vector3(4.0, 0.0, 0.0), null, room_nav)
	check_eq(creep.display_name, "Крип", "creep name for the death screen")
	check_eq(brute.display_name, "Громила", "brute name for the death screen")
	check(creep.nav == room_nav, "a body that fits the room grid uses it as is")
	check_near(brute.nav.agent_radius, 0.65 * Brute.TUNING[&"brute/scale"] + Enemy.NAV_MARGIN, "the wide brute routes on a grid for its radius (§8ж.4: grown)")
	check(brute.room_nav == room_nav, "the room grid is kept as it was given")
	return true


func test_telegraph_is_cut_to_the_room() -> bool:
	_begin()
	var decal := Telegraph.new()
	_world.add_child(decal)
	var corner := Vector3(9.0, 0.0, 5.0)
	decal.show_circle(corner, 3.0, 1.0)
	check_near(decal.mesh.get_aabb().end.x, 12.0, "without a room the circle is drawn whole", 0.01)
	decal.clip_rect = Rect2(-10.0, -6.0, 20.0, 12.0)
	decal.show_circle(corner, 3.0, 1.0)
	var box := decal.mesh.get_aabb()
	check(box.end.x <= 10.01 and box.end.z <= 6.01, "the circle stops at the room's walls, got %s" % box)
	check_near(box.position.x, 6.0, "inside the room the circle is untouched", 0.01)
	decal.show_polygon(Telegraph.sweep_outline(Vector3(0.0, 0.0, 4.0), Vector3.BACK, 1.6, deg_to_rad(50.0), 2.4))
	check(decal.mesh.get_aabb().end.z <= 6.01, "a creep's zone stops at the wall too")
	decal.show_line(Vector3(9.0, 0.0, 0.0), Vector3(14.0, 0.0, 0.0), 2.2, 0.4)
	check(decal.mesh.get_aabb().end.x <= 10.01, "a lane stops at the wall too")
	decal.show_circle(Vector3(40.0, 0.0, 0.0), 3.0, 1.0)
	check(decal.visible, "a zone fully outside the room draws nothing and does not fail")
	return true


func test_spawn_in_keeps_enemy_inactive_and_invulnerable() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	creep.spawn_in(0.7)
	check(not creep.is_active(), "inactive right after spawn_in()")
	check(creep.get_node_or_null(^"SpawnMark") != null, "the floor mark is shown")
	await seconds(0.6)
	check(not creep.is_active(), "still inactive before the mark ends")
	check_eq(creep.state, Creep.State.IDLE, "does not act while spawning")
	check(creep.global_position.is_equal_approx(Vector3.ZERO), "does not move while spawning")
	check(not creep.hurtbox.take_hit(_other_hit(1.0)), "takes no damage while spawning")
	check_near(creep.health.hp, 30.0, "hp untouched")
	check_near(target.health.hp, TARGET_HP, "the target was not attacked")
	await seconds(0.2)
	check(creep.is_active(), "active when the mark ends")
	check(creep.get_node_or_null(^"SpawnMark") == null or creep.get_node(^"SpawnMark").is_queued_for_deletion(), "the mark is gone")
	check(creep.hurtbox.take_hit(_other_hit(1.0)), "takes damage once active")
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 10), "starts acting")
	return true


func test_enemy_stands_without_live_target() -> bool:
	_begin()
	_no_charge()
	var lonely := _spawn(CREEP_SCENE, Vector3(-10.0, 0.0, 0.0), null) as Creep
	var target := _make_target(Vector3(0.0, 0.0, -8.0))
	var hunter := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	await seconds(0.3)
	check(hunter.global_position.z < -0.3, "walks at a live target")
	target.health.apply_hit(_other_hit(999.0))
	await physics_frames(SETTLE_FRAMES)
	var stopped_at := hunter.global_position
	await seconds(0.5)
	check_eq(hunter.state, Brute.State.IDLE, "idle when the target is dead")
	check(hunter.global_position.is_equal_approx(stopped_at), "stands when the target is dead")
	check_eq(lonely.state, Creep.State.IDLE, "idle without a target")
	check(lonely.global_position.is_equal_approx(Vector3(-10.0, 0.0, 0.0)), "stands without a target")
	Tuning.remove_modifiers(&"test")
	return true


func test_enemy_walks_around_obstacle_with_nav() -> bool:
	_begin()
	var layout := RoomLayout.new()
	layout.size = Vector2(20.0, 12.0)
	var block := Rect2(-1.0, -4.0, 2.0, 8.0)
	layout.obstacles = [block]
	var nav := RoomNav.new(layout)
	var target := _make_target(Vector3(6.0, 0.0, 0.0))
	var creep := _spawn(CREEP_SCENE, Vector3(-6.0, 0.0, 0.0), target, nav) as Creep
	# No physical block here: only the route keeps the creep out of the rectangle.
	var entered_block := false
	var arrived := false
	for i in 300:
		await physics_frames(1)
		var here := Vector2(creep.global_position.x, creep.global_position.z)
		if block.has_point(here):
			entered_block = true
		if creep.state == Creep.State.WINDUP:
			arrived = true
			break
	check(not entered_block, "the route never crosses the obstacle")
	check(arrived, "the creep reached the target behind the obstacle")
	return true


func test_enemies_get_around_real_arena_obstacle() -> bool:
	_begin()
	# The grey test room with its physical blocks: one sits at x -7..-5, z -2.5..-0.5.
	var arena := Arena.new()
	_world.add_child(arena)
	await physics_frames(SETTLE_FRAMES)
	var target := _make_target(Vector3(-2.5, 0.0, -1.5))
	var creep := _spawn(CREEP_SCENE, Vector3(-9.5, 0.0, -1.2), target, arena.nav) as Creep
	var brute := _spawn(BRUTE_SCENE, Vector3(-9.5, 0.0, -2.2), target, arena.nav) as Brute
	check(not creep.has_clear_line(target.global_position), "the block hides the target at the start")
	var creep_arrived := false
	var brute_arrived := false
	for i in 480:
		await physics_frames(1)
		creep_arrived = creep_arrived or creep.state == Creep.State.WINDUP
		# Either blow counts: the circle up close or, from 3-7 m with a clear line, the piston.
		brute_arrived = brute_arrived or brute.state == Brute.State.TELEGRAPH or brute.state == Brute.State.PISTON
		if creep_arrived and brute_arrived:
			break
	check(creep_arrived, "the creep got around the block and attacked")
	check(brute_arrived, "the wide brute got around the block and attacked")
	check_near(creep.global_position.y, 0.0, "the creep stayed on the floor plane", 0.01)
	check_near(brute.global_position.y, 0.0, "the brute stayed on the floor plane", 0.01)
	return true


func test_enemies_spread_apart() -> bool:
	_begin()
	var first := _spawn(CREEP_SCENE, Vector3(-0.45, 0.0, 0.0), null)
	var second := _spawn(CREEP_SCENE, Vector3(0.45, 0.0, 0.0), null)
	await seconds(1.5)
	var gap := first.global_position.distance_to(second.global_position)
	check(gap >= 1.25, "idle neighbours drift to the separation radius, gap %s" % gap)
	check(gap < 2.0, "and do not fly apart, gap %s" % gap)
	return true


# --- creep ------------------------------------------------------------------

func test_creep_winds_up_lunges_and_hits_in_arc() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 10), "winds up in attack range")
	check(creep.telegraph.visible, "the arc is telegraphed")
	await seconds(0.3)
	check_eq(creep.state, Creep.State.WINDUP, "windup lasts creep/windup")
	check(creep.global_position.is_equal_approx(Vector3.ZERO), "stands still while winding up")
	check_near(target.health.hp, TARGET_HP, "no damage during the windup")
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.LUNGE, 12), "lunges after the windup")
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.RECOVERY, 20), "recovers after the lunge")
	check_near(target.health.hp, TARGET_HP - 8.0, "target in the arc took creep/damage once")
	check(creep.global_position.z < -0.5, "the lunge moved the creep forward")
	check(not creep.telegraph.visible, "the telegraph is gone")
	return true


## D-038: the windup starts from 2 m again (the lunge from 3.5 m of D-036 was
## rolled back): a creep further away runs in first.
func test_creep_winds_up_from_two_metres() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -3.3))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.CHASE, 10), "at 3.3 m it chases")
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 40), "and winds up once in range")
	var from := creep.global_position.distance_to(target.global_position)
	check(from <= 2.0 + 0.15 and from > 1.6, "the windup starts at about 2 m: %.2f" % from)
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.RECOVERY, 40), "lunges and recovers")
	check_near(target.health.hp, TARGET_HP - 8.0, "the blow lands")
	return true


## windup_left(): what the bot of the gate reads to time its answer.
func test_creep_tells_how_much_windup_is_left() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check_near(creep.windup_left(), 0.0, "no windup before the attack")
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 10), "winds up")
	var first := creep.windup_left()
	check(first > 0.3 and first <= 0.4 + 0.001, "a fresh windup has about creep/windup left: %.3f" % first)
	await physics_frames(12)
	var later := creep.windup_left()
	check_near(later, first - 12.0 / 60.0, "it counts down in game time", 0.02)
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.LUNGE, 30), "lunges")
	check_near(creep.windup_left(), 0.0, "0 in the lunge")
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.RECOVERY, 30), "recovers")
	check_near(creep.windup_left(), 0.0, "0 while it stands after the lunge")
	return true


func test_creep_misses_target_that_left_the_zone() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 10), "winds up")
	await seconds(0.2)
	# Sidestep: still close, but out of the telegraphed zone.
	target.global_position = Vector3(3.0, 0.0, -0.5)
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.RECOVERY, 40), "the attack finishes")
	check_near(target.health.hp, TARGET_HP, "target outside the zone takes no damage")
	check_near(creep.global_position.x, 0.0, "the lunge kept the direction fixed at windup start", 0.05)
	check_near(creep.global_position.z, -2.4, "full lunge = lunge_speed * lunge_duration", 0.05)
	return true


func test_creep_does_not_damage_on_touch() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -0.85))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 10), "winds up")
	await seconds(0.3)
	check_near(target.health.hp, TARGET_HP, "bodies touch, no attack has landed: no damage")
	return true


func test_melee_hit_during_windup_staggers_creep() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 10), "winds up")
	await seconds(0.2)
	creep.hurtbox.take_hit(_other_hit(1.0))
	check_eq(creep.state, Creep.State.WINDUP, "a hit that is not a punch does not stagger")
	creep.hurtbox.take_hit(_melee_hit(1.0))
	check(creep.is_stunned(), "a melee hit during the windup staggers")
	check(not creep.telegraph.visible, "the telegraph is cancelled")
	await seconds(0.25)
	check(creep.is_stunned(), "stagger lasts creep/stagger")
	check_near(target.health.hp, TARGET_HP, "the cancelled attack deals no damage")
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 12), "then the attack starts over")
	return true


func test_melee_hit_during_lunge_cancels_it() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.LUNGE, 40), "lunges")
	creep.hurtbox.take_hit(_melee_hit(1.0))
	check(creep.is_stunned(), "a melee hit during the lunge staggers")
	await seconds(0.25)
	check_near(target.health.hp, TARGET_HP, "the interrupted lunge deals no damage")
	return true


func test_creep_recovers_before_attacking_again() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.RECOVERY, 60), "first attack done")
	check_near(target.health.hp, TARGET_HP - 8.0, "first attack landed")
	var recovery := Tuning.f(&"creep/recovery", 0.0)
	var windup := Tuning.f(&"creep/windup", 0.0)
	check(recovery >= 0.3 and windup >= 0.3, "the defaults leave room for this test")
	await seconds(recovery - 0.1)
	check_eq(creep.state, Creep.State.RECOVERY, "recovery lasts creep/recovery")
	await seconds(0.1 + windup - 0.1)
	check_near(target.health.hp, TARGET_HP - 8.0, "no second hit sooner than recovery + windup")
	check(await _wait_until(func() -> bool: return target.health.hp < TARGET_HP - 8.0 - 0.001, 40), "the next attack comes")
	check_near(target.health.hp, TARGET_HP - 16.0, "it lands after the recovery, one blow")
	return true


func test_creep_killed_during_windup_deals_no_damage() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 10), "winds up")
	await seconds(0.2)
	creep.hurtbox.take_hit(_other_hit(999.0))
	await frames(2)
	check(not is_instance_valid(creep), "the dead creep is removed with its telegraph")
	await seconds(1.0)
	check_near(target.health.hp, TARGET_HP, "no damage after the creep died mid-telegraph")
	return true


func test_target_death_during_windup_stops_creep() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 10), "winds up")
	target.health.apply_hit(_other_hit(999.0))
	await physics_frames(SETTLE_FRAMES)
	check_eq(creep.state, Creep.State.IDLE, "the attack is dropped when the target dies")
	check(not creep.telegraph.visible, "the telegraph is gone")
	await seconds(0.8)
	check(creep.global_position.is_equal_approx(Vector3.ZERO), "the creep stays where it was")
	return true


# --- brute -------------------------------------------------------------------

func test_brute_slam_hits_target_inside_circle() -> bool:
	_slam_close()
	_begin()
	var shakes: Array[float] = []
	var on_shake := func(trauma: float) -> void: shakes.append(trauma)
	Events.camera_shake_requested.connect(on_shake)
	var target := _make_target(Vector3(0.0, 0.0, -2.5))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 10), "telegraphs in attack range")
	check(brute.telegraph.visible, "the circle is telegraphed")
	check(brute.slam_centre().is_equal_approx(Vector3.ZERO), "the circle is centred on the brute itself")
	var telegraph := Tuning.f(&"brute/telegraph", 0.0)
	check(telegraph >= 0.4, "the default telegraph leaves room for this test")
	await seconds(telegraph - 0.15)
	check_near(target.health.hp, TARGET_HP, "no damage before brute/telegraph ends")
	check_eq(shakes.size(), 0, "no shake before the slam")
	# A short step that stays inside the circle does not save the target.
	target.global_position = Vector3(1.8, 0.0, -2.5)
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.RECOVERY, 12), "slams, then recovers")
	check_near(target.health.hp, TARGET_HP - 25.0, "target inside the circle took brute/damage")
	check_eq(shakes, [0.6] as Array[float], "the slam shakes the camera")
	check(not brute.telegraph.visible, "the telegraph is gone")
	await seconds(Tuning.f(&"brute/recovery", 0.0) - 0.15)
	check_eq(brute.state, Brute.State.RECOVERY, "recovery lasts brute/recovery")
	check_near(target.health.hp, TARGET_HP - 25.0, "no attack during the recovery")
	Events.camera_shake_requested.disconnect(on_shake)
	return true


func test_brute_slam_misses_target_outside_circle() -> bool:
	_slam_close()
	_begin()
	var shakes: Array[float] = []
	var on_shake := func(trauma: float) -> void: shakes.append(trauma)
	Events.camera_shake_requested.connect(on_shake)
	var target := _make_target(Vector3(0.0, 0.0, -2.5))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 10), "telegraphs")
	await seconds(0.4)
	# 3.3 m from the brute: just outside brute/slam_radius.
	target.global_position = Vector3(0.0, 0.0, -3.3)
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.RECOVERY, 60), "slams")
	check(brute.slam_centre().is_equal_approx(Vector3.ZERO), "the centre stayed on the brute")
	check_near(target.health.hp, TARGET_HP, "target outside the circle takes no damage")
	check_eq(shakes, [0.6] as Array[float], "the camera shakes even on a miss")
	Events.camera_shake_requested.disconnect(on_shake)
	return true


func test_brute_resists_knockback_and_stagger() -> bool:
	_slam_close()
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -2.5))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 10), "telegraphs")
	await seconds(0.3)
	brute.hurtbox.take_hit(HitInfo.make(2.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 6.0))
	check_near(brute.knockback_velocity().length(), 1.5, "knockback is scaled by brute/knockback_scale")
	check_eq(brute.state, Brute.State.TELEGRAPH, "a melee hit does not stagger the brute")
	check(brute.telegraph.visible, "the telegraph stays")
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.RECOVERY, 60), "the slam still lands")
	check_near(target.health.hp, TARGET_HP - 25.0, "and deals its damage")
	return true


func test_brute_killed_during_telegraph_deals_no_damage() -> bool:
	_slam_close()
	_begin()
	var shakes: Array[float] = []
	var on_shake := func(trauma: float) -> void: shakes.append(trauma)
	Events.camera_shake_requested.connect(on_shake)
	var target := _make_target(Vector3(0.0, 0.0, -2.5))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 10), "telegraphs")
	await seconds(0.4)
	brute.hurtbox.take_hit(_other_hit(999.0))
	await seconds(1.0)
	check(not is_instance_valid(brute), "the dead brute is removed with its telegraph")
	check_near(target.health.hp, TARGET_HP, "no damage after the brute died mid-telegraph")
	check_eq(shakes.size(), 0, "no slam, no shake")
	Events.camera_shake_requested.disconnect(on_shake)
	return true


func test_brute_does_not_damage_on_touch() -> bool:
	_slam_close()
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.1))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	# Into its windup (task 68.6: 0.65 s, was 0.8 - the wait was the old windup's).
	await seconds(Tuning.f(&"brute/telegraph", 0.0) * 0.75)
	check_eq(brute.state, Brute.State.TELEGRAPH, "the slam is still being telegraphed")
	check_near(target.health.hp, TARGET_HP, "bodies touch, no attack has landed: no damage")
	return true


# --- the rules of the new game ------------------------------------------------

func test_roles_name_the_kind_of_enemy() -> bool:
	_begin()
	var creep := _spawn(CREEP_SCENE, Vector3(-4.0, 0.0, 0.0), null)
	var brute := _spawn(BRUTE_SCENE, Vector3(4.0, 0.0, 0.0), null)
	check_eq(creep.role, &"creep", "the creep's role")
	check_eq(brute.role, &"brute", "the brute's role")
	var fresh := CREEP_SCENE.instantiate() as Enemy
	check_eq(fresh.role, &"creep", "the role is known before the enemy enters the tree")
	fresh.free()
	return true


func test_numbers_come_from_the_rules() -> bool:
	_begin()
	_spawn(CREEP_SCENE, Vector3(-4.0, 0.0, 0.0), null)
	_spawn(BRUTE_SCENE, Vector3(4.0, 0.0, 0.0), null)
	# Rules, section 7 and the Numbers table.
	var expected: Dictionary[StringName, float] = {
		&"creep/hp": 30.0, &"creep/speed": 6.6, &"creep/damage": 8.0,
		&"creep/attack_range": 2.0, &"creep/windup": 0.4, &"creep/hit_range": 1.6,
		&"creep/hit_arc_deg": 100.0, &"creep/recovery": 0.4, &"creep/stagger": 0.3,
		&"brute/hp": 120.0, &"brute/speed": 6.0, &"brute/damage": 25.0,
		&"brute/attack_range": 3.0, &"brute/telegraph": 0.65, &"brute/slam_radius": 3.2,
		&"brute/recovery": 0.8, &"brute/knockback_scale": 0.25,
		&"enemy/knockback_friction": 30.0,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	return true


func test_enemy_attacks_carry_their_kind_and_source() -> bool:
	_slam_close()
	_begin()
	var hits: Array[HitInfo] = []
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	target.hurtbox.hit_received.connect(func(hit: HitInfo) -> void: hits.append(hit))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return hits.size() == 1, 60), "the creep's lunge lands")
	if hits.size() == 1:
		check_eq(hits[0].kind, HitInfo.KIND_CONTACT, "a creep's blow is a contact hit")
		check(hits[0].source == creep, "the creep is its source")
		check_near(hits[0].amount, 8.0, "creep/damage")
	creep.queue_free()
	hits.clear()
	target.health.reset()
	target.global_position = Vector3(20.0, 0.0, -2.5)
	var brute := _spawn(BRUTE_SCENE, Vector3(20.0, 0.0, 0.0), target) as Brute
	check(await _wait_until(func() -> bool: return hits.size() == 1, 90), "the brute's slam lands")
	if hits.size() == 1:
		check_eq(hits[0].kind, HitInfo.KIND_AREA, "a brute's slam is an area hit")
		check(hits[0].source == brute, "the brute is its source")
		check_near(hits[0].amount, 25.0, "brute/damage")
	return true


func test_creep_dies_from_three_punches_and_brute_from_twelve() -> bool:
	_begin()
	# Without the drum's loop: in it the brute comes armoured (§8в.13), the fists
	# cut. The default preset is the loop - the test held only after a test that
	# left another preset's base (a short filter ran it red).
	Tuning.add_modifier(&"test", Guards.PRESET_KEY, Tuning.Op.SET, 1.0)
	var creep := _spawn(CREEP_SCENE, Vector3(-6.0, 0.0, 0.0), null) as Creep
	var brute := _spawn(BRUTE_SCENE, Vector3(6.0, 0.0, 0.0), null) as Brute
	# Rules: a punch is 10, a creep has 30 hp, a brute 120.
	for i in 2:
		creep.hurtbox.take_hit(_melee_hit(10.0))
	check(not creep.health.is_dead(), "a creep survives two punches")
	creep.hurtbox.take_hit(_melee_hit(10.0))
	check(creep.health.is_dead(), "and dies from the third")
	for i in 11:
		brute.hurtbox.take_hit(_melee_hit(10.0))
	check(not brute.health.is_dead(), "a brute survives eleven punches")
	brute.hurtbox.take_hit(_melee_hit(10.0))
	check(brute.health.is_dead(), "and dies from the twelfth")
	return true


# --- the brute's piston (rules §7, D-035/D-038): gone with task 60.9 (the loader's thrust's,
# test_loader24); its tests with it.

func test_circle_up_close_and_chase_from_afar() -> bool:
	_slam_close()
	_begin()
	var near := _make_target(Vector3(0.0, 0.0, -2.5))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, near) as Brute
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 10), "at 2.5 m: the circle")
	brute.queue_free()
	_no_charge()
	var far := _make_target(Vector3(30.0, 0.0, -12.0))
	var walker := _spawn(BRUTE_SCENE, Vector3(30.0, 0.0, 0.0), far) as Brute
	await physics_frames(6)
	check_eq(walker.state, Brute.State.CHASE, "at 12 m with the charge off (brute/charge_length 0) it walks")
	Tuning.remove_modifiers(&"test")
	return true


# --- the brute's charge across the room (D-040) -------------------------------------


func test_charge_numbers_come_from_the_rules() -> bool:
	_begin()
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, null) as Brute
	var expected: Dictionary[StringName, float] = {
		# Task 60.1 (rules «Громила задания 60»): from 6 m, 2.5 s, 14 m/s for 10 m.
		# Task 79.2 (the author: «их разбег слишком долго»): its windup 0.7 s (was 1).
		&"brute/charge_min_range": 6.0, &"brute/charge_cooldown": 2.5, &"brute/charge_windup": 0.7,
		&"brute/charge_speed": 14.0, &"brute/charge_length": 10.0, &"brute/charge_damage": 20.0,
		&"brute/charge_knockback": 10.0, &"brute/charge_stun": 1.75, &"brute/charge_knockdown": 1.0,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	brute.queue_free()
	return true


## Further than 6 m with a clear line: it crouches, hisses and shows its path for
## 0.7 s (task 79.2; was 1), standing; then runs (its aim follows the target 0.4 s, then stands),
## 14 m/s, 10 m in all; nothing in the way, it ends up on its feet.
func test_charge_runs_at_where_the_target_stood() -> bool:
	_begin()
	var hisses: Array[Node3D] = []
	var on_hiss := func(who: Node3D) -> void: hisses.append(who)
	Events.brute_charge_windup.connect(on_hiss)
	var target := _make_target(Vector3(0.0, 0.0, -10.0))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.CHARGE_WINDUP, 10), "at 10 m: the charge")
	check_eq(hisses, [brute] as Array[Node3D], "its piston hisses once (Events.brute_charge_windup)")
	check(brute.telegraph.visible, "its path is drawn on the floor")
	check(brute.charge_direction().is_equal_approx(Vector3.FORWARD), "towards the target")
	var outline := brute.charge_outline()
	check_near(outline[2].distance_to(outline[3]), 2.0 * (brute.body_radius + Brute.CHARGE_REACH), "as wide as who it runs into")
	check_near(outline[0].distance_to(outline[3]), 10.0, "10 m long in the open", 0.05)
	var left := brute.charge_left()
	check(left > 0.6 and left <= 0.7, "charge_left: the windup's seconds to go, %.3f" % left)
	var from := brute.global_position
	await seconds(0.5)
	# Past the aim's 0.4 s (task 79.2): a step aside now is not followed.
	target.global_position = Vector3(3.0, 0.0, -10.0)
	check(brute.global_position.distance_to(from) < 0.05, "it stands while it winds up")
	check(brute.is_charging(), "still winding up past 0.5 s")
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.CHARGE, 20), "then it runs")
	check(brute.charge_direction().is_equal_approx(Vector3.FORWARD), "where the target stood as its aim stood still, not where it is")
	var run_from := brute.global_position
	await seconds(0.5)
	check_near(brute.global_position.distance_to(run_from), 7.0, "14 m/s", 0.4)
	check(await _wait_until(func() -> bool: return brute.state != Brute.State.CHARGE, 60), "the run ends")
	check_near(brute.global_position.distance_to(from), 10.0, "after 10 m", 0.3)
	check_near(brute.charge_cooldown_left(), 2.5, "the next one 2.5 s after the run's end", 0.05)
	check_eq(brute.state, Brute.State.RECOVERY, "on its feet: a rest, no stun")
	check(not brute.is_stunned(), "nothing met, nothing stuns it")
	check_near(target.health.hp, TARGET_HP, "the target stepped 3 m aside: missed")
	check(brute.collision_mask & Layers.ENEMY_BODY != 0 and brute.collision_mask & Layers.PLAYER_BODY != 0, "bodies stop it again")
	Events.brute_charge_windup.disconnect(on_hiss)
	return true


## It runs through whoever is in the way: the target struck once, 20 and thrown
## aside at 10 m/s. Its own (task 60.2, brute/friendly_fire 0; task 110, enemy/friendly_fire 0)
## it passes unhurt; with both knobs on they lie 1 s, flash and raise dust. One beside the
## path is not touched.
func test_charge_strikes_everyone_in_the_way_once() -> bool:
	_begin()
	var hits: Array[HitInfo] = []
	var target := _make_target(Vector3(0.0, 0.0, -8.0))  # Task 60.1: within its 10 m run.
	target.hurtbox.hit_received.connect(func(hit: HitInfo) -> void: hits.append(hit))
	Tuning.add_modifier(&"test", &"brute/friendly_fire", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(&"test", &"enemy/friendly_fire", Tuning.Op.SET, 1.0)
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	var creep := _spawn(CREEP_SCENE, Vector3(0.5, 0.0, -5.0), null) as Creep
	var aside := _spawn(CREEP_SCENE, Vector3(2.6, 0.0, -5.0), null) as Creep
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.CHARGE, 90), "the charge")
	creep.global_position = Vector3(0.5, 0.0, -5.0)
	aside.global_position = Vector3(2.6, 0.0, -5.0)
	check(await _wait_until(func() -> bool: return creep.health.hp < 30.0, 40), "the creep in the way is struck")
	check_near(creep.health.hp, 30.0 - 20.0, "brute/charge_damage")
	check(creep.is_stunned(), "and lies")
	var clouds := _world.find_children("*", "DustCloud", true, false)
	check_eq(clouds.size(), 1, "dust rises where it was struck")
	if clouds.size() == 1:
		check(Enemy.flat_distance((clouds[0] as Node3D).global_position, creep.global_position) < 1.0, "at the creep")
	check(await _wait_until(func() -> bool: return brute.state != Brute.State.CHARGE, 90), "the run ends")
	check(brute.global_position.z < -8.5, "it ran through the target, not into it: z %.2f" % brute.global_position.z)
	check_eq(hits.size(), 1, "the target struck once")
	if hits.size() == 1:
		check_near(hits[0].amount, 20.0, "brute/charge_damage")
		check_near(hits[0].knockback, 10.0, "thrown at brute/charge_knockback")
		check(hits[0].direction.dot(Vector3.FORWARD) > 0.5 and absf(hits[0].direction.x) > 0.5, "aside and on along the run: %s" % hits[0].direction)
		check_eq(hits[0].tag, Brute.CHARGE_TAG, "tagged as the charge")
		check(hits[0].source == brute, "the brute's")
	check_near(aside.health.hp, 30.0, "one 2.6 m beside the path is not touched")
	await seconds(1.1)
	check(not creep.is_stunned(), "the struck creep is up after brute/charge_knockdown")
	return true


## Into a wall: it stops there, the dust rises, it is stunned 1.75 s. On a floor
## that is a `world` body, as in the rooms.
func test_charge_into_a_wall_stuns_it() -> bool:
	_begin()
	_make_wall(Vector3(0.0, -0.5, 0.0), Vector3(60.0, 1.0, 60.0))
	var target := _make_target(Vector3(0.0, 0.0, -9.0))
	# Task 60.1: within its 10 m (was 14 m: the wall at 11).
	_make_wall(Vector3(0.0, 1.5, -10.0), Vector3(8.0, 3.0, 0.4))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.CHARGE_WINDUP, 10), "the charge")
	var outline := brute.charge_outline()
	check_near(outline[0].distance_to(outline[3]), 10.0 - 0.2 - brute.body_radius, "its path ends at the wall", 0.1)
	await seconds(0.5)  # Task 79.2: past its aim's 0.4 s.
	target.global_position = Vector3(4.0, 0.0, -9.0)
	check(await _wait_until(func() -> bool: return brute.is_stunned(), 150), "it meets the wall and is stunned")
	check(brute.global_position.z < -9.0, "at the wall: z %.2f" % brute.global_position.z)
	check(not brute.telegraph.visible, "its path is gone")
	check_eq(_world.find_children("*", "DustCloud", true, false).size(), 1, "dust at the wall")
	check(brute.collision_mask & Layers.ENEMY_BODY != 0, "bodies stop it again")
	await seconds(1.6)
	check(brute.is_stunned(), "still stunned at 1.6 s")
	await seconds(0.3)
	check(not brute.is_stunned(), "up after brute/charge_stun")
	return true


## No charge within 6 m, behind a wall, or sooner than 2.5 s after the last one ended.
func test_charge_needs_room_a_clear_line_and_its_cooldown() -> bool:
	_begin()
	var close := _make_target(Vector3(0.0, 0.0, -5.5))
	var near := _spawn(BRUTE_SCENE, Vector3.ZERO, close) as Brute
	check(await _wait_until(func() -> bool: return near.state == Brute.State.LEAP_WINDUP, 10), "at 5.5 m: «Наскок» (task 60.9), not the charge")
	near.queue_free()
	_make_wall(Vector3(40.0, 1.5, -5.0), Vector3(6.0, 3.0, 0.4))
	var behind := _make_target(Vector3(40.0, 0.0, -10.0))
	var blocked := _spawn(BRUTE_SCENE, Vector3(40.0, 0.0, 0.0), behind) as Brute
	var charged := false
	for i in 30:
		await physics_frames(1)
		charged = charged or blocked.is_charging()
	check(not charged, "a wall between: no charge")
	blocked.queue_free()
	# It stands (no walk in its rest, task 60.1): the next charge from where it ended.
	Tuning.add_modifier(&"test", &"brute/speed", Tuning.Op.SET, 0.0)
	var far := _make_target(Vector3(-40.0, 0.0, -10.0))
	var brute := _spawn(BRUTE_SCENE, Vector3(-40.0, 0.0, 0.0), far) as Brute
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.CHARGE_WINDUP, 10), "the first charge")
	# Past its aim: the target far behind it, then far again once the run is over.
	await seconds(0.5)
	far.global_position = Vector3(-37.0, 0.0, -1.0)
	check(await _wait_until(func() -> bool: return brute.state != Brute.State.CHARGE_WINDUP and brute.state != Brute.State.CHARGE, 120), "control: the run over")
	var after := 0
	var again := -1
	for i in roundi(4.5 * 60.0):
		await physics_frames(1)
		after += 1
		if brute.state == Brute.State.CHARGE_WINDUP:
			again = after
			break
	check(again > 0, "it charges again")
	check(again >= roundi(2.5 * 60.0) - 2, "but not sooner than 2.5 s after the run's end: %.2f s" % (again / 60.0))
	return true


## A module's stun drops the windup (no run) and stops a run (bodies stop it again).
func test_stun_drops_the_charge() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -10.0))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.CHARGE_WINDUP, 10), "the charge")
	await seconds(0.5)
	brute.stun(1.5)
	check(not brute.is_charging(), "a stun drops the windup")
	check(not brute.telegraph.visible, "and its path")
	var from := brute.global_position
	await seconds(1.0)
	check(brute.global_position.distance_to(from) < 0.05, "no run comes")
	brute.queue_free()
	var other := _make_target(Vector3(30.0, 0.0, -10.0))
	var runner := _spawn(BRUTE_SCENE, Vector3(30.0, 0.0, 0.0), other) as Brute
	check(await _wait_until(func() -> bool: return runner.state == Brute.State.CHARGE, 90), "a run")
	await seconds(0.2)
	runner.stun(1.0)
	check(not runner.is_charging(), "a stun stops the run")
	check(runner.collision_mask & Layers.ENEMY_BODY != 0 and runner.collision_mask & Layers.PLAYER_BODY != 0, "bodies stop it again")
	return true


## The brute's slam round itself is off since task 4 (`brute/slam_close` 0):
## the tests of it switch it on for themselves.
const SLAM_SOURCE := &"legacy_slam"


func _slam_close() -> void:
	Tuning.add_modifier(SLAM_SOURCE, &"brute/slam_close", Tuning.Op.SET, 1.0)
	# The measures of these tests are the scene's brute's (task 14, §8ж.4 grows
	# it with its zones: test_brute_size).
	Tuning.add_modifier(SLAM_SOURCE, &"brute/scale", Tuning.Op.SET, 1.0)
