## «Керогаз» throws two (rules §8яяг): the second canister lands `arson_two/apart` m past the first along the throw, to a
## side of it where a wall is nearer. A body burns from one pool at a time (the chamber's own rule).
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_two/apart": 4.0,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(ARSON.TWO, tune(&"arson_two/apart"))
