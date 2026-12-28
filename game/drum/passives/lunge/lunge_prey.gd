## «Стриж» goes for the weakened (rules §8яяг): his flight is `lunge_prey/all` (a share) harder, on one weakened before it
## `lunge_prey/weak` harder in its place. A white cross on each such.
extends PassiveEffect

const CROSS_LOOK := preload("res://drum/passives/cross_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_prey/all": 0.25,
	&"lunge_prey/weak": 0.4,
	&"lunge_prey/weak_l2": 0.55,
	&"lunge_prey/weak_l3": 0.7,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.WEAK, _on_weak)


func shot_started(shot: Shot) -> void:
	shot.might.raise(tune(&"lunge_prey/all"))


func _on_weak(shot: Shot, enemy: Actor) -> void:
	shot.might.raise(tune(&"lunge_prey/weak") - tune(&"lunge_prey/all"), enemy)
	CROSS_LOOK.on(port.room(), enemy.global_position, shot.aim())
