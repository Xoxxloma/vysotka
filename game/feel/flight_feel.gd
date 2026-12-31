## The weight of a flight that counts as a dash (rules §8яъ, Hero.flying_as_dash; whatever carries him): it runs at the
## game's own pace, so what would stop time or shake the camera in it waits for its end and is felt once, as he lands -
## the longest stop, the hardest shake. What it threw and hit goes on dying and knocking against walls a while after
## (feel/flight_rest): that may still lengthen the landing's stop, never begin another. FeelDirector asks and stops the
## time. No class_name: preload("res://feel/flight_feel.gd").
extends RefCounted

var _flying: bool = false
## The longest stop (s) and the hardest shake asked for in the flight; after it - the shake its landing has given.
var _stop: float = 0.0
var _shake: float = 0.0
## Runs from the landing for feel/flight_rest (ignores the time scale and the pause).
var _rest: SceneTreeTimer


## He takes off; `stop` - the one that runs as he does (the shot's own): it waits for the landing too.
func take_off(stop: float) -> void:
	_flying = true
	_stop = stop
	_shake = 0.0
	_rest = null


func is_flying() -> bool:
	return _flying


func keep_stop(duration: float) -> void:
	_stop = maxf(_stop, duration)


func keep_shake(trauma: float) -> void:
	_shake = maxf(_shake, trauma)


## He lands: the stop to give now; `rest` runs from here.
func land(rest: SceneTreeTimer) -> float:
	_flying = false
	_rest = rest
	return _stop


## The shake to give as he lands.
func landing_shake() -> float:
	return _shake


## True for a blow of the drum's (`hit`, a wall's and a body's come of its push too) while the flight's rest runs.
func is_aftermath(hit: HitInfo) -> bool:
	return _rest != null and _rest.time_left > 0.0 and hit != null and hit.kind == HitInfo.KIND_DRUM


## What of an aftermath's shake the landing has not given yet.
func more_shake(trauma: float) -> float:
	var more := maxf(trauma - _shake, 0.0)
	_shake += more
	return more
