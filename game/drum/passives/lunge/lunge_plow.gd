## «Стриж» carries off those he strikes (rules §8яяг): along his flight at `lunge_plow/speed` m/s, the lane and the
## landing alike, the wall's blow that ends it `lunge_plow/slam` (a share) harder. A boss, whom nothing carries, takes
## `lunge_plow/boss` more, once a shot: a white cross on it.
extends PassiveEffect

const CROSS_LOOK := preload("res://drum/passives/cross_look.gd")
const LUNGE := preload("res://drum/effects/lunge.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_plow/speed": 15.0,
	&"lunge_plow/speed_l2": 17.0,
	&"lunge_plow/speed_l3": 19.0,
	&"lunge_plow/slam": 0.5,
	&"lunge_plow/slam_l2": 0.75,
	&"lunge_plow/slam_l3": 1.0,
	&"lunge_plow/boss": 18.0,
	&"lunge_plow/boss_l2": 24.0,
	&"lunge_plow/boss_l3": 30.0,
}
const CROSS := 1.6

## The boss's bodies the shot under way has paid (instance ids).
var _paid: Dictionary[int, bool] = {}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(LUNGE.PLOW, tune(&"lunge_plow/speed"))


func shot_started(shot: Shot) -> void:
	_paid.clear()
	shot.might.slam_harder(tune(&"lunge_plow/slam"))


func shot_hit(shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	var body := enemy.get_instance_id()
	if killed or not enemy.has_trait(Traits.BOSS_BODY) or _paid.has(body):
		return
	_paid[body] = true
	strike(enemy, tune(&"lunge_plow/boss"), Vector3.ZERO, 0.0, shot)
	CROSS_LOOK.on(port.room(), enemy.global_position, shot.aim(), CROSS)
