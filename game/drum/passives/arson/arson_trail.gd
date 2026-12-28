## The hero carries the fire on (rules §8яяг): a dash through a pool of «Керогаз» leaves a strip of it behind him, from the
## pool to where he stopped, `arson_trail/width` m wide, for `arson_trail/sec` s. One strip; it is no pool: a dash through
## it draws nothing.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const SPOT := preload("res://drum/passives/arson/fire_spot.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_trail/sec": 3.0,
	&"arson_trail/sec_l2": 3.6,
	&"arson_trail/sec_l3": 4.2,
	&"arson_trail/width": 1.0,
}
const SOUND := &"canister_throw"

var _dashing: bool = false
## The pool's shot he dashed through and where he was in it first; null - through none.
var _shot: Shot
var _from: Vector3 = Vector3.ZERO
var _strip: SPOT


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.DASH, _on_dash)
	follow(port.facts.dash_over, _on_dash_over)


func stop() -> void:
	_put_out()


func room_started() -> void:
	_dashing = false
	_shot = null
	_put_out()


func shot_told(shot: Shot, word: StringName, _at: Vector3, _enemy: Actor) -> void:
	if word == ARSON.IN_FIRE and _dashing and _shot == null:
		_shot = shot
		_from = shot.from()


func _on_dash(_flight: bool) -> void:
	_dashing = true
	_shot = null


func _on_dash_over(_flight: bool) -> void:
	_dashing = false
	if _shot == null:
		return
	_put_out()
	_strip = SPOT.lay(port.room(), _shot, _from, _shot.from(), tune(&"arson_trail/width") * 0.5, tune(&"arson_trail/sec"))
	_shot = null
	Events.sfx.emit(SOUND, port.hero.global_position)


func _put_out() -> void:
	if is_instance_valid(_strip):
		_strip.queue_free()
	_strip = null
