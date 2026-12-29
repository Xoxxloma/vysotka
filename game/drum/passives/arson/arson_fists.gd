## «Керогаз» lights the fists (rules §8яяг): the hero in its fire and `arson_fists/sec` s after it - a blow of his fists is
## `arson_fists/fist` stronger, the strong strike `arson_fists/strike`, both as the chamber's damage grows, one blow with it,
## and sets on fire whom it struck.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_fists/sec": 3.0,
	&"arson_fists/fist": 3.0,
	&"arson_fists/fist_l2": 4.0,
	&"arson_fists/fist_l3": 5.0,
	&"arson_fists/strike": 10.0,
	&"arson_fists/strike_l2": 13.0,
	&"arson_fists/strike_l3": 16.0,
}
## The fists' blows it is added to, the strong strike's; its modifiers' name.
const FISTS: Array[StringName] = [&"fists/damage", &"fists/finisher_damage", &"player/dash_strike_damage"]
const STRIKE := &"strike/solo_damage"
const SOURCE := &"arson_fists"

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
	_put_out()
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_put_out()


func advance(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		_put_out()


func shot_told(shot: Shot, word: StringName, _at: Vector3, _enemy: Actor) -> void:
	if word != ARSON.IN_FIRE:
		return
	if _left <= 0.0:
		var now := port.shot_of(chamber)
		var grown := now.scale * now.damage
		for key in FISTS:
			Tuning.add_modifier(SOURCE, key, Tuning.Op.ADD, tune(&"arson_fists/fist") * grown)
		Tuning.add_modifier(SOURCE, STRIKE, Tuning.Op.ADD, tune(&"arson_fists/strike") * grown)
	_shot = shot
	_left = tune(&"arson_fists/sec")
	if not is_instance_valid(_look):
		_look = FISTS_LOOK.fire(port.hero, port.stage)
	_look.show_for(_left)


func _on_strike(enemy: Actor, _hit: HitInfo) -> void:
	_light(enemy)


func _on_fist(hurtbox: Hurtbox, _hit: HitInfo) -> void:
	_light(hurtbox.get_parent() as Actor)


func _light(enemy: Actor) -> void:
	if _left <= 0.0 or enemy == null or enemy.health.is_dead():
		return
	ARSON.ignite(enemy, _shot)
	FISTS_LOOK.flare(port.room(), PunchMarks.hit_point(enemy, port.hero.global_position))


func _put_out() -> void:
	_left = 0.0
	Tuning.remove_modifiers(SOURCE)
	if is_instance_valid(_look):
		_look.thin(0)
