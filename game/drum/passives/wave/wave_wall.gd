## «Импульс» throws into the walls (rules §8яяг): his throw is `wave_wall/push` (a share) stronger, the blow of the wall or
## of another it ends in `wave_wall/slam` harder.
extends PassiveEffect

const WAVE := preload("res://drum/effects/wave.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_wall/push": 0.2,
	&"wave_wall/slam": 0.75,
	&"wave_wall/slam_l2": 1.05,
	&"wave_wall/slam_l3": 1.35,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(WAVE.PUSH_MORE, tune(&"wave_wall/push"))


func shot_started(shot: Shot) -> void:
	shot.might.slam_harder(tune(&"wave_wall/slam"))
