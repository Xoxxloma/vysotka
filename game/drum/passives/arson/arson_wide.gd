## «Керогаз» spills wider (rules §8яяг): its pool `arson_wide/radius` times as wide, on any of its levels.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_wide/radius": 1.4,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(ARSON.WIDE, tune(&"arson_wide/radius"))
