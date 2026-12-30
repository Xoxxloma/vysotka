## An enemy knocked back (rules §2.14-15, §2.17, §8яш.1): the push on it and whose it is, its slam into a wall or
## into another enemy, its fall into a pit, a hatch or a shaft, the room's danger taking it. A part of the enemy
## (docs/engineering.md §14 П1): it sees its body as an Actor; what an enemy has beyond that - its knobs, its push's
## scale, its guards, the others a flier may hit - comes through the Callables its host gives it.
## No class_name: preload("res://enemies/enemy_flight.gd").
extends RefCounted

## The tag of the blow of a wall an enemy was knocked into (rules §2.15); §8яш.1: those of an enemy flown into
## another (its own blow) and of the one it flew into.
const WALL_TAG := &"wall"
const BUMP_TAG := &"bump"
const BUMPED_TAG := &"bumped"
## Kinds of the player's blows: a wall slam they cause is the player's damage too.
const PLAYER_KINDS: Array[StringName] = [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM]
## A flung enemy strikes those whose body comes this close to its own (bump, «Чапаев»).
const THROW_HIT_MARGIN := 0.25
const WALL_LOOK := preload("res://art/wall_slam_look.gd")

## The push on it now, m/s, flat; fades by its host's friction (fade()).
var _velocity: Vector3 = Vector3.ZERO
## The push has already slammed it into a wall or a body: one slam a push.
var _spent: bool = false
## The velocity is a pull's that strikes nobody (pull()): whom it comes at feels no push.
var _strikes_none: bool = false
## §8яа.8а: the last push the hero's strong strike's (knocked()).
var _by_strike: bool = false
## The kind and the source of the hit that pushed it last: its wall slam is theirs.
var _kind: StringName = HitInfo.KIND_AREA
var _source: Node
## What it makes the slam harder by (HitInfo.slam).
var _slam: float = 1.0
var _fallen: bool = false

var _body: Actor
## The knob `key` of an enemy as it reads it (its elite's and its copy's share in it): func(body: Actor, key) -> float.
var _knob: Callable
## The scale of a plain push on its body: func() -> float.
var _push_scale: Callable
## The guard of a script on an enemy (an elite's shield), null when none: func(body: Actor, script: Script) -> Node.
var _guard: Callable
## The other enemies it may fly into - in the way, moved by a push: func() -> Array[Actor].
var _bumpable: Callable


func _init(body: Actor, knob: Callable, push_scale: Callable, guard: Callable, bumpable: Callable) -> void:
	_body = body
	_knob = knob
	_push_scale = push_scale
	_guard = guard
	_bumpable = bumpable


## What carries it now, a push or a pull.
func velocity() -> Vector3:
	return _velocity


## What it comes at others with: the same, but none of a pull that strikes nobody.
func ramming() -> Vector3:
	return Vector3.ZERO if _strikes_none else _velocity


## `push` (m/s, flat, scaled) on top of the push it has: it may slam it into a wall again (rules §2.15).
func add(push: Vector3) -> void:
	_velocity += push
	_spent = false
	_strikes_none = false


## §8яб.2: drawn at `drawn` this tick - its push set to it; no wall's blow of a pull, no strike's push.
## `strikes_none`: it hurts, stuns and breaks nothing it comes at either (ramming()); a pit takes it as ever.
func pull(drawn: Vector3, strikes_none: bool = false) -> void:
	_velocity = drawn
	_strikes_none = strikes_none
	_spent = true
	_by_strike = false


## Ends a push where the enemy is, with no landing (a hazard of the room took it, rules §2.17: what the hazard
## does comes instead).
func clear() -> void:
	_velocity = Vector3.ZERO


## The push slows by `step` m/s.
func fade(step: float) -> void:
	_velocity = _velocity.move_toward(Vector3.ZERO, step)


## Whose the push is: `kind` and `source` of the hit, the strong strike's or not (§8яа.8а); its slam ×`slam`.
func blame(kind: StringName, source: Node, by_strike: bool, slam: float = 1.0) -> void:
	_kind = kind
	_source = source
	_by_strike = by_strike
	_slam = slam


## A push of no strike (§8яа.8а: no «отброшен»).
func unstrike() -> void:
	_by_strike = false


## Who sent it flying with the last push that had a knockback; null when nobody did (or is gone).
func pusher() -> Node:
	return _source if is_instance_valid(_source) else null


## §8яа.8, §8яа.8а: «отброшен» - flying from the hero's strong strike faster than a wall's blow takes
## (`enemy/wall_slam_speed` times its push scale, §2.15).
func knocked() -> bool:
	return _by_strike and _velocity.length() >= _tuned(&"enemy/wall_slam_speed") * _push_scale.call()


## §2.15: knocked into a wall or an obstacle (a `world` body; not the edge of the shaft) with `pushed` going
## into it at least `enemy/wall_slam_speed` times the knockback scale. A push that only grazes the wall slides
## along it. §8яш.1: no wall - another enemy flown into as fast (bump()). Once a push.
func check_slam(pushed: Vector3) -> void:
	# §8яш.1: the bosses' bodies take no wall's blow (the Brigade's workers would take it from every
	# machine they are struck into), nor tier 3's chief (Traits.STANDS_FIRM).
	if _spent or _body.has_trait(Traits.STANDS_FIRM):
		return
	var threshold: float = _tuned(&"enemy/wall_slam_speed") * _push_scale.call()
	if threshold <= 0.0 or pushed.length() < threshold or _body.health == null or _body.health.is_dead():
		return
	for index in _body.get_slide_collision_count():
		var collision := _body.get_slide_collision(index)
		var wall := collision.get_collider() as CollisionObject3D
		if wall == null or wall.collision_layer & Layers.WORLD == 0:
			continue
		var normal := Flat.of(collision.get_normal())
		if normal.length_squared() < 0.25:
			continue
		normal = normal.normalized()
		if -pushed.dot(normal) >= threshold:
			# §2а.6: the wall's blow is a bearing thing's only; a cover or a small thing knocked
			# into breaks instead, no slam.
			if Breakables.throw_ends_at(_body, wall, Breakable.CAUSE_KNOCK) != &"":
				return
			slam_into_wall(normal, collision.get_position())
			return
	bump(pushed, threshold)


## The wall's blow (§8яш.1): `enemy/wall_slam_damage` at the threshold, `wall_slam_per_speed` more for each m/s
## of `speed` into the wall over it - counted at the creep's scale (the brute's threshold and its m/s over it
## each four) - `wall_slam_max` at most, then ×what the push's blow says (blame) and, of the player's push, ×his own scale.
func slam_amount(speed: float) -> float:
	var scale: float = _push_scale.call()
	var over := speed / scale - _tuned(&"enemy/wall_slam_speed") if scale > 0.0 else 0.0
	return minf(_tuned(&"enemy/wall_slam_damage") + _tuned(&"enemy/wall_slam_per_speed") * maxf(over, 0.0), _tuned(&"enemy/wall_slam_max")) * _slam \
		* (PlayerDamage.slam_scale() if PLAYER_KINDS.has(_kind) else 1.0)


## The wall's blow by the speed into it (slam_amount) and `enemy/wall_slam_stun`,
## then Events.wall_slammed. The wall takes the push into it; along it the body
## still slides. The blow is of the kind and the source of the push: the player's
## damage, scaled like every blow of theirs, when they sent the body flying.
func slam_into_wall(normal: Vector3, at: Vector3 = Vector3.INF) -> void:
	_spent = true
	var speed := -_velocity.dot(normal)
	_velocity -= normal * minf(_velocity.dot(normal), 0.0)
	if at == Vector3.INF:
		at = _body.global_position - normal * _body.body_radius
	WALL_LOOK.crack(_body, at, normal)
	_blow(_body, slam_amount(speed), -normal, WALL_TAG)


## §8яш.1: flown at `threshold` or faster (its push against the other's) into the bodies of others, the enemy
## and each of them take the wall's blow by that speed and its stun, once a push; the ones it hit are not pushed
## on (no chain). Not into or out of a boss's body, and not into what no push moves (the fused, the antennas:
## their own rules, §8яа.8, §8яс).
func bump(pushed: Vector3, threshold: float) -> bool:
	if _body.has_trait(Traits.STANDS_FIRM):
		return false
	var struck: Array[Actor] = []
	var speeds: Array[float] = []
	var others: Array[Actor] = _bumpable.call()
	for other in others:
		if other.has_trait(Traits.STANDS_FIRM):
			continue
		var to := Flat.of(other.global_position - _body.global_position)
		if to.length() < 0.001 or to.length() > _body.body_radius + other.body_radius + THROW_HIT_MARGIN:
			continue
		var speed := (pushed - other.knockback_velocity()).dot(to.normalized())
		if speed >= threshold:
			struck.append(other)
			speeds.append(speed)
	if struck.is_empty():
		return false
	_spent = true
	var fastest := speeds.max() as float
	var first := struck[speeds.find(fastest)]
	WALL_LOOK.dust((_body.global_position + first.global_position) * 0.5, _body)
	# §8в.14: an elite's shield breaks under a body knocked into it - now, before the
	# blow may kill the flier (the shield looks for it in its own tick, maybe the next).
	for other in struck:
		var shield := _guard.call(other, EliteShield) as EliteShield
		if shield != null and shield.is_intact() and pushed.length() >= Guards.tuned(&"elite/shield_break_speed"):
			shield.break_now(Guards.CAUSE_KNOCKED)
	# The blows at the physics frame's end: what reads a body knocked into it in its own
	# tick (a Brigade's worker, «Чапаев») still finds the flier alive and flying.
	_blow.call_deferred(_body, slam_amount(fastest), Flat.of(_body.global_position - first.global_position).normalized(), BUMP_TAG)
	for index in struck.size():
		_blow.call_deferred(struck[index], slam_amount(speeds[index]), Flat.of(struck[index].global_position - _body.global_position).normalized(), BUMPED_TAG)
	return true


## A slam's blow on `target`: `amount` of the push's kind and source, its stun, its number, Events.wall_slammed
## (its sound, its hit-stop, the record).
func _blow(target: Variant, amount: float, direction: Vector3, tag: StringName) -> void:
	# Untyped: a deferred blow's body may be freed by then (a freed one cannot pass a typed argument).
	if not is_instance_valid(target) or not is_instance_valid(_body) or target is not Actor:
		return
	var body: Actor = target
	if body.health == null or body.health.is_dead() or not body.is_inside_tree():
		return
	# Who pushed may be gone (dead, a kamikaze blown): the blow is the wall's still, of no one.
	var source: Node = pusher()
	var hit: HitInfo
	if PLAYER_KINDS.has(_kind):
		hit = PlayerDamage.hit(amount, _kind, source, direction, 0.0, tag)
	else:
		hit = HitInfo.make(amount, _kind, source, direction, 0.0, tag)
	var at := body.global_position
	body.hurtbox.take_hit(hit)
	if not body.health.is_dead():
		var stun: float = _knob.call(body, &"enemy/wall_slam_stun")
		body.stun(stun)
	WALL_LOOK.number(body, at, hit.amount)
	Events.wall_slammed.emit(body, hit)


## Over the gallery's edge or a pit of it in `arena` (rules §2.17): the one hazard that takes the brute too.
func over_drop(arena: Arena) -> bool:
	return arena != null and arena.drop_at(_body.global_position)


## Over a chute hatch of `arena`: the brute is too heavy for any of the surroundings (rules §2.17).
func over_hatch(arena: Arena) -> bool:
	if _body.stops_thrown():
		return false
	return EnvTargets.hatch_at(arena, _body.global_position)


func over_shaft(arena: Arena) -> bool:
	return arena != null and arena.shaft_at(_body.global_position)


## A hazard of the room the enemy touches takes it (rules §2.17), blamed on `kind` and `source` (the player's last
## hit; untyped: it may be freed by now, and a freed one cannot pass a typed argument): true when one did.
func env_take(kind: StringName, source: Variant) -> bool:
	var by := _live(source)
	for target in EnvTargets.targets(_body):
		if target.is_ready() and target.touches(_body) and target.take(_body, kind, by):
			return true
	return false


## A push carries the body over the edge of the shaft (a hatch, a drop) and into a hazard: `shaft/min_speed`
## or harder. Never one that stands firm (Traits.STANDS_FIRM: a boss's body, the chief): at the edge it stands
## against its rail; the blow that pushed it hurts as ever.
func flung() -> bool:
	return _velocity.length() >= _tuned(&"shaft/min_speed") and not _body.has_trait(Traits.STANDS_FIRM)


## Down the lift shaft (or a chute hatch, `tag` of it): a lethal hit of `kind` and `source`, those that sent the
## enemy flying (untyped as env_take's); `what` the room's hazard that took it (&"": the shaft).
func fall(kind: StringName, source: Variant, tag: StringName = HitInfo.TAG_SHAFT, what: StringName = &"") -> void:
	if _fallen or _body.health.is_dead():
		return
	_fallen = true
	Events.enemy_fell.emit(_body, _body.global_position)
	# A hazard of the room took it (a hatch, the gallery's drop): not the shaft.
	if what != &"":
		Events.env_took.emit(_body, what)
	var hit := HitInfo.make(_body.health.hp + _body.health.max_hp, kind, _live(source), Vector3.ZERO, 0.0, tag)
	hit.true_damage = true
	_body.health.invulnerable = false
	_body.health.apply_hit(hit)
	_fallen = false


func _tuned(key: StringName) -> float:
	return _knob.call(_body, key)


## `source` typed for a typed argument: a freed one (the player's last hit may be gone) is none.
static func _live(source: Variant) -> Node:
	return (source as Node) if is_instance_valid(source) else null
