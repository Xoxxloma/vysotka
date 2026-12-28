## The strong strike pokes the fire (rules §8яяг): on one who burns with «Керогаз» it splashes the fire on - he and all
## within `arson_poke/reach` m past him along the blow take `arson_poke/damage` and burn. No oftener than every
## `arson_poke/every` s.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const BLAST_LOOK := preload("res://drum/passives/arson/fire_blast_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_poke/damage": 14.0,
	&"arson_poke/damage_l2": 20.0,
	&"arson_poke/damage_l3": 26.0,
	&"arson_poke/reach": 3.0,
	&"arson_poke/every": 1.0,
}
const SOUND := &"canister_throw"
## Half the splash's angle.
const HALF_DEG := 60.0

## The last shot of the player's own: its scales are the blow's.
var _shot: Shot
var _rest: float = 0.0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.STRIKE, _on_strike)


func advance(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)


func shot_started(shot: Shot) -> void:
	if not shot.repeated:
		_shot = shot


func _on_strike(enemy: Actor, _hit: HitInfo) -> void:
	if _rest > 0.0 or _shot == null or not ARSON.burns(enemy, chamber):
		return
	_rest = tune(&"arson_poke/every")
	var at := Shot.flat(enemy.global_position)
	var ahead := at - _shot.from()
	ahead = ahead.normalized() if ahead.length() > Shot.POINT_BLANK else _shot.aim()
	var reach := _shot.lengthened(tune(&"arson_poke/reach"))
	BLAST_LOOK.blast(port.room(), at + ahead * reach * 0.5, reach * 0.5)
	Events.sfx.emit(SOUND, enemy.global_position)
	for near in port.targets():
		var to := Shot.flat(near.global_position) - at
		if near != enemy and (to.length() > reach or rad_to_deg(to.angle_to(ahead)) > HALF_DEG):
			continue
		strike(near, tune(&"arson_poke/damage"), ahead, 0.0, _shot)
		ARSON.ignite(near, _shot)
