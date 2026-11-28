## Walls and obstacles stop every blow: an enemy behind one neither hits the
## target through it nor stands there swinging (QA Q7-1).
extends TestCase

const RAIDER_SCENE := preload("res://enemies/raider.tscn")
const HEAVY_SCENE := preload("res://enemies/heavy.tscn")
const MINIBOSS_SCENE := preload("res://enemies/miniboss.tscn")

const SETTLE_FRAMES := 3
const TARGET_HP := 50.0
const WALL_HEIGHT := 1.4
## A wall across the room on the line z = 0, from x = -6 to x = 6, 1 m thick.
const WALL := Rect2(-6.0, -0.5, 12.0, 1.0)
const ROOM := Vector2(40.0, 30.0)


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


## A solid block on `world` over `rect` (x = world X, y = world Z).
func _make_block(rect: Rect2) -> StaticBody3D:
	var block := StaticBody3D.new()
	block.collision_layer = Layers.WORLD
	block.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(rect.size.x, WALL_HEIGHT, rect.size.y)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	block.add_child(collider)
	var centre := rect.get_center()
	block.position = Vector3(centre.x, WALL_HEIGHT * 0.5, centre.y)
	_world.add_child(block)
	return block


## The route grid of a room that has `rect` as its only obstacle.
func _make_nav(rect: Rect2) -> RoomNav:
	var layout := RoomLayout.new()
	layout.size = ROOM
	layout.obstacles = [rect]
	return RoomNav.new(layout)


func _wall_is_between(a: Vector3, b: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(a.x, Enemy.EYE_HEIGHT, a.z), Vector3(b.x, Enemy.EYE_HEIGHT, b.z), Layers.WORLD
	)
	return not _world.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


# --- the heavy -----------------------------------------------------------------

func test_heavy_behind_a_wall_walks_round_instead_of_slamming() -> bool:
	_begin()
	_make_block(WALL)
	var nav := _make_nav(WALL)
	# Right at the wall on both sides: 2.9 m apart, inside heavy/attack_range (3.0).
	var target := _make_target(Vector3(0.0, 0.0, 0.95))
	var start := Vector3(0.0, 0.0, -1.95)
	var heavy := _spawn(HEAVY_SCENE, start, target, nav) as Heavy
	await physics_frames(SETTLE_FRAMES)
	check(heavy.distance_to_target() <= Heavy.TUNING[&"heavy/attack_range"], "control: the target is within attack range")
	check(not heavy.has_clear_line(target.global_position), "control: the wall is between them")

	var blind_telegraphs := 0
	var hits_through := 0
	var moved := 0.0
	var was_telegraphing := false
	var hp := target.health.hp
	# Eight seconds, as in the QA report.
	for tick in 480:
		await physics_frames(1)
		moved = maxf(moved, Enemy.flat_distance(heavy.global_position, start))
		var telegraphing := heavy.state == Heavy.State.TELEGRAPH
		if telegraphing and not was_telegraphing and _wall_is_between(heavy.global_position, target.global_position):
			blind_telegraphs += 1
		was_telegraphing = telegraphing
		if target.health.hp < hp:
			hp = target.health.hp
			if _wall_is_between(heavy.slam_centre(), target.global_position):
				hits_through += 1
	check_eq(blind_telegraphs, 0, "no windup while the wall hides the target")
	check_eq(hits_through, 0, "no hit through the wall")
	check(moved > 3.0, "the heavy goes round the wall, it moved %.1f m" % moved)
	check(target.health.hp < TARGET_HP, "round the wall it reaches the target and slams as usual")
	return true


func test_heavy_slam_does_not_reach_behind_a_wall() -> bool:
	_begin()
	# A short wall to the south of the heavy; its near face is 1.25 m away.
	_make_block(Rect2(-3.0, 1.25, 6.0, 0.5))
	var target := _make_target(Vector3(2.0, 0.0, 0.0))
	var heavy := _spawn(HEAVY_SCENE, Vector3.ZERO, target) as Heavy
	await physics_frames(SETTLE_FRAMES)
	check_eq(heavy.state, Heavy.State.TELEGRAPH, "control: with a clear line it winds up")
	# The target steps behind the wall, still inside the circle (2.6 m of 3.2).
	target.position = Vector3(0.0, 0.0, 2.6)
	await physics_frames(SETTLE_FRAMES)

	# The circle on the floor is cut by the wall: the drawn zone is the real one.
	var drawn := heavy.telegraph.mesh.get_aabb()
	check(drawn.end.z <= 1.26, "the telegraph stops at the wall, it reaches z = %s" % drawn.end.z)
	check_near(drawn.position.z, -3.2, "away from the wall the circle is whole", 0.05)
	check_near(drawn.end.x, 3.2, "to the side of the wall the circle is whole", 0.05)

	await physics_frames(70)
	check_eq(heavy.state, Heavy.State.RECOVERY, "control: the slam came down")
	check_near(target.health.hp, TARGET_HP, "the slam does not reach the target behind the wall")
	return true


func test_heavy_slam_still_hits_in_the_open() -> bool:
	_begin()
	_make_block(Rect2(-3.0, 1.25, 6.0, 0.5))
	# Inside the circle on the heavy's own side of the wall, right next to it.
	var target := _make_target(Vector3(1.0, 0.0, 0.8))
	var heavy := _spawn(HEAVY_SCENE, Vector3.ZERO, target) as Heavy
	await physics_frames(70)
	check_eq(heavy.state, Heavy.State.RECOVERY, "control: the slam came down")
	check_near(target.health.hp, TARGET_HP - Heavy.TUNING[&"heavy/damage"], "a target on the heavy's side of the wall is hit")
	return true


func test_blast_outline_is_the_circle_cut_by_walls() -> bool:
	_begin()
	var heavy := _spawn(HEAVY_SCENE, Vector3(0.0, 0.0, -40.0), null)
	await physics_frames(SETTLE_FRAMES)
	var centre := Vector3(5.0, 0.0, 5.0)
	var open := heavy.blast_outline(centre, 3.0)
	check_eq(open.size(), Enemy.BLAST_SEGMENTS, "one point per traced direction")
	var round := true
	for point in open:
		round = round and absf(Enemy.flat_distance(point, centre) - 3.0) < 0.001
	check(round, "with nothing in the way the outline is the circle")

	_make_block(Rect2(3.0, 6.0, 4.0, 0.5))
	await physics_frames(SETTLE_FRAMES)
	var cut := heavy.blast_outline(centre, 3.0)
	var beyond := 0
	var whole := 0
	for point in cut:
		if point.z > 6.0 and absf(point.x - centre.x) < 1.9:
			beyond += 1
		if absf(Enemy.flat_distance(point, centre) - 3.0) < 0.001:
			whole += 1
	check_eq(beyond, 0, "no point of the outline lies behind the wall")
	check(whole > Enemy.BLAST_SEGMENTS / 2, "the rest of the circle is untouched, %d points" % whole)
	return true


# --- the raider ----------------------------------------------------------------

func test_raider_strike_does_not_reach_through_a_wall() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, 1.6))
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO, target) as Raider
	await physics_frames(SETTLE_FRAMES)
	check_eq(raider.state, Raider.State.WINDUP, "control: with a clear line it winds up")
	# A thin wall comes down between them during the windup.
	_make_block(Rect2(-3.0, 0.7, 6.0, 0.3))
	await physics_frames(60)
	check(raider.state != Raider.State.WINDUP and raider.state != Raider.State.LUNGE, "control: the attack is over")
	check_near(target.health.hp, TARGET_HP, "the strike does not reach the target behind the wall")
	return true


# --- the mini-boss -------------------------------------------------------------

func test_boss_slam_does_not_reach_behind_an_obstacle() -> bool:
	_begin()
	# A 2 m block to the south of the boss; the target hides right behind it.
	_make_block(Rect2(-1.0, 1.4, 2.0, 2.0))
	var hidden := _make_target(Vector3(0.0, 0.0, 3.6))
	var boss := _spawn(MINIBOSS_SCENE, Vector3.ZERO, hidden) as Miniboss
	await physics_frames(SETTLE_FRAMES)
	check(Enemy.flat_distance(hidden.global_position, boss.global_position) < Miniboss.TUNING[&"boss/slam_radius"], "control: inside the slam's radius")
	boss.begin_attack(Miniboss.Attack.SLAM)
	await physics_frames(2)
	var drawn := boss.telegraph.mesh.get_aabb()
	# The boss took a step or two before the attack was ordered.
	check_near(drawn.position.z, boss.slam_centre().z - 3.8, "away from the block the circle is whole", 0.05)
	# The block is narrower than the circle: the zone goes round it, but not through it.
	var behind := 0
	for point in boss.blast_outline(boss.slam_centre(), 3.8):
		if absf(point.x) < 0.8 and point.z > 1.4:
			behind += 1
	check_eq(behind, 0, "no part of the zone lies in the shadow of the block")
	await physics_frames(60)
	check_eq(boss.state, Miniboss.State.RECOVERY, "control: the slam came down")
	check_near(hidden.health.hp, TARGET_HP, "the slam does not reach the target behind the block")
	return true


func test_boss_slam_still_hits_beside_an_obstacle() -> bool:
	_begin()
	_make_block(Rect2(-1.0, 1.4, 2.0, 2.0))
	var target := _make_target(Vector3(3.0, 0.0, 1.5))
	var boss := _spawn(MINIBOSS_SCENE, Vector3.ZERO, target) as Miniboss
	await physics_frames(SETTLE_FRAMES)
	boss.begin_attack(Miniboss.Attack.SLAM)
	await physics_frames(62)
	check_near(target.health.hp, TARGET_HP - Miniboss.TUNING[&"boss/slam_damage"], "a target in the open is hit")
	return true


func test_boss_walks_round_cover_instead_of_slamming_at_it() -> bool:
	_begin()
	var cover := Rect2(-3.0, -0.5, 6.0, 1.0)
	_make_block(cover)
	var nav := _make_nav(cover)
	# Either side of the cover, 3 m apart: inside boss/near_range, where it slams.
	var target := _make_target(Vector3(0.0, 0.0, 1.0))
	var start := Vector3(0.0, 0.0, -2.0)
	var boss := _spawn(MINIBOSS_SCENE, start, target, nav) as Miniboss
	await physics_frames(SETTLE_FRAMES)
	check(not boss.has_clear_line(target.global_position), "control: the cover is between them")
	var blind_attacks := 0
	var was_telegraphing := false
	var moved := 0.0
	var hits_through := 0
	var hp := target.health.hp
	for tick in 360:
		await physics_frames(1)
		moved = maxf(moved, Enemy.flat_distance(boss.global_position, start))
		var telegraphing := boss.state == Miniboss.State.TELEGRAPH
		if telegraphing and not was_telegraphing and boss.attack != Miniboss.Attack.CHARGE:
			if _wall_is_between(boss.global_position, target.global_position):
				blind_attacks += 1
		was_telegraphing = telegraphing
		if target.health.hp < hp:
			hp = target.health.hp
			if _wall_is_between(boss.global_position, target.global_position):
				hits_through += 1
	check_eq(blind_attacks, 0, "no slam or volley while the cover hides the target")
	check_eq(hits_through, 0, "no hit through the cover")
	check(moved > 2.0, "the boss walks round the cover, it moved %.1f m" % moved)
	return true
