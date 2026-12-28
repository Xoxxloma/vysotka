## «Гиперболоид» leaves its heat in the fist (rules §8яяг): the strong strike lets off a short beam, `rail_strike/length` m,
## `rail_strike/share` of the chamber's damage.
extends "res://drum/passives/strike_charge.gd"

const TUNING: Dictionary[StringName, float] = {
	&"rail_strike/share": 0.55,
	&"rail_strike/share_l2": 0.7,
	&"rail_strike/share_l3": 0.85,
	&"rail_strike/length": 6.0,
}


func _init() -> void:
	tuning = TUNING


func _strike_out() -> void:
	Events.sfx.emit(ModuleDb.get_def(chamber).sound, Vector3.INF)
	let_off(tune(&"rail_strike/share"), {&"module/rail/length": tune(&"rail_strike/length")})
