## «Разрядник» gathers (rules §8яяг): each jump the bolt has nobody for adds `chain_force/share` to the bolt's damage,
## `chain_force/most` at most.
extends PassiveEffect

const CHAIN := preload("res://drum/effects/chain.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_force/share": 0.18,
	&"chain_force/share_l2": 0.21,
	&"chain_force/share_l3": 0.24,
	&"chain_force/most": 0.72,
	&"chain_force/most_l2": 0.84,
	&"chain_force/most_l3": 0.96,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(CHAIN.FORCE, tune(&"chain_force/share"))
	shot.shape(CHAIN.FORCE_MOST, tune(&"chain_force/most"))
