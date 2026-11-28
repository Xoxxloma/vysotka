extends TestCase

const RAIDER_SCENE := preload("res://enemies/raider.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const HEAVY_SCENE := preload("res://enemies/heavy.tscn")
const PROJECTILE_SCENE := preload("res://enemies/enemy_projectile.tscn")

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


## Everything a test spawns lives here, projectiles included, and dies with the test.
var _world: Node3D


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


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


func _projectiles() -> Array[EnemyProjectile]:
	var out: Array[EnemyProjectile] = []
	for node: Node in tree.get_nodes_in_group(EnemyProjectile.GROUP):
		if node is EnemyProjectile and not node.is_queued_for_deletion():
			out.append(node)
	return out


## Steps physics until `condition` is true. False when it never became true.
func _wait_until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frames(1)
	return condition.call()


func _melee_hit(amount: float) -> HitInfo:
	return HitInfo.make(amount, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0)


func _bullet_hit(amount: float) -> HitInfo:
	return HitInfo.make(amount, HitInfo.KIND_BULLET, null, Vector3.ZERO, 0.0)


# --- base contract -----------------------------------------------------------

func test_archetypes_follow_enemy_contract() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, 40.0))
	var expected_hp: Dictionary[PackedScene, float] = {RAIDER_SCENE: 4.0, SHOOTER_SCENE: 3.0, HEAVY_SCENE: 12.0}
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
	for key: StringName in Raider.TUNING:
		check(Tuning.has_key(key), "raider key `%s` registered in _ready" % key)
	for key: StringName in Shooter.TUNING:
		check(Tuning.has_key(key), "shooter key `%s` registered in _ready" % key)
	for key: StringName in Heavy.TUNING:
		check(Tuning.has_key(key), "heavy key `%s` registered in _ready" % key)
	return true


func test_archetypes_have_names_and_fitting_route_grids() -> bool:
	_begin()
	var layout := RoomLayout.new()
	layout.size = Vector2(20.0, 12.0)
	var room_nav := RoomNav.new(layout)
	var raider := _spawn(RAIDER_SCENE, Vector3(-4.0, 0.0, 0.0), null, room_nav)
	var shooter := _spawn(SHOOTER_SCENE, Vector3(0.0, 0.0, 0.0), null, room_nav)
	var heavy := _spawn(HEAVY_SCENE, Vector3(4.0, 0.0, 0.0), null, room_nav)
	check_eq(raider.display_name, "Налётчик", "raider name for the death screen")
	check_eq(shooter.display_name, "Стрелок", "shooter name for the death screen")
	check_eq(heavy.display_name, "Тяжёлый", "heavy name for the death screen")
	check(raider.nav == room_nav, "a body that fits the room grid uses it as is")
	check(shooter.nav == room_nav, "a thin body uses the room grid as is")
	check_near(heavy.nav.agent_radius, 0.7, "the wide heavy routes on a grid for its radius")
	check(heavy.room_nav == room_nav, "the room grid is kept for summons")
	return true


func test_projectile_names_its_shooter_even_after_its_death() -> bool:
	_begin()
	var sources: Array[String] = []
	var target := _make_target(Vector3(0.0, 0.0, -8.0))
	target.hurtbox.hit_received.connect(func(hit: HitInfo) -> void:
		var killer_name: Variant = hit.source.get(&"display_name") if is_instance_valid(hit.source) else null
		sources.append(killer_name if killer_name is String else "<none>")
	)
	var shooter := _spawn(SHOOTER_SCENE, Vector3.ZERO, target) as Shooter
	check(await _wait_until(func() -> bool: return _projectiles().size() == 1, 80), "fires")
	await seconds(1.0)
	check_eq(sources, ["Стрелок"] as Array[String], "a live shooter is the source of its projectile")
	check(await _wait_until(func() -> bool: return _projectiles().size() == 1, 200), "fires again")
	shooter.hurtbox.take_hit(_bullet_hit(99.0))
	await seconds(1.0)
	check(not is_instance_valid(shooter), "the shooter is dead")
	check_eq(sources, ["Стрелок", "Стрелок"] as Array[String], "the orphaned projectile still carries the name")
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
	check(decal.mesh.get_aabb().end.z <= 6.01, "a raider's zone stops at the wall too")
	decal.show_line(Vector3(9.0, 0.0, 0.0), Vector3(14.0, 0.0, 0.0), 2.2, 0.4)
	check(decal.mesh.get_aabb().end.x <= 10.01, "a lane stops at the wall too")
	decal.show_circle(Vector3(40.0, 0.0, 0.0), 3.0, 1.0)
	check(decal.visible, "a zone fully outside the room draws nothing and does not fail")
	return true


func test_spawn_in_keeps_enemy_inactive_and_invulnerable() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO, target) as Raider
	raider.spawn_in(0.7)
	check(not raider.is_active(), "inactive right after spawn_in()")
	check(raider.get_node_or_null(^"SpawnMark") != null, "the floor mark is shown")
	await seconds(0.6)
	check(not raider.is_active(), "still inactive before the mark ends")
	check_eq(raider.state, Raider.State.IDLE, "does not act while spawning")
	check(raider.global_position.is_equal_approx(Vector3.ZERO), "does not move while spawning")
	check(not raider.hurtbox.take_hit(_bullet_hit(1.0)), "takes no damage while spawning")
	check_near(raider.health.hp, 4.0, "hp untouched")
	check_near(target.health.hp, TARGET_HP, "the target was not attacked")
	await seconds(0.2)
	check(raider.is_active(), "active when the mark ends")
	check(raider.get_node_or_null(^"SpawnMark") == null or raider.get_node(^"SpawnMark").is_queued_for_deletion(), "the mark is gone")
	check(raider.hurtbox.take_hit(_bullet_hit(1.0)), "takes damage once active")
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, 10), "starts acting")
	return true


func test_enemy_stands_without_live_target() -> bool:
	_begin()
	var lonely := _spawn(RAIDER_SCENE, Vector3(-10.0, 0.0, 0.0), null) as Raider
	var target := _make_target(Vector3(0.0, 0.0, -8.0))
	var hunter := _spawn(HEAVY_SCENE, Vector3.ZERO, target) as Heavy
	await seconds(0.3)
	check(hunter.global_position.z < -0.3, "walks at a live target")
	target.health.apply_hit(_bullet_hit(99.0))
	await physics_frames(SETTLE_FRAMES)
	var stopped_at := hunter.global_position
	await seconds(0.5)
	check_eq(hunter.state, Heavy.State.IDLE, "idle when the target is dead")
	check(hunter.global_position.is_equal_approx(stopped_at), "stands when the target is dead")
	check_eq(lonely.state, Raider.State.IDLE, "idle without a target")
	check(lonely.global_position.is_equal_approx(Vector3(-10.0, 0.0, 0.0)), "stands without a target")
	return true


func test_enemy_walks_around_obstacle_with_nav() -> bool:
	_begin()
	var layout := RoomLayout.new()
	layout.size = Vector2(20.0, 12.0)
	var block := Rect2(-1.0, -4.0, 2.0, 8.0)
	layout.obstacles = [block]
	var nav := RoomNav.new(layout)
	var target := _make_target(Vector3(6.0, 0.0, 0.0))
	var raider := _spawn(RAIDER_SCENE, Vector3(-6.0, 0.0, 0.0), target, nav) as Raider
	# No physical block here: only the route keeps the raider out of the rectangle.
	var entered_block := false
	var arrived := false
	for i in 300:
		await physics_frames(1)
		var here := Vector2(raider.global_position.x, raider.global_position.z)
		if block.has_point(here):
			entered_block = true
		if raider.state == Raider.State.WINDUP:
			arrived = true
			break
	check(not entered_block, "the route never crosses the obstacle")
	check(arrived, "the raider reached the target behind the obstacle")
	return true


func test_enemies_get_around_real_arena_obstacle() -> bool:
	_begin()
	# The stage 1 room with its physical blocks: one sits at x -7..-5, z -2.5..-0.5.
	var arena := Arena.new()
	_world.add_child(arena)
	await physics_frames(SETTLE_FRAMES)
	var target := _make_target(Vector3(-2.5, 0.0, -1.5))
	var raider := _spawn(RAIDER_SCENE, Vector3(-9.5, 0.0, -1.2), target, arena.nav) as Raider
	var heavy := _spawn(HEAVY_SCENE, Vector3(-9.5, 0.0, -2.2), target, arena.nav) as Heavy
	check(not raider.has_clear_line(target.global_position), "the block hides the target at the start")
	var raider_arrived := false
	var heavy_arrived := false
	for i in 480:
		await physics_frames(1)
		raider_arrived = raider_arrived or raider.state == Raider.State.WINDUP
		heavy_arrived = heavy_arrived or heavy.state == Heavy.State.TELEGRAPH
		if raider_arrived and heavy_arrived:
			break
	check(raider_arrived, "the raider got around the block and attacked")
	check(heavy_arrived, "the wide heavy got around the block and attacked")
	check_near(raider.global_position.y, 0.0, "the raider stayed on the floor plane", 0.01)
	check_near(heavy.global_position.y, 0.0, "the heavy stayed on the floor plane", 0.01)
	return true


func test_enemies_spread_apart() -> bool:
	_begin()
	var first := _spawn(RAIDER_SCENE, Vector3(-0.45, 0.0, 0.0), null)
	var second := _spawn(RAIDER_SCENE, Vector3(0.45, 0.0, 0.0), null)
	await seconds(1.5)
	var gap := first.global_position.distance_to(second.global_position)
	check(gap >= 1.25, "idle neighbours drift to the separation radius, gap %s" % gap)
	check(gap < 2.0, "and do not fly apart, gap %s" % gap)
	return true


# --- raider ------------------------------------------------------------------

func test_raider_winds_up_lunges_and_hits_in_arc() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO, target) as Raider
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, 10), "winds up in attack range")
	check(raider.telegraph.visible, "the arc is telegraphed")
	await seconds(0.3)
	check_eq(raider.state, Raider.State.WINDUP, "windup lasts raider/windup")
	check(raider.global_position.is_equal_approx(Vector3.ZERO), "stands still while winding up")
	check_near(target.health.hp, TARGET_HP, "no damage during the windup")
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.LUNGE, 12), "lunges after the windup")
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.RECOVERY, 20), "recovers after the lunge")
	check_near(target.health.hp, TARGET_HP - 1.0, "target in the arc took raider/damage once")
	check(raider.global_position.z < -0.5, "the lunge moved the raider forward")
	check(not raider.telegraph.visible, "the telegraph is gone")
	return true


func test_raider_misses_target_that_left_the_zone() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO, target) as Raider
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, 10), "winds up")
	await seconds(0.2)
	# Sidestep: still close, but out of the telegraphed zone.
	target.global_position = Vector3(3.0, 0.0, -0.5)
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.RECOVERY, 40), "the attack finishes")
	check_near(target.health.hp, TARGET_HP, "target outside the zone takes no damage")
	check_near(raider.global_position.x, 0.0, "the lunge kept the direction fixed at windup start", 0.05)
	check_near(raider.global_position.z, -2.4, "full lunge = lunge_speed * lunge_duration", 0.05)
	return true


func test_raider_does_not_damage_on_touch() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -0.85))
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO, target) as Raider
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, 10), "winds up")
	await seconds(0.3)
	check_near(target.health.hp, TARGET_HP, "bodies touch, no attack has landed: no damage")
	return true


func test_melee_hit_during_windup_staggers_raider() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO, target) as Raider
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, 10), "winds up")
	await seconds(0.2)
	raider.hurtbox.take_hit(_bullet_hit(1.0))
	check_eq(raider.state, Raider.State.WINDUP, "a bullet does not stagger")
	raider.hurtbox.take_hit(_melee_hit(1.0))
	check_eq(raider.state, Raider.State.STAGGER, "a melee hit during the windup staggers")
	check(not raider.telegraph.visible, "the telegraph is cancelled")
	await seconds(0.25)
	check_eq(raider.state, Raider.State.STAGGER, "stagger lasts raider/stagger")
	check_near(target.health.hp, TARGET_HP, "the cancelled attack deals no damage")
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, 12), "then the attack starts over")
	return true


func test_melee_hit_during_lunge_cancels_it() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO, target) as Raider
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.LUNGE, 40), "lunges")
	raider.hurtbox.take_hit(_melee_hit(1.0))
	check_eq(raider.state, Raider.State.STAGGER, "a melee hit during the lunge staggers")
	await seconds(0.25)
	check_near(target.health.hp, TARGET_HP, "the interrupted lunge deals no damage")
	return true


func test_raider_recovers_before_attacking_again() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO, target) as Raider
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.RECOVERY, 60), "first attack done")
	check_near(target.health.hp, TARGET_HP - 1.0, "first attack landed")
	await seconds(0.5)
	check_eq(raider.state, Raider.State.RECOVERY, "recovery lasts raider/recovery")
	await seconds(0.4)
	check_near(target.health.hp, TARGET_HP - 1.0, "no second hit sooner than recovery + windup")
	await seconds(1.2)
	check_near(target.health.hp, TARGET_HP - 2.0, "the next attack lands after the recovery")
	return true


func test_raider_killed_during_windup_deals_no_damage() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO, target) as Raider
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, 10), "winds up")
	await seconds(0.2)
	raider.hurtbox.take_hit(_bullet_hit(99.0))
	await frames(2)
	check(not is_instance_valid(raider), "the dead raider is removed with its telegraph")
	await seconds(1.0)
	check_near(target.health.hp, TARGET_HP, "no damage after the raider died mid-telegraph")
	return true


func test_target_death_during_windup_stops_raider() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.9))
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO, target) as Raider
	check(await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, 10), "winds up")
	target.health.apply_hit(_bullet_hit(99.0))
	await physics_frames(SETTLE_FRAMES)
	check_eq(raider.state, Raider.State.IDLE, "the attack is dropped when the target dies")
	check(not raider.telegraph.visible, "the telegraph is gone")
	await seconds(0.8)
	check(raider.global_position.is_equal_approx(Vector3.ZERO), "the raider stays where it was")
	return true


# --- shooter -----------------------------------------------------------------

func test_shooter_aims_then_hits_target_in_sight() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -8.0))
	var shooter := _spawn(SHOOTER_SCENE, Vector3.ZERO, target) as Shooter
	check(await _wait_until(func() -> bool: return shooter.state == Shooter.State.AIM, 10), "aims with a clear line")
	check(shooter.telegraph.visible, "the aim line is telegraphed")
	await seconds(0.5)
	check_eq(_projectiles().size(), 0, "no shot before shooter/aim_time")
	check(not shooter.is_aim_locked(), "direction is not locked yet at 0.5 s")
	await seconds(0.1)
	check(shooter.is_aim_locked(), "direction locks shooter/lock_before the shot")
	check(await _wait_until(func() -> bool: return _projectiles().size() == 1, 12), "fires one projectile")
	check_near(shooter.cooldown_left(), 1.8, "the shot starts the cooldown", 0.05)
	check(not shooter.telegraph.visible, "the aim line is gone after the shot")
	await seconds(1.0)
	check_near(target.health.hp, TARGET_HP - 1.0, "the projectile dealt shooter/damage")
	check_eq(_projectiles().size(), 0, "the projectile is spent on the hit")
	return true


func test_shooter_shot_keeps_locked_direction() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -8.0))
	var shooter := _spawn(SHOOTER_SCENE, Vector3.ZERO, target) as Shooter
	check(await _wait_until(func() -> bool: return shooter.is_aim_locked(), 60), "aim locks")
	# A step aside after the lock dodges the shot.
	target.global_position = Vector3(2.5, 0.0, -8.0)
	check(await _wait_until(func() -> bool: return _projectiles().size() == 1, 20), "fires")
	await seconds(1.0)
	check_near(target.health.hp, TARGET_HP, "the shot went where the aim was locked")
	return true


func test_shooter_tracks_target_before_lock() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -8.0))
	var shooter := _spawn(SHOOTER_SCENE, Vector3.ZERO, target) as Shooter
	check(await _wait_until(func() -> bool: return shooter.state == Shooter.State.AIM, 10), "aims")
	await seconds(0.2)
	target.global_position = Vector3(2.5, 0.0, -8.0)
	check(await _wait_until(func() -> bool: return _projectiles().size() == 1, 60), "fires")
	await seconds(1.0)
	check_near(target.health.hp, TARGET_HP - 1.0, "a move before the lock is followed")
	return true


func test_shooter_does_not_shoot_without_line_of_sight() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -8.0))
	_make_wall(Vector3(0.0, 1.5, -4.0), Vector3(40.0, 3.0, 1.0))
	var shooter := _spawn(SHOOTER_SCENE, Vector3.ZERO, target) as Shooter
	var aimed := false
	for i in 180:
		await physics_frames(1)
		if shooter.state == Shooter.State.AIM or not _projectiles().is_empty():
			aimed = true
	check(not aimed, "never aims or fires through a wall")
	check_near(target.health.hp, TARGET_HP, "target behind the wall is safe")
	return true


func test_shooter_cancels_aim_when_sight_is_lost() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -8.0))
	var shooter := _spawn(SHOOTER_SCENE, Vector3.ZERO, target) as Shooter
	check(await _wait_until(func() -> bool: return shooter.state == Shooter.State.AIM, 10), "aims")
	await seconds(0.3)
	var wall := _make_wall(Vector3(0.0, 1.5, -4.0), Vector3(40.0, 3.0, 1.0))
	check(await _wait_until(func() -> bool: return shooter.state == Shooter.State.MOVE, 6), "aim is cancelled")
	check(not shooter.telegraph.visible, "the aim line is gone")
	check_near(shooter.cooldown_left(), 0.0, "the cooldown is not spent")
	await seconds(1.0)
	check_eq(_projectiles().size(), 0, "no shot while the wall is there")
	wall.free()
	check(await _wait_until(func() -> bool: return shooter.state == Shooter.State.AIM, 10), "aims again at once when sight returns")
	return true


func test_shooter_keeps_its_distance() -> bool:
	_begin()
	var near_target := _make_target(Vector3(0.0, 0.0, -3.0))
	var backing := _spawn(SHOOTER_SCENE, Vector3.ZERO, near_target) as Shooter
	var far_target := _make_target(Vector3(100.0, 0.0, -16.0))
	var closing := _spawn(SHOOTER_SCENE, Vector3(100.0, 0.0, 0.0), far_target) as Shooter
	await seconds(4.0)
	var near_gap := backing.distance_to_target()
	var far_gap := closing.distance_to_target()
	check(near_gap >= 6.0 and near_gap <= 10.0, "backs off to the keep band, gap %s" % near_gap)
	check(far_gap >= 6.0 and far_gap <= 10.0, "closes in to the keep band, gap %s" % far_gap)
	var settled := backing.global_position
	await seconds(1.0)
	check(backing.global_position.distance_to(settled) < 0.3, "holds its place inside the band")
	return true


func test_projectile_dies_on_wall() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -8.0))
	_make_wall(Vector3(0.0, 1.5, -4.0), Vector3(6.0, 3.0, 0.1))
	await physics_frames(SETTLE_FRAMES)
	var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
	projectile.launch(Vector3.FORWARD, 14.0, 1.0, 0.0, null)
	_world.add_child(projectile)
	projectile.global_position = Vector3(0.0, 1.0, 0.0)
	await seconds(0.2)
	check(is_instance_valid(projectile), "still flying before the wall")
	await seconds(0.8)
	check(not is_instance_valid(projectile), "the projectile is gone at the thin wall")
	check_near(target.health.hp, TARGET_HP, "target behind the wall is safe")
	return true


func test_projectile_passes_through_invulnerable_target() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -4.0))
	var behind := _make_target(Vector3(0.0, 0.0, -9.0))
	target.health.invulnerable = true
	await physics_frames(SETTLE_FRAMES)
	var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
	projectile.launch(Vector3.FORWARD, 14.0, 1.0, 0.0, null)
	_world.add_child(projectile)
	projectile.global_position = Vector3(0.0, 1.0, 0.0)
	await seconds(0.45)
	check(is_instance_valid(projectile), "the projectile is not stopped by a refused hit")
	if is_instance_valid(projectile):
		check(projectile.global_position.z < -5.0, "it is already past the dashing target")
	target.health.invulnerable = false
	await seconds(0.6)
	check_near(target.health.hp, TARGET_HP, "the passed target is never hit by that projectile")
	check_near(behind.health.hp, TARGET_HP - 1.0, "it flies on and hits the next target")
	check(not is_instance_valid(projectile), "and is spent there")
	return true


func test_projectile_expires() -> bool:
	_begin()
	var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
	projectile.launch(Vector3.FORWARD, 1.0, 1.0, 0.0, null)
	_world.add_child(projectile)
	projectile.global_position = Vector3(0.0, 1.0, 0.0)
	await seconds(2.9)
	check(is_instance_valid(projectile), "alive just under 3 s")
	await seconds(0.2)
	check(not is_instance_valid(projectile), "gone after 3 s")
	return true


func test_fired_projectile_outlives_its_shooter() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -8.0))
	var shooter := _spawn(SHOOTER_SCENE, Vector3.ZERO, target) as Shooter
	check(await _wait_until(func() -> bool: return _projectiles().size() == 1, 80), "fires")
	shooter.hurtbox.take_hit(_bullet_hit(99.0))
	await seconds(1.0)
	check(not is_instance_valid(shooter), "the shooter is dead")
	check_near(target.health.hp, TARGET_HP - 1.0, "the shot already in the air still lands")
	return true


func test_shooter_killed_while_aiming_never_fires() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -8.0))
	var shooter := _spawn(SHOOTER_SCENE, Vector3.ZERO, target) as Shooter
	check(await _wait_until(func() -> bool: return shooter.state == Shooter.State.AIM, 10), "aims")
	await seconds(0.3)
	shooter.hurtbox.take_hit(_bullet_hit(99.0))
	await seconds(1.5)
	check_eq(_projectiles().size(), 0, "no shot from a dead shooter")
	check_near(target.health.hp, TARGET_HP, "no damage")
	return true


# --- heavy -------------------------------------------------------------------

func test_heavy_slam_hits_target_inside_circle() -> bool:
	_begin()
	var shakes: Array[float] = []
	var on_shake := func(trauma: float) -> void: shakes.append(trauma)
	Events.camera_shake_requested.connect(on_shake)
	var target := _make_target(Vector3(0.0, 0.0, -2.5))
	var heavy := _spawn(HEAVY_SCENE, Vector3.ZERO, target) as Heavy
	check(await _wait_until(func() -> bool: return heavy.state == Heavy.State.TELEGRAPH, 10), "telegraphs in attack range")
	check(heavy.telegraph.visible, "the circle is telegraphed")
	check(heavy.slam_centre().is_equal_approx(Vector3.ZERO), "the circle is centred on the heavy itself")
	await seconds(0.8)
	check_near(target.health.hp, TARGET_HP, "no damage before heavy/telegraph ends")
	check_eq(shakes.size(), 0, "no shake before the slam")
	# A short step that stays inside the circle does not save the target.
	target.global_position = Vector3(1.8, 0.0, -2.5)
	check(await _wait_until(func() -> bool: return heavy.state == Heavy.State.RECOVERY, 12), "slams, then recovers")
	check_near(target.health.hp, TARGET_HP - 2.0, "target inside the circle took heavy/damage")
	check_eq(shakes, [0.6] as Array[float], "the slam shakes the camera")
	check(not heavy.telegraph.visible, "the telegraph is gone")
	await seconds(1.0)
	check_eq(heavy.state, Heavy.State.RECOVERY, "recovery lasts heavy/recovery")
	check_near(target.health.hp, TARGET_HP - 2.0, "no attack during the recovery")
	Events.camera_shake_requested.disconnect(on_shake)
	return true


func test_heavy_slam_misses_target_outside_circle() -> bool:
	_begin()
	var shakes: Array[float] = []
	var on_shake := func(trauma: float) -> void: shakes.append(trauma)
	Events.camera_shake_requested.connect(on_shake)
	var target := _make_target(Vector3(0.0, 0.0, -2.5))
	var heavy := _spawn(HEAVY_SCENE, Vector3.ZERO, target) as Heavy
	check(await _wait_until(func() -> bool: return heavy.state == Heavy.State.TELEGRAPH, 10), "telegraphs")
	await seconds(0.4)
	# 3.3 m from the heavy: just outside heavy/slam_radius.
	target.global_position = Vector3(0.0, 0.0, -3.3)
	check(await _wait_until(func() -> bool: return heavy.state == Heavy.State.RECOVERY, 40), "slams")
	check(heavy.slam_centre().is_equal_approx(Vector3.ZERO), "the centre stayed on the heavy")
	check_near(target.health.hp, TARGET_HP, "target outside the circle takes no damage")
	check_eq(shakes, [0.6] as Array[float], "the camera shakes even on a miss")
	Events.camera_shake_requested.disconnect(on_shake)
	return true


func test_heavy_resists_knockback_and_stagger() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -2.5))
	var heavy := _spawn(HEAVY_SCENE, Vector3.ZERO, target) as Heavy
	check(await _wait_until(func() -> bool: return heavy.state == Heavy.State.TELEGRAPH, 10), "telegraphs")
	await seconds(0.3)
	heavy.hurtbox.take_hit(HitInfo.make(2.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 6.0))
	check_near(heavy.knockback_velocity().length(), 1.5, "knockback is scaled by heavy/knockback_scale")
	check_eq(heavy.state, Heavy.State.TELEGRAPH, "a melee hit does not stagger the heavy")
	check(heavy.telegraph.visible, "the telegraph stays")
	check(await _wait_until(func() -> bool: return heavy.state == Heavy.State.RECOVERY, 45), "the slam still lands")
	check_near(target.health.hp, TARGET_HP - 2.0, "and deals its damage")
	return true


func test_heavy_killed_during_telegraph_deals_no_damage() -> bool:
	_begin()
	var shakes: Array[float] = []
	var on_shake := func(trauma: float) -> void: shakes.append(trauma)
	Events.camera_shake_requested.connect(on_shake)
	var target := _make_target(Vector3(0.0, 0.0, -2.5))
	var heavy := _spawn(HEAVY_SCENE, Vector3.ZERO, target) as Heavy
	check(await _wait_until(func() -> bool: return heavy.state == Heavy.State.TELEGRAPH, 10), "telegraphs")
	await seconds(0.4)
	heavy.hurtbox.take_hit(_bullet_hit(99.0))
	await seconds(1.0)
	check(not is_instance_valid(heavy), "the dead heavy is removed with its telegraph")
	check_near(target.health.hp, TARGET_HP, "no damage after the heavy died mid-telegraph")
	check_eq(shakes.size(), 0, "no slam, no shake")
	Events.camera_shake_requested.disconnect(on_shake)
	return true


func test_heavy_does_not_damage_on_touch() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -1.1))
	var heavy := _spawn(HEAVY_SCENE, Vector3.ZERO, target) as Heavy
	await seconds(0.8)
	check_eq(heavy.state, Heavy.State.TELEGRAPH, "the slam is still being telegraphed")
	check_near(target.health.hp, TARGET_HP, "bodies touch, no attack has landed: no damage")
	return true
