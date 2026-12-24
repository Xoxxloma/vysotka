## The stand-in of the extension probe «an enemy of a known kind with sounds of its own» (test_extension_enemy_sounds.gd):
## the creep's body and lunge, its own sounds. No class_name: its scene is preloaded.
extends Creep

const STATE_SOUNDS_OWN: Dictionary[State, StringName] = {State.WINDUP: &"probe_windup"}


func _init() -> void:
	super()
	hit_sound = &"probe_hit"


func _state_sounds() -> Dictionary[State, StringName]:
	return STATE_SOUNDS_OWN
