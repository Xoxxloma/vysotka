## «Керогаз» lights the fists (rules §8яяг): the hero in its fire and `arson_fists/sec` s after it - a blow of his fists
## burns the one it struck for `arson_fists/fist` more, the strong strike for `arson_fists/strike`, with the shot's scale.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_fists/sec": 3.0,
	&"arson_fists/fist": 5.0,
	&"arson_fists/strike": 15.0,
}

## The shot whose fire is on the fists, its seconds left.
var _shot: Shot
var _left: float = 0.0
var _look: FISTS_LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.STRIKE, _on_strike)
	if port.fists != null:
		follow(port.fists.hit_landed, _on_fist)


func stop() -> void:
	_left = 0.0
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_left = 0.0
	if is_instance_valid(_look):
		_look.thin(0)


func advance(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)


func shot_told(shot: Shot, word: StringName, _at: Vector3, _enemy: Actor) -> void:
	if word != ARSON.IN_FIRE:
		return
	_shot = shot
	_left = tune(&"arson_fists/sec")
	if not is_instance_valid(_look):
		_look = FISTS_LOOK.fire(port.hero, port.stage)
	_look.show_for(_left)


func _on_strike(enemy: Actor, hit: HitInfo) -> void:
	_burn(enemy, tune(&"arson_fists/strike"), hit.direction)


func _on_fist(hurtbox: Hurtbox, hit: HitInfo) -> void:
	_burn(hurtbox.get_parent() as Actor, tune(&"arson_fists/fist"), hit.direction)


func _burn(enemy: Actor, amount: float, way: Vector3) -> void:
	if _left <= 0.0 or enemy == null or enemy.health.is_dead():
		return
	strike(enemy, amount, way, 0.0, _shot)
	FISTS_LOOK.flare(port.room(), PunchMarks.hit_point(enemy, port.hero.global_position))
