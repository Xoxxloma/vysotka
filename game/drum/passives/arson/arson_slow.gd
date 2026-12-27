## «Керогаз» holds (rules §8яяг): who stands in its pool runs at `arson_slow/pace` of his speed - his walk, his windup and
## his blow - till he steps out; a boss and an elite not (EnemyDaze).
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_slow/pace": 0.5,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(ARSON.MIRE, tune(&"arson_slow/pace"))
