## «Импульс» reaches farther (rules §8яяг): its radius times `wave_wide/scale`, its damage and its push as they were.
extends PassiveEffect

const WAVE := preload("res://drum/effects/wave.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_wide/scale": 1.4,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(WAVE.SPREAD, tune(&"wave_wide/scale"))
