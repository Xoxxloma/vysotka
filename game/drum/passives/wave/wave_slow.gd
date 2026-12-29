## «Импульс» leaves those it struck `wave_slow/slow` (a share) slower - the walk, the windup and the blow - for
## `wave_slow/sec` s (rules §8яяг), an elite and a boss as any other. Grey dust at the feet of the slowed.
extends PassiveEffect

const LOOK := preload("res://drum/passives/wave/wave_slow_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_slow/slow": 0.2,
	&"wave_slow/slow_l2": 0.25,
	&"wave_slow/slow_l3": 0.3,
	&"wave_slow/sec": 3.0,
	&"wave_slow/sec_l2": 3.5,
	&"wave_slow/sec_l3": 4.0,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	LOOK.warm(port.stage)


func shot_hit(_shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	if killed:
		return
	enemy.slow(tune(&"wave_slow/sec"), 1.0 - tune(&"wave_slow/slow"))
	if enemy.is_slowed():
		LOOK.at_feet(enemy, tune(&"wave_slow/sec"), enemy.body_radius)
