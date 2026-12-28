## «Керогаз» holds (rules §8яяг): who stands in its pool is `arson_slow/slow` (a share) slower - his walk, his windup and
## his blow - till he steps out; a boss and an elite not (EnemyDaze). Its fire is `arson_slow/more` stronger on everyone.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_slow/slow": 0.4,
	&"arson_slow/slow_l2": 0.45,
	&"arson_slow/slow_l3": 0.5,
	&"arson_slow/more": 0.15,
	&"arson_slow/more_l2": 0.25,
	&"arson_slow/more_l3": 0.35,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(ARSON.MIRE, 1.0 - tune(&"arson_slow/slow"))
	shot.shape(ARSON.HOT, tune(&"arson_slow/more"))
