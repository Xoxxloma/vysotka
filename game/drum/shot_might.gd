## How much harder a shot's own blows are by what the chamber's passives add to it (rules §8яяг.18): shares, on everyone
## or on one body, added up and not multiplied; with the shot's scale no more than `module/damage_max`. It knows who was
## weakened before the shot: what the shot itself leaves on a body does not count.
class_name ShotMight
extends RefCounted

## The shot's first blow is about to land on `enemy`: what is stronger on him is said now (raise).
signal met(enemy: Actor)

## The wall's blow its push ends in ×this (HitInfo.slam).
var slam: float = 1.0
## The shot's scale with every share, at most (module_levels.gd).
var _most: float
var _more: float = 0.0
## By a body's instance id: its own shares; weakened as the shot went off; met already.
var _more_on: Dictionary[int, float] = {}
var _weakened: Dictionary[int, bool] = {}
var _met: Dictionary[int, bool] = {}


## `among` - whom the shot may strike as it goes off.
func _init(most: float, among: Array[Actor]) -> void:
	_most = most
	for enemy in among:
		if enemy.is_weakened():
			_weakened[enemy.get_instance_id()] = true


## The shot's own blows `more` (a share) harder, on `enemy` alone when it is given. Said before they land: as the shot
## starts or as it meets a body.
func raise(more: float, enemy: Actor = null) -> void:
	if enemy == null:
		_more += more
		return
	var body := enemy.get_instance_id()
	var had: float = _more_on.get(body, 0.0)
	_more_on[body] = had + more


## The blow of the wall or of another its push sends a body into is `more` (a share) harder.
func slam_harder(more: float) -> void:
	slam += more


## `enemy` was weakened (Actor.is_weakened) before the shot.
func was_weakened(enemy: Actor) -> bool:
	return _weakened.has(enemy.get_instance_id())


## What a blow on `enemy` of the shot at `scale` is times by the shares.
func factor(enemy: Actor, scale: float) -> float:
	var body := enemy.get_instance_id()
	if not _met.has(body):
		_met[body] = true
		met.emit(enemy)
	var on_him: float = _more_on.get(body, 0.0)
	return minf(1.0 + _more + on_him, maxf(_most / maxf(scale, 0.001), 1.0))
