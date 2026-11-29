extends TestCase

const DUMMY_SCENE := preload("res://enemies/dummy.tscn")

const SETTLE_FRAMES := 3
## Longer than the dummy/respawn_sec default (1.5).
const RESPAWN_WAIT := 1.7


func _make_dummy(at: Vector3, respawn: bool) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = respawn
	dummy.position = at
	add_node(dummy)
	return dummy


func test_dummy_follows_enemy_contract() -> bool:
	var dummy := _make_dummy(Vector3.ZERO, false)
	await physics_frames(SETTLE_FRAMES)
	check(dummy.is_in_group(&"enemies"), "in group `enemies`")
	check_eq(dummy.collision_layer, Layers.ENEMY_BODY, "body layer")
	check_eq(
		dummy.collision_mask,
		Layers.WORLD | Layers.PLAYER_BODY | Layers.ENEMY_BODY | Layers.RAIL,
		"body mask"
	)
	check(dummy.get_node_or_null(^"Health") is Health, "child Health")
	check(dummy.get_node_or_null(^"Hurtbox") is Hurtbox, "child Hurtbox")
	check_eq(dummy.hurtbox.collision_layer, Layers.ENEMY_HURTBOX, "hurtbox layer")
	check_eq(dummy.hurtbox.collision_mask, 0, "hurtbox scans nothing")
	check(dummy.hurtbox.health == dummy.health, "hurtbox points at the dummy's Health")
	check_near(dummy.health.hp, 60.0, "starts with dummy/hp")
	check(dummy.has_method(&"apply_knockback"), "has apply_knockback()")
	return true


func test_hit_reports_to_events_and_pushes_back() -> bool:
	var dummy := _make_dummy(Vector3.ZERO, false)
	await physics_frames(SETTLE_FRAMES)
	var hits: Array[Node3D] = []
	var on_hit := func(enemy: Node3D, _hit: HitInfo) -> void: hits.append(enemy)
	Events.enemy_hit.connect(on_hit)

	var hit := HitInfo.make(3.0, HitInfo.KIND_THROW, null, Vector3.RIGHT, 6.0)
	check(dummy.hurtbox.take_hit(hit), "hit applied through the hurtbox")
	check_eq(hits, [dummy] as Array[Node3D], "Events.enemy_hit carries the enemy")
	check_near(dummy.health.hp, 57.0, "hp reduced")
	check_eq((dummy.get_node(^"HpLabel") as Label3D).text, "57/60", "label shows hp")
	check(dummy.knockback_velocity().is_equal_approx(Vector3(6.0, 0.0, 0.0)), "knockback = direction * knockback")
	await physics_frames(SETTLE_FRAMES)
	check(dummy.global_position.x > 0.1, "the dummy was pushed along the hit direction")
	check_near(dummy.global_position.y, 0.0, "stays on the floor plane")
	Events.enemy_hit.disconnect(on_hit)
	return true


func test_knockback_fades_out() -> bool:
	var dummy := _make_dummy(Vector3.ZERO, false)
	await physics_frames(SETTLE_FRAMES)
	dummy.apply_knockback(Vector3(6.0, 4.0, 0.0))
	check_near(dummy.knockback_velocity().y, 0.0, "knockback is flattened to XZ")
	await physics_frames(SETTLE_FRAMES)
	var early := dummy.knockback_velocity().length()
	check(early > 0.0 and early < 6.0, "knockback is fading, got %s" % early)
	await seconds(0.5)
	check_near(dummy.knockback_velocity().length(), 0.0, "knockback is gone after 0.5 s")
	var rest := dummy.global_position
	# 6 m/s fading at 30 m/s^2 travels about 0.6 m.
	check(rest.x > 0.4 and rest.x < 0.8, "travelled about 0.6 m, got %s" % rest.x)
	await physics_frames(10)
	check(dummy.global_position.is_equal_approx(rest), "the dummy stopped")
	return true


func test_dummy_dies_once_and_respawns_in_place() -> bool:
	var spawn := Vector3(2.0, 0.0, -3.0)
	var dummy := _make_dummy(spawn, true)
	await physics_frames(SETTLE_FRAMES)
	var deaths: Array[Node3D] = []
	var on_died := func(enemy: Node3D, _hit: HitInfo) -> void: deaths.append(enemy)
	Events.enemy_died.connect(on_died)

	var lethal := HitInfo.make(99.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 6.0)
	check(dummy.hurtbox.take_hit(lethal), "lethal hit applied")
	check(not dummy.hurtbox.take_hit(lethal), "a dead dummy takes no more hits")
	check_eq(deaths, [dummy] as Array[Node3D], "Events.enemy_died emitted exactly once")
	check(dummy.health.is_dead(), "dead")
	check(not dummy.visible, "hidden while dead")
	check_eq(dummy.hurtbox.collision_layer, 0, "dead dummy does not stop attacks")
	check_eq(dummy.collision_layer, 0, "dead dummy does not block movement")

	await seconds(1.0)
	check(dummy.health.is_dead(), "still dead before dummy/respawn_sec")
	await seconds(RESPAWN_WAIT - 1.0)
	check(is_instance_valid(dummy), "the dummy was not freed")
	check(not dummy.health.is_dead(), "alive again")
	check_near(dummy.health.hp, 60.0, "full hp after respawn")
	check(dummy.visible, "visible again")
	check_eq(dummy.hurtbox.collision_layer, Layers.ENEMY_HURTBOX, "hurtbox is back on its layer")
	check_eq(dummy.collision_layer, Layers.ENEMY_BODY, "body is back on its layer")
	check(dummy.global_position.is_equal_approx(spawn), "respawned at the spawn point")
	check_eq(deaths.size(), 1, "respawn emits no extra death")

	check(dummy.hurtbox.take_hit(lethal), "the respawned dummy can be killed again")
	check_eq(deaths.size(), 2, "second life, second death")
	Events.enemy_died.disconnect(on_died)
	return true


func test_dummy_without_respawn_is_removed() -> bool:
	var dummy := _make_dummy(Vector3.ZERO, false)
	await physics_frames(SETTLE_FRAMES)
	var deaths := [0]
	var on_died := func(_enemy: Node3D, _hit: HitInfo) -> void: deaths[0] += 1
	Events.enemy_died.connect(on_died)
	dummy.hurtbox.take_hit(HitInfo.make(99.0, HitInfo.KIND_THROW))
	await frames(2)
	check_eq(deaths[0], 1, "Events.enemy_died emitted once")
	check(not is_instance_valid(dummy), "default death removes the enemy")
	Events.enemy_died.disconnect(on_died)
	return true
