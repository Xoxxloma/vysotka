## The stand-in of the extension probe «a heavy one with sounds of its own» (test_extension_enemy_sounds.gd): the
## brute's body and slam, its own sounds. No class_name: its scene is preloaded.
extends Brute

const SOUNDS_OWN: Dictionary[StringName, StringName] = {&"brute_slam_windup": &"probe_slam_windup", &"brute_slam": &"probe_slam"}


func _own_sound(id: StringName) -> StringName:
	return SOUNDS_OWN.get(id, id)
