## «Гарпун»'s splash reaches `harpoon_splash/radius` m (rules §8яяг), and it goes off where the hooked one fell when the
## bite killed it.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_splash/radius": 3.5,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(HARPOON.SPLASH, tune(&"harpoon_splash/radius"))
