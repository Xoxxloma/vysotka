## «Гарпун»'s splash is wider (rules §8яяг): by `harpoon_splash/more` (a share), its row's `grows`; it strikes the hooked one
## too, for `harpoon_splash/hooked`, a boss as the hero has flown to him, and goes off where the hooked one fell when the bite killed it.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_splash/more": 0.2,
	&"harpoon_splash/more_l2": 0.3,
	&"harpoon_splash/more_l3": 0.4,
	&"harpoon_splash/hooked": 12.0,
	&"harpoon_splash/hooked_l2": 16.0,
	&"harpoon_splash/hooked_l3": 20.0,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(HARPOON.SPLASH_THERE)


func shot_told(shot: Shot, word: StringName, _at: Vector3, enemy: Actor) -> void:
	if word == HARPOON.PULLED or word == HARPOON.MET:
		strike(enemy, tune(&"harpoon_splash/hooked"), Vector3.ZERO, 0.0, shot)
