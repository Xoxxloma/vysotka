## What one action of the hero's (a swing, a shot, a tick of its fire) takes from a bar several bodies share: the most it
## has done to any of them whole, once, and `rest` of the others' own - in whatever order it touches them. The Brigade's
## workers (§8у.13: nothing of the others') and the orchestra (docs/tasks/122_orchestra_fight.md). The boss holds it,
## tells it its time and cuts the blow by its answer.
## No class_name: preload("res://enemies/shared_bar.gd").
extends RefCounted

## Hits of one kind and tag within this make one action (a throw, a ram sweeping over ticks); a hit on a body
## already hit in it opens a new one.
const ACTION_SEC := 0.25
## A wound (drum/wounds.gd) bites every 0.5 s, on each body by a clock of its own: the bites of one kind this far apart
## are one bite of all it eats at.
const WOUND_SEC := 0.5
## An action this old is forgotten.
const KEPT_SEC := 1.0

var _actions: Array[Action] = []
var _last: Action
var _time: float = 0.0


## One action of the hero's: its kind and tag, its time and physics frame, its most so far, the bodies it hit.
class Action:
	var kind: StringName
	var tag: StringName
	var at: float
	var frame: int
	var most: float = 0.0
	var hit: Dictionary[int, bool] = {}
	## It has ended a phase: it takes nothing more.
	var spent: bool = false

	func _init(first: HitInfo, time: float, physics_frame: int) -> void:
		kind = first.kind
		tag = whose(first)
		at = time
		frame = physics_frame

	## The tag of the action `blow` is of.
	static func whose(blow: HitInfo) -> StringName:
		return blow.part_of if not blow.part_of.is_empty() else blow.tag


## Its clock (the world's step).
func tick(delta: float) -> void:
	_time += delta


## What `hit`, worth `amount` on `body`, takes from the bar. `left`: all `body` can still lose - what it could not lose is
## not done yet, the next body gives it.
func takes(hit: HitInfo, body: Node, amount: float, rest: float = 0.0, left: float = INF) -> float:
	_last = _action_of(hit, body.get_instance_id())
	# What another body has lost of it already counts by its share.
	var adds := amount - minf(amount, _last.most) * (1.0 - rest)
	_last.most = maxf(_last.most, minf(amount, left))
	return 0.0 if _last.spent else adds


## The action asked of last has ended a phase: what it had over that is not taken from the next one (§8у.6).
func spend() -> void:
	if _last != null:
		_last.spent = true


## The action `hit` on the body `id` belongs to: one kind and tag in this physics frame, or within ACTION_SEC (at second
## hand WOUND_SEC), no body twice; a new one otherwise.
func _action_of(hit: HitInfo, id: int) -> Action:
	var frame := Engine.get_physics_frames()
	var lasts := WOUND_SEC if hit.second_hand else ACTION_SEC
	_actions = _actions.filter(func(action: Action) -> bool: return _time - action.at <= KEPT_SEC)
	var found: Action = null
	for action in _actions:
		var same := action.kind == hit.kind and action.tag == Action.whose(hit)
		var near := action.frame == frame or (hit.kind != HitInfo.KIND_MELEE and _time - action.at <= lasts)
		if same and near and not action.hit.has(id):
			found = action
			break
	if found == null:
		found = Action.new(hit, _time, frame)
		_actions.append(found)
	found.hit[id] = true
	return found
