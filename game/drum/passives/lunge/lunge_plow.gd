## «Стриж» carries off those he strikes (rules §8яяг): along his flight at `lunge_plow/speed` m/s, the lane and the
## landing alike, the wall's blow that ends it `lunge_plow/slam` (a share) harder.
extends PassiveEffect

const LUNGE := preload("res://drum/effects/lunge.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_plow/speed": 15.0,
	&"lunge_plow/speed_l2": 17.0,
	&"lunge_plow/speed_l3": 19.0,
	&"lunge_plow/slam": 0.5,
	&"lunge_plow/slam_l2": 0.75,
	&"lunge_plow/slam_l3": 1.0,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(LUNGE.PLOW, tune(&"lunge_plow/speed"))


func shot_started(shot: Shot) -> void:
	shot.might.slam_harder(tune(&"lunge_plow/slam"))
