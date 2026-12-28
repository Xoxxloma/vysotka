## «Разрядник» holds longer (rules §8яяг): those it strikes are stunned `chain_hold/stun` s; one the passives stunned
## lately (PassivePort.stun) - the chamber's own time only. The bosses' bodies are not held.
extends PassiveEffect

const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_hold/stun": 2.0,
}


func _init() -> void:
	tuning = TUNING


func shot_hit(_shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	var foe := enemy as Enemy
	if killed or foe == null or foe.has_trait(Traits.BOSS_BODY):
		return
	if port.stun(foe, tune(&"chain_hold/stun")):
		CRACKLE.over(foe, tune(&"chain_hold/stun"))
