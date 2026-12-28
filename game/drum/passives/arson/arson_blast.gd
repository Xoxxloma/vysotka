## «Керогаз» ends in a blast (rules §8яяг): its pool as it burns out strikes all within its radius and
## `arson_blast/margin` m with `arson_blast/damage`, thrown off at `arson_blast/push` m/s - a body once a shot, however
## many its pools. A pool put out by a new room is gone with no blast.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const LOOK := preload("res://drum/passives/arson/fire_blast_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_blast/damage": 22.0,
	&"arson_blast/damage_l2": 29.0,
	&"arson_blast/damage_l3": 36.0,
	&"arson_blast/margin": 0.8,
	&"arson_blast/push": 10.0,
}
const SOUND := &"barrel_blast"

## The shots whose pools burn: whom each has blown up (instance ids).
var _blown: Dictionary[Shot, Array] = {}


func _init() -> void:
	tuning = TUNING


func room_started() -> void:
	_blown.clear()


func shot_told(shot: Shot, word: StringName, at: Vector3, _enemy: Actor) -> void:
	if word != ARSON.OUT:
		return
	var blown: Array = _blown.get_or_add(shot, [])
	var radius := ARSON.radius_of(shot) + tune(&"arson_blast/margin")
	for enemy in port.targets():
		var offset := Shot.flat(enemy.global_position) - at
		if offset.length() > radius or blown.has(enemy.get_instance_id()):
			continue
		blown.append(enemy.get_instance_id())
		var away := offset if offset.length() >= Shot.POINT_BLANK else shot.aim()
		strike(enemy, tune(&"arson_blast/damage"), away.normalized(), tune(&"arson_blast/push"), shot)
	LOOK.blast(port.room(), at, radius)
	Events.sfx.emit(SOUND, at)


func shot_ended(shot: Shot, _at: Vector3) -> void:
	_blown.erase(shot)
