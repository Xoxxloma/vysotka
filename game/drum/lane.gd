## A lane that strikes behind the hero as he goes (rules §3а, §8яъ: «Стриж»'s flight, a dash after it): whom his last
## stretch passed, each once, and what is seen of it - the white strip on the floor, the dust kicked up. Its owner deals
## the blows. No class_name: preload("res://drum/lane.gd").
extends RefCounted

const TRACES := Shot.TRACES
## The lane's dust is kicked up every this many metres he goes, this fast.
const PUFF_STEP := 1.5
const PUFF_SPEED := 7.0
## The lane's white on the floor: at full white 2 m of it read as a slab.
const ALPHA := 0.4

var _shot: Shot
var _start: Vector3
var _way: Vector3
var _width: float
## Where the last stretch ended and the way it went; where its dust was last kicked up.
var _from: Vector3
var _along: Vector3
var _puff: Vector3
## Instance ids of the enemies it has struck.
var _struck: Array[int] = []
var _trace: TRACES.Trace


## Of `shot`, from `start` (flat) along `way`, `width` metres wide.
func _init(shot: Shot, start: Vector3, way: Vector3, width: float) -> void:
	_shot = shot
	_start = start
	_from = start
	_along = way
	_puff = start
	_way = way
	_width = width
	# §8яд.5в: «Стриж»'s trail white, no teal; the lane's width.
	_trace = shot.traces.strip(start, start, width, ChamberFx.FLASH_WHITE, 0.0, way)
	(_trace.material_override as StandardMaterial3D).albedo_color.a = ALPHA


## He is at `here` (flat) now: whom the stretch since the last call passed and this lane has not struck yet. One
## still ahead of him waits for the lane to reach it.
func pass_to(here: Vector3) -> Array[Actor]:
	var out: Array[Actor] = []
	var stretch := here - _from
	if stretch.length() < Shot.POINT_BLANK:
		return out
	_along = stretch.normalized()
	for enemy: Actor in _shot.targets():
		if _struck.has(enemy.get_instance_id()):
			continue
		var along := (Shot.flat(enemy.global_position) - _from).dot(_along)
		if along < 0.0 or along > stretch.length() or _off_axis(enemy).length() > _width * 0.5:
			continue
		_struck.append(enemy.get_instance_id())
		out.append(enemy)
	while _puff.distance_to(here) >= PUFF_STEP:
		_puff = _puff.move_toward(here, PUFF_STEP)
		ChamberFx.dust(_shot.stage, _puff, PUFF_SPEED)
	_from = here
	if is_instance_valid(_trace):
		_shot.traces.place_strip(_trace, _start, here, _width, _way)
	return out


## The way off the lane's last stretch to `enemy`; right on its axis - to the left.
func aside(enemy: Actor) -> Vector3:
	var off := _off_axis(enemy)
	return off.normalized() if off.length() >= Shot.POINT_BLANK else Vector3(_along.z, 0.0, -_along.x)


func _off_axis(enemy: Actor) -> Vector3:
	var offset := Shot.flat(enemy.global_position) - _from
	return offset - _along * offset.dot(_along)


## It is over: its strip fades.
func fade() -> void:
	if is_instance_valid(_trace):
		_trace.begin(_trace.mesh, Color(ChamberFx.FLASH_WHITE, ALPHA), TRACES.TRACE_SEC)
		_shot.traces.keep(_trace)
	_trace = null


## Gone at once, with its room.
func drop() -> void:
	if is_instance_valid(_trace):
		_trace.queue_free()
	_trace = null
