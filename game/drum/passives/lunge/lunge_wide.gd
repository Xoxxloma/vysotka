## «Стриж»'s lane and the blast where he lands `lunge_wide/more` wider (a share; rules §8яяг); his flight as long as ever:
## its row's `grows`.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"lunge_wide/more": 0.25,
	&"lunge_wide/more_l2": 0.4,
	&"lunge_wide/more_l3": 0.55,
}


func _init() -> void:
	tuning = TUNING
