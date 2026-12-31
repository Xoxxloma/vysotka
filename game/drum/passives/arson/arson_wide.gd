## «Керогаз» spills wider (rules §8яяг): its pool `arson_wide/more` wider (a share): its row's `grows`.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"arson_wide/more": 0.35,
	&"arson_wide/more_l2": 0.45,
	&"arson_wide/more_l3": 0.55,
}


func _init() -> void:
	tuning = TUNING
