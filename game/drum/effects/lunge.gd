## «Стриж» (rules §3а, §8яъ): he flies module/lunge/lane along the aim at module/lunge/speed, untouchable
## (Hero.launch, a flight that counts as a dash), short of a wall or a pit; the lane he has passed blows up behind him
## and a blast meets him where he lands. With less than module/flight_least before him the shot is refused. Its
## numbers: ModuleDb.PRESET_TUNING (a copy's casts read them too). Its aim: the lane and the blast's ring.
## Its passives' words (Shot.shape): WIDE - the lane and the blast so many times as wide; BACK - for so many seconds after
## he lands F flies him back to where he took off (again()): the lane strikes anew, BACK_SHARE of itself, no blast; short
## of a wall or a pit come in between. A press in the flight itself waits for its end. WENT_BACK is said as he takes off (Shot.say).
extends ModuleEffect

const WIDE := &"wide"
const BACK := &"back"
const BACK_SHARE := &"back_share"
const WENT_BACK := &"went_back"

const TRACES := Shot.TRACES
const WAY := preload("res://drum/flight_way.gd")
## The lane's dust is kicked up every this many metres he flies, this fast.
const LANE_PUFF_STEP := 1.5
const LANE_PUFF_SPEED := 7.0
## The lane's white on the floor: at full white 2 m of it read as a slab.
const LANE_ALPHA := 0.4
## His landing's blast: the dull wave of «Кинетик», a light shake.
const LANDING_SOUND := &"kinetic_wave"
const LANDING_SHAKE := 0.3
## The flight keeps sweeping this long after its time is up while he still flies: it ends on a tick.
const GRACE_SEC := 0.05

## The shot in flight (null before the first).
var _shot: Shot
## The hero as the drum took him (watch): is_blocked() looks where he would fly.
var _watched: Shot
var _flying: bool = false
## The metres he takes off for at the next step, out of the cast: what a dash's start sets off strikes with its own
## numbers, not the shot's (§8яу.60а). 0 - none.
var _take_off: float = 0.0
var _left: float = 0.0
## Seconds he may still fly back in; F was pressed for it in the flight; the flight now is the way back.
var _back_left: float = 0.0
var _back_asked: bool = false
var _going_back: bool = false
var _start: Vector3 = Vector3.ZERO
## Where he has been on this flight, a step apart: a thing's corner he slid round may shut the straight way back.
var _been: PackedVector3Array = PackedVector3Array()
var _direction: Vector3 = Vector3.FORWARD
## Where the last sweep of the lane ended; where its dust was last kicked up.
var _from: Vector3 = Vector3.ZERO
var _puff: Vector3 = Vector3.ZERO
## Instance ids of the enemies this lane has already blown up.
var _struck: Array[int] = []
var _trace: TRACES.Trace


func cast(shot: Shot) -> void:
	_shot = shot
	var from := shot.from()
	_direction = shot.aim()
	var distance := _run(shot, from, _direction)
	_no_way_back()
	_going_back = false
	_begin(from, distance)
	_take_off = distance if distance > 0.01 else 0.0
	_sweep()
	if _left <= 0.0:
		_arrive()


## `distance` metres of flight begin at `from` along _direction: the lane under him, nobody struck by it yet.
func _begin(from: Vector3, distance: float) -> void:
	_start = from
	_from = from
	_puff = from
	_been = PackedVector3Array([from])
	_struck.clear()
	_left = distance / maxf(_tune(_shot, &"module/lunge/speed"), 0.1)
	_flying = true
	if is_instance_valid(_trace):
		_trace.queue_free()
	# §8яд.5в: «Стриж»'s trail and landing white, no teal; the lane's width.
	_trace = _shot.traces.strip(_start, _start, _width(_shot), ChamberFx.FLASH_WHITE, 0.0, _shot.traces.lane_way)
	(_trace.material_override as StandardMaterial3D).albedo_color.a = LANE_ALPHA


func again() -> bool:
	if _shot == null or not _shot.is_live():
		return false
	if _flying and not _going_back and _shot.shaped(BACK) > 0.0:
		_back_asked = true
		return true
	return _back_left > 0.0 and _fly_back()


## Back to where he took off, no blast there; false - nowhere to fly or he cannot.
func _fly_back() -> bool:
	var from := _shot.from()
	var way := _way_back(from)
	var metres := way.length()
	if metres <= Shot.POINT_BLANK:
		return false
	_shot.hero.launch(way, metres, metres / maxf(_tune(_shot, &"module/lunge/speed"), 0.1), Hero.Flight.AS_DASH)
	if not _shot.hero.is_launching():
		return false
	_no_way_back()
	_going_back = true
	_direction = way.normalized()
	_begin(from, metres)
	_shot.say(WENT_BACK, from)
	Events.sfx.emit(ModuleDb.get_def(id).sound, Vector3.INF)
	return true


## The way from `from` to where he took off; shut by a wall or a pit - up to it, or to the first spot of the flight out
## in plain sight of him if that is nearer to it.
func _way_back(from: Vector3) -> Vector3:
	var home := _shot.origin - from
	if home.length() <= Shot.POINT_BLANK:
		return Vector3.ZERO
	var best := home.normalized() * WAY.reach(_shot, from, home.normalized(), home.length())
	if best.distance_to(home) <= Shot.POINT_BLANK:
		return best
	for spot in _been:
		var there := spot - from
		if there.length() > Shot.POINT_BLANK and WAY.reach(_shot, from, there.normalized(), there.length()) >= there.length():
			return there if there.distance_to(home) < best.distance_to(home) else best
	return best


func _no_way_back() -> void:
	_back_left = 0.0
	_back_asked = false


## The flight and the way back are the last room's: none of them in a new one.
func new_room() -> void:
	_no_way_back()
	_flying = false
	_take_off = 0.0
	if is_instance_valid(_trace):
		_trace.queue_free()


func watch(shot: Shot) -> void:
	_watched = shot


func is_blocked() -> bool:
	return _watched != null and _watched.is_live() and _run(_watched, _watched.from(), _watched.aim()) < WAY.least()


## The lane along the aim and the blast's ring where he lands.
func aim_form(shot: Shot) -> Form:
	var aim := shot.aim()
	return Form.strip(aim, _run(shot, shot.from(), aim), _width(shot), _splash(shot))


func advance(delta: float) -> void:
	_back_left = maxf(_back_left - delta, 0.0)
	if not _flying:
		return
	if _take_off > 0.0 and is_instance_valid(_shot.hero):
		_shot.hero.launch(_direction, _take_off, _left, Hero.Flight.AS_DASH)
	_take_off = 0.0
	_left -= delta
	_sweep()
	if not _flying:
		return
	var flying := _left > 0.0
	if not flying and is_instance_valid(_shot.hero):
		flying = _shot.hero.is_launching() and _left > -GRACE_SEC
	if not flying:
		_arrive()


## How far he flies from `from` along `aim`: module/lunge/lane, short of a wall or a pit.
static func _run(shot: Shot, from: Vector3, aim: Vector3) -> float:
	return WAY.reach(shot, from, aim, _tune(shot, &"module/lunge/lane"))


## The lane blows up behind him: whoever stands within half module/lunge/width of the stretch he covered since the
## last sweep takes module/lunge/lane_damage once and is thrown aside off the axis (one right on it to the left of the
## flight); the dust kicked up along it every LANE_PUFF_STEP metres.
func _sweep() -> void:
	if not is_instance_valid(_shot.hero):
		_flying = false
		return
	var here := _shot.from()
	var half_width := _width(_shot) * 0.5
	var stretch := here - _from
	var way := stretch.normalized() if stretch.length() >= Shot.POINT_BLANK else _direction
	var left := Vector3(way.z, 0.0, -way.x)
	var damage := _tune(_shot, &"module/lunge/lane_damage") * (_shot.shaped(BACK_SHARE) if _going_back else 1.0)
	for enemy: Actor in _shot.targets():
		var body := enemy.get_instance_id()
		if _struck.has(body) or stretch.length() < Shot.POINT_BLANK:
			continue
		# Only the stretch passed: one still ahead of him waits for the lane to reach it.
		var at := Shot.flat(enemy.global_position)
		var along := (at - _from).dot(way)
		if along < 0.0 or along > stretch.length():
			continue
		var aside := at - (_from + way * along)
		if aside.length() > half_width:
			continue
		_struck.append(body)
		var push := aside.normalized() if aside.length() >= Shot.POINT_BLANK else left
		_shot.strike(enemy, damage, push, _tune(_shot, &"module/lunge/lane_knockback"))
	while _puff.distance_to(here) >= LANE_PUFF_STEP:
		_puff = _puff.move_toward(here, LANE_PUFF_STEP)
		ChamberFx.dust(_shot.stage, _puff, LANE_PUFF_SPEED)
	_from = here
	_been.append(here)
	if is_instance_valid(_trace):
		_shot.traces.place_strip(_trace, _start, here, _width(_shot), _shot.traces.lane_way)


## Where he lands: everyone within module/lunge/splash_radius takes splash_damage and is thrown away - a white flash,
## the floor's dust round, a dull blast.
func _arrive() -> void:
	_flying = false
	if is_instance_valid(_trace):
		_trace.begin(_trace.mesh, Color(ChamberFx.FLASH_WHITE, LANE_ALPHA), TRACES.TRACE_SEC)
		_shot.traces.keep(_trace)
	_trace = null
	if not _shot.is_live():
		return
	var here := _shot.from()
	if _going_back:
		_going_back = false
		ChamberFx.dust_ring(_shot.stage, here, Hero.BODY_RADIUS * 2.0)
		return
	var radius := _splash(_shot)
	for enemy: Actor in _shot.targets():
		var offset := Shot.flat(enemy.global_position) - here
		if offset.length() > radius:
			continue
		var away := _direction if offset.length() < Shot.POINT_BLANK else offset.normalized()
		_shot.strike(enemy, _tune(_shot, &"module/lunge/splash_damage"), away, _tune(_shot, &"module/lunge/splash_knockback"))
	_shot.traces.ring(here, radius, ChamberFx.FLASH_WHITE, TRACES.TRACE_SEC, 0.4)
	ChamberFx.flash(_shot.stage, here, ChamberFx.FLASH_WHITE, 6.0, 0.18, radius * 2.5)
	ChamberFx.dust_ring(_shot.stage, here, radius)
	Events.sfx.emit(LANDING_SOUND, Vector3.INF)
	Events.camera_shake_requested.emit(LANDING_SHAKE)
	_back_left = _shot.shaped(BACK)
	_shot.finish(here)
	if _back_asked:
		_back_asked = false
		_fly_back()


## The lane's width and the blast's radius of `shot`, as its passive widened them.
static func _width(shot: Shot) -> float:
	return _tune(shot, &"module/lunge/width") * _wider(shot)


static func _splash(shot: Shot) -> float:
	return _tune(shot, &"module/lunge/splash_radius") * _wider(shot)


static func _wider(shot: Shot) -> float:
	return shot.shaped(WIDE) if shot.shaped(WIDE) > 0.0 else 1.0


static func _tune(shot: Shot, key: StringName) -> float:
	return shot.tune(key, ModuleDb.PRESET_TUNING[key])
