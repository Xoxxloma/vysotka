## Attack tokens (rules 7.3, task 2 step 4): no more than `ai/melee_tokens`
## enemies attack the hero up close at once, no more than `ai/shot_tokens`
## shooters fire a burst at once, no more than `ai/leap_tokens` leap. An enemy
## takes a token before its attack and gives it back when the attack is over,
## or when it is stunned, grabbed, thrown or dead. The brute takes none: its
## telegraph is long.
##
## The tokens are counted per target (the hero). A holder that is gone, dead or
## queued for deletion holds nothing: the count is cleaned on every call.
class_name AttackTokens
extends RefCounted

const MELEE := &"melee"
const SHOT := &"shot"
const LEAP := &"leap"
const KNOBS: Dictionary[StringName, StringName] = {MELEE: &"ai/melee_tokens", SHOT: &"ai/shot_tokens", LEAP: &"ai/leap_tokens"}
## The one place where the defaults of the ai keys live.
const TUNING: Dictionary[StringName, float] = {
	&"ai/melee_tokens": 3.0,
	&"ai/shot_tokens": 2.0,
	&"ai/leap_tokens": 1.0,
	## A creep without a token circles the hero this far away.
	&"ai/circle_min": 3.0,
	&"ai/circle_max": 4.0,
	## Rules §8ял.1 (the author after task 30: «я встал за станок, и оба просто
	## стояли, ждали, пока я выйду»): an enemy whose attack needs a clear line goes
	## this long without one at most, then presses (Enemy.press_for_sight).
	&"ai/no_sight_sec": 1.0,
}

## Target instance id -> kind -> holder instance ids.
static var _held: Dictionary = {}


static func tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## How many of `kind` there are for one target.
static func limit(kind: StringName) -> int:
	return maxi(roundi(tune(KNOBS[kind])), 0)


## Takes a token of `kind` on `target` for `holder`; true when it has one now
## (also when it had one already).
static func take(target: Node, kind: StringName, holder: Node) -> bool:
	if target == null or holder == null:
		return false
	var holders := _holders(target, kind)
	var id := holder.get_instance_id()
	if holders.has(id):
		return true
	if holders.size() >= limit(kind):
		return false
	holders.append(id)
	return true


## Gives back every token `holder` has, on any target.
static func release(holder: Node) -> void:
	if holder == null:
		return
	var id := holder.get_instance_id()
	for kinds: Dictionary in _held.values():
		for holders: Array in kinds.values():
			holders.erase(id)


static func holds(target: Node, kind: StringName, holder: Node) -> bool:
	if target == null or holder == null:
		return false
	return _holders(target, kind).has(holder.get_instance_id())


## How many tokens of `kind` on `target` are held now.
static func taken(target: Node, kind: StringName) -> int:
	return 0 if target == null else _holders(target, kind).size()


static func available(target: Node, kind: StringName) -> bool:
	return target != null and _holders(target, kind).size() < limit(kind)


## Forgets every token (a new room, a test).
static func clear() -> void:
	_held.clear()


## The live holders of `kind` on `target`: the gone, the dead and the stunned
## (a stunned enemy attacks nobody) are dropped.
static func _holders(target: Node, kind: StringName) -> Array:
	var target_id := target.get_instance_id()
	if not _held.has(target_id):
		_held[target_id] = {}
	var kinds: Dictionary = _held[target_id]
	if not kinds.has(kind):
		kinds[kind] = []
	var holders: Array = kinds[kind]
	for index in range(holders.size() - 1, -1, -1):
		if not _still_holds(holders[index]):
			holders.remove_at(index)
	return holders


static func _still_holds(id: int) -> bool:
	if not is_instance_id_valid(id):
		return false
	var holder := instance_from_id(id) as Node
	if holder == null or holder.is_queued_for_deletion() or not holder.is_inside_tree():
		return false
	var enemy := holder as Enemy
	if enemy != null:
		if enemy.health == null or enemy.health.is_dead() or enemy.is_stunned() or enemy.is_held() or enemy.is_thrown():
			return false
	return true
