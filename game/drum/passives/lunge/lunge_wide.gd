## «Стриж»'s lane and the blast where he lands `lunge_wide/scale` times as wide (rules §8яяг); his flight as long as ever.
extends PassiveEffect

const LUNGE := preload("res://drum/effects/lunge.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_wide/scale": 1.5,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(LUNGE.WIDE, tune(&"lunge_wide/scale"))
