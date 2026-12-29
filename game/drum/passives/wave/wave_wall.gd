## «Импульс» throws into the walls (rules §8яяг): his throw is `wave_wall/push` (a share) stronger, the blow of the wall or
## of another it ends in `wave_wall/slam` harder. A boss, whom nothing throws, takes `wave_wall/boss` more: a white
## cross on it.
extends PassiveEffect

const WAVE := preload("res://drum/effects/wave.gd")
const CROSS_LOOK := preload("res://drum/passives/cross_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_wall/push": 0.2,
	&"wave_wall/slam": 0.75,
	&"wave_wall/slam_l2": 1.05,
	&"wave_wall/slam_l3": 1.35,
	&"wave_wall/boss": 11.0,
	&"wave_wall/boss_l2": 15.0,
	&"wave_wall/boss_l3": 20.0,
}
const CROSS := 1.6


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(WAVE.PUSH_MORE, tune(&"wave_wall/push"))


func shot_started(shot: Shot) -> void:
	shot.might.slam_harder(tune(&"wave_wall/slam"))


func shot_hit(shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	if not killed and enemy.has_trait(Traits.BOSS_BODY):
		strike(enemy, tune(&"wave_wall/boss"), Vector3.ZERO, 0.0, shot)
		CROSS_LOOK.on(port.room(), enemy.global_position, shot.aim(), CROSS)
