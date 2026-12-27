## «Импульс» leaves those it struck at `wave_slow/share` of their speed - the walk, the windup and the blow - for
## `wave_slow/sec` s (rules §8яяг); an elite and a boss are never slowed (Enemy.slow). Grey dust at their feet.
extends PassiveEffect

const LOOK := preload("res://drum/passives/wave/wave_slow_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_slow/share": 0.5,
	&"wave_slow/sec": 3.0,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	LOOK.warm(port.stage)


func shot_hit(_shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	var foe := enemy as Enemy
	if killed or foe == null:
		return
	foe.slow(tune(&"wave_slow/sec"), tune(&"wave_slow/share"))
	if foe.is_slowed():
		LOOK.at_feet(foe, tune(&"wave_slow/sec"))
