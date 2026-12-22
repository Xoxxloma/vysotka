## Task 31.12e (dev3's bot on build task-31b, seed 31: a shock-worker in the far
## wall of «Уплотнение»'s small shop at its vent; tier 2's eight seeds with the
## decree in every room, three more): one coming in by a way held up in its mouth
## (a body before it) had the next one by that way step out on top of it
## WaveDirector.ENTRY_STAGGER later - the two pushed apart, the first back into
## the wall. The next one at a way waits while a body's middle stands within a
## radius of the spot it steps out at (on top of it: the queue's ordinary 0.7 m
## of the walk is no wait), WAIT_MAX at most.
extends RefCounted

const WAIT_MAX := 2.0


## The spot a body of `radius` steps out at by `way` (Enemy.enter_from's).
static func spot(way: Dictionary, radius: float) -> Vector3:
	var at: Vector3 = way.get("at", Vector3.ZERO)
	var inward: Vector3 = way.get("inward", Vector3.ZERO)
	var deeper := radius + Enemy.ENTRY_CLEAR - EntryPoint.DEPTH
	if deeper > 0.0 and inward.length_squared() > 0.0001:
		at += Enemy.flat(inward).normalized() * deeper
	return at


## True while an enemy's body stands on `way`'s spot for one of `radius`.
static func taken(tree: SceneTree, way: Dictionary, radius: float) -> bool:
	var at := spot(way, radius)
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		var enemy := node as Enemy
		if enemy == null or enemy.health == null or enemy.health.is_dead() or enemy.collision_layer == 0:
			continue
		if Enemy.flat_distance(enemy.global_position, at) < maxf(radius, enemy.body_radius):
			return true
	return false
