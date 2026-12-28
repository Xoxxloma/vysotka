## «Импульс» leaves those it struck at `wave_slow/share` of their speed - the walk, the windup and the blow - for
## `wave_slow/sec` s (rules §8яяг); one no slow takes (an elite, a boss: EnemyDaze) takes `wave_slow/heavy` more damage
## instead. Grey dust at the feet of the slowed.
extends PassiveEffect

const LOOK := preload("res://drum/passives/wave/wave_slow_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_slow/share": 0.5,
	&"wave_slow/sec": 3.0,
	&"wave_slow/sec_l2": 3.5,
	&"wave_slow/sec_l3": 4.0,
	&"wave_slow/heavy": 10.0,
	&"wave_slow/heavy_l2": 14.0,
	&"wave_slow/heavy_l3": 18.0,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	LOOK.warm(port.stage)


func shot_hit(shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	if killed:
		return
	var foe := enemy as Enemy
	if foe != null:
		foe.slow(tune(&"wave_slow/sec"), tune(&"wave_slow/share"))
	if foe != null and foe.is_slowed():
		LOOK.at_feet(foe, tune(&"wave_slow/sec"))
	else:
		strike(enemy, tune(&"wave_slow/heavy"), Vector3.ZERO, 0.0, shot)
