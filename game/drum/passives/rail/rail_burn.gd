## «Гиперболоид» burns harder (rules §8яяг): `rail_burn/per_sec` a second in place of the chamber's own burn.
extends PassiveEffect

const RAIL := preload("res://drum/effects/rail.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_burn/per_sec": 4.0,
	&"rail_burn/per_sec_l2": 5.0,
	&"rail_burn/per_sec_l3": 6.5,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(RAIL.BURN, tune(&"rail_burn/per_sec"))
