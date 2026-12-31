## «Стимулятор» (rules §4): heals the hero `mod/stim_heal` at once. Its mark: his teal ring (art bible, section 2).
extends ModuleEffect

const TUNING: Dictionary[StringName, float] = {
	&"mod/stim_heal": 30.0,
}


func _init() -> void:
	tuning = TUNING


func cast(shot: Shot) -> void:
	shot.health.heal(shot.tune(&"mod/stim_heal", TUNING[&"mod/stim_heal"]))
	shot.traces.self_ring(shot.from())


## His health full: nothing to heal.
func changes_nothing(shot: Shot) -> bool:
	return shot.health.hp >= shot.health.max_hp - 0.001
