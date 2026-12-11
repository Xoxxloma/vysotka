## An enemy held and thrown (rules §2.13-15, §8б; task 46 T4 - out of enemy.gd): it follows
## its holder, flies along the throw striking whom it meets, slams into a wall, falls
## into a pit, a hatch or a shaft, or is taken by the room's danger. Enemy holds it
## (_flight); grab, _fly, _land and _push stay the enemy's own (its kinds override them).
## No class_name: preload("res://enemies/enemy_flight.gd").
extends RefCounted

var e: Enemy


func _init(host: Enemy) -> void:
	e = host


## The enemy flies along `direction` for `throw/distance` at `throw/speed`, or
## to a wall. It passes through other enemies and strikes each once; one that
## stops_thrown() ends the flight. Over the lift shaft it falls. At the end it
## takes `throw/damage` and lies stunned for `throw/knockdown`.
func throw_along(direction: Vector3) -> void:
	if e.health == null or e.health.is_dead() or e._spawn_left > 0.0:
		return
	var along := Enemy.flat(direction)
	e._thrower = e.target
	if is_instance_valid(e._holder) and e._holder.has_method(&"attacker"):
		e._thrower = e._holder.call(&"attacker")
	e._holder = null
	e._thrown = true
	e._throw_direction = along.normalized() if along.length_squared() > 0.0001 else e.facing
	e._throw_left = e.tune(&"throw/distance")
	e._throw_struck.clear()
	e._last_kind = HitInfo.KIND_THROW
	e._last_source = e._thrower
	e._stun_left = 0.0
	e._knockback = Vector3.ZERO
	e._interrupt()
	e.stop()
	# In the air nothing but a wall stops it.
	e.collision_layer = 0
	e.collision_mask = Layers.WORLD
	e.face(e._throw_direction)


## Held: the enemy hangs in front of the holder, never inside a wall.
func _follow_holder() -> void:
	if not is_instance_valid(e._holder):
		e.release()
		return
	var forward := Enemy.flat(-e._holder.global_basis.z)
	forward = forward.normalized() if forward.length_squared() > 0.0001 else e.facing
	var from := Enemy.flat(e._holder.global_position)
	var reach := Enemy.HOLD_DISTANCE
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(from.x, Enemy.EYE_HEIGHT, from.z),
		Vector3(from.x, Enemy.EYE_HEIGHT, from.z) + forward * (Enemy.HOLD_DISTANCE + e.body_radius),
		Layers.WORLD | Layers.RAIL
	)
	var wall := e.get_world_3d().direct_space_state.intersect_ray(query)
	var wall_point: Variant = wall.get("position")
	if wall_point is Vector3:
		var hit_at: Vector3 = wall_point
		reach = clampf(Enemy.flat_distance(hit_at, from) - e.body_radius, 0.0, Enemy.HOLD_DISTANCE)
	e.global_position = from + forward * reach
	e.velocity = Vector3.ZERO
	e.face(forward)


## Damages every enemy the flight passes through, once. True: one of them stopped the flight.
func _strike_on_the_way() -> bool:
	var stopped := false
	for node: Node in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		if node == e or node is not Enemy:
			continue
		var other: Enemy = node
		if e._throw_struck.has(other.get_instance_id()) or not other._blocks():
			continue
		if Enemy.flat_distance(other.global_position, e.global_position) > e.body_radius + other.body_radius + Enemy.THROW_HIT_MARGIN:
			continue
		e._throw_struck[other.get_instance_id()] = true
		other.hurtbox.take_hit(PlayerDamage.hit(
			e.tune(&"throw/damage"), HitInfo.KIND_THROW, e._thrower, e._throw_direction, e.tune(&"throw/hit_knockback")
		))
		Events.throw_hit.emit(other, e)
		if other.stops_thrown():
			stopped = true
		elif not other.health.is_dead():
			# Knocked off its feet: it lies as the thrown one does (§2.10, §2.11).
			other.stun(e.tune(&"throw/hit_knockdown"))
	return stopped


## Rules §2.15: knocked into a wall or an obstacle (a `world` body; not the edge
## of the shaft, not a body) with `pushed` going into it at least
## `enemy/wall_slam_speed` times the knockback scale. A push that only grazes the
## wall slides along it.
func _check_wall_slam(pushed: Vector3) -> void:
	var threshold := e.tune(&"enemy/wall_slam_speed") * e._knockback_scale()
	if threshold <= 0.0 or pushed.length() < threshold or e.health == null or e.health.is_dead():
		return
	for index in e.get_slide_collision_count():
		var collision := e.get_slide_collision(index)
		var wall := collision.get_collider() as CollisionObject3D
		if wall == null or wall.collision_layer & Layers.WORLD == 0:
			continue
		var normal := Enemy.flat(collision.get_normal())
		if normal.length_squared() < 0.25:
			continue
		normal = normal.normalized()
		if -pushed.dot(normal) >= threshold:
			# Task 5 (rules §2а.6): the wall's blow is a bearing thing's only; a
			# cover or a small thing knocked into breaks instead, no slam.
			if Breakables.throw_ends_at(e, wall, Breakable.CAUSE_KNOCK) != &"":
				return
			_slam_into_wall(normal)
			return


## The wall's blow: `enemy/wall_slam_damage` and `enemy/wall_slam_stun`, then
## Events.wall_slammed. The wall takes the push into it; along it the body still
## slides. The blow is of the kind and the source of the push: the player's
## damage, scaled like every blow of theirs, when they sent the body flying.
func _slam_into_wall(normal: Vector3) -> void:
	e._slam_spent = true
	e._knockback -= normal * minf(e._knockback.dot(normal), 0.0)
	var amount := e.tune(&"enemy/wall_slam_damage")
	# The night bot's seed 48: who pushed may be gone (dead, a kamikaze blown) -
	# the blow is the wall's still, of no one.
	var source: Node = e._push_source if is_instance_valid(e._push_source) else null
	var hit: HitInfo
	if Enemy.PLAYER_KINDS.has(e._push_kind):
		hit = PlayerDamage.hit(amount, e._push_kind, source, -normal, 0.0, Enemy.WALL_TAG)
	else:
		hit = HitInfo.make(amount, e._push_kind, source, -normal, 0.0, Enemy.WALL_TAG)
	e.hurtbox.take_hit(hit)
	if not e.health.is_dead():
		e.stun(e.tune(&"enemy/wall_slam_stun"))
	Events.wall_slammed.emit(e, hit)


## Over the gallery's edge or a pit of it (rules §2.17): the one hazard that
## takes the brute too.
func _over_drop() -> bool:
	if not is_instance_valid(e._arena):
		e._arena = e.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP)
	var arena := e._arena as Arena
	return arena != null and arena.drop_at(e.global_position)


## Over a chute hatch of the room: the brute is too heavy for any of the
## surroundings (rules §2.17).
func _over_hatch() -> bool:
	if e.stops_thrown():
		return false
	if not is_instance_valid(e._arena):
		e._arena = e.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP)
	return EnvTargets.hatch_at(e._arena as Arena, e.global_position)


## Ends a throw or a push where the enemy is, with no landing (a hazard of the
## room took it, rules §2.17: what the hazard does comes instead).
func end_flight() -> void:
	if e._thrown:
		e._thrown = false
		e._throw_left = 0.0
		e._restore_body()
	e._knockback = Vector3.ZERO


## A hazard of the room the enemy touches takes it (rules §2.17): true when one did.
func _env_take() -> bool:
	for target in EnvTargets.targets(e):
		if target.is_ready() and target.touches(e) and target.take(e, e._last_kind, e._last_source):
			return true
	return false


func _over_shaft() -> bool:
	if not is_instance_valid(e._arena):
		e._arena = e.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP)
	var arena := e._arena as Arena
	return arena != null and arena.shaft_at(e.global_position)


## Down the lift shaft (or a chute hatch, `tag` of it): a lethal hit of the
## kind that sent the enemy flying.
func _fall(tag: StringName = Enemy.SHAFT_TAG, what: StringName = &"") -> void:
	if e._fallen or e.health.is_dead():
		return
	e._fallen = true
	e._thrown = false
	Events.enemy_fell.emit(e, e.global_position)
	# A hazard of the room took it (a hatch, the gallery's drop): not the shaft.
	if what != &"":
		Events.env_took.emit(e, what)
	var hit := HitInfo.make(e.health.hp + e.health.max_hp, e._last_kind, e._last_source, Vector3.ZERO, 0.0, tag)
	hit.true_damage = true
	e.health.invulnerable = false
	e.health.apply_hit(hit)
	e._fallen = false
