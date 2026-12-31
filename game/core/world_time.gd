## The world's own clock (§8яо.2, «Четвёртое измерение»): everything round the hero slowed, the hero, his blows
## and his shots as ever. Not Engine.time_scale - the hero's side would have to run x20 against it: each ticking
## thing of the world takes its step here at the source of its delta (delta() once a tick, of() for a speed).
## The rules only: the slow's state is the scene's WorldClock (П2); with none the world runs as ever.
class_name WorldTime
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## The chamber's level 1; its other levels in drum/module_levels.gd.
	&"slowtime/sec": 1.0,
	&"slowtime/slow": 0.8,
	## With a boss in the room the whole slow lasts this share of `slowtime/sec`.
	&"slowtime/boss_share": 0.5,
}
## The world's loose bodies falling of themselves (the kamikaze's wreck): their
## piles slowed by the shot's node (drum/slowtime.gd) - their speeds, gravity and
## timers. What the hero throws flies as ever (his deed).
const BODIES := &"world_bodies"


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The world slowed from now by `owner` (the effect's node, drum/slowtime.gd; freed or end() - x1 again).
## With a boss in its tree the whole slow is `slowtime/boss_share` of it - a share, so the chamber's level
## and overclock halve too - and the world, her retinue, the grey and the muffle all end with her.
static func begin(owner: Node) -> void:
	var seconds := maxf(tuned(&"slowtime/sec"), 0.0)
	var boss_seconds := seconds * clampf(tuned(&"slowtime/boss_share"), 0.0, 1.0)
	if owner != null and owner.is_inside_tree() and boss_in(owner.get_tree()):
		seconds = boss_seconds
	var clock := WorldClock.current()
	if clock != null:
		clock.begin(owner, seconds, boss_seconds)


## A live boss (Traits.SLOWTIME_BOSS: the Trio, the Brigade and its workers, the house's core; their tenants,
## phantoms and the rest as any enemy) among `tree`'s enemies now.
static func boss_in(tree: SceneTree) -> bool:
	if tree == null:
		return false
	for node in tree.get_nodes_in_group(Groups.ENEMIES):
		if not is_instance_valid(node) or node.is_queued_for_deletion() or not _slowed_as_boss(node):
			continue
		var health := (node as Actor).health
		if health != null and health.is_dead():
			continue
		return true
	return false


static func end() -> void:
	var clock := WorldClock.current()
	if clock != null:
		clock.end()


## The owner's tick, in the hero's own time (never slowed).
static func tick(real_delta: float) -> void:
	var clock := WorldClock.current()
	if clock != null and clock.tick(real_delta):
		Events.sfx.emit(&"slowtime_end", Vector3.INF)


static func active() -> bool:
	var clock := WorldClock.current()
	return clock != null and clock.active()


## Seconds of the world's slow left (0 - none).
static func left() -> float:
	var clock := WorldClock.current()
	return clock.left() if clock != null else 0.0


## The share of its speed the world runs at now (1 - as ever).
static func world_scale() -> float:
	return clampf(1.0 - tuned(&"slowtime/slow"), 0.0, 1.0) if active() else 1.0


## The share of its speed `node` runs at now: the hero x1; a boss slowed its
## first `slowtime/boss_share` of it; the rest of the world `world_scale()`; times its
## place's slow (slow_here).
static func of(node: Object) -> float:
	if node == null or not is_instance_valid(node):
		return 1.0
	var clock := WorldClock.current()
	if clock == null:
		return 1.0
	var here := clock.here_of(node, Engine.get_physics_frames()) * clock.own_of(node)
	if not clock.active():
		return here
	if node is Node and (node as Node).is_in_group(Groups.PLAYER):
		return 1.0
	if clock.boss_left() <= 0.0 and _slowed_as_boss(node):
		return here
	return world_scale() * here


## `node` runs at `share` of its speed for `seconds` from now (its place's slow: «Хронослед»'s
## strip on a shot flying through it), under the world's slow; the last call holds.
static func slow_here(node: Object, share: float, seconds: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	var clock := WorldClock.current()
	if clock == null:
		return
	var now := Engine.get_physics_frames()
	clock.hold_here(node, clampf(share, 0.0, 1.0), now + maxi(ceili(seconds * Engine.physics_ticks_per_second), 1), now)


## `node` (an enemy, Enemy.slow) runs at `share` of its speed from now till it says 1 again - its
## walk, windup and blow alike, under the world's slow too.
static func set_own(node: Object, share: float) -> void:
	if node == null:
		return
	var clock := WorldClock.current()
	if clock != null:
		clock.set_own(node, share)


## `node` runs at `lead`'s own share (set_own) from now on: a part of its body, what it laid on the floor.
static func follow(node: Object, lead: Object) -> void:
	var clock := WorldClock.current()
	if clock != null and node != null and lead != null:
		clock.follow(node, lead)


## `node`'s own share now (1: none).
static func own_of(node: Object) -> float:
	var clock := WorldClock.current()
	if clock == null or node == null:
		return 1.0
	return clock.own_of(node)


## A body the slow takes as a boss's (Traits.SLOWTIME_BOSS).
static func _slowed_as_boss(node: Object) -> bool:
	return node is Actor and (node as Actor).has_trait(Traits.SLOWTIME_BOSS)


## `node`'s step of this physics tick: `raw` x of(node), the same to every call
## in the tick (a subclass and its base each ask; the base hears the step the
## subclass took, never slowed twice).
static func delta(node: Object, raw: float) -> float:
	var clock := WorldClock.current()
	if clock == null:
		return raw * of(node)
	var id := node.get_instance_id() if node != null else 0
	if clock.has_step(id, Engine.get_physics_frames()):
		return clock.step_of(id)
	return clock.keep_step(id, raw * of(node))
