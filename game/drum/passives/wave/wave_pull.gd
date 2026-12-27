## «Импульс» pulls in (rules §8яяг): the wave strikes everyone it reaches and draws them to `wave_pull/stop` m of the
## hero, instead of throwing them off. The wave's word: &"pull" (metres).
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"wave_pull/stop": 1.2,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(&"pull", tune(&"wave_pull/stop"))
