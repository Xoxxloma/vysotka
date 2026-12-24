## The Conductor's blows under way: each waits its turn, shows its red for its warning, then strikes the hero in its
## area (BlowArea). A blow of a pair of his batons goes with the pair (cancel_pair).
## No class_name: preload("res://enemies/conductor_blows.gd").
extends RefCounted

## `blow` struck (hit or not).
signal landed(blow: Blow)

## No pair's: his own.
const NO_PAIR := -1


## Several blows that strike the hero once between them.
class Series:
	var struck: bool = false


class Blow:
	## Its hit's tag, its sound at the blow (&"" none).
	var tag: StringName
	var sound: StringName = &""
	var pair: int = NO_PAIR
	var area: BlowArea
	var damage: float = 0.0
	## The hero's push from its area's centre (m/s).
	var push: float = 0.0
	## Seconds before its red shows, then its warning.
	var wait: float = 0.0
	var warn: float = 0.5
	var series: Series
	## Its warning's time gone, its drawing.
	var gone: float = 0.0
	var edge: PackedVector3Array
	var red: Telegraph

	func _init(p_tag: StringName, p_area: BlowArea, p_warn: float, p_damage: float) -> void:
		tag = p_tag
		area = p_area
		warn = maxf(p_warn, 0.01)
		damage = p_damage


var _body: Enemy
var _on: Array[Blow] = []
var _spare: Array[Telegraph] = []


func _init(body: Enemy) -> void:
	_body = body


func add(blow: Blow) -> void:
	_on.append(blow)


func is_busy() -> bool:
	return not _on.is_empty()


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
			continue
		_drop(blow)
		_strike(blow)


func cancel() -> void:
	for blow: Blow in _on.duplicate():
		_drop(blow)


func cancel_pair(pair: int) -> void:
	for blow: Blow in _on.duplicate():
		if blow.pair == pair:
			_drop(blow)


func _drop(blow: Blow) -> void:
	_on.erase(blow)
	if blow.red != null:
		blow.red.clear()
		_spare.append(blow.red)
		blow.red = null


func _strike(blow: Blow) -> void:
	if blow.sound != &"":
		Events.sfx.emit(blow.sound, blow.area.centre)
	if blow.damage > 0.0 and (blow.series == null or not blow.series.struck):
		for found in blow.area.victims(_body):
			var way := Flat.of(found.global_position) - blow.area.centre
			var along := way.normalized() if way.length() > 0.05 else blow.area.way
			var hit := found.take_hit(HitInfo.make(blow.damage, HitInfo.KIND_AREA, _body, along, blow.push, blow.tag))
			if hit and blow.series != null:
				blow.series.struck = true
	landed.emit(blow)
