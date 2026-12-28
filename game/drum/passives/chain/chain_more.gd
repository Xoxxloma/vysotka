## «Разрядник» takes `chain_more/targets` targets more and strikes `chain_more/share` harder (rules §8яяг), its jump as long
## as ever.
extends PassiveEffect

const CHAIN := preload("res://drum/effects/chain.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_more/targets": 3.0,
	&"chain_more/targets_l2": 4.0,
	&"chain_more/targets_l3": 5.0,
	&"chain_more/share": 0.16,
	&"chain_more/share_l2": 0.22,
	&"chain_more/share_l3": 0.28,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(CHAIN.MORE, tune(&"chain_more/targets"))


func shot_started(shot: Shot) -> void:
	shot.might.raise(tune(&"chain_more/share"))
