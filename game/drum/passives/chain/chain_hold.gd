## «Разрядник» holds longer (rules §8яяг): those it strikes are stunned `chain_hold/stun` s, no oftener than any stun of
## the drum (PassivePort.stun).
extends PassiveEffect

const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_hold/stun": 2.0,
	&"chain_hold/stun_l2": 2.3,
	&"chain_hold/stun_l3": 2.6,
}


func _init() -> void:
	tuning = TUNING


func shot_hit(shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	var foe := enemy as Enemy
	if not killed and foe != null and port.stun(foe, tune(&"chain_hold/stun"), shot):
		CRACKLE.over(foe, tune(&"chain_hold/stun"))
