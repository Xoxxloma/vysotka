## Rules §8яу.46 (task 58): the run's record of the psychosis ladder - for a room the
## seconds on each step (0-4) and the hero's damage taken on each, the ampoules
## (when in the room, psychosis before and after), the false zones shown and the
## dashes out of one; for the run the step and the floor as he died. RunLog holds it
## (RunLog._ladder) and merges its room's into the room's record, its end into
## the run's. No class_name: preload("res://run/run_log_ladder.gd").
extends RefCounted

const LADDER := preload("res://drum/psychosis_ladder.gd")

var l: RunLog
var _room_sec: PackedFloat64Array = PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _room_damage: PackedFloat64Array = PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _ampoules: Array[Dictionary] = []
## The ladder's counts as the room began (its run's totals).
var _lies_from: int = 0
var _dashes_from: int = 0
var _ghosts_from: int = 0
## Psychosis as it was before the last change, and now (an ampoule's before and after).
var _psychosis_was: float = 0.0
var _psychosis_now: float = 0.0
var _drum: DrumController


func _init(host: RunLog) -> void:
	l = host
	Events.player_hit.connect(_on_player_hit)
	Events.psychosis_changed.connect(_on_psychosis_changed)


## The step now (0 out of the loop, the ladder off).
func step() -> int:
	return LADDER.now()


func _ladder() -> Node:
	return LADDER.of(l.get_tree()) if l.is_inside_tree() else null


## A room begins: its counts anew.
func begin_room() -> void:
	_room_sec = PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])
	_room_damage = PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])
	_ampoules = []
	var ladder := _ladder()
	_lies_from = int(ladder.get(&"lies_shown")) if ladder != null else 0
	_dashes_from = int(ladder.get(&"lie_dashes")) if ladder != null else 0
	_ghosts_from = int(ladder.get(&"ghosts")) if ladder != null else 0
	if _drum != l.drum_controller and is_instance_valid(l.drum_controller):
		_drum = l.drum_controller
		_drum.ampoule_used.connect(_on_ampoule)


func tick(delta: float) -> void:
	_room_sec[step()] += delta


func _on_player_hit(hit: HitInfo) -> void:
	if hit != null:
		_room_damage[step()] += hit.amount - clampf(hit.armor_taken, 0.0, hit.amount)


func _on_psychosis_changed(total: float, _base: float, _accumulated: float) -> void:
	_psychosis_was = _psychosis_now
	_psychosis_now = total


func _on_ampoule() -> void:
	_ampoules.append({"at": RunLog.to_hundredths(l.room_clock), "before": RunLog.to_hundredths(_psychosis_was), "after": RunLog.to_hundredths(_psychosis_now)})


## The room's fields: step_sec and step_damage ([0..4]), ampoules, lies, lie_dashes, ghosts.
func room_record() -> Dictionary:
	var ladder := _ladder()
	var sec: Array[float] = []
	var damage: Array[float] = []
	for index in 5:
		sec.append(RunLog.to_hundredths(_room_sec[index]))
		damage.append(RunLog.to_hundredths(_room_damage[index]))
	return {
		"step_sec": sec, "step_damage": damage, "ampoules": _ampoules.duplicate(true),
		"lies": int(ladder.get(&"lies_shown")) - _lies_from if ladder != null else 0,
		"lie_dashes": int(ladder.get(&"lie_dashes")) - _dashes_from if ladder != null else 0,
		"ghosts": int(ladder.get(&"ghosts")) - _ghosts_from if ladder != null else 0,
	}


## The run's end: the step and the floor as it ended (a death's - §8яу.46).
func run_record() -> Dictionary:
	var floor_now := l.drum_controller.psychosis_floor() if is_instance_valid(l.drum_controller) else 0.0
	return {"end_step": step(), "end_floor": RunLog.to_hundredths(floor_now)}
