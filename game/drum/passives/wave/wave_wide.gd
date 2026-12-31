## «Импульс» reaches farther (rules §8яяг): its radius `wave_wide/more` longer (a share), its damage and its push as they were:
## its row's `grows`.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"wave_wide/more": 0.4,
	&"wave_wide/more_l2": 0.5,
	&"wave_wide/more_l3": 0.6,
}


func _init() -> void:
	tuning = TUNING
