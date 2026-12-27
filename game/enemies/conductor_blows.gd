## The Conductor's blows under way, his own and the orchestra's: each waits its turn, shows its red for its warning,
## then strikes the hero in its area (BlowArea); one with a `roll` goes on from there as a band round it, beat by beat. A
## blow of a group of the orchestra goes with the group (cancel_of).
## No class_name: preload("res://enemies/conductor_blows.gd").
extends RefCounted

const CLOCK := preload("res://enemies/conductor_clock.gd")
## A band over by a share of a beat this small is over on the beat.
const NEARLY := 0.02
## Whoever is so close before a band on a beat (m) is caught by it: he has to be farther off.
const AHEAD := 0.4
## How far a band will come, in its warning: a line as faint as this.
const FAINT := 0.4
const TUNING: Dictionary[StringName, float] = {
	## A blow has struck the hero: for so long (s) no other of the Orchestra's does him harm.
	&"conductor/mercy_sec": 0.7,
}

## `blow` struck (hit or not); a rolling one - set off.
signal landed(blow: Blow)
## Its warning cut short: it strikes nobody.
signal called_off(blow: Blow)


## Several blows that strike the hero once between them.
class Series:
	var struck: bool = false


class Blow:
	## Its hit's tag, its sound at the blow (&"" none).
	var tag: StringName
	var sound: StringName = &""
	## Whose it is (conductor_phrases.gd's groups); &"" his own.
	var group: StringName = &""
	var area: BlowArea
	var damage: float = 0.0
	## The hero's push from its area's centre (m/s).
	var push: float = 0.0
	## The beats of the fight's clock its red shows at and it strikes at.
	var shows: int = 0
	var strikes: int = 0
	var series: Series
	## After its blow, which takes all up to its area's edge, a band `band` m deep goes on out, so many m a beat, `reach` m
	## off in all, and strikes whom it meets; 0 - none does.
	var roll: float = 0.0
	var band: float = 0.0
	var reach: float = 0.0
	## Its drawing.
	var edge: PackedVector3Array
	var red: Telegraph
	## The blow's own area, the band on its way.
	var _whole: BlowArea

	func _init(p_tag: StringName, p_area: BlowArea, p_damage: float) -> void:
		tag = p_tag
		area = p_area
		damage = p_damage

	func on_beats(p_shows: int, p_strikes: int) -> Blow:
		shows = p_shows
		strikes = p_strikes
		return self

	## The beats the hero is to be out of its red at: the one it strikes at, a band's till it is gone.
	func beats() -> Array[int]:
		var out: Array[int] = [strikes]
		if roll > 0.0:
			out.assign(range(strikes, strikes + ceili((reach - _first().outer + band) / roll - NEARLY) + 1))
		return out

	## What is red at `beat` of those: of a band - all it has gone over by then.
	func red_at(beat: int) -> BlowArea:
		return area if roll <= 0.0 else _first().band(0.0, minf(_first().outer + (beat - strikes) * roll + AHEAD, reach))

	## The band where it is at `position` of the clock: false - it has gone all of its way.
	func roll_to(position: float) -> bool:
		_whole = _first()
		var gone := _whole.outer + (position - strikes) * roll
		if gone - band >= reach:
			return false
		area = _whole.band(maxf(gone - band, 0.0), minf(gone, reach))
		return true

	func is_rolling() -> bool:
		return _whole != null

	## Its band has gone over `at` and on.
	func is_past(at: Vector3) -> bool:
		return is_rolling() and _whole.band(0.0, area.inner).has(at)

	func _first() -> BlowArea:
		return _whole if is_rolling() else area


## The fight's beats.
var clock: CLOCK

var _body: Enemy
var _on: Array[Blow] = []
var _spare: Array[Telegraph] = []


func _init(body: Enemy) -> void:
	_body = body


## A blow whose red is due shows it at once: its warning is whole from the tick it was laid in.
func add(blow: Blow) -> void:
	_on.append(blow)
	if _is_shown(blow):
		_draw(blow, _share(blow))


## The blows laid and not yet struck.
func under_way() -> Array[Blow]:
	return _on.duplicate()


## The attacks whose red is on the floor now, each once.
func shown() -> Array[StringName]:
	var out: Array[StringName] = []
	for blow in _on:
		if _is_shown(blow) and not out.has(blow.tag):
			out.append(blow.tag)
	return out


func tick() -> void:
	for blow in under_way():
		if not _is_shown(blow):
			continue
		var share := _share(blow)
		if share < 1.0:
			_draw(blow, share)
		elif blow.roll > 0.0:
			_roll(blow)
		else:
			_drop(blow)
			_sound(blow)
			_strike(blow)
			landed.emit(blow)


func _is_shown(blow: Blow) -> bool:
	return clock.count >= blow.shows


## How much of its warning has gone; 1 - it strikes.
func _share(blow: Blow) -> float:
	if clock.count >= blow.strikes:
		return 1.0
	return clampf((clock.position() - blow.shows) / maxf(blow.strikes - blow.shows, 1.0), 0.0, 0.99)


func _draw(blow: Blow, share: float) -> void:
	if blow.red == null:
		blow.edge = blow.area.outline(_body)
		blow.red = _spare.pop_back() if not _spare.is_empty() else _body.make_telegraph()
	blow.area.draw(blow.red, blow.edge, share)
	if blow.roll > 0.0 and not blow.is_rolling():
		blow.red.add_rim(blow.area.band(0.0, blow.reach).outline(_body), FAINT)


func cancel() -> void:
	for blow in under_way():
		_call_off(blow)


func cancel_of(group: StringName) -> void:
	for blow in under_way():
		if blow.group == group:
			_call_off(blow)


func _call_off(blow: Blow) -> void:
	_drop(blow)
	called_off.emit(blow)


func _drop(blow: Blow) -> void:
	_on.erase(blow)
	if blow.red != null:
		blow.red.clear()
		_spare.append(blow.red)
		blow.red = null


func _roll(blow: Blow) -> void:
	if not blow.is_rolling():
		_sound(blow)
		landed.emit(blow)
	if not blow.roll_to(clock.position()):
		_drop(blow)
		return
	_draw(blow, 1.0)
	_strike(blow)


## The beat of the fight: as loud wherever it lands.
func _sound(blow: Blow) -> void:
	if blow.sound != &"":
		Events.sfx.emit(blow.sound, Vector3.INF)


## Once a series, none in the mercy after the last one that struck him (HeroBite); from its area's centre.
func _strike(blow: Blow) -> void:
	if blow.damage <= 0.0 or (blow.series != null and blow.series.struck):
		return
	for found in blow.area.victims(_body):
		var way := Flat.of(found.global_position) - blow.area.centre
		var along := blow.area.way if way.length() < 0.05 else way.normalized()
		var untouched := found.health != null and found.health.invulnerable
		var by := HitInfo.make(blow.damage, HitInfo.KIND_AREA, _body, along, blow.push, blow.tag)
		var hit := HeroBite.bite(found, by, _body, _body.tune(&"conductor/mercy_sec"))
		# A band he went through in his dash is behind him: one dodge, not one a tick.
		if blow.series != null and (hit or (untouched and blow.is_rolling())):
			blow.series.struck = true
