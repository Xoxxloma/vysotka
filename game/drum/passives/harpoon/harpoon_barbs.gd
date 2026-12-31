## «Гарпун»'s hook breaks off in the one it bit (rules §8яяг): a wound of `harpoon_barbs/per_sec` a second for
## `harpoon_barbs/sec`, a boss's too; the stub of the cable stays in the body as long.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const WOUNDS := preload("res://drum/wounds.gd")
const LOOK := preload("res://drum/passives/harpoon/harpoon_barbs_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_barbs/per_sec": 6.0,
	&"harpoon_barbs/per_sec_l2": 8.0,
	&"harpoon_barbs/per_sec_l3": 10.0,
	&"harpoon_barbs/sec": 5.0,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	WOUNDS.warm(port.stage)


func shot_told(shot: Shot, word: StringName, _at: Vector3, enemy: Actor) -> void:
	if word != HARPOON.HOOKED or enemy.health.is_dead():
		return
	WOUNDS.lay(enemy, id, shot, tune(&"harpoon_barbs/per_sec"), tune(&"harpoon_barbs/sec"), WOUNDS.LOOK.Kind.TORN)
	LOOK.stick(enemy, Shot.flat(port.hero.global_position), id)
