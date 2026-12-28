## «Керогаз» throws two (rules §8яяг): the second canister lands past the first along the throw, their pools edge to edge,
## to a side of it where a wall is nearer; each hits `arson_two/more` harder. A body burns from one pool at a time (the
## chamber's own rule).
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_two/more": 0.2,
	&"arson_two/more_l2": 0.4,
	&"arson_two/more_l3": 0.6,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(ARSON.TWO)
	shot.shape(ARSON.TIN, tune(&"arson_two/more"))
