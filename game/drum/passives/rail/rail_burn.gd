## Those «Гиперболоид» struck burn (rules §8яяг): `rail_burn/per_sec` a second for `rail_burn/sec`, a boss too.
extends PassiveEffect

const WOUNDS := preload("res://drum/wounds.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_burn/per_sec": 7.0,
	&"rail_burn/sec": 4.0,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	WOUNDS.warm(port.stage)


func shot_hit(shot: Shot, enemy: Actor, _amount: float, _killed: bool) -> void:
	WOUNDS.lay(enemy, id, shot, tune(&"rail_burn/per_sec"), tune(&"rail_burn/sec"), WOUNDS.LOOK.Kind.FIRE)
