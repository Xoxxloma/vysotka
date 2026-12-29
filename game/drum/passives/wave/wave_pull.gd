## «Импульс» pulls in (rules §8яяг): the wave draws everyone it reaches to `wave_pull/stop` m of the hero for
## `wave_pull/sec` s and strikes them there, instead of throwing them off: the drawn is stunned for `wave_pull/stun` s
## in place of the chamber's own time, a boss, whom nothing draws, takes `wave_pull/boss` more.
extends PassiveEffect

const WAVE := preload("res://drum/effects/wave.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_pull/stop": 1.2,
	&"wave_pull/sec": 0.25,
	&"wave_pull/stun": 1.6,
	&"wave_pull/stun_l2": 1.8,
	&"wave_pull/stun_l3": 2.0,
	&"wave_pull/boss": 5.0,
	&"wave_pull/boss_l2": 8.0,
	&"wave_pull/boss_l3": 11.0,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(WAVE.PULL, tune(&"wave_pull/stop"))
	shot.shape(WAVE.PULL_SEC, tune(&"wave_pull/sec"))


func shot_hit(shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	if killed:
		return
	if enemy.has_trait(Traits.BOSS_BODY):
		strike(enemy, tune(&"wave_pull/boss"), Vector3.ZERO, 0.0, shot)
	else:
		port.stun(enemy, tune(&"wave_pull/stun"), shot)
