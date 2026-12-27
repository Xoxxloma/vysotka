## «Разрядник» comes back (rules §8яяг): from the last of the chain the bolt returns to the first and strikes him again
## with `chain_back/share` of its damage; one enemy alone takes both blows.
extends PassiveEffect

const CHAIN := preload("res://drum/effects/chain.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_back/share": 1.0,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(CHAIN.BACK, tune(&"chain_back/share"))
