## The one «Гарпун» bit takes `harpoon_weak/share` more of everything for `harpoon_weak/sec` s (rules §8яяг): the
## fists, the strong strike, whoever strikes it; a boss too.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const EXPOSED := preload("res://drum/exposed.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_weak/share": 0.25,
	&"harpoon_weak/share_l2": 0.3,
	&"harpoon_weak/share_l3": 0.35,
	&"harpoon_weak/sec": 4.0,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	EXPOSED.warm(port.stage)


func shot_told(_shot: Shot, word: StringName, _at: Vector3, enemy: Actor) -> void:
	if word == HARPOON.HOOKED:
		EXPOSED.mark(enemy, id, tune(&"harpoon_weak/share"), tune(&"harpoon_weak/sec"), EXPOSED.LOOK.Kind.HOOK)
