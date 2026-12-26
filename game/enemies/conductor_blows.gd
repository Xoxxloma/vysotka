## The Conductor's blows under way, his own and the orchestra's: each waits its turn, shows its red for its warning,
## then strikes the hero in its area (BlowArea); one with a `roll` goes on across the stage as a band. A blow of a
## group of the orchestra goes with the group (cancel_of).
## No class_name: preload("res://enemies/conductor_blows.gd").
extends RefCounted

## `blow` struck (hit or not); a rolling one - set off.
signal landed(blow: Blow)


## Several blows that strike the hero once between them.
class Series:
	var struck: bool = false


class Blow:
	## Its hit's tag, its sound at the blow (&"" none).
	var tag: StringName
	var sound: StringName = &""
	## Whose it is (conductor_links.gd's groups); &"" his own.
	var group: StringName = &""
	var area: BlowArea
	var damage: float = 0.0
	## The hero's push from its area's centre (m/s).
	var push: float = 0.0
	## Seconds before its red shows, then its warning.
	var wait: float = 0.0
	var warn: float = 0.5
	var series: Series
	## Its area a strip: the warning over, a band `band` m deep goes along it this fast (m/s) and strikes whom it meets.
	var roll: float = 0.0
	var band: float = 1.0
	## Its warning's time gone, its drawing.
	var gone: float = 0.0
	var edge: PackedVector3Array
	var red: Telegraph
	var _rolled: float = 0.0
	var _whole: BlowArea

	func _init(p_tag: StringName, p_area: BlowArea, p_warn: float, p_damage: float) -> void:
		tag = p_tag
		area = p_area
		warn = maxf(p_warn, 0.01)
		damage = p_damage

	## Seconds from its warning's end to the band's leaving the strip; 0 with no roll.
	func roll_sec() -> float:
		return (area.outer + band) / roll if roll > 0.0 else 0.0

	## The band `delta` further along the strip: false - it has left it.
	func advance(delta: float) -> bool:
		if _whole == null:
			_whole = area
		_rolled += roll * delta
		var from := maxf(_rolled - band, 0.0)
		var to := minf(_rolled, _whole.outer)
		if from >= to:
			return false
		area = BlowArea.strip(_whole.centre + _whole.way * from, _whole.way, to - from, _whole.half * 2.0)
		return true

	func is_rolling() -> bool:
		return _whole != null


var _body: Enemy
var _on: Array[Blow] = []
var _spare: Array[Telegraph] = []


func _init(body: Enemy) -> void:
	_body = body


func add(blow: Blow) -> void:
	_on.append(blow)


## The attacks whose red is on the floor now, each once.
func shown() -> Array[StringName]:
	var out: Array[StringName] = []
	for blow in _on:
		if blow.wait <= 0.0 and not out.has(blow.tag):
			out.append(blow.tag)
	return out


## The band of `tag` on its way now; null none.
func rolling(tag: StringName) -> BlowArea:
	for blow in _on:
		if blow.tag == tag and blow.is_rolling():
			return blow.area
	return null


func tick(delta: float) -> void:
	for blow: Blow in _on.duplicate():
		if blow.wait > 0.0:
			blow.wait -= delta
			continue
		blow.gone += delta
		if blow.red == null:
			blow.edge = blow.area.outline(_body)
			blow.red = _spare.pop_back() if not _spare.is_empty() else _body.make_telegraph()
		if blow.gone < blow.warn:
			blow.area.draw(blow.red, blow.edge, blow.gone / blow.warn)
		elif blow.roll > 0.0:
			_roll(blow, delta)
		else:
			_drop(blow)
			_sound(blow)
			_strike(blow)
			landed.emit(blow)


func cancel() -> void:
	for blow: Blow in _on.duplicate():
		_drop(blow)


func cancel_of(group: StringName) -> void:
	for blow: Blow in _on.duplicate():
		if blow.group == group:
			_drop(blow)


func _drop(blow: Blow) -> void:
	_on.erase(blow)
	if blow.red != null:
		blow.red.clear()
		_spare.append(blow.red)
		blow.red = null


func _roll(blow: Blow, delta: float) -> void:
	if not blow.is_rolling():
		_sound(blow)
		landed.emit(blow)
	if not blow.advance(delta):
		_drop(blow)
		return
	blow.area.draw(blow.red, blow.edge, 1.0)
	_strike(blow)


func _sound(blow: Blow) -> void:
	if blow.sound != &"":
		Events.sfx.emit(blow.sound, blow.area.centre)


## Once a series; a band's hit goes its way, any other from its area's centre.
func _strike(blow: Blow) -> void:
	if blow.damage <= 0.0 or (blow.series != null and blow.series.struck):
		return
	for found in blow.area.victims(_body):
		var way := Flat.of(found.global_position) - blow.area.centre
		var along := way.normalized() if way.length() > 0.05 and blow.roll <= 0.0 else blow.area.way
		var untouched := found.health != null and found.health.invulnerable
		var hit := found.take_hit(HitInfo.make(blow.damage, HitInfo.KIND_AREA, _body, along, blow.push, blow.tag))
		# A band he went through in his dash is behind him: one dodge, not one a tick.
		if blow.series != null and (hit or (untouched and blow.roll > 0.0)):
			blow.series.struck = true
