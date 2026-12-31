## «Разрядник» holds longer (rules §8яяг): those it strikes are stunned `chain_hold/stun` s, no oftener than any stun of
## the drum (PassivePort.stun). Once a shot each: the bolt come back does not hold him anew, or two shots' stuns would meet.
extends PassiveEffect

const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_hold/stun": 2.5,
	&"chain_hold/stun_l2": 2.7,
	&"chain_hold/stun_l3": 2.9,
}

## The shot at work and whom it has held (instance ids).
var _shot: Shot
var _held: Array[int] = []


func _init() -> void:
	tuning = TUNING


func shot_hit(shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	if shot != _shot:
		_shot = shot
		_held.clear()
	var foe := enemy as Enemy
	if killed or foe == null or _held.has(foe.get_instance_id()):
		return
	_held.append(foe.get_instance_id())
	if port.stun(foe, tune(&"chain_hold/stun"), shot):
		CRACKLE.over(foe, tune(&"chain_hold/stun"))
