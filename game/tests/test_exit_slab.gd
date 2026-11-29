extends TestCase

const SLAB_SCENE := preload("res://exits/weak_slab.tscn")
const LOADOUT_SCENE := preload("res://weapons/loadout.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const RAIDER_SCENE := preload("res://enemies/raider.tscn")

const SETTLE_FRAMES := 3
## Longer than gun/cooldown (0.18) and melee/cooldown (0.35) defaults.
const GUN_WAIT := 0.25
const MELEE_WAIT := 0.45
## Longer than melee/windup: the swing has landed.
const SWING_FRAMES := 6
const TUNING_SOURCE := &"test_exit_slab"


## Stand-in for the player's body: the same capsule on the same layer, aiming where told.
class BodyStub:
	extends CharacterBody3D

	var direction: Vector3 = Vector3.FORWARD
	var walk: Vector3 = Vector3.ZERO

	func _init() -> void:
		collision_layer = Layers.PLAYER_BODY
		collision_mask = Layers.WORLD
		motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		var shape := CapsuleShape3D.new()
		shape.radius = 0.4
		shape.height = 1.8
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.9
		add_child(collider)

	func get_aim_direction() -> Vector3:
		return direction

	func _physics_process(_delta: float) -> void:
		velocity = walk
		move_and_slide()


class Listener:
	extends RefCounted

	var broken: int = 0
	var entered: int = 0
	## What was heard, in order.
	var order: PackedStringArray = []

	func _init(slab: WeakSlab) -> void:
		slab.broken.connect(func() -> void:
			broken += 1
			order.append("broken")
		)
		slab.entered.connect(func() -> void:
			entered += 1
			order.append("entered")
		)


var _body: BodyStub


func _make_slab(at: Vector3 = Vector3.ZERO) -> WeakSlab:
	var slab := SLAB_SCENE.instantiate() as WeakSlab
	slab.position = at
	add_node(slab)
	return slab


## A player's body with the weapons at `at`, aiming along `aim`.
func _make_player(at: Vector3, aim: Vector3) -> Loadout:
	_body = BodyStub.new()
	_body.position = at
	_body.direction = aim
	var loadout := LOADOUT_SCENE.instantiate() as Loadout
	_body.add_child(loadout)
	add_node(_body)
	return loadout


func _make_dummy(at: Vector3) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	return dummy


func _bullet() -> HitInfo:
	return HitInfo.make(3.0, HitInfo.KIND_BULLET, null, Vector3.BACK, 2.0)


func test_contract_and_placement() -> bool:
	var slab := _make_slab()
	await physics_frames(SETTLE_FRAMES)
	check(slab.is_in_group(&"exits"), "a weak slab is in the group of exits")
	check(not slab.is_in_group(&"enemies"), "and is not an enemy")
	check(not slab.is_broken(), "whole at the start")
	check_eq(slab.hits_taken(), 0, "no hits yet")
	check_eq(slab.hits_to_break(), 3, "exit/slab_hits is 3 by default")
	check(Tuning.has_key(&"exit/slab_hits"), "the key is registered at start")
	check(slab.hurtbox != null, "has a hurtbox")
	if slab.hurtbox == null:
		return true
	check_eq(slab.hurtbox.collision_layer, Layers.ENEMY_HURTBOX, "the hurtbox is on the enemy layer")
	check_eq(slab.hurtbox.collision_mask, 0, "and scans nothing")
	check(slab.hurtbox.is_in_group(WeaponBase.SCENERY_GROUP), "it is scenery, not an enemy")
	check(slab.hurtbox.health == null, "there is no Health to kill")
	check(WeakSlab.HURT_RADIUS <= 1.0, "the hurtbox stays inside the 2 x 2 m cell")
	check(WeakSlab.HOLE_RADIUS <= 1.0, "and so does the hole")
	# Nothing to walk into, whole or broken.
	check_eq(slab.find_children("*", "PhysicsBody3D", true, false).size(), 0, "no body on any layer")
	check(not (slab.get_node(^"Hole") as Node3D).visible, "no hole is drawn yet")
	check((slab.get_node(^"Cracks") as Node3D).visible, "cracks are")
	return true


func test_three_bullets_break_the_slab() -> bool:
	var slab := _make_slab()
	var seen := Listener.new(slab)
	var loadout := _make_player(Vector3(0.0, 0.0, 6.0), Vector3(0.0, 0.0, -1.0))
	await physics_frames(SETTLE_FRAMES)
	var ammo := loadout.gun.ammo
	for i in 2:
		check(loadout.gun.try_fire(), "shot %d is fired" % (i + 1))
		await seconds(GUN_WAIT)
	check_eq(slab.hits_taken(), 2, "two bullets are two hits")
	check(not slab.is_broken(), "two are not enough")
	check_eq(seen.broken, 0, "nothing is announced yet")
	check(loadout.gun.try_fire(), "the third shot is fired")
	check(slab.is_broken(), "the third bullet breaks the slab")
	check_eq(seen.broken, 1, "broken is announced")
	check_eq(seen.entered, 0, "nobody stands in the hole")
	check_eq(loadout.gun.ammo, ammo - 3, "it cost three rounds and gave none back")
	check_eq(slab.hurtbox.collision_layer, 0, "a broken slab is off the layer")
	check((slab.get_node(^"Hole") as Node3D).visible, "the hole is drawn")
	check((slab.get_node(^"Rim") as Node3D).visible, "with its green edge")

	await seconds(GUN_WAIT)
	var dummy := _make_dummy(Vector3(0.0, 0.0, -4.0))
	await physics_frames(SETTLE_FRAMES)
	var hp := dummy.health.hp
	check(loadout.gun.try_fire(), "a fourth shot is fired")
	check(dummy.health.hp < hp, "it flies over the hole to the enemy behind")
	check_eq(seen.broken, 1, "broken is announced once")
	check_eq(slab.hits_taken(), 3, "a broken slab counts no more hits")
	return true


func test_hits_to_break_follow_tuning() -> bool:
	Tuning.add_modifier(TUNING_SOURCE, &"exit/slab_hits", Tuning.Op.SET, 2.0)
	var slab := _make_slab()
	await physics_frames(SETTLE_FRAMES)
	check_eq(slab.hits_to_break(), 2, "exit/slab_hits is read from Tuning")
	check(slab.hurtbox.take_hit(_bullet()), "the first bullet lands")
	check(not slab.is_broken(), "one is not enough")
	check(slab.hurtbox.take_hit(_bullet()), "the second lands")
	check(slab.is_broken(), "two break it")
	check(not slab.hurtbox.take_hit(_bullet()), "a broken slab takes no hit")
	Tuning.remove_modifiers(TUNING_SOURCE)
	return true


func test_only_bullets_count() -> bool:
	var slab := _make_slab()
	var loadout := _make_player(Vector3(0.0, 0.0, 1.6), Vector3(0.0, 0.0, -1.0))
	await physics_frames(SETTLE_FRAMES)
	for kind: StringName in [HitInfo.KIND_MELEE, HitInfo.KIND_DASH, HitInfo.KIND_CONTACT, HitInfo.KIND_AREA]:
		check(not slab.hurtbox.take_hit(HitInfo.make(3.0, kind, null, Vector3.BACK, 0.0)), "a %s hit is not taken" % kind)
	check(not slab.hurtbox.take_hit(null), "a missing hit is not taken")
	check_eq(slab.hits_taken(), 0, "none of them counts")

	# A real swing over the slab: nothing counted, no ammo earned.
	loadout.gun.set_ammo(2)
	for i in 4:
		check(loadout.melee.try_swing(), "swing %d comes out" % (i + 1))
		await physics_frames(SWING_FRAMES)
		await seconds(MELEE_WAIT)
	check_eq(slab.hits_taken(), 0, "swings do not count")
	check(not slab.is_broken(), "and never break the slab")
	check_eq(loadout.gun.ammo, 2, "a swing at the slab gives no ammo")
	return true


func test_swing_at_an_enemy_on_the_slab_still_pays() -> bool:
	var slab := _make_slab()
	var loadout := _make_player(Vector3(0.0, 0.0, 1.6), Vector3(0.0, 0.0, -1.0))
	var dummy := _make_dummy(Vector3.ZERO)
	await physics_frames(SETTLE_FRAMES)
	loadout.gun.set_ammo(2)
	var hp := dummy.health.hp
	check(loadout.melee.try_swing(), "the swing comes out")
	await physics_frames(SWING_FRAMES)
	check(dummy.health.hp < hp, "the enemy standing on the slab is struck")
	check_eq(loadout.gun.ammo, 3, "and the hit pays a round as always")
	check_eq(slab.hits_taken(), 0, "the slab is not touched")
	return true


func test_bullet_goes_to_the_enemy_before_the_slab() -> bool:
	var slab := _make_slab()
	var loadout := _make_player(Vector3(0.0, 0.0, 6.0), Vector3(0.0, 0.0, -1.0))
	# One enemy stands on the slab, the line of fire crosses the slab first.
	var on_slab := _make_dummy(Vector3(0.0, 0.0, -0.3))
	await physics_frames(SETTLE_FRAMES)
	var hp := on_slab.health.hp
	check(loadout.gun.try_fire(), "the gun fires")
	check(on_slab.health.hp < hp, "the enemy on the slab takes the bullet")
	check_eq(slab.hits_taken(), 0, "the slab does not")
	on_slab.queue_free()
	await seconds(GUN_WAIT)

	# The enemy is behind the slab: still the enemy.
	var behind := _make_dummy(Vector3(0.0, 0.0, -5.0))
	await physics_frames(SETTLE_FRAMES)
	hp = behind.health.hp
	check(loadout.gun.try_fire(), "the gun fires again")
	check(behind.health.hp < hp, "the enemy behind the slab takes the bullet")
	check_eq(slab.hits_taken(), 0, "the slab still does not")
	behind.queue_free()
	await seconds(GUN_WAIT)

	# Nobody on the line: the slab.
	await physics_frames(SETTLE_FRAMES)
	var shots := []
	loadout.gun.fired.connect(func(from: Vector3, to: Vector3) -> void: shots.append([from, to]))
	check(loadout.gun.try_fire(), "the gun fires a third time")
	check_eq(slab.hits_taken(), 1, "with no enemy on the line the slab takes the bullet")
	var landed: Vector3 = shots[0][1]
	check_near(landed.z, WeakSlab.HURT_RADIUS, "the shot is drawn up to the slab, not past it", 0.05)
	return true


func test_player_fighting_on_the_slab_hits_the_enemy() -> bool:
	var slab := _make_slab()
	var seen := Listener.new(slab)
	# The muzzle is inside the slab's column.
	var loadout := _make_player(Vector3(0.2, 0.0, 0.0), Vector3(0.0, 0.0, -1.0))
	var dummy := _make_dummy(Vector3(0.2, 0.0, -6.0))
	dummy.health.max_hp = 100.0
	dummy.health.reset()
	await physics_frames(SETTLE_FRAMES)
	for i in 4:
		check(loadout.gun.try_fire(), "shot %d is fired" % (i + 1))
		await seconds(GUN_WAIT)
	check_near(dummy.health.hp, 100.0 - 4.0 * 3.0, "every bullet reached the enemy")
	check_eq(slab.hits_taken(), 0, "the slab under the player's feet took none")
	check_eq(seen.broken, 0, "and did not break under him")

	# Shooting into the floor on purpose: no enemy on the line.
	_body.direction = Vector3(1.0, 0.0, 0.0)
	loadout.gun.set_ammo(3)
	for i in 3:
		check(loadout.gun.try_fire(), "shot %d away from the enemy is fired" % (i + 1))
		await seconds(GUN_WAIT)
	check(slab.is_broken(), "three bullets with no enemy on the line break the slab under him")
	check_eq(Array(seen.order), ["broken", "entered"], "he was standing in the hole: broken, then entered")
	return true


func test_piercing_round_follows_the_same_rule() -> bool:
	Tuning.add_modifier(TUNING_SOURCE, &"gun/pierce", Tuning.Op.SET, 1.0)
	var slab := _make_slab()
	var loadout := _make_player(Vector3(0.0, 0.0, 6.0), Vector3(0.0, 0.0, -1.0))
	var near := _make_dummy(Vector3(0.0, 0.0, 3.0))
	var far := _make_dummy(Vector3(0.0, 0.0, -4.0))
	await physics_frames(SETTLE_FRAMES)
	var near_hp := near.health.hp
	var far_hp := far.health.hp
	check(loadout.gun.try_fire(), "the gun fires")
	check(near.health.hp < near_hp, "the first enemy is hit")
	check(far.health.hp < far_hp, "the round pierces to the second, across the slab")
	check_eq(slab.hits_taken(), 0, "the slab between them is left alone")
	Tuning.remove_modifiers(TUNING_SOURCE)
	return true


func test_wall_covers_the_slab() -> bool:
	var slab := _make_slab()
	var loadout := _make_player(Vector3(0.0, 0.0, 6.0), Vector3(0.0, 0.0, -1.0))
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.0, 3.0, 0.5)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(0.0, 1.5, 3.0)
	add_node(wall)
	await physics_frames(SETTLE_FRAMES)
	check(loadout.gun.try_fire(), "the gun fires")
	check_eq(slab.hits_taken(), 0, "a wall in between stops the bullet")
	return true


func test_stepping_into_the_hole_is_reported() -> bool:
	var slab := _make_slab()
	var seen := Listener.new(slab)
	_make_player(Vector3(0.0, 0.0, 4.0), Vector3(0.0, 0.0, -1.0))
	await physics_frames(SETTLE_FRAMES)
	# Walking across a whole slab: free, and nothing is reported.
	_body.walk = Vector3(0.0, 0.0, -6.0)
	await physics_frames(90)
	check(_body.global_position.z < -3.0, "a whole slab is walked over, the body is at z = %.2f" % _body.global_position.z)
	check_eq(seen.entered, 0, "a whole slab reports nobody")

	for i in 3:
		slab.hurtbox.take_hit(_bullet())
	check_eq(seen.broken, 1, "control: broken")
	check_eq(seen.entered, 0, "nobody is in the hole when it opens")
	# Standing at the edge of the cell is not standing in the hole.
	_body.walk = Vector3.ZERO
	_body.position = Vector3(0.9, 0.0, 0.0)
	await physics_frames(SETTLE_FRAMES)
	check_eq(seen.entered, 0, "0.9 m from the middle is beside the hole")
	_body.position = Vector3(0.5, 0.0, 0.0)
	await physics_frames(SETTLE_FRAMES)
	check_eq(seen.entered, 1, "0.5 m from the middle is in it")
	_body.position = Vector3(3.0, 0.0, 0.0)
	await physics_frames(SETTLE_FRAMES)
	_body.position = Vector3(0.0, 0.0, 0.0)
	await physics_frames(SETTLE_FRAMES)
	check_eq(seen.entered, 2, "every new step in is reported")
	return true


func test_hole_is_no_trap_for_enemies() -> bool:
	var slab := _make_slab()
	var seen := Listener.new(slab)
	for i in 3:
		slab.hurtbox.take_hit(_bullet())
	var goal := Node3D.new()
	goal.position = Vector3(0.0, 0.0, -8.0)
	add_node(goal)
	var raider := RAIDER_SCENE.instantiate() as Raider
	raider.setup(goal, null)
	raider.position = Vector3(0.0, 0.0, 6.0)
	add_node(raider)
	check(await _wait_until(func() -> bool: return raider.global_position.z < -3.0, 300), "an enemy runs across the hole")
	check_eq(seen.entered, 0, "and the hole reports nobody")
	check(is_instance_valid(raider) and not raider.health.is_dead(), "it is unharmed")
	return true


func _wait_until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frames(1)
	return condition.call()
