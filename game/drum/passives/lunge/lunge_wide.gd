## «Стриж»'s lane and the blast where he lands `lunge_wide/more` wider (a share; rules §8яяг); his flight as long as ever.
extends PassiveEffect

const LUNGE := preload("res://drum/effects/lunge.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_wide/more": 0.5,
	&"lunge_wide/more_l2": 0.62,
	&"lunge_wide/more_l3": 0.75,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(LUNGE.WIDE, 1.0 + tune(&"lunge_wide/more"))
