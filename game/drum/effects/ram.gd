## «Таран» (rules §8б): he flies mod/ram_distance along the aim in mod/ram_duration, untouchable (Hero.launch; over a
## hole as a dash, §2.13); whoever he passes within half mod/ram_width is struck once and thrown forward and aside.
## Its lane in his teal grows with him on the floor and fades after the flight. Its blows keep its shot's scale.
extends ModuleEffect

const TRACES := Shot.TRACES
const TUNING: Dictionary[StringName, float] = {
	&"mod/ram_distance": 7.0,
	&"mod/ram_duration": 0.27,
	&"mod/ram_width": 1.6,
	&"mod/ram_damage": 30.0,
	&"mod/ram_knockback": 10.0,
}
## Its metres «Дальнобой» and an overclock lengthen (docs/engineering.md §14 П9).
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"mod/ram_distance": Knob.REACH,
	&"mod/ram_width": Knob.REACH,
}
## The flight keeps sweeping this long after its time is up: it ends on a tick.
const GRACE_SEC := 0.05

## The shot in flight (null before the first).
var _shot: Shot
var _flying: bool = false
## He takes off at the next step, out of the cast: what the end of a dash it cuts sets off strikes with its own
## numbers, not the shot's (§8яу.60а).
var _take_off: bool = false
var _left: float = 0.0
var _start: Vector3 = Vector3.ZERO
## Where the last sweep ended.
var _from: Vector3 = Vector3.ZERO
var _direction: Vector3 = Vector3.FORWARD
## Instance ids of the enemies this flight has already hit.
var _struck: Array[int] = []
var _trace: TRACES.Trace


func _init() -> void:
	tuning = TUNING
	knob_traits = KNOB_TRAITS


func cast(shot: Shot) -> void:
	_shot = shot
	_direction = shot.aim()
	# A lane with no length yet lies along the last ram's way (the lunge's lane too).
	shot.traces.lane_way = _direction
	_start = shot.from()
	_from = _start
	_struck.clear()
	_left = _tune(&"mod/ram_duration")
	_flying = true
	if is_instance_valid(_trace):
		_trace.queue_free()
	_trace = shot.traces.strip(_start, _start, _tune(&"mod/ram_width"), Palette.HERO, 0.0, shot.traces.lane_way)
	_take_off = true
	_sweep()


func advance(delta: float) -> void:
	if not _flying:
		return
	if _take_off and is_instance_valid(_shot.hero):
		_shot.hero.launch(_direction, _tune(&"mod/ram_distance"), _left, Hero.Flight.OVER_PITS)
	_take_off = false
	_left -= delta
	_sweep()
	var flying := _left > 0.0
	if not flying and is_instance_valid(_shot.hero):
		flying = _shot.hero.is_launching() and _left > -GRACE_SEC
	if flying:
		return
	_flying = false
	if is_instance_valid(_trace):
		# The lane stays for a moment after the flight, then fades like any trace.
		_trace.begin(_trace.mesh, Color(Palette.HERO, TRACES.TRACE_ALPHA), TRACES.TRACE_SEC)
		_shot.traces.keep(_trace)
	_trace = null


## Hits whoever stands by the stretch he covered since the last sweep.
func _sweep() -> void:
	if not is_instance_valid(_shot.hero):
		_flying = false
		return
	var here := _shot.from()
	var half_width := _tune(&"mod/ram_width") * 0.5
	for enemy: Actor in _shot.targets():
		var body := enemy.get_instance_id()
		if _struck.has(body):
			continue
		var at := Shot.flat(enemy.global_position)
		var nearest := Geometry3D.get_closest_point_to_segment(at, _from, here)
		var aside := at - nearest
		if aside.length() > half_width:
			continue
		_struck.append(body)
		var push := _direction
		if aside.length() >= Shot.POINT_BLANK:
			push = (aside.normalized() + _direction).normalized()
		_shot.strike(enemy, _tune(&"mod/ram_damage"), push, _tune(&"mod/ram_knockback"))
	_from = here
	if is_instance_valid(_trace):
		_shot.traces.place_strip(_trace, _start, here, _tune(&"mod/ram_width"), _shot.traces.lane_way)


func _tune(key: StringName) -> float:
	return _shot.tune(key, TUNING[key])
