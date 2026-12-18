## An enemy held and thrown (rules §2.13-15, §8б; task 46 T4 - out of enemy.gd): it follows
## its holder, flies along the throw striking whom it meets, slams into a wall, falls
## into a pit, a hatch or a shaft, or is taken by the room's danger. Enemy holds it
## (_flight); grab, _fly, _land and _push stay the enemy's own (its kinds override them).
## No class_name: preload("res://enemies/enemy_flight.gd").
extends RefCounted

## §8яш.1 (task 64.10): the tags of an enemy flown into another (its own blow) and of
## the one it flew into; a wall's is Enemy.WALL_TAG.
const BUMP_TAG := &"bump"
const BUMPED_TAG := &"bumped"
const WALL_LOOK := preload("res://art/wall_slam_look.gd")
## The bosses' bodies (PsychosisLadder.is_boss_body's): the Trio, the Brigade's workers,
## the Host, the roof's core - by role, no class of theirs here (Enemy preloads this);
## for the wall's blow and the bump also tier 3's chief (no stun-lock at the walls, critic t71).
const BOSS_ROLES: Array[StringName] = [&"boss", &"brigade_worker", &"host", &"house_core", &"chief"]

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
## of the shaft) with `pushed` going into it at least `enemy/wall_slam_speed` times
## the knockback scale. A push that only grazes the wall slides along it. §8яш.1
## (task 64.10): no wall - another enemy flown into as fast (bump()).
func _check_wall_slam(pushed: Vector3) -> void:
	# §8яш.1: the bosses' bodies take no wall's blow (task 65.16: the Brigade's workers
	# struck into the machines took 35-44 on their bar, its crack and its number).
	if BOSS_ROLES.has(e.role):
		return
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
			_slam_into_wall(normal, collision.get_position())
			return
	bump(pushed, threshold)


## The wall's blow (§8яш.1, task 64.10: was 15 flat): `enemy/wall_slam_damage` at
## the threshold, `wall_slam_per_speed` more for each m/s of `speed` (into the wall)
## over it - counted at the creep's scale: the brute's 1.5 m/s threshold and its m/s
## over it each four - `wall_slam_max` at most.
func slam_amount(speed: float) -> float:
	var scale := e._knockback_scale()
	var over := speed / scale - e.tune(&"enemy/wall_slam_speed") if scale > 0.0 else 0.0
	return minf(e.tune(&"enemy/wall_slam_damage") + e.tune(&"enemy/wall_slam_per_speed") * maxf(over, 0.0), e.tune(&"enemy/wall_slam_max"))


## The wall's blow by the speed into it (slam_amount) and `enemy/wall_slam_stun`,
## then Events.wall_slammed. The wall takes the push into it; along it the body
## still slides. The blow is of the kind and the source of the push: the player's
## damage, scaled like every blow of theirs, when they sent the body flying.
func _slam_into_wall(normal: Vector3, at: Vector3 = Vector3.INF) -> void:
	e._slam_spent = true
	var speed := -e._knockback.dot(normal)
	e._knockback -= normal * minf(e._knockback.dot(normal), 0.0)
	if at == Vector3.INF:
		at = e.global_position - normal * e.body_radius
	WALL_LOOK.crack(e, at, normal)
	_blow(e, slam_amount(speed), -normal, Enemy.WALL_TAG)


## §8яш.1 (task 64.10, the author: «враг, отброшенный во врага» - both hit): flown at
## `threshold` or faster (its push against the other's) into the bodies of others,
## the enemy and each of them take the wall's blow by that speed and its stun, once a
## push; the ones it hit are not pushed on (no chain). Not into a boss (the Trio, the
## Brigade, the Host, the core) nor out of one - no new harm of theirs - and not into
## what no push moves (the fused, the antennas: their own rules, §8яа.8, §8яс).
func bump(pushed: Vector3, threshold: float) -> bool:
	if BOSS_ROLES.has(e.role):
		return false
	var struck: Array[Enemy] = []
	var speeds: Array[float] = []
	for node in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var other := node as Enemy
		if other == null or other == e or not _bumpable(other):
			continue
		var to := Enemy.flat(other.global_position - e.global_position)
		if to.length() < 0.001 or to.length() > e.body_radius + other.body_radius + Enemy.THROW_HIT_MARGIN:
			continue
		var speed := (pushed - other.knockback_velocity()).dot(to.normalized())
		if speed >= threshold:
			struck.append(other)
			speeds.append(speed)
	if struck.is_empty():
		return false
	e._slam_spent = true
	var fastest := speeds.max() as float
	var first := struck[speeds.find(fastest)]
	WALL_LOOK.dust((e.global_position + first.global_position) * 0.5, e)
	# §8в.14: an elite's shield breaks under a body knocked into it - now, before the
	# blow may kill the flier (the shield looks for it in its own tick, maybe the next).
	for other in struck:
		var shield := other.guard_of(EliteShield) as EliteShield
		if shield != null and shield.is_intact() and pushed.length() >= Guards.tuned(&"elite/shield_break_speed"):
			shield.break_now(Guards.CAUSE_KNOCKED)
	# The blows at the physics frame's end: what reads a body knocked into it in its own
	# tick (a Brigade's worker, «Чапаев») still finds the flier alive and flying.
	_blow.call_deferred(e, slam_amount(fastest), Enemy.flat(e.global_position - first.global_position).normalized(), BUMP_TAG)
	for index in struck.size():
		_blow.call_deferred(struck[index], slam_amount(speeds[index]), Enemy.flat(struck[index].global_position - e.global_position).normalized(), BUMPED_TAG)
	return true


func _bumpable(other: Enemy) -> bool:
	return other.health != null and not other.health.is_dead() and other._blocks() \
		and other._knockback_scale() > 0.0 and not BOSS_ROLES.has(other.role)


## A slam's blow on `body`: `amount` of the push's kind and source (`e`'s), its
## stun, its number, Events.wall_slammed (its sound, its hit-stop, the record).
func _blow(target: Variant, amount: float, direction: Vector3, tag: StringName) -> void:
	# Untyped: a deferred blow's body may be freed by then (a freed one cannot pass a typed argument).
	if not is_instance_valid(target) or not is_instance_valid(e) or target is not Enemy:
		return
	var body: Enemy = target
	if body.health == null or body.health.is_dead() or not body.is_inside_tree():
		return
	# The night bot's seed 48: who pushed may be gone (dead, a kamikaze blown) -
	# the blow is the wall's still, of no one.
	var source: Node = e._push_source if is_instance_valid(e._push_source) else null
	var hit: HitInfo
	if Enemy.PLAYER_KINDS.has(e._push_kind):
		hit = PlayerDamage.hit(amount, e._push_kind, source, direction, 0.0, tag)
	else:
		hit = HitInfo.make(amount, e._push_kind, source, direction, 0.0, tag)
	var at := body.global_position
	body.hurtbox.take_hit(hit)
	if not body.health.is_dead():
		body.stun(body.tune(&"enemy/wall_slam_stun"))
	WALL_LOOK.number(body, at, hit.amount)
	Events.wall_slammed.emit(body, hit)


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


## A push carries the body over the edge of the shaft (a hatch, a drop) and into a hazard:
## `shaft/min_speed` or harder. Task 79.5 (the author on task-78: «я минибосса столкнул в
## шахту - так работать тоже не должно»): never a boss's body or the chief's (BOSS_ROLES) -
## at the edge they stand against its rail; the blow that pushed them hurts as ever.
func flung() -> bool:
	return e._knockback.length() >= e.tune(&"shaft/min_speed") and not BOSS_ROLES.has(e.role)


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
