## «Метка» (rules §8яф.24, the Conductor's, a branch of the shot): a shot marks those it hits for `sec`, a new hit of a
## shot begins the time anew; marks do not add up. On a marked one the chance of a crit is `crit` higher, the fists' and
## the shot's (Crit.give) - by it alone a shot may crit. Its own blow deals nothing.
extends TrophyEffect

const LOOK := preload("res://drum/trophies/mark_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"trophy/mark/sec": 3.0,
	&"trophy/mark/crit": 0.25,
}


## A marked enemy's.
class Mark:
	extends RefCounted

	var target: Actor
	var left: float
	var look: LOOK


## The marked (instance id) -> his mark.
var _marks: Dictionary[int, Mark] = {}
## Its name among the crits' sources: each hero's trophies their own.
var _source: StringName


func _init() -> void:
	tuning = TUNING
	_source = StringName("trophy_mark_%d" % get_instance_id())


func listen() -> void:
	Events.enemy_hit.connect(_on_enemy_hit)
	Crit.give(_source, _on_target)


func stop() -> void:
	Crit.take(_source)


func leave_room() -> void:
	for marked: int in _marks.keys():
		_drop(marked)


func warm(parent: Node, at: Vector3) -> void:
	LOOK.warm(parent, at)


func advance(delta: float) -> void:
	var whole := maxf(tune(&"trophy/mark/sec"), 0.01)
	for marked: int in _marks.keys():
		var mark := _marks[marked]
		mark.left -= delta
		if mark.left <= 0.0 or not is_instance_valid(mark.target) or mark.target.health.is_dead():
			_drop(marked)
		else:
			mark.look.show_left(mark.left / whole)


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	if not held() or not port.by_hero(hit) or not ShooterEffects.is_shot(hit) or enemy.health.is_dead():
		return
	var marked := enemy.get_instance_id()
	if not _marks.has(marked):
		var mark := Mark.new()
		mark.target = enemy
		mark.look = LOOK.new()
		port.room().add_child(mark.look)
		mark.look.stand_under(enemy)
		_marks[marked] = mark
		Events.sfx.emit(&"trophy_mark", enemy.global_position)
		Events.trophy_worked.emit(id, PROC, 1.0)
	_marks[marked].left = maxf(tune(&"trophy/mark/sec"), 0.0)


func _drop(marked: int) -> void:
	var look := _marks[marked].look
	_marks.erase(marked)
	if is_instance_valid(look):
		look.queue_free()


## What the crits' chance has against `target` from it.
func _on_target(target: Actor) -> float:
	return maxf(tune(&"trophy/mark/crit"), 0.0) if held() and _marks.has(target.get_instance_id()) else 0.0
