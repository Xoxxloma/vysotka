## The fire of «Керогаз» goes over (rules §8яяг): one who dies burning leaves a puddle of it, `arson_spread/radius` m, for
## `arson_spread/sec` s; no more than `arson_spread/most` at once. Whom a puddle lit and no other fire since leaves none.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const SPOT := preload("res://drum/passives/arson/fire_spot.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_spread/sec": 2.0,
	&"arson_spread/sec_l2": 2.5,
	&"arson_spread/sec_l3": 3.0,
	&"arson_spread/radius": 1.2,
	&"arson_spread/most": 3.0,
}

var _puddles: Array[SPOT] = []
## The fire of each puddle of this room, a shot of its own: whom one of them lit last it is seen by.
var _fires: Array[Shot] = []


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.KILL, _on_kill)


func stop() -> void:
	_put_out()


func room_started() -> void:
	_put_out()


func _on_kill(enemy: Actor, hit: HitInfo) -> void:
	# Dead of the fire itself, his last bite is its end: he burns still.
	if not (hit.tag == chamber or ARSON.burns(enemy, chamber)) or _fires.has(ARSON.fire_on(enemy, chamber)):
		return
	_puddles = _puddles.filter(func(puddle: Variant) -> bool: return is_instance_valid(puddle))
	if _puddles.size() >= roundi(tune(&"arson_spread/most")):
		return
	var at := Shot.flat(enemy.global_position)
	var fire := port.shot_of(chamber)
	_fires.append(fire)
	_puddles.append(SPOT.lay(port.room(), fire, at, at, fire.lengthened(tune(&"arson_spread/radius")), tune(&"arson_spread/sec")))


func _put_out() -> void:
	for puddle: Variant in _puddles:
		if is_instance_valid(puddle):
			(puddle as SPOT).queue_free()
	_puddles.clear()
	_fires.clear()
