## The hero carries the fire on (rules §8яяг). While a pool of «Керогаз» burns in the room, those his own dash goes through -
## nearer to his middle than `arson_trail/reach` m - take `arson_trail/damage` and catch fire, each once a dash, all of them
## as it ends: a death on his way would stop time in the middle of it, one after another. A dash through a pool, a chamber's
## flight too, leaves a strip of fire behind him, from the pool to where he stopped, `arson_trail/width` m wide, for
## `arson_trail/sec` s. One strip; it is no pool.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const SPOT := preload("res://drum/passives/arson/fire_spot.gd")
const SWEEP := preload("res://drum/sweep.gd")
const FLAME := preload("res://drum/passives/fists_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_trail/damage": 8.0,
	&"arson_trail/damage_l2": 12.0,
	&"arson_trail/damage_l3": 16.0,
	&"arson_trail/reach": 0.3,
	&"arson_trail/sec": 3.0,
	&"arson_trail/sec_l2": 3.6,
	&"arson_trail/sec_l3": 4.2,
	&"arson_trail/width": 1.0,
}
## The fire of the chamber, one for a whole dash.
const SOUND := &"arson_fire"

var _dashing: bool = false
## The pool's shot he dashed through and where he was in it first; null - through none.
var _shot: Shot
var _from: Vector3 = Vector3.ZERO
var _strip: SPOT
## The shots of the pools that burn, one for each pool, the last laid last.
var _pools: Array[Shot] = []
## The player's own dash under way: whom it went through while a pool burnt; null - none.
var _through: SWEEP
## Where he dashed off; where he was a step ago.
var _start: Vector3 = Vector3.ZERO
var _last: Vector3 = Vector3.ZERO
## The shot whose fire those take.
var _fire: Shot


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
	_through = null
	_pools.clear()
	_put_out()


func advance(_delta: float) -> void:
	if _through != null:
		_go_through()


func shot_told(shot: Shot, word: StringName, _at: Vector3, _enemy: Actor) -> void:
	match word:
		ARSON.LAID:
			_pools.append(shot)
		ARSON.OUT:
			_pools.erase(shot)
		ARSON.IN_FIRE when _dashing and _shot == null:
			_shot = shot
			_from = shot.from()


func _on_dash(flight: bool) -> void:
	_dashing = true
	_shot = null
	_through = null if flight else SWEEP.new()
	_start = Shot.flat(port.hero.global_position)
	_last = _start


func _on_dash_over(_flight: bool) -> void:
	_dashing = false
	if _through != null:
		_go_through()
		_burn_them()
	if _shot != null:
		_put_out()
		_strip = SPOT.lay(port.room(), _shot, _from, _shot.from(), _shot.lengthened(tune(&"arson_trail/width")) * 0.5, tune(&"arson_trail/sec"))
	if _shot != null or (_through != null and not _through.touched.is_empty()):
		Events.sfx.emit(SOUND, port.hero.global_position)
	_through = null
	_shot = null


## The shot of the pool that burns now, the last laid; a repeat's, weaker, only when no pool of the player's own burns; null -
## no pool does.
func _burning() -> Shot:
	for index in range(_pools.size() - 1, -1, -1):
		if not _pools[index].repeated:
			return _pools[index]
	return null if _pools.is_empty() else _pools[-1]


## Whom he has gone through since the last step: one he only stood against as he dashed off, not ahead of him, is not on
## his way.
func _go_through() -> void:
	var here := Shot.flat(port.hero.global_position)
	var fire := _burning()
	if fire != null:
		_fire = fire
		var ahead := func(enemy: Actor) -> bool: return (Shot.flat(enemy.global_position) - _start).dot(here - _start) > 0.0
		_through.meet(port.targets().filter(ahead), _last, here, fire.lengthened(tune(&"arson_trail/reach")))
	_last = here


## His dash is over: the blow and the fire to each it went through, the blow as strong as the pool's shot, no crit of it.
func _burn_them() -> void:
	if _through.touched.is_empty():
		return
	var blow := port.shot_of(chamber)
	blow.scale = _fire.scale
	blow.damage = _fire.damage
	for enemy in port.targets():
		if not _through.touched.has(enemy.get_instance_id()):
			continue
		FLAME.flare(port.room(), PunchMarks.hit_point(enemy, port.hero.global_position))
		strike(enemy, tune(&"arson_trail/damage"), Vector3.ZERO, 0.0, blow)
		ARSON.ignite(enemy, _fire)


func _put_out() -> void:
	if is_instance_valid(_strip):
		_strip.queue_free()
	_strip = null
