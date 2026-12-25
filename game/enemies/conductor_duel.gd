## The Conductor down on the floor: a series of his own blows - the lunge with its hop back, the cadence wedge by wedge
## round him - and the forte last. A punch while the forte's batons still light up catches it (try_catch).
## No class_name: preload("res://enemies/conductor_duel.gd").
extends RefCounted

signal forte_warned
## §8ц.2: the blow the house remembered begins.
signal recalled

const BLOWS := preload("res://enemies/conductor_blows.gd")
const STEPS := preload("res://enemies/conductor_steps.gd")
const LOOK := preload("res://art/conductor_look.gd")
const SHUFFLE := preload("res://core/shuffle.gd")

enum Step { OVER, COME, WARN, DASH, HOP, ROUND, REST }

const LUNGE := &"conductor_lunge"
const CADENCE := &"conductor_cadence"
const FORTE := &"conductor_forte"
## The cadence's wedges round the circle; the batons the forte lights.
const WEDGES := 6
const BATONS := 6
const LAST_PHASE := 3

var step: Step = Step.OVER
## The blow under way.
var blow: StringName = &""
## §8ц.2: the blow a series begins with, till he has begun it once; &"" none. The forte is always the last.
var remembered: StringName = &""

var _body: Enemy
var _steps: STEPS
var _blows: BLOWS
var _look: LOOK
var _rng: RandomNumberGenerator
var _queue: Array[StringName] = []
## The last blow of the series before the forte: not first in the next one.
var _last: StringName = &""
var _left: float = 0.0
var _gone: float = 0.0
var _aim: Vector3 = Vector3.FORWARD
var _lit: int = 0
var _phase: int = 1
var _pace: float = 1.0
## The lunges of this blow still to come after the one under way.
var _lunges: int = 0


func _init(body: Enemy, steps: STEPS, blows: BLOWS, look: LOOK, rng: RandomNumberGenerator) -> void:
	_body = body
	_steps = steps
	_blows = blows
	_look = look
	_rng = rng


## A series of `phase` begins: `count` blows, then the forte.
func begin(count: int, phase: int) -> void:
	_phase = phase
	_pace = _body.tune(&"conductor/tempo_final") if phase >= LAST_PHASE else 1.0
	var lunges := ceili(count * 0.5)
	_queue = SHUFFLE.bag_from(remembered, {LUNGE: lunges, CADENCE: count - lunges} as Dictionary[StringName, int], _last, _rng)
	if not _queue.is_empty():
		_last = _queue.back()
	_queue.append(FORTE)
	_look.rest()
	_next()


## The series dropped where it is.
func drop() -> void:
	step = Step.OVER
	_queue.clear()
	_blows.cancel()
	_steps.halt()


func is_over() -> bool:
	return step == Step.OVER


## A punch lands: true when it caught the forte before all its batons burned - the series is dropped.
func try_catch() -> bool:
	if blow != FORTE or step != Step.WARN or _gone >= _forte_knob(&"conductor/forte_catch"):
		return false
	drop()
	return true


func tick(delta: float) -> void:
	if step == Step.OVER:
		return
	_left -= delta
	_gone += delta
	match step:
		Step.COME:
			_come(delta)
		Step.WARN:
			if blow == FORTE:
				_light()
			if _left <= 0.0:
				_strike()
		Step.DASH:
			if not _steps.is_gliding():
				_after_lunge()
		Step.HOP, Step.ROUND:
			if _left <= 0.0:
				_enter(Step.REST, _body.tune(&"conductor/rest_sec") / _pace)
		Step.REST:
			_body.face(_to_hero())
			if _left <= 0.0:
				_next()


func _enter(next: Step, seconds: float) -> void:
	step = next
	_left = seconds
	_gone = 0.0


func _next() -> void:
	if _queue.is_empty():
		step = Step.OVER
		return
	blow = _queue.pop_front()
	_look.rest()
	_lunges = maxi(roundi(_body.tune(&"conductor/lunges_running")), 1) - 1 if _phase >= 2 else 0
	_enter(Step.COME, _body.tune(&"conductor/come_sec") / _pace)


## Up to the hero as near as the blow wants, no longer than conductor/come_sec; a cadence he did not reach the hero
## for is a lunge.
func _come(delta: float) -> void:
	var near := _body.tune(&"conductor/lunge_from" if blow == LUNGE else &"conductor/close_from")
	var away := _body.distance_to_target()
	_body.face(_to_hero())
	if away > near and _left > 0.0:
		_body.walk_to(_body.target.global_position, _body.tune(&"conductor/speed") * _pace, delta)
		return
	if blow == CADENCE and away > _body.tune(&"conductor/cadence_m"):
		blow = LUNGE
	if blow == remembered:
		remembered = &""
		recalled.emit()
	match blow:
		LUNGE:
			_warn_lunge()
		CADENCE:
			_warn_cadence()
		FORTE:
			_warn_forte()


func _to_hero() -> Vector3:
	return _body.direction_to_target()


func _here() -> Vector3:
	return Flat.of(_body.global_position)


## Its way is set as its red comes: a step aside is out of it.
func _warn_lunge() -> void:
	var warn := _body.tune(&"conductor/lunge_warn")
	_aim = _to_hero()
	var strip := BlowArea.strip(_here(), _aim, _body.tune(&"conductor/lunge_m"), _body.tune(&"conductor/lunge_width"))
	_blows.add(BLOWS.Blow.new(LUNGE, strip, warn, _body.tune(&"conductor/lunge_damage")))
	_look.pose(LOOK.Pose.LUNGE, warn)
	Events.sfx.emit(&"conductor_lunge_windup", _here())
	_enter(Step.WARN, warn)


## The first wedge at the hero, the next ones on round by his right or his left hand.
func _warn_cadence() -> void:
	var warn := _body.tune(&"conductor/cadence_warn")
	var side := 1 if _rng.randf() < 0.5 else -1
	var series := BLOWS.Series.new()
	_aim = _to_hero()
	for index in WEDGES:
		var way := _aim.rotated(Vector3.UP, -float(side) * TAU * index / WEDGES)
		var wedge := BLOWS.Blow.new(CADENCE, BlowArea.sector(_here(), way, 360.0 / WEDGES, _body.tune(&"conductor/cadence_m")), warn, _body.tune(&"conductor/cadence_damage"))
		wedge.wait = _body.tune(&"conductor/cadence_gap") * index
		wedge.series = series
		wedge.sound = &"conductor_cadence"
		_blows.add(wedge)
	_look.pose(LOOK.Pose.CADENZA, warn, side)
	Events.sfx.emit(&"conductor_cadence_windup", _here())
	_enter(Step.WARN, warn)


## The forte's warning or its catch: the last phase's are its own.
func _forte_knob(key: StringName) -> float:
	return _body.tune(StringName("%s_final" % key) if _phase >= LAST_PHASE else key)


func _warn_forte() -> void:
	var warn := _forte_knob(&"conductor/forte_warn")
	var forte := BLOWS.Blow.new(FORTE, BlowArea.circle(_here(), _body.tune(&"conductor/forte_m")), warn, _body.tune(&"conductor/forte_damage"))
	forte.sound = &"conductor_forte_hit"
	_blows.add(forte)
	_lit = 0
	_look.pose(LOOK.Pose.FORTE, warn)
	_look.set_batons(0)
	_enter(Step.WARN, warn)
	forte_warned.emit()


## The forte's batons light one by one while it may be caught: all of them burn - too late.
func _light() -> void:
	var lit := clampi(floori(_gone / maxf(_forte_knob(&"conductor/forte_catch"), 0.01) * BATONS) + 1, 1, BATONS)
	if lit == _lit:
		return
	_lit = lit
	_look.set_batons(lit)
	Events.sfx.emit(&"conductor_baton_lit", _here())


func _strike() -> void:
	match blow:
		LUNGE:
			var sec := _body.tune(&"conductor/lunge_sec")
			Events.sfx.emit(&"conductor_lunge", _here())
			_look.strike(sec)
			_steps.glide(_here() + _aim * _body.tune(&"conductor/lunge_m"), sec)
			_enter(Step.DASH, sec)
		CADENCE:
			var round_sec := _body.tune(&"conductor/cadence_gap") * WEDGES
			_look.strike(round_sec)
			_enter(Step.ROUND, round_sec)
		FORTE:
			_look.strike(_body.tune(&"conductor/rest_sec"))
			_enter(Step.ROUND, _body.tune(&"conductor/rest_sec"))


## From phase 2 he turns and lunges again; then he hops back.
func _after_lunge() -> void:
	if _lunges > 0:
		_lunges -= 1
		_warn_lunge()
	else:
		_hop()


## Off the hero at once: his back is not to be had for free.
func _hop() -> void:
	var sec := _body.tune(&"conductor/hop_sec") / _pace
	Events.sfx.emit(&"conductor_hop", _here())
	_look.rest()
	_body.face(_to_hero())
	_steps.glide(_steps.away_from(_body.target.global_position, _body.tune(&"conductor/hop_m")), sec)
	_enter(Step.HOP, sec)
