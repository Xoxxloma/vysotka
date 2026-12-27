## «Керогаз» creeps (rules §8яяг): the pool landed last goes after the hero at `arson_follow/speed` m/s round the room's
## walls and pits; it does not burn him.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const TUNING: Dictionary[StringName, float] = {
	## In a fight he stands in it about half its life; at 3 a third: it trails behind him.
	&"arson_follow/speed": 4.0,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(ARSON.FOLLOW, tune(&"arson_follow/speed"))
