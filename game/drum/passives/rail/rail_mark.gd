## Those «Гиперболоид» struck take `rail_mark/share` more of everything for `rail_mark/sec` s (rules §8яяг): the fists,
## the strong strike, whoever strikes them; a boss too.
extends PassiveEffect

const EXPOSED := preload("res://drum/exposed.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_mark/share": 0.2,
	&"rail_mark/share_l2": 0.25,
	&"rail_mark/share_l3": 0.3,
	&"rail_mark/sec": 4.0,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	EXPOSED.warm(port.stage)


func shot_hit(_shot: Shot, enemy: Actor, _amount: float, _killed: bool) -> void:
	EXPOSED.mark(enemy, id, tune(&"rail_mark/share"), tune(&"rail_mark/sec"), EXPOSED.LOOK.Kind.SEAM)
