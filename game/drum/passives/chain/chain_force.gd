## «Разрядник» gathers (rules §8яяг): each jump the bolt has nobody for adds `chain_force/share` to the shot's damage,
## `chain_force/most` at most.
extends PassiveEffect

const CHAIN := preload("res://drum/effects/chain.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_force/share": 0.2,
	&"chain_force/most": 0.8,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(CHAIN.FORCE, tune(&"chain_force/share"))
	shot.shape(CHAIN.FORCE_MOST, tune(&"chain_force/most"))
