## «Разрядник» takes `chain_more/targets` targets more (rules §8яяг), its jump as long as ever.
extends PassiveEffect

const CHAIN := preload("res://drum/effects/chain.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_more/targets": 3.0,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(CHAIN.MORE, tune(&"chain_more/targets"))
