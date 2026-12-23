## «Перемотка» (rules §4, §8ял.4): back to where the hero was `mod/rewind_sec` ago (the earliest point known when the
## room's history is shorter), with the health of that moment if it was higher; out of a machine he was inside then,
## as after a dash. Its history: his place and health one entry a step of game time from the hero's effects' start
## (watch()), forgotten as a room is entered (new_room()) - a rewind never leads out of the room. Its marks: teal
## rings where he was and where he is, a bolt between.
extends ModuleEffect

const TUNING: Dictionary[StringName, float] = {
	&"mod/rewind_sec": 3.0,
}

## The hero's shot it records his track by (watch()).
var _watched: Shot
## Game seconds, moved by advance().
var _clock: float = 0.0
## Where he was and with how much health, one entry per advance(); the first entry is the one a rewind returns to.
var _times: PackedFloat64Array = PackedFloat64Array()
var _places: PackedVector3Array = PackedVector3Array()
var _hps: PackedFloat64Array = PackedFloat64Array()


func _init() -> void:
	tuning = TUNING


func watch(shot: Shot) -> void:
	_watched = shot
	new_room()


func new_room() -> void:
	_times.clear()
	_places.clear()
	_hps.clear()


func cast(shot: Shot) -> void:
	var color := Palette.HERO
	var from := shot.from()
	shot.traces.ring(from, Shot.TRACES.SELF_RING_RADIUS, color, Shot.TRACES.TRACE_SEC, 1.0)
	if _times.is_empty():
		return
	var hp_then := _hps[0]
	shot.hero.teleport(Shot.flat(_places[0]))
	# §8ял.4: 3 s ago he may have been inside a machine mid-dash - out of it as after the dash.
	shot.hero.step_out(Vector3.ZERO)
	var to := shot.from()
	if hp_then > shot.health.hp:
		shot.health.heal(hp_then - shot.health.hp)
	shot.traces.ring(to, Shot.TRACES.SELF_RING_RADIUS, color, Shot.TRACES.TRACE_SEC, 0.2)
	if (to - from).length() >= Shot.POINT_BLANK:
		shot.traces.bolt(from, to, color)


## One entry per step; entries older than `mod/rewind_sec` go, except the newest of them: it is the point a rewind
## returns to.
func advance(delta: float) -> void:
	_clock += delta
	if _watched == null or not _watched.is_live():
		return
	_times.append(_clock)
	_places.append(_watched.hero.global_position)
	_hps.append(_watched.health.hp)
	var horizon := _clock - _watched.tune(&"mod/rewind_sec", TUNING[&"mod/rewind_sec"])
	while _times.size() >= 2 and _times[1] <= horizon + 0.000001:
		_times.remove_at(0)
		_places.remove_at(0)
		_hps.remove_at(0)


## Seconds of history a rewind can go back by now (at most `mod/rewind_sec`).
func span() -> float:
	if _times.is_empty():
		return 0.0
	return _clock - _times[0]
