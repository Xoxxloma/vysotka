## «Импульс» lends the strong strike a wave (rules §8яяг): a small one round the hero - `wave_strike/share` of the chamber's
## damage within `wave_strike/radius` m, thrown at `wave_strike/push` m/s.
extends "res://drum/passives/strike_charge.gd"

const WAVE := preload("res://drum/effects/wave.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_strike/share": 0.55,
	&"wave_strike/share_l2": 0.7,
	&"wave_strike/share_l3": 0.85,
	&"wave_strike/radius": 3.0,
	&"wave_strike/push": 8.0,
}
const SOUND := WAVE.SECOND_SOUND


func _init() -> void:
	tuning = TUNING


func _strike_out() -> void:
	var push := tune(&"wave_strike/push")
	let_off(tune(&"wave_strike/share"), {
		&"module/wave/radius": tune(&"wave_strike/radius"), &"module/wave/knockback": push, &"module/wave/brute_knockback": push,
	})
	Events.sfx.emit(SOUND, Vector3.INF)
