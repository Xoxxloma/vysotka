## The stuns of the hero's drum, counted on the bodies (rules §8яяг.18): the shots and the chambers' own passives together
## stun one body no oftener than every `module/stun_every` s, whatever chamber or passive the next one is of. The shot the
## count runs from may make its own stun longer meanwhile. Whom no stun takes - a boss, a worker of the Brigade, one the
## house guards against it - is slowed by `module/stun_slow` (a share) for as long, by the same count. The fists', the
## dash's and the cards' stuns are not its business. Kept by the hero's effects (ModuleEffects).
## No class_name: preload("res://drum/shot_stuns.gd").
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"module/stun_every": 3.0,
	&"module/stun_slow": 0.3,
}


## The count on one body: till when it runs, the shot it runs from (instance id; 0 - a passive's of no shot).
class Count:
	extends RefCounted

	var until: float = 0.0
	var by: int = 0


var _clock: float = 0.0
## By the body's instance id: it may be gone by then.
var _counts: Dictionary[int, Count] = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


func advance(delta: float) -> void:
	_clock += delta


func new_room() -> void:
	_counts.clear()


## `enemy` held for `seconds` by `shot`, or by a passive of none (null): stunned, else slowed. True when it was stunned:
## one held lately by another, or whom no stun takes, - false.
func hold(enemy: Actor, seconds: float, shot: Shot = null) -> bool:
	if not is_instance_valid(enemy) or seconds <= 0.0 or not enemy.is_active() or enemy.health == null or enemy.health.is_dead():
		return false
	if not _open(enemy.get_instance_id(), shot.get_instance_id() if shot != null else 0):
		return false
	Shot.stun_body(enemy, seconds)
	if enemy.is_stunned():
		return true
	enemy.slow(seconds, 1.0 - tuned(&"module/stun_slow"))
	return false


## `body` may be held now by the shot `by`: its count is over and begins anew, or runs from this very shot.
func _open(body: int, by: int) -> bool:
	var count: Count = _counts.get(body)
	if count != null and _clock < count.until:
		return by != 0 and by == count.by
	count = Count.new()
	count.until = _clock + tuned(&"module/stun_every")
	count.by = by
	_counts[body] = count
	return true
