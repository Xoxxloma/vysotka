## Rules §8яо.2 (task 34.2, «Четвёртое измерение»): the world's own clock. For
## `slowtime/sec` 3 s everything round the hero runs `slowtime/slow` 95 % slower -
## the enemies, their shots and beams, the hazards, the lifts, the waves; the
## bosses (BOSS_ROLES) only their first `slowtime/boss_share` of it; the hero, his
## blows and his shots as ever. Not Engine.time_scale (the hero's side would
## all have to run x20 against it): each ticking thing of the world takes its
## step through here at the source of its delta - delta(node, raw) once a tick
## (the same step to a subclass and its base, never slowed twice), of(node) for
## a speed or an animation. Its owner (the effect's node, drum/slowtime.gd) runs
## its time; with the owner gone (the room left, a test freed) the world is x1.
## Task 64.8 (the author: «в боссах все должно быть половиной»): a boss in the
## room as the shot goes (boss_in) - the whole slow lasts `slowtime/boss_share` 0.5
## of `slowtime/sec` (task 70.2, the author 17.12: «на боссах … всё время, а не
## половину» - a share, so the chamber's level and its overclock halve too): the
## world, the boss's retinue, the grey, the muffle, the end's sound with her.
## Task 67 («Хронослед» level 3: «снаряды в ней тоже»): a thing's slow of its place
## (slow_here) - the share of its speed one shot of the world runs at while it flies
## through the hero's strip of distorted time; under the world's slow, never over it.
## Task 81.3 (design «Общие механики: отброс, оглушение, замедление»): an enemy's own
## slow (Enemy.slow - «Неваляшка», «Дальнобой», «Хронослед», «Шлейф», «Конспект») is
## its own share (set_own): its walk, its windup and its blow at that share alike,
## held and cleared by the enemy itself; under the world's slow too.
class_name WorldTime
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## Task 67.3б (levels.csv): «Четвёртое измерение» level 1 at 80 %, level 3 at 95 %
	## (drum/module_levels.gd); task 70.2 (the author 17.12: «срезать точно 50%») - the
	## time halved on every level: 1 s (was 2), 1.25 s, 1.5 s; the slow's strength kept.
	&"slowtime/sec": 1.0,
	&"slowtime/slow": 0.8,
	## Task 70.2 (64.8's «в боссах все должно быть половиной», the author 17.12 - the
	## boss's 1.5 s was more than half of levels 1 and 2): with a boss in the room the
	## whole slow this share of `slowtime/sec` (was `slowtime/boss_sec` 1.5 s).
	&"slowtime/boss_share": 0.5,
}
## The roles slowed for `slowtime/boss_share` of it alone: the Trio, the Brigade (its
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
## slow_here's: a node's instance id -> its share and the physics frame it holds till.
static var _here_share: Dictionary[int, float] = {}
static var _here_until: Dictionary[int, int] = {}
## Past this many places held the ones run out are swept.
const HERE_SWEEP := 64
## Task 81.3: an enemy's own share (instance id -> share; none: 1) - set_own.
static var _own: Dictionary[int, float] = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The world slowed from now by `owner` (its node, freed or end() - x1 again);
## task 64.8: with a boss in its tree, for her `slowtime/boss_share` of it alone.
static func begin(owner: Node) -> void:
	_owner = owner
	_left = maxf(tuned(&"slowtime/sec"), 0.0)
	_boss_left = _left * clampf(tuned(&"slowtime/boss_share"), 0.0, 1.0)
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
## first `slowtime/boss_share` of it; the rest of the world `world_scale()`; times its
## place's slow (slow_here).
static func of(node: Object) -> float:
	if node == null or not is_instance_valid(node):
		return 1.0
	var here := _here(node) * own_of(node)
	if not active():
		return here
	if node is Node and (node as Node).is_in_group(HERO_GROUP):
		return 1.0
	if _boss_left <= 0.0 and BOSS_ROLES.has(_role_of(node)):
		return here
	return world_scale() * here


## Task 67: `node` runs at `share` of its speed for `seconds` from now (its place's
## slow: «Хронослед»'s strip on a shot flying through it); the last call holds.
static func slow_here(node: Object, share: float, seconds: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	if _here_share.size() > HERE_SWEEP:
		var now := Engine.get_physics_frames()
		for id: int in _here_until.keys():
			if _here_until[id] < now:
				_here_share.erase(id)
				_here_until.erase(id)
	var id := node.get_instance_id()
	_here_share[id] = clampf(share, 0.0, 1.0)
	_here_until[id] = Engine.get_physics_frames() + maxi(ceili(seconds * Engine.physics_ticks_per_second), 1)
	_steps.erase(id)


## Task 81.3: `node` (an enemy, Enemy.slow) runs at `share` of its speed from now till
## it says 1 again; the ones gone are swept past HERE_SWEEP.
static func set_own(node: Object, share: float) -> void:
	if node == null:
		return
	var id := node.get_instance_id()
	_steps.erase(id)
	if share >= 1.0:
		_own.erase(id)
		return
	if _own.size() > HERE_SWEEP:
		for each: int in _own.keys():
			if not is_instance_id_valid(each):
				_own.erase(each)
	_own[id] = clampf(share, 0.0, 1.0)


## Task 81.3: `node`'s own share now (1: none).
static func own_of(node: Object) -> float:
	if _own.is_empty() or node == null:
		return 1.0
	return _own.get(node.get_instance_id(), 1.0)


## The share of `node`'s place (1: none, or run out).
static func _here(node: Object) -> float:
	if _here_share.is_empty():
		return 1.0
	var id := node.get_instance_id()
	if not _here_share.has(id):
		return 1.0
	if _here_until[id] < Engine.get_physics_frames():
		_here_share.erase(id)
		_here_until.erase(id)
		return 1.0
	return _here_share[id]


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
