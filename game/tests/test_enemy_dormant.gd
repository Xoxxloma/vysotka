extends TestCase

const RAIDER_SCENE := preload("res://enemies/raider.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const HEAVY_SCENE := preload("res://enemies/heavy.tscn")
const ARCHETYPES: Array[PackedScene] = [RAIDER_SCENE, SHOOTER_SCENE, HEAVY_SCENE]

const SETTLE_FRAMES := 3
const TARGET_HP := 50.0
## Close enough for every archetype to act at once when awake.
const POINT_BLANK := 1.5
## Two seconds: longer than any windup, aim or telegraph.
const SLEEP_TICKS := 120
## 30 physics ticks at 60 per second.
const WAKE_SEC := 0.5
const WAKE_TICKS := 30
## Posts far enough apart for the heavy's slam (3.2 m) not to reach a neighbour's target.
const POST_STEP := 20.0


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


func _spawn(scene: PackedScene, at: Vector3, target: Node3D) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	enemy.position = at
	_world.add_child(enemy)
	return enemy


func _label(scene: PackedScene) -> String:
	return scene.resource_path.get_file().get_basename()


func _telegraph_of(enemy: Enemy) -> Telegraph:
	return enemy.get_node_or_null(^"Telegraph") as Telegraph


func _projectile_count() -> int:
	var count := 0
	for node: Node in tree.get_nodes_in_group(EnemyProjectile.GROUP):
		if not node.is_queued_for_deletion():
			count += 1
	return count


func _bullet(amount: float, direction: Vector3 = Vector3.ZERO, knockback: float = 0.0) -> HitInfo:
	return HitInfo.make(amount, HitInfo.KIND_BULLET, null, direction, knockback)


func test_dormant_enemy_stands_still_with_the_target_at_point_blank() -> bool:
	_begin()
	var enemies: Array[Enemy] = []
	var targets: Array[TargetStub] = []
	var posts: Array[Vector3] = []
	for i in ARCHETYPES.size():
		var post := Vector3(i * POST_STEP, 0.0, 0.0)
		var target := _make_target(post + Vector3(0.0, 0.0, POINT_BLANK))
		var enemy := _spawn(ARCHETYPES[i], post, target)
		enemy.spawn_dormant()
		enemies.append(enemy)
		targets.append(target)
		posts.append(post)
	await physics_frames(SLEEP_TICKS)
	for i in ARCHETYPES.size():
		var name := _label(ARCHETYPES[i])
		var enemy := enemies[i]
		check(enemy.is_dormant(), "%s: dormant" % name)
		check(not enemy.is_active(), "%s: not active while dormant" % name)
		check(enemy.global_position.is_equal_approx(posts[i]), "%s: stays at its post, got %s" % [name, enemy.global_position])
		check(enemy.facing.is_equal_approx(Vector3.FORWARD), "%s: does not turn to the target" % name)
		check_near(targets[i].health.hp, TARGET_HP, "%s: deals no damage" % name)
		check_eq(int(enemy.get(&"state")), 0, "%s: its state machine has not started" % name)
		var telegraph := _telegraph_of(enemy)
		check(telegraph != null and not telegraph.visible, "%s: shows no attack telegraph" % name)
		check(enemy.visible, "%s: is visible" % name)
		check(not enemy.health.invulnerable, "%s: is not protected" % name)
	check_eq(_projectile_count(), 0, "nobody fired")
	return true


func test_dormant_enemies_do_not_push_each_other_off_their_posts() -> bool:
	_begin()
	var left := _spawn(RAIDER_SCENE, Vector3(-0.45, 0.0, 0.0), null)
	var right := _spawn(RAIDER_SCENE, Vector3(0.45, 0.0, 0.0), null)
	left.spawn_dormant()
	right.spawn_dormant()
	await physics_frames(60)
	check_near(left.global_position.x, -0.45, "the left one keeps its post", 0.01)
	check_near(right.global_position.x, 0.45, "the right one keeps its post", 0.01)
	left.wake(0.0)
	right.wake(0.0)
	await physics_frames(30)
	check(right.global_position.x - left.global_position.x > 1.0, "awake they spread out as usual")
	return true


func test_dormant_enemy_is_hurt_pushed_and_killed_like_any_other() -> bool:
	_begin()
	var hits: Array[Node3D] = []
	var deaths: Array[Node3D] = []
	var on_hit := func(enemy: Node3D, _hit: HitInfo) -> void: hits.append(enemy)
	var on_death := func(enemy: Node3D, _hit: HitInfo) -> void: deaths.append(enemy)
	Events.enemy_hit.connect(on_hit)
	Events.enemy_died.connect(on_death)
	for i in ARCHETYPES.size():
		var name := _label(ARCHETYPES[i])
		var post := Vector3(i * POST_STEP, 0.0, 0.0)
		var target := _make_target(post + Vector3(0.0, 0.0, POINT_BLANK))
		var enemy := _spawn(ARCHETYPES[i], post, target)
		enemy.spawn_dormant()
		await physics_frames(SETTLE_FRAMES)
		var full := enemy.health.hp
		hits.clear()
		deaths.clear()

		check(enemy.hurtbox.take_hit(_bullet(1.0, Vector3.RIGHT, 6.0)), "%s: a hit lands on a dormant enemy" % name)
		check_near(enemy.health.hp, full - 1.0, "%s: hp reduced" % name)
		check_eq(hits, [enemy] as Array[Node3D], "%s: Events.enemy_hit as usual" % name)
		await physics_frames(20)
		check(enemy.global_position.x > post.x + 0.05, "%s: knockback moves it, got %s" % [name, enemy.global_position])
		check(enemy.is_dormant(), "%s: a hit does not wake it" % name)
		check(not enemy.is_active(), "%s: still inactive after the hit" % name)
		check_near(target.health.hp, TARGET_HP, "%s: it does not strike back" % name)

		check(enemy.hurtbox.take_hit(_bullet(99.0)), "%s: the killing hit lands" % name)
		check_eq(deaths, [enemy] as Array[Node3D], "%s: Events.enemy_died as usual" % name)
		await physics_frames(2)
		check(not is_instance_valid(enemy), "%s: the dead enemy is removed" % name)
	Events.enemy_hit.disconnect(on_hit)
	Events.enemy_died.disconnect(on_death)
	return true


func test_wake_shows_the_alert_mark_then_the_enemy_acts() -> bool:
	_begin()
	var enemies: Array[Enemy] = []
	var targets: Array[TargetStub] = []
	var posts: Array[Vector3] = []
	for i in ARCHETYPES.size():
		var post := Vector3(i * POST_STEP, 0.0, 0.0)
		# To the side, so turning to the target is a visible change from the -Z default.
		var target := _make_target(post + Vector3(POINT_BLANK, 0.0, 0.0))
		var enemy := _spawn(ARCHETYPES[i], post, target)
		enemy.spawn_dormant()
		enemies.append(enemy)
		targets.append(target)
		posts.append(post)
	await physics_frames(SETTLE_FRAMES)
	for enemy in enemies:
		enemy.wake(WAKE_SEC)
	for i in ARCHETYPES.size():
		var name := _label(ARCHETYPES[i])
		var enemy := enemies[i]
		check(not enemy.is_dormant(), "%s: no longer dormant once wake() is called" % name)
		check(not enemy.is_active(), "%s: not active during the alert mark" % name)
		check(enemy.get_node_or_null(^"AlertMark") is Label3D, "%s: the alert mark is shown" % name)
		check(enemy.facing.is_equal_approx(Vector3.RIGHT), "%s: turned to the target at once" % name)
	await physics_frames(WAKE_TICKS - 1)
	for i in ARCHETYPES.size():
		var name := _label(ARCHETYPES[i])
		var enemy := enemies[i]
		check(not enemy.is_active(), "%s: still waiting one tick before the end of the mark" % name)
		check(enemy.global_position.is_equal_approx(posts[i]), "%s: does not move during the mark" % name)
		check_eq(int(enemy.get(&"state")), 0, "%s: its state machine has not started during the mark" % name)
		var telegraph := _telegraph_of(enemy)
		check(telegraph != null and not telegraph.visible, "%s: no attack telegraph during the mark" % name)
		check_near(targets[i].health.hp, TARGET_HP, "%s: no damage during the mark" % name)
	check_eq(_projectile_count(), 0, "nobody fired during the mark")
	await physics_frames(1)
	for i in ARCHETYPES.size():
		var name := _label(ARCHETYPES[i])
		check(enemies[i].is_active(), "%s: active after exactly %d ticks" % [name, WAKE_TICKS])
	await physics_frames(2)
	for i in ARCHETYPES.size():
		var name := _label(ARCHETYPES[i])
		check(enemies[i].get_node_or_null(^"AlertMark") == null, "%s: the alert mark is gone" % name)
		check(int(enemies[i].get(&"state")) != 0, "%s: its state machine runs" % name)
	# Each archetype's own attack comes out now.
	await physics_frames(SLEEP_TICKS)
	check(targets[0].health.hp < TARGET_HP, "the raider struck the target")
	check(targets[2].health.hp < TARGET_HP, "the heavy slammed the target")
	check(targets[1].health.hp < TARGET_HP or _projectile_count() > 0 or enemies[1].global_position.distance_to(posts[1]) > 0.5,
		"the shooter fired or moved to its range")
	return true


func test_enemy_can_be_hurt_during_the_alert_mark() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, 30.0))
	var enemy := _spawn(HEAVY_SCENE, Vector3.ZERO, target)
	enemy.spawn_dormant()
	await physics_frames(SETTLE_FRAMES)
	enemy.wake(WAKE_SEC)
	await physics_frames(5)
	var full := enemy.health.hp
	check(enemy.hurtbox.take_hit(_bullet(2.0)), "a hit lands during the alert mark")
	check_near(enemy.health.hp, full - 2.0, "hp reduced")
	check(not enemy.is_active(), "the hit does not cut the mark short")
	await physics_frames(WAKE_TICKS - 5)
	check(enemy.is_active(), "the mark ends on time all the same")
	return true


func test_wake_does_nothing_for_an_enemy_that_is_not_dormant() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, 30.0))
	var enemy := _spawn(RAIDER_SCENE, Vector3.ZERO, target)
	await physics_frames(SETTLE_FRAMES)
	check(not enemy.is_dormant(), "an enemy is not dormant unless asked")
	check(enemy.is_active(), "active at once")
	enemy.wake(WAKE_SEC)
	check(enemy.is_active(), "wake() does not stop an active enemy")
	check(enemy.get_node_or_null(^"AlertMark") == null, "and shows no mark")

	# A second wake() during the mark does not start the mark over.
	var sleeper := _spawn(RAIDER_SCENE, Vector3(POST_STEP, 0.0, 0.0), null)
	sleeper.spawn_dormant()
	await physics_frames(SETTLE_FRAMES)
	sleeper.wake(WAKE_SEC)
	await physics_frames(WAKE_TICKS - 5)
	sleeper.wake(WAKE_SEC)
	await physics_frames(5)
	check(sleeper.is_active(), "the first mark runs out on time")

	# Without a delay the enemy acts at once and no mark is shown.
	var quick := _spawn(RAIDER_SCENE, Vector3(POST_STEP * 2.0, 0.0, 0.0), null)
	quick.spawn_dormant()
	quick.wake(0.0)
	check(quick.is_active(), "wake(0) activates at once")
	check(quick.get_node_or_null(^"AlertMark") == null, "wake(0) shows no mark")
	return true


func test_dormant_enemy_looks_dimmed_until_it_wakes() -> bool:
	_begin()
	for i in ARCHETYPES.size():
		var name := _label(ARCHETYPES[i])
		var enemy := _spawn(ARCHETYPES[i], Vector3(i * POST_STEP, 0.0, 0.0), null)
		var visor := enemy.visual.get_node_or_null(^"Visor") as GeometryInstance3D
		check(enemy.flash_mesh.material_override == null, "%s: awake look is the scene's own" % name)
		enemy.spawn_dormant()
		var dim := enemy.flash_mesh.material_override as StandardMaterial3D
		check(dim != null, "%s: the body is dimmed" % name)
		if dim != null:
			check(dim.emission_energy_multiplier < 0.5, "%s: the dimmed body barely glows" % name)
		check(visor != null and not visor.visible, "%s: the visor is dark" % name)
		# The hit flash returns to the dormant look, not to the awake one.
		enemy.hurtbox.take_hit(_bullet(0.5))
		check(enemy.flash_mesh.material_override != dim, "%s: the hit flash shows on a dormant body" % name)
		await physics_frames(10)
		check(enemy.flash_mesh.material_override == dim, "%s: dimmed again after the flash" % name)
		enemy.wake(WAKE_SEC)
		check(enemy.flash_mesh.material_override == null, "%s: the awake look returns with the alert mark" % name)
		check(visor != null and visor.visible, "%s: the visor lights up" % name)
	return true


func test_spawn_in_still_works() -> bool:
	_begin()
	for i in ARCHETYPES.size():
		var name := _label(ARCHETYPES[i])
		var post := Vector3(i * POST_STEP, 0.0, 0.0)
		var target := _make_target(post + Vector3(0.0, 0.0, 30.0))
		var enemy := _spawn(ARCHETYPES[i], post, target)
		enemy.spawn_in(WAKE_SEC)
		check(not enemy.is_dormant(), "%s: an enemy in its spawn mark is not dormant" % name)
		check(not enemy.is_active(), "%s: inactive in the spawn mark" % name)
		check(enemy.health.invulnerable, "%s: protected in the spawn mark" % name)
		check(enemy.get_node_or_null(^"SpawnMark") != null, "%s: the spawn mark is shown" % name)
		check(enemy.flash_mesh.material_override == null, "%s: not dimmed" % name)
		# The spawn timer has no tolerance for float error: allow it a few ticks.
		await physics_frames(WAKE_TICKS + 3)
		check(enemy.is_active(), "%s: active after the spawn mark" % name)
		check(not enemy.health.invulnerable, "%s: protection is over" % name)
	return true
