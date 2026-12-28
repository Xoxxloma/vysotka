## «Керогаз» throws two (rules §8яяг): the second canister lands past the first along the throw, their pools edge to edge,
## to a side of it where a wall is nearer; each hits `arson_two/more` harder, the fire of both, the burning on too, is
## `arson_two/hotter` stronger. A body burns from one pool at a time (the chamber's own rule).
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_two/more": 0.2,
	&"arson_two/more_l2": 0.4,
	&"arson_two/more_l3": 0.6,
	&"arson_two/hotter": 0.0,
	&"arson_two/hotter_l2": 0.08,
	&"arson_two/hotter_l3": 0.15,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(ARSON.TWO)
	shot.shape(ARSON.TIN, tune(&"arson_two/more"))
	ARSON.stoke(shot, tune(&"arson_two/hotter"))
