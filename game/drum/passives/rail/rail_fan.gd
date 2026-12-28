## «Гиперболоид» sends two more beams `rail_fan/deg` to each side, `rail_fan/damage` each (rules §8яяг); a body on two of
## them takes one.
extends PassiveEffect

const RAIL := preload("res://drum/effects/rail.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_fan/deg": 20.0,
	&"rail_fan/damage": 28.0,
	&"rail_fan/damage_l2": 33.0,
	&"rail_fan/damage_l3": 38.0,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(RAIL.FAN, tune(&"rail_fan/deg"))
	shot.shape(RAIL.SIDE_BLOW, tune(&"rail_fan/damage"))
