## Plays the Conductor's links (conductor_links.gd) step by step: each begins when its row says - all before it over,
## his own blow over, with the red of the last one or so long after it. The orchestra's steps go to
## conductor_orchestra.gd, his own to conductor_duel.gd; a step of a group that does not play now drops out.
## No class_name: preload("res://enemies/conductor_score.gd").
extends RefCounted

## `attack` begins (its red comes at once, or as he has come up to the hero).
signal begun(attack: StringName)

const BLOWS := preload("res://enemies/conductor_blows.gd")
const DUEL := preload("res://enemies/conductor_duel.gd")
const ORCHESTRA := preload("res://enemies/conductor_orchestra.gd")
const LINKS := preload("res://enemies/conductor_links.gd")

## The link played now; the attacks begun in it, in their order.
var link: StringName = &""
var played: Array[StringName] = []
## The pause between two steps (s).
var gap: float = 0.4

var _body: Enemy
var _blows: BLOWS
var _duel: DUEL
var _orchestra: ORCHESTRA
var _steps: Array[Array] = []
var _groups: Array[StringName] = []
## Since the last red; since all was over; since his own blow was over.
var _since: float = -INF
var _calm: float = 0.0
var _his_calm: float = 0.0
## The step before the one to come dropped out: what waits for its red waits for all to be over.
var _missed: bool = false


func _init(body: Enemy, blows: BLOWS, duel: DUEL, orchestra: ORCHESTRA) -> void:
	_body = body
	_blows = blows
	_duel = duel
	_orchestra = orchestra
	_duel.warned.connect(func(_attack: StringName) -> void: _since = 0.0)


## Link `id` begins now, the steps of `groups` and his own in it, `p_gap` s between the steps.
func play(id: StringName, groups: Array[StringName], p_gap: float) -> void:
	link = id
	gap = p_gap
	played.clear()
	_steps.assign(LINKS.LINKS[id])
	_groups = groups
	_since = -INF
	_missed = false
	# Its first step at once: the pause before a link is its caller's.
	_calm = INF
	_his_calm = INF


## All its steps done, every blow landed.
func is_over() -> bool:
	return _steps.is_empty() and not _duel.is_busy() and not _orchestra.is_busy()


## A group plays no more: what it has begun goes, what it had to come drops out.
func forget(group: StringName) -> void:
	_blows.cancel_of(group)
	_groups = _groups.filter(func(id: StringName) -> bool: return id != group)


## The link dropped where it is.
func drop() -> void:
	_steps.clear()
	_blows.cancel()
	_duel.drop()
	_orchestra.drop()


func tick(delta: float) -> void:
	_duel.tick(delta)
	_orchestra.tick(delta)
	_since += delta
	_his_calm = 0.0 if _duel.is_busy() else _his_calm + delta
	_calm = 0.0 if _duel.is_busy() or _orchestra.is_busy() else _calm + delta
	while not _steps.is_empty() and not _plays(_steps[0]):
		_steps.pop_front()
		_missed = true
	if _steps.is_empty():
		return
	var next := _steps[0]
	var moment: StringName = next[LINKS.Step.WHEN]
	if _is_due(moment):
		_steps.pop_front()
		_begin(next)


func _plays(step: Array) -> bool:
	var group: StringName = LINKS.GROUP_OF.get(step[LINKS.Step.ATTACK], &"")
	return group == &"" or _groups.has(group)


func _is_due(moment: StringName) -> bool:
	match moment:
		LINKS.WHOLE:
			return _gone(_calm)
		LINKS.HIS_OVER:
			return _gone(_his_calm)
		_ when _missed:
			return _gone(_calm)
		LINKS.AT_ONCE:
			return _since >= 0.0
		LINKS.PASSED:
			return _orchestra.passed()
	return _since >= _body.tune(moment)


## The pause `since` what was played is over, and that itself: with no pause between the steps too.
func _gone(since: float) -> bool:
	return since > 0.0 and since >= gap


func _begin(step: Array) -> void:
	var attack: StringName = step[LINKS.Step.ATTACK]
	var how: StringName = step[LINKS.Step.HOW]
	_missed = false
	_calm = 0.0
	_his_calm = 0.0
	played.append(attack)
	if LINKS.HIS.has(attack):
		_since = -INF
		_duel.begin(attack, how, _orchestra.free_spot() if how == LINKS.FREE else Vector3.INF, not _lunges_on(attack))
	else:
		_since = 0.0
		_orchestra.begin(attack, how)
	begun.emit(attack)


## The next blow of his own is one more lunge.
func _lunges_on(attack: StringName) -> bool:
	for step: Array in _steps:
		if LINKS.HIS.has(step[LINKS.Step.ATTACK]):
			return attack == LINKS.LUNGE and step[LINKS.Step.ATTACK] == LINKS.LUNGE
	return false
