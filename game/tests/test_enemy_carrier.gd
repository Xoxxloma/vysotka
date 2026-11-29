extends TestCase

const RAIDER_SCENE := preload("res://enemies/raider.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const HEAVY_SCENE := preload("res://enemies/heavy.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const LOADOUT_SCENE := preload("res://weapons/loadout.tscn")

const SETTLE_FRAMES := 3
const TARGET_HP := 50.0
const TUNING_SOURCE := &"test_enemy_carrier"
## A room of 10 x 8 m round the origin.
const HOME := Rect2(-5.0, -4.0, 10.0, 8.0)
const EDGE_EPS := 0.02
## An enemy stops within its waypoint radius of where it was going.
const STOP_EPS := 0.2


## Stand-in for the player: a solid body with Health and a Hurtbox on `player_hurtbox`.
class TargetStub:
	extends StaticBody3D

	var health: Health
	var hurtbox: Hurtbox

	func _init() -> void:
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


class AimStub:
	extends Node3D

	var direction: Vector3 = Vector3.FORWARD

	func get_aim_direction() -> Vector3:
		return direction


## Records Events.carrier_died. Connected by method, so it lets go of Events
## when the test drops it.
class Deaths:
	extends RefCounted

	var enemies: Array[Node3D] = []
	var places: Array[Vector3] = []
	## Whether the enemy was still in the tree when its death was announced.
	var in_tree: Array[bool] = []

	func _init() -> void:
		Events.carrier_died.connect(_on_carrier_died)

	func _on_carrier_died(enemy: Node3D, at: Vector3) -> void:
		enemies.append(enemy)
		places.append(at)
		in_tree.append(enemy.is_inside_tree())


## Everything a test spawns lives here, projectiles included.
var _world: Node3D


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


func _make_target(at: Vector3) -> TargetStub:
	var stub := TargetStub.new()
	stub.position = at
	_world.add_child(stub)
	return stub


func _spawn(scene: PackedScene, at: Vector3, target: Node3D = null, nav: RoomNav = null) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, nav)
	enemy.position = at
	_world.add_child(enemy)
	return enemy


func _bullet(amount: float, direction: Vector3 = Vector3.ZERO, knockback: float = 0.0) -> HitInfo:
	return HitInfo.make(amount, HitInfo.KIND_BULLET, null, direction, knockback)


## True when the enemy's centre is inside `home`, a body radius from its edge.
func _is_home(enemy: Enemy, home: Rect2 = HOME) -> bool:
	var keep := enemy.body_radius - EDGE_EPS
	var at := Vector2(enemy.global_position.x, enemy.global_position.z)
	return home.grow(-keep).has_point(at)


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


# --- the mark, the hit points, the death -----------------------------------------

func test_every_kind_can_carry() -> bool:
	_begin()
	var scenes: Array[PackedScene] = [RAIDER_SCENE, SHOOTER_SCENE, HEAVY_SCENE]
	var hit_points: Array[float] = [4.0, 3.0, 12.0]
	for i in scenes.size():
		var enemy := _spawn(scenes[i], Vector3(float(i) * 6.0, 0.0, 0.0))
		await physics_frames(SETTLE_FRAMES)
		check(not enemy.is_carrier(), "%s: an ordinary enemy is no carrier" % enemy.name)
		check(not enemy.is_in_group(&"carriers"), "%s: and is not in the group" % enemy.name)
		check_near(enemy.health.max_hp, hit_points[i], "%s: control: its usual hit points" % enemy.name)
		enemy.make_carrier()
		check(enemy.is_carrier(), "%s: make_carrier() makes a carrier" % enemy.name)
		check(enemy.is_in_group(&"carriers"), "%s: it joins the group" % enemy.name)
		check(enemy.is_in_group(&"enemies"), "%s: and stays an enemy" % enemy.name)
		check_near(enemy.health.max_hp, hit_points[i] * 2.0, "%s: carrier/hp_scale doubles the maximum" % enemy.name)
		check_near(enemy.health.hp, hit_points[i] * 2.0, "%s: and the hit points with it" % enemy.name)
		var mark := enemy.get_node_or_null(^"CarrierMark") as Node3D
		check(mark != null, "%s: it has a mark" % enemy.name)
		if mark == null:
			continue
		var ring := mark.get_node(^"Ring") as MeshInstance3D
		var beacon := mark.get_node(^"Beacon") as MeshInstance3D
		check(ring.is_visible_in_tree() and beacon.is_visible_in_tree(), "%s: the ring and the beacon are seen" % enemy.name)
		check(ring.position.y < 0.1, "%s: the ring lies on the floor" % enemy.name)
		var torus := ring.mesh as TorusMesh
		check(torus.inner_radius > enemy.body_radius, "%s: the ring is wider than the body" % enemy.name)
		check(beacon.position.y > 1.8, "%s: the beacon hangs above the head" % enemy.name)
		var colour := (beacon.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color
		check(colour.is_equal_approx(Color(0.1, 0.9, 1.0)), "%s: the mark is blue, got %s" % [enemy.name, colour])
	check(Tuning.has_key(&"carrier/hp_scale"), "carrier/hp_scale is registered")
	return true


func test_hp_scale_follows_tuning_and_applies_once() -> bool:
	_begin()
	Tuning.add_modifier(TUNING_SOURCE, &"carrier/hp_scale", Tuning.Op.SET, 3.0)
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO)
	await physics_frames(SETTLE_FRAMES)
	raider.make_carrier()
	check_near(raider.health.max_hp, 12.0, "carrier/hp_scale 3 triples the hit points")
	raider.make_carrier()
	check_near(raider.health.max_hp, 12.0, "a second make_carrier() changes nothing")
	check_eq(raider.find_children("CarrierMark", "", false, false).size(), 1, "and adds no second mark")
	Tuning.remove_modifiers(TUNING_SOURCE)
	return true


func test_carrier_can_be_marked_while_dormant() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, -3.0))
	var raider := _spawn(RAIDER_SCENE, Vector3.ZERO, target)
	raider.spawn_dormant()
	raider.make_carrier(HOME)
	await physics_frames(30)
	check(raider.is_dormant(), "a marked sleeper still sleeps")
	check(raider.global_position.is_equal_approx(Vector3.ZERO), "at its post")
	check_near(raider.health.hp, 8.0, "with a carrier's hit points")
	var mark := raider.get_node(^"CarrierMark") as Node3D
	var ring := mark.get_node(^"Ring") as MeshInstance3D
	var beacon := mark.get_node(^"Beacon") as MeshInstance3D
	check(ring.is_visible_in_tree() and beacon.is_visible_in_tree(), "the mark is seen on a dormant body")
	check((mark.get_node(^"Light") as OmniLight3D).is_visible_in_tree(), "and its light is on")
	# The dormant look hides the rest of the body's parts; the mark is not one of them.
	var visor := raider.visual.find_children("*", "GeometryInstance3D", true, false)
	var hidden := 0
	for part in visor:
		if not (part as GeometryInstance3D).visible:
			hidden += 1
	check(hidden > 0, "control: the dormant look is on")

	raider.wake(0.5)
	await physics_frames(SETTLE_FRAMES)
	check(ring.is_visible_in_tree() and beacon.is_visible_in_tree(), "the mark stays through the wake")
	var alert := raider.get_node_or_null(^"AlertMark") as Node3D
	check(alert != null, "control: the alert mark is shown")
	if alert != null:
		check(alert.position.y - beacon.position.y > 0.7, "the alert mark is above the beacon, not in it")
	await physics_frames(40)
	check(raider.is_active(), "then the carrier acts")
	check(ring.is_visible_in_tree(), "and keeps its mark on the run")
	return true


func test_carrier_can_be_marked_in_its_spawn_mark() -> bool:
	_begin()
	var shooter := _spawn(SHOOTER_SCENE, Vector3.ZERO)
	shooter.spawn_in(0.5)
	shooter.make_carrier()
	check(shooter.is_carrier(), "marked during the spawn mark")
	check_near(shooter.health.hp, 6.0, "with a carrier's hit points")
	check(not shooter.hurtbox.take_hit(_bullet(1.0)), "still not hurt before it is in")
	await physics_frames(40)
	check(shooter.is_active(), "it comes in as usual")
	check(shooter.hurtbox.take_hit(_bullet(1.0)), "and can be hurt")
	check_near(shooter.health.hp, 5.0, "from a carrier's hit points")
	return true


func test_death_of_a_carrier_is_announced_once() -> bool:
	_begin()
	var deaths := Deaths.new()
	var plain := _spawn(RAIDER_SCENE, Vector3(6.0, 0.0, 0.0))
	var carrier := _spawn(HEAVY_SCENE, Vector3(-3.0, 0.0, 2.0))
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier()
	plain.hurtbox.take_hit(_bullet(99.0))
	check_eq(deaths.enemies.size(), 0, "an ordinary death is not a carrier's")
	carrier.hurtbox.take_hit(_bullet(23.0))
	check_eq(deaths.enemies.size(), 0, "a carrier one point from death is alive")
	carrier.hurtbox.take_hit(_bullet(1.0))
	check_eq(deaths.enemies.size(), 1, "its death is announced")
	check(deaths.enemies[0] == carrier, "with the carrier itself")
	check(deaths.places[0].is_equal_approx(Vector3(-3.0, 0.0, 2.0)), "and the place it died at, got %s" % deaths.places[0])
	check(deaths.in_tree[0], "while it is still in the tree")
	check(not carrier.is_in_group(&"carriers"), "a dead carrier is out of the group")
	carrier.hurtbox.take_hit(_bullet(5.0))
	await physics_frames(SETTLE_FRAMES)
	check_eq(deaths.enemies.size(), 1, "once")
	check_eq(tree.get_nodes_in_group(&"carriers").size(), 0, "no carriers are left")
	return true


func test_dead_enemy_does_not_become_a_carrier() -> bool:
	_begin()
	var deaths := Deaths.new()
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = true
	_world.add_child(dummy)
	await physics_frames(SETTLE_FRAMES)
	dummy.hurtbox.take_hit(_bullet(99.0))
	dummy.make_carrier()
	check(not dummy.is_carrier(), "a dead body is not marked")
	check_eq(deaths.enemies.size(), 0, "and nothing is announced")
	return true


# --- the carrier keeps to its room -----------------------------------------------

func test_carrier_does_not_follow_the_target_out_of_its_room() -> bool:
	_begin()
	var target := _make_target(Vector3(14.0, 0.0, 1.0))
	var plain := _spawn(RAIDER_SCENE, Vector3(-2.0, 0.0, -2.0), target)
	var carrier := _spawn(RAIDER_SCENE, Vector3(-2.0, 0.0, 1.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	var left_home := false
	for i in 240:
		await physics_frames(1)
		left_home = left_home or not _is_home(carrier)
	check(not left_home, "the carrier never left its room")
	check_near(carrier.global_position.x, 5.0 - 0.5, "it stands at the edge of the room nearest to the target", STOP_EPS)
	check_near(carrier.global_position.z, 1.0, "straight across from the target", 0.1)
	check(carrier.velocity.length() < 0.1, "and stands still")
	check(plain.global_position.x > 8.0, "control: an ordinary raider ran out after the target")
	check(carrier.facing.dot(Vector3.RIGHT) > 0.9, "the carrier looks at the target")

	# The target walks along the wall outside: the carrier follows it inside.
	target.position = Vector3(14.0, 0.0, -20.0)
	for i in 180:
		await physics_frames(1)
		left_home = left_home or not _is_home(carrier)
	check(not left_home, "it still has not left")
	check_near(carrier.global_position.x, 4.5, "it went to the corner nearest to the target", STOP_EPS)
	check_near(carrier.global_position.z, -3.5, "along both walls", STOP_EPS)
	return true


func test_carrier_fights_a_target_inside_its_room() -> bool:
	_begin()
	var target := _make_target(Vector3(3.0, 0.0, 2.0))
	var carrier := _spawn(RAIDER_SCENE, Vector3(-4.0, 0.0, -3.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	check(await _wait_until(func() -> bool: return target.health.hp < TARGET_HP, 300), "in its own room the carrier attacks as its kind does")
	check(_is_home(carrier), "and is still at home")
	return true


func test_carrier_strikes_from_the_doorway_but_stays_in() -> bool:
	_begin()
	# The target stands just outside the edge of the room: within a raider's reach.
	var target := _make_target(Vector3(6.0, 0.0, 0.0))
	var carrier := _spawn(RAIDER_SCENE, Vector3(0.0, 0.0, 0.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	var left_home := false
	var lunged := false
	for i in 300:
		await physics_frames(1)
		left_home = left_home or not _is_home(carrier)
		lunged = lunged or (carrier as Raider).state == Raider.State.LUNGE
	check(lunged, "control: the carrier lunged at the target")
	check(not left_home, "the lunge did not carry it out of the room")
	return true


func test_shooter_carrier_shoots_from_inside() -> bool:
	_begin()
	var target := _make_target(Vector3(18.0, 0.0, 0.0))
	var carrier := _spawn(SHOOTER_SCENE, Vector3(-3.0, 0.0, 0.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	var left_home := false
	for i in 240:
		await physics_frames(1)
		left_home = left_home or not _is_home(carrier)
	check(not left_home, "the shooter never left its room")
	check(target.health.hp < TARGET_HP or not _projectiles().is_empty(), "it shoots at the target from inside")
	check_near(carrier.global_position.x, 5.0 - carrier.body_radius - Enemy.HOME_MARGIN, "from the edge nearest to the target", STOP_EPS)

	# The target comes right up to the room: the shooter backs away, inside.
	target.position = Vector3(6.0, 0.0, 0.0)
	for i in 240:
		await physics_frames(1)
		left_home = left_home or not _is_home(carrier)
	check(not left_home, "backing away, it still keeps to the room")
	check(carrier.global_position.x < 2.0, "control: it backed away to x = %.1f" % carrier.global_position.x)
	return true


func test_heavy_carrier_keeps_to_its_room() -> bool:
	_begin()
	var target := _make_target(Vector3(0.0, 0.0, 12.0))
	var carrier := _spawn(HEAVY_SCENE, Vector3(0.0, 0.0, -2.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	var left_home := false
	for i in 300:
		await physics_frames(1)
		left_home = left_home or not _is_home(carrier)
	check(not left_home, "the heavy never left its room")
	check_near(carrier.global_position.z, 4.0 - carrier.body_radius - Enemy.HOME_MARGIN, "it waits at the edge nearest to the target", STOP_EPS)
	check_near(carrier.global_position.x, 0.0, "straight across from it", 0.1)
	return true


func test_blow_does_not_throw_the_carrier_out() -> bool:
	_begin()
	var target := _make_target(Vector3(14.0, 0.0, 0.0))
	var carrier := _spawn(RAIDER_SCENE, Vector3(3.0, 0.0, 0.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	await physics_frames(60)
	check_near(carrier.global_position.x, 4.5, "control: it stands at the edge", STOP_EPS)
	var left_home := false
	carrier.hurtbox.take_hit(_bullet(1.0, Vector3.RIGHT, 20.0))
	for i in 60:
		await physics_frames(1)
		left_home = left_home or not _is_home(carrier)
	check(not left_home, "a blow towards the door does not push it out")
	# A blow along the wall moves it as usual.
	var before := carrier.global_position.z
	carrier.hurtbox.take_hit(_bullet(1.0, Vector3(0.0, 0.0, -1.0), 20.0))
	await physics_frames(5)
	check(carrier.global_position.z < before - 0.3, "a blow along the wall still moves it")
	return true


func test_carrier_put_outside_its_room_walks_back() -> bool:
	_begin()
	var target := _make_target(Vector3(20.0, 0.0, 0.0))
	var carrier := _spawn(RAIDER_SCENE, Vector3(8.0, 0.0, 0.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	await physics_frames(2)
	check(carrier.global_position.x > 7.5, "it does not jump back in one step")
	check(await _wait_until(func() -> bool: return _is_home(carrier), 120), "it walks back into its room")
	return true


func test_carrier_without_a_room_hunts_as_usual() -> bool:
	_begin()
	var target := _make_target(Vector3(14.0, 0.0, 0.0))
	var carrier := _spawn(RAIDER_SCENE, Vector3(0.0, 0.0, 0.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier()
	check(await _wait_until(func() -> bool: return carrier.global_position.x > 9.0, 240), "with no room given it runs after the target")
	return true


func test_carrier_follows_routes_inside_its_room() -> bool:
	_begin()
	var layout := RoomLayout.new()
	layout.size = Vector2(40.0, 20.0)
	# A crate in the middle of the carrier's room, between it and the target's side.
	layout.obstacles = [Rect2(-1.0, -2.0, 2.0, 4.0)]
	var nav := RoomNav.new(layout)
	var crate := StaticBody3D.new()
	crate.collision_layer = Layers.WORLD
	crate.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 2.0, 4.0)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	crate.add_child(collider)
	crate.position = Vector3(0.0, 1.0, 0.0)
	_world.add_child(crate)
	# Just outside the room, within a raider's reach from its edge.
	var target := _make_target(Vector3(6.2, 0.0, 0.0))
	var carrier := _spawn(RAIDER_SCENE, Vector3(-3.5, 0.0, 0.0), target, nav)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	var left_home := false
	for i in 300:
		await physics_frames(1)
		left_home = left_home or not _is_home(carrier)
	check(not left_home, "walking round the crate, it stays in the room")
	check_near(carrier.global_position.x, 4.5, "it got round the crate to the edge nearest to the target", STOP_EPS)
	check_near(carrier.global_position.z, 0.0, "straight across from it", 0.2)
	return true


# --- a carrier that cannot reach its target keeps out of its fire (flat 5002) -----

## The south wall of HOME, 2 m thick like a wall of a level, with a doorway 4 m
## wide in the middle; a corridor runs along it to the south.
func _make_south_wall() -> void:
	for side: float in [-1.0, 1.0]:
		var wall := StaticBody3D.new()
		wall.collision_layer = Layers.WORLD
		wall.collision_mask = 0
		var shape := BoxShape3D.new()
		shape.size = Vector3(8.0, 2.0, 2.0)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		wall.add_child(collider)
		wall.position = Vector3(side * 6.0, 1.0, 5.0)
		_world.add_child(wall)


## True when a bullet fired from `from` straight at the enemy would reach it.
func _can_be_shot_from(from: Vector3, enemy: Enemy) -> bool:
	var stub := AimStub.new()
	stub.position = from
	stub.direction = Enemy.flat(enemy.global_position - from).normalized()
	var loadout := LOADOUT_SCENE.instantiate() as Loadout
	stub.add_child(loadout)
	_world.add_child(stub)
	var hp := enemy.health.hp
	loadout.gun.try_fire()
	var hurt := enemy.health.hp < hp
	stub.queue_free()
	return hurt


func test_melee_carrier_hides_from_a_target_in_the_corridor() -> bool:
	for scene: PackedScene in [RAIDER_SCENE, HEAVY_SCENE]:
		_begin()
		_make_south_wall()
		# In the corridor, straight in front of the doorway, out of a blow's reach.
		var target := _make_target(Vector3(0.0, 0.0, 9.0))
		var carrier := _spawn(scene, Vector3(0.0, 0.0, 0.0), target)
		var kind := carrier.name
		await physics_frames(SETTLE_FRAMES)
		carrier.make_carrier(HOME)
		check(carrier.has_clear_line(target.global_position), "%s: control: it starts in the target's sight" % kind)
		var left_home := false
		for i in 180:
			await physics_frames(1)
			left_home = left_home or not _is_home(carrier)
		check(not left_home, "%s: it stays in its room" % kind)
		check(not carrier.has_clear_line(target.global_position), "%s: it has gone out of the target's sight, to %s" % [kind, carrier.global_position])
		check(not _can_be_shot_from(target.global_position, carrier), "%s: a shot through the doorway does not reach it" % kind)
		check(carrier.global_position.z > 2.0, "%s: it waits by the wall of the door, not at the back of the room" % kind)
		check(carrier.velocity.length() < 0.1, "%s: and stands still there" % kind)
		check_near(target.health.hp, TARGET_HP, "%s: the target is not hurt" % kind)

		# Wherever along the corridor the target stops to look in, the carrier
		# moves out of that line too.
		for x: float in [-3.0, 2.5, -1.5, 3.5]:
			target.position = Vector3(x, 0.0, 9.0)
			for i in 240:
				await physics_frames(1)
				left_home = left_home or not _is_home(carrier)
			check(not carrier.has_clear_line(target.global_position), "%s: from x = %.1f in the corridor it cannot be seen either, it is at %s" % [kind, x, carrier.global_position])
			check(not _can_be_shot_from(target.global_position, carrier), "%s: nor shot" % kind)
		check(not left_home, "%s: and it still has not left" % kind)
	return true


func test_melee_carrier_strikes_a_target_in_its_doorway() -> bool:
	_begin()
	_make_south_wall()
	var target := _make_target(Vector3(0.0, 0.0, 9.0))
	var carrier := _spawn(RAIDER_SCENE, Vector3(0.0, 0.0, 0.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	await physics_frames(150)
	check(not carrier.has_clear_line(target.global_position), "control: the carrier is hiding")

	# One step into the doorway: 1.2 m from the edge of the room.
	target.position = Vector3(0.0, 0.0, 4.7)
	var left_home := false
	var hurt := await _wait_until(func() -> bool:
		left_home = left_home or not _is_home(carrier)
		return target.health.hp < TARGET_HP
	, 240)
	check(hurt, "the carrier comes out of hiding and strikes a target standing in its doorway")
	check(not left_home, "without leaving the room")

	# Back in the corridor: it hides again.
	target.position = Vector3(0.0, 0.0, 9.0)
	await physics_frames(180)
	check(not carrier.has_clear_line(target.global_position), "the target stepped back: the carrier is out of sight again")
	return true


func test_shooter_carrier_does_not_hide() -> bool:
	_begin()
	_make_south_wall()
	var target := _make_target(Vector3(0.0, 0.0, 12.0))
	var carrier := _spawn(SHOOTER_SCENE, Vector3(0.0, 0.0, -2.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	check(await _wait_until(func() -> bool: return target.health.hp < TARGET_HP, 300), "a shooter that carries shoots through its doorway")
	check(carrier.has_clear_line(target.global_position), "and stands where it sees the target")
	check(_is_home(carrier), "inside its room")
	return true


func test_carrier_with_nowhere_to_hide_waits_at_the_edge() -> bool:
	_begin()
	# No walls at all: every place in the room is in sight.
	var target := _make_target(Vector3(14.0, 0.0, 1.0))
	var carrier := _spawn(RAIDER_SCENE, Vector3(-2.0, 0.0, 1.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	await physics_frames(240)
	check_near(carrier.global_position.x, 4.5, "it waits at the edge nearest to the target", STOP_EPS)
	check_near(carrier.global_position.z, 1.0, "straight across from it", STOP_EPS)
	return true


# --- a shooter that carries does not shoot from beyond the screen -----------------

func test_shooter_carrier_does_not_aim_at_a_far_target_outside_its_room() -> bool:
	_begin()
	# Open floor: the target is in plain view all the time.
	var target := _make_target(Vector3(26.0, 0.0, 0.0))
	var carrier := _spawn(SHOOTER_SCENE, Vector3(0.0, 0.0, 0.0), target) as Shooter
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	var aimed := false
	for i in 300:
		await physics_frames(1)
		aimed = aimed or carrier.state == Shooter.State.AIM
	check(carrier.has_clear_line(target.global_position), "control: it sees the target")
	check(carrier.distance_to_target() > 14.0, "control: from the edge of its room the target is %.1f m away" % carrier.distance_to_target())
	check(not aimed, "it does not aim at a target outside its room and further than carrier/shooter_range")
	check(_projectiles().is_empty(), "and does not shoot")
	check_near(target.health.hp, TARGET_HP, "the target is not hurt")
	check_near(carrier.global_position.x, 5.0 - carrier.body_radius - Enemy.HOME_MARGIN, "it waits at the edge nearest to the target", STOP_EPS)
	check(Tuning.has_key(&"carrier/shooter_range"), "carrier/shooter_range is registered")

	# The target comes within the range, still outside the room.
	target.position = Vector3(16.0, 0.0, 0.0)
	check(await _wait_until(func() -> bool: return target.health.hp < TARGET_HP, 240), "11 m from it, outside the room, the target is shot at")

	# And goes away again.
	target.position = Vector3(26.0, 0.0, 0.0)
	await physics_frames(90)
	var hp := target.health.hp
	await physics_frames(240)
	check_near(target.health.hp, hp, "far away again, it is left alone")
	return true


func test_shooter_carrier_range_follows_tuning_and_ends_at_its_room() -> bool:
	_begin()
	Tuning.add_modifier(TUNING_SOURCE, &"carrier/shooter_range", Tuning.Op.SET, 30.0)
	var target := _make_target(Vector3(26.0, 0.0, 0.0))
	var carrier := _spawn(SHOOTER_SCENE, Vector3(0.0, 0.0, 0.0), target)
	await physics_frames(SETTLE_FRAMES)
	carrier.make_carrier(HOME)
	check(await _wait_until(func() -> bool: return target.health.hp < TARGET_HP, 360), "with carrier/shooter_range 30 the same target is shot at")
	Tuning.remove_modifiers(TUNING_SOURCE)

	# A long room: inside it there is no limit.
	_begin()
	var hall := Rect2(-20.0, -4.0, 40.0, 8.0)
	var inside := _make_target(Vector3(18.0, 0.0, 0.0))
	var master := _spawn(SHOOTER_SCENE, Vector3(-18.0, 0.0, 0.0), inside) as Shooter
	await physics_frames(SETTLE_FRAMES)
	master.make_carrier(hall)
	var aimed_from := 0.0
	for i in 120:
		await physics_frames(1)
		if master.state == Shooter.State.AIM:
			aimed_from = maxf(aimed_from, master.distance_to_target())
	check(aimed_from > 14.0, "a target inside the carrier's own room is aimed at from any distance (from %.1f m)" % aimed_from)
	return true


func test_ordinary_shooter_is_not_limited() -> bool:
	_begin()
	var target := _make_target(Vector3(26.0, 0.0, 0.0))
	var shooter := _spawn(SHOOTER_SCENE, Vector3(0.0, 0.0, 0.0), target) as Shooter
	var aimed_from := 0.0
	for i in 60:
		await physics_frames(1)
		if shooter.state == Shooter.State.AIM:
			aimed_from = maxf(aimed_from, shooter.distance_to_target())
	check(aimed_from > 14.0, "a shooter that carries nothing aims as soon as it sees, as before (from %.1f m)" % aimed_from)
	return true
