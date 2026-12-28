## «Гиперболоид»'s beam stands for `rail_hold/sec` s and follows the aim, `rail_hold/turn_deg` a second at most (rules
## §8яяг): `rail_hold/blows` blows of `rail_hold/damage` in place of its one. The hero walks, strikes and dashes under it.
extends PassiveEffect

const RAIL := preload("res://drum/effects/rail.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_hold/sec": 1.0,
	&"rail_hold/blows": 4.0,
	&"rail_hold/damage": 13.0,
	&"rail_hold/damage_l2": 15.0,
	&"rail_hold/damage_l3": 17.0,
	&"rail_hold/turn_deg": 120.0,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(RAIL.HOLD, tune(&"rail_hold/sec"))
	shot.shape(RAIL.BLOWS, tune(&"rail_hold/blows"))
	shot.shape(RAIL.BLOW, tune(&"rail_hold/damage"))
	shot.shape(RAIL.TURN, tune(&"rail_hold/turn_deg"))
