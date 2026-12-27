## «Импульс» pulls in (rules §8яяг): the wave draws everyone it reaches to `wave_pull/stop` m of the hero for
## `wave_pull/sec` s and strikes them there, instead of throwing them off.
extends PassiveEffect

const WAVE := preload("res://drum/effects/wave.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_pull/stop": 1.2,
	&"wave_pull/sec": 0.25,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(WAVE.PULL, tune(&"wave_pull/stop"))
	shot.shape(WAVE.PULL_SEC, tune(&"wave_pull/sec"))
