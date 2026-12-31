## The world's slow of one scene (§8яо.2, П2): its owner and time left, the bodies' own shares and places, the
## tick's steps. The scene's root makes it and holds it in the slot while in the tree (TestCase a test's);
## WorldTime reads the slot and keeps the rules.
class_name WorldClock
extends RefCounted

## Past this many places held the ones run out are swept.
const HERE_SWEEP := 64

## The scene's clock now (a service's slot; none: the world as ever).
static var _slot: WorldClock = null

## The slow's owner (the effect's node, drum/slowtime.gd): freed - no slow.
var _owner: Node = null
var _left: float = 0.0
var _boss_left: float = 0.0
## The physics frame of `_steps`: a body's step of this tick (instance id -> step).
var _frame: int = -1
var _steps: Dictionary[int, float] = {}
## A place's slow: a node's instance id -> its share and the physics frame it holds till.
var _here_share: Dictionary[int, float] = {}
var _here_until: Dictionary[int, int] = {}
## An enemy's own share (instance id -> share; none: 1).
var _own: Dictionary[int, float] = {}
## Whose own share a thing runs at: its instance id -> the other's.
var _leads: Dictionary[int, int] = {}


## The scene's clock now (null: none made - the world as ever).
static func current() -> WorldClock:
	return _slot


## The world's clock from now (its scene's root entering the tree; a test's at its start).
func enter() -> void:
	_slot = self


## Its scene gone: the slot empty unless another clock took it.
func leave() -> void:
	if _slot == self:
		_slot = null


## The world slowed from now by `owner` for `seconds`, a boss for `boss_seconds` of it.
func begin(owner: Node, seconds: float, boss_seconds: float) -> void:
	_owner = owner
	_left = seconds
	_boss_left = boss_seconds
	_steps.clear()


func end() -> void:
	_owner = null
	_left = 0.0
	_boss_left = 0.0
	_steps.clear()


## The owner's tick, in the hero's own time: whether the slow ran out with it.
func tick(real_delta: float) -> bool:
	var was := _left
	_left = maxf(_left - real_delta, 0.0)
	_boss_left = maxf(_boss_left - real_delta, 0.0)
	return was > 0.0 and _left <= 0.0


func active() -> bool:
	return _left > 0.0 and _owner != null and is_instance_valid(_owner)


## Seconds of the slow left (0 - none).
func left() -> float:
	return _left if active() else 0.0


## Seconds of a boss's share of the slow left.
func boss_left() -> float:
	return _boss_left


## `node` held at `share` of its speed till physics frame `until` (`now` this one); the ones run out are swept
## past HERE_SWEEP.
func hold_here(node: Object, share: float, until: int, now: int) -> void:
	if _here_share.size() > HERE_SWEEP:
		for id: int in _here_until.keys():
			if _here_until[id] < now:
				_here_share.erase(id)
				_here_until.erase(id)
	var id := node.get_instance_id()
	_here_share[id] = share
	_here_until[id] = until
	_steps.erase(id)


## The share of `node`'s place at physics frame `now` (1: none, or run out).
func here_of(node: Object, now: int) -> float:
	if _here_share.is_empty():
		return 1.0
	var id := node.get_instance_id()
	if not _here_share.has(id):
		return 1.0
	if _here_until[id] < now:
		_here_share.erase(id)
		_here_until.erase(id)
		return 1.0
	return _here_share[id]


## `node`'s own share from now (1: none); the ones gone are swept past HERE_SWEEP.
func set_own(node: Object, share: float) -> void:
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


## `node` at `lead`'s own share from now on; the ones gone are swept past HERE_SWEEP.
func follow(node: Object, lead: Object) -> void:
	if _leads.size() > HERE_SWEEP:
		for each: int in _leads.keys():
			if not is_instance_id_valid(each):
				_leads.erase(each)
	_leads[node.get_instance_id()] = lead.get_instance_id()


## `node`'s own share now (1: none).
func own_of(node: Object) -> float:
	if _own.is_empty():
		return 1.0
	var id := node.get_instance_id()
	return _own.get(_leads.get(id, id), 1.0)


## Whether body `id`'s step of physics frame `frame` is held (a new frame drops the last one's).
func has_step(id: int, frame: int) -> bool:
	if frame != _frame:
		_frame = frame
		_steps.clear()
	return _steps.has(id)


func step_of(id: int) -> float:
	return _steps[id]


## Body `id`'s step of this tick, held for the calls after.
func keep_step(id: int, step: float) -> float:
	_steps[id] = step
	return step
