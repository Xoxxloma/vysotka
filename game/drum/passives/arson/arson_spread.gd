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

var _shot: Shot
var _puddles: Array[SPOT] = []
## Whom a puddle lit last (instance ids).
var _lit: Dictionary[int, bool] = {}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.KILL, _on_kill)


func stop() -> void:
	_put_out()


func room_started() -> void:
	_put_out()


func shot_started(shot: Shot) -> void:
	_shot = shot


## The chamber's own fire is on him again.
func shot_hit(_of: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	if not killed:
		_lit.erase(enemy.get_instance_id())


func _on_kill(enemy: Actor, hit: HitInfo) -> void:
	var by_puddle := _lit.has(enemy.get_instance_id())
	_lit.erase(enemy.get_instance_id())
	# Dead of the fire itself, his last bite is its end: he burns still.
	if _shot == null or by_puddle or not (hit.tag == chamber or ARSON.burns(enemy, chamber)):
		return
	_puddles = _puddles.filter(func(puddle: Variant) -> bool: return is_instance_valid(puddle))
	if _puddles.size() >= roundi(tune(&"arson_spread/most")):
		return
	var at := Shot.flat(enemy.global_position)
	var spot := SPOT.lay(port.room(), _shot, at, at, _shot.lengthened(tune(&"arson_spread/radius")), tune(&"arson_spread/sec"))
	spot.lit.connect(func(lit: Actor) -> void: _lit[lit.get_instance_id()] = true)
	_puddles.append(spot)


func _put_out() -> void:
	for puddle: Variant in _puddles:
		if is_instance_valid(puddle):
			(puddle as SPOT).queue_free()
	_puddles.clear()
	_lit.clear()
