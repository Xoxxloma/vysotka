## Rules §8яо.2 (task 34.2, «Четвёртое измерение»): the world's own clock. For
## `slowtime/sec` 3 s everything round the hero runs `slowtime/slow` 95 % slower -
## the enemies, their shots and beams, the hazards, the lifts, the waves; the
## bosses (BOSS_ROLES) only their first `slowtime/boss_sec` 1.5 s; the hero, his
## blows and his shots as ever. Not Engine.time_scale (the hero's side would
## all have to run x20 against it): each ticking thing of the world takes its
## step through here at the source of its delta - delta(node, raw) once a tick
## (the same step to a subclass and its base, never slowed twice), of(node) for
## a speed or an animation. Its owner (the effect's node, drum/slowtime.gd) runs
## its time; with the owner gone (the room left, a test freed) the world is x1.
## Task 64.8 (the author: «в боссах все должно быть половиной»): a boss in the
## room as the shot goes (boss_in) - the whole slow lasts `slowtime/boss_sec`:
## the world, the boss's retinue, the grey, the muffle, the end's sound with her.
class_name WorldTime
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## Task 67.3б (levels.csv): «Четвёртое измерение» level 1 - 2 s at 80 %; today's 3 s at
	## 95 % is its level 3 (drum/module_levels.gd).
	&"slowtime/sec": 2.0,
	&"slowtime/slow": 0.8,
	&"slowtime/boss_sec": 1.5,
}
## The roles slowed for `slowtime/boss_sec` alone: the Trio, the Brigade (its
## controller and its workers - the Brigade is them), the house's core; their
## tenants, phantoms and the rest as any enemy.
const BOSS_ROLES: Array[StringName] = [&"boss", &"brigade", &"brigade_worker", &"house_core"]
const HERO_GROUP := &"player"
## Enemy.GROUP (no reference to Enemy here: the core's clock is below the enemies).
const ENEMIES := &"enemies"
## The world's loose bodies falling of themselves (the kamikaze's wreck): their
## piles slowed by the shot's node (drum/slowtime.gd) - their speeds, gravity and
## timers. What the hero throws flies as ever (his deed).
const BODIES := &"world_bodies"

static var _owner: Node = null
static var _left: float = 0.0
static var _boss_left: float = 0.0
static var _frame: int = -1
static var _steps: Dictionary[int, float] = {}
## A script's ROLE constant (a node with no `role` of its own: the Brigade's controller).
static var _roles: Dictionary[Script, StringName] = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The world slowed from now by `owner` (its node, freed or end() - x1 again);
## task 64.8: with a boss in its tree, for her `slowtime/boss_sec` alone.
static func begin(owner: Node) -> void:
	_owner = owner
	_left = maxf(tuned(&"slowtime/sec"), 0.0)
	_boss_left = minf(maxf(tuned(&"slowtime/boss_sec"), 0.0), _left)
	if owner != null and owner.is_inside_tree() and boss_in(owner.get_tree()):
		_left = _boss_left
	_steps.clear()


## Task 64.8: a live boss (BOSS_ROLES: the Trio, the Brigade, the house's core) among
## `tree`'s enemies now.
static func boss_in(tree: SceneTree) -> bool:
	if tree == null:
		return false
	for node in tree.get_nodes_in_group(ENEMIES):
		if not is_instance_valid(node) or node.is_queued_for_deletion() or not BOSS_ROLES.has(_role_of(node)):
			continue
		var health: Variant = node.get(&"health")
		if health is Health and (health as Health).is_dead():
			continue
		return true
	return false


static func end() -> void:
	_owner = null
	_left = 0.0
	_boss_left = 0.0
	_steps.clear()


## The owner's tick, in the hero's own time (never slowed).
static func tick(real_delta: float) -> void:
	var was := _left
	_left = maxf(_left - real_delta, 0.0)
	if was > 0.0 and _left <= 0.0:
		Events.sfx.emit(&"slowtime_end", Vector3.INF)  # Task 47.7b, No. 30: the world's pace back.
	_boss_left = maxf(_boss_left - real_delta, 0.0)


static func active() -> bool:
	return _left > 0.0 and _owner != null and is_instance_valid(_owner)


## Seconds of the world's slow left (0 - none).
static func left() -> float:
	return _left if active() else 0.0


## The share of its speed the world runs at now (1 - as ever).
static func world_scale() -> float:
	return clampf(1.0 - tuned(&"slowtime/slow"), 0.0, 1.0) if active() else 1.0


## The share of its speed `node` runs at now: the hero x1; a boss slowed its
## first `slowtime/boss_sec`; the rest of the world `world_scale()`.
static func of(node: Object) -> float:
	if not active() or node == null or not is_instance_valid(node):
		return 1.0
	if node is Node and (node as Node).is_in_group(HERO_GROUP):
		return 1.0
	if _boss_left <= 0.0 and BOSS_ROLES.has(_role_of(node)):
		return 1.0
	return world_scale()


static func _role_of(node: Object) -> StringName:
	if &"role" in node:
		return StringName(node.get(&"role"))
	var script := node.get_script() as Script
	if script == null:
		return &""
	if not _roles.has(script):
		_roles[script] = StringName(script.get_script_constant_map().get("ROLE", &""))
	return _roles[script]


## `node`'s step of this physics tick: `raw` x of(node), the same to every call
## in the tick (a subclass and its base each ask; the base hears the step the
## subclass took, never slowed twice).
static func delta(node: Object, raw: float) -> float:
	var frame := Engine.get_physics_frames()
	if frame != _frame:
		_frame = frame
		_steps.clear()
	var id := node.get_instance_id() if node != null else 0
	if not _steps.has(id):
		_steps[id] = raw * of(node)
	return _steps[id]
