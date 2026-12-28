## «Гиперболоид» strikes `rail_prey/share` harder, one weakened before the shot - `rail_prey/weak` in its place (rules §8яяг).
extends PassiveEffect

const CROSS_LOOK := preload("res://drum/passives/rail/rail_prey_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_prey/share": 0.15,
	&"rail_prey/weak": 0.4,
	&"rail_prey/weak_l2": 0.55,
	&"rail_prey/weak_l3": 0.7,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.WEAK, _on_weak)


func shot_started(shot: Shot) -> void:
	shot.might.raise(tune(&"rail_prey/share"))


func _on_weak(shot: Shot, enemy: Actor) -> void:
	shot.might.raise(tune(&"rail_prey/weak") - tune(&"rail_prey/share"), enemy)
	CROSS_LOOK.on(port.room(), enemy.global_position, shot.toward_aim_point())
