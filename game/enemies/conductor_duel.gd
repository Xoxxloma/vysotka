## The Conductor's own blows (conductor_links.gd says which and in what order): the upbeat's leap onto the hero, the
## sweep before him, the lunge with its hop back, the cadence wedge by wedge, the forte. A punch while the forte's
## batons still light up catches it (try_catch); a lunge into the fallen chandelier holds him.
## No class_name: preload("res://enemies/conductor_duel.gd").
extends RefCounted

## The red of `attack` is on the floor now.
signal warned(attack: StringName)

const BLOWS := preload("res://enemies/conductor_blows.gd")
const STEPS := preload("res://enemies/conductor_steps.gd")
const LINKS := preload("res://enemies/conductor_links.gd")
const CHANDELIER := preload("res://enemies/conductor_chandelier.gd")
const LOOK := preload("res://art/conductor_look.gd")

enum Step { OVER, COME, WARN, DASH, HOP, ROUND, STUCK }

const TUNING: Dictionary[StringName, float] = {
	## How long he comes up to the hero before a blow, how near.
	&"conductor/come_sec": 1.2,
	&"conductor/lunge_from": 4.5,
	&"conductor/close_from": 1.8,
	&"conductor/strike_sec": 0.2,
	&"conductor/upbeat_warn": 0.7,
	&"conductor/upbeat_m": 2.5,
	&"conductor/upbeat_damage": 22.0,
	&"conductor/sweep_warn": 0.35,
	&"conductor/sweep_m": 2.6,
	&"conductor/sweep_deg": 180.0,
	&"conductor/sweep_damage": 14.0,
	&"conductor/lunge_warn": 0.5,
	&"conductor/lunge_m": 6.0,
	&"conductor/lunge_width": 1.4,
	&"conductor/lunge_sec": 0.22,
	&"conductor/lunge_damage": 22.0,
	&"conductor/hop_m": 4.0,
	&"conductor/hop_sec": 0.3,
	&"conductor/cadence_warn": 0.6,
	&"conductor/cadence_gap": 0.2,
	&"conductor/cadence_m": 3.0,
	&"conductor/cadence_damage": 18.0,
	## The forte: a punch in its first forte_catch catches it.
	&"conductor/forte_warn": 1.4,
	&"conductor/forte_catch": 1.0,
	&"conductor/forte_warn_final": 1.2,
	&"conductor/forte_catch_final": 0.8,
	&"conductor/forte_m": 4.5,
	&"conductor/forte_damage": 34.0,
	## How near he runs into the fallen chandelier, how long it holds him.
	&"conductor/stuck_reach": 0.6,
	&"conductor/stuck_sec": 2.5,
}
## Its blows (Enemy.tune scales them for the elite and «Злые»).
const DEALT: Array[StringName] = [
	&"conductor/upbeat_damage", &"conductor/sweep_damage", &"conductor/lunge_damage",
	&"conductor/cadence_damage", &"conductor/forte_damage",
]
## The cadence's wedges round the circle; the batons the forte lights.
const WEDGES := 6
const BATONS := 6
const LAST_STAGE := 3
## His upbeat's leap: the share of its warning he crouches, how high he goes (m).
const LEAP_FROM := 0.35
const LEAP_HIGH := 1.6
## The cadences by how they go: the look's pose, the wedges of each beat (counted round from the hero).
const CADENCES: Dictionary[StringName, Array] = {
	LINKS.ROUND: [LOOK.Pose.CADENZA, [[0], [1], [2], [3], [4], [5]]],
	LINKS.BACK: [LOOK.Pose.CADENZA_BACK, [[0], [1], [2], [3], [4], [5], [4], [3], [2], [1], [0]]],
	LINKS.TWO: [LOOK.Pose.CADENZA_TWO, [[0, 3], [1, 4], [2, 5]]],
}

var step: Step = Step.OVER
## The blow under way.
var blow: StringName = &""
## The fight's stage: the last one's forte is quicker.
var stage: int = 1

var _body: Enemy
var _steps: STEPS
var _blows: BLOWS
var _look: LOOK
var _chandelier: CHANDELIER
var _rng: RandomNumberGenerator
var _how: StringName = &""
## The spot a lunge is to go through, its place given before it (INF - the hero's as its red comes).
var _through: Vector3 = Vector3.INF
var _hops: bool = true
var _left: float = 0.0
var _gone: float = 0.0
var _total: float = 1.0
var _aim: Vector3 = Vector3.FORWARD
var _spot: Vector3 = Vector3.ZERO
var _lit: int = 0
var _round_sec: float = 0.0
var _side: int = 1


func _init(body: Enemy, steps: STEPS, blows: BLOWS, look: LOOK, chandelier: CHANDELIER, rng: RandomNumberGenerator) -> void:
	_body = body
	_steps = steps
	_blows = blows
	_look = look
	_chandelier = chandelier
	_rng = rng


## `attack` begins, `how` as the link has it: up to the hero first. A lunge goes `through` a spot (INF - the hero) and
## `hops` back after it (another one of his follows - it does not).
func begin(attack: StringName, how: StringName, through: Vector3 = Vector3.INF, hops: bool = true) -> void:
	blow = attack
	_how = how
	_through = through
	_hops = hops
	_look.rest()
	if attack == LINKS.UPBEAT:
		_warn()
	else:
		_enter(Step.COME, _body.tune(&"conductor/come_sec"))


## The blow dropped where it is.
func drop() -> void:
	step = Step.OVER
	_steps.halt()
	_body.visual.position.y = 0.0


func is_busy() -> bool:
	return step != Step.OVER


## A punch lands: true when it caught the forte before all its batons burned.
func try_catch() -> bool:
	return blow == LINKS.FORTE and step == Step.WARN and _gone < _forte_knob(&"conductor/forte_catch")


func tick(delta: float) -> void:
	if step == Step.OVER:
		return
	_left -= delta
	_gone += delta
	match step:
		Step.COME:
			_come(delta)
		Step.WARN:
			if blow == LINKS.FORTE:
				_light()
			elif blow == LINKS.UPBEAT:
				_leap()
			if _left <= 0.0:
				_strike()
		Step.DASH:
			if not _steps.is_gliding():
				_after_lunge()
		Step.HOP, Step.ROUND, Step.STUCK:
			if _left <= 0.0:
				_look.rest()
				step = Step.OVER


func _enter(next: Step, seconds: float) -> void:
	step = next
	_left = seconds
	_total = maxf(seconds, 0.01)
	_gone = 0.0


## Up to the hero as near as the blow wants, no longer than conductor/come_sec.
func _come(delta: float) -> void:
	var near := _body.tune(&"conductor/lunge_from" if blow == LINKS.LUNGE else &"conductor/close_from")
	_body.face(_to_hero())
	if _body.distance_to_target() > near and _left > 0.0:
		_body.walk_to(_body.target.global_position, _body.tune(&"conductor/speed"), delta)
		return
	_warn()


func _warn() -> void:
	_aim = _to_hero()
	match blow:
		LINKS.UPBEAT:
			_warn_upbeat()
		LINKS.SWEEP:
			_warn_sweep()
		LINKS.LUNGE:
			_warn_lunge()
		LINKS.CADENCE:
			_warn_cadence()
		LINKS.FORTE:
			_warn_forte()
	warned.emit(blow)


func _to_hero() -> Vector3:
	return _body.direction_to_target()


func _here() -> Vector3:
	return Flat.of(_body.global_position)


func _lay(area: BlowArea, warn: float, damage: StringName, sound: StringName) -> BLOWS.Blow:
	var laid := BLOWS.Blow.new(blow, area, warn, _body.tune(damage))
	laid.sound = sound
	_blows.add(laid)
	return laid


# --- each blow's warning --------------------------------------------------------------------

func _warn_upbeat() -> void:
	var warn := _body.tune(&"conductor/upbeat_warn")
	_spot = Flat.of(_body.target.global_position)
	_lay(BlowArea.circle(_spot, _body.tune(&"conductor/upbeat_m")), warn, &"conductor/upbeat_damage", &"conductor_step")
	_body.face(_aim)
	_look.pose(LOOK.Pose.UPBEAT, warn)
	Events.sfx.emit(&"conductor_hop", _here())
	_enter(Step.WARN, warn)


## He crouches, then flies to the spot and is there as it strikes.
func _leap() -> void:
	var share := (_gone / _total - LEAP_FROM) / (1.0 - LEAP_FROM)
	if share <= 0.0:
		return
	if not _steps.is_gliding() and _left > 0.0:
		_steps.glide(_spot, _left)
	_body.visual.position.y = LEAP_HIGH * sin(PI * clampf(share, 0.0, 1.0))


func _warn_sweep() -> void:
	var warn := _body.tune(&"conductor/sweep_warn")
	_side = -_side
	var area := BlowArea.sector(_here(), _aim, _body.tune(&"conductor/sweep_deg"), _body.tune(&"conductor/sweep_m"))
	_lay(area, warn, &"conductor/sweep_damage", &"conductor_cadence")
	_look.pose(LOOK.Pose.SWEEP, warn, _side)
	Events.sfx.emit(&"conductor_lunge_windup", _here())
	_enter(Step.WARN, warn)


## Its way is set as its red comes: a step aside is out of it.
func _warn_lunge() -> void:
	var warn := _body.tune(&"conductor/lunge_warn")
	if _through != Vector3.INF and Flat.distance(_through, _here()) > 0.1:
		_aim = (_through - _here()).normalized()
	_body.face(_aim)
	var strip := BlowArea.strip(_here(), _aim, _body.tune(&"conductor/lunge_m"), _body.tune(&"conductor/lunge_width"))
	_lay(strip, warn, &"conductor/lunge_damage", &"")
	_look.pose(LOOK.Pose.LUNGE, warn)
	Events.sfx.emit(&"conductor_lunge_windup", _here())
	_enter(Step.WARN, warn)


## The first beat at the hero, the next ones on round by his right or his left hand.
func _warn_cadence() -> void:
	var warn := _body.tune(&"conductor/cadence_warn")
	var gap := _body.tune(&"conductor/cadence_gap")
	var beats: Array = CADENCES[_how][1]
	var series := BLOWS.Series.new()
	_side = 1 if _rng.randf() < 0.5 else -1
	for beat in beats.size():
		for wedge: int in beats[beat]:
			var way := _aim.rotated(Vector3.UP, -float(_side) * TAU * wedge / WEDGES)
			var area := BlowArea.sector(_here(), way, 360.0 / WEDGES, _body.tune(&"conductor/cadence_m"))
			var laid := _lay(area, warn, &"conductor/cadence_damage", &"conductor_cadence")
			laid.wait = gap * beat
			laid.series = series
	_round_sec = gap * beats.size()
	_look.pose(CADENCES[_how][0] as LOOK.Pose, warn, _side)
	Events.sfx.emit(&"conductor_cadence_windup", _here())
	_enter(Step.WARN, warn)


## The forte's warning or its catch: the last stage's are its own.
func _forte_knob(key: StringName) -> float:
	return _body.tune(StringName("%s_final" % key) if stage >= LAST_STAGE else key)


func _warn_forte() -> void:
	var warn := _forte_knob(&"conductor/forte_warn")
	_lay(BlowArea.circle(_here(), _body.tune(&"conductor/forte_m")), warn, &"conductor/forte_damage", &"conductor_forte_hit")
	_lit = 0
	_look.pose(LOOK.Pose.FORTE, warn)
	_look.set_batons(0)
	_enter(Step.WARN, warn)


## The forte's batons light one by one while it may be caught: all of them burn - too late.
func _light() -> void:
	var lit := clampi(floori(_gone / maxf(_forte_knob(&"conductor/forte_catch"), 0.01) * BATONS) + 1, 1, BATONS)
	if lit == _lit:
		return
	_lit = lit
	_look.set_batons(lit)
	Events.sfx.emit(&"conductor_baton_lit", _here())


# --- the blow itself --------------------------------------------------------------------------

func _strike() -> void:
	match blow:
		LINKS.LUNGE:
			var sec := _body.tune(&"conductor/lunge_sec")
			var run := _steps.run_of(_aim, _body.tune(&"conductor/lunge_m"), _steps.blocks)
			Events.sfx.emit(&"conductor_lunge", _here())
			_look.strike(sec)
			_steps.glide(_here() + _aim * run, sec)
			_enter(Step.DASH, sec)
		LINKS.CADENCE:
			_look.strike(_round_sec)
			_enter(Step.ROUND, _round_sec)
		_:
			var sec := _body.tune(&"conductor/strike_sec")
			_body.visual.position.y = 0.0
			_look.strike(sec)
			_enter(Step.ROUND, sec)


func _after_lunge() -> void:
	if _chandelier.holds(_aim, _body.tune(&"conductor/stuck_reach")):
		_catch_in_chandelier()
	elif _hops:
		_hop()
	else:
		step = Step.OVER


## The hero's window: his batons sit in the fallen chandelier.
func _catch_in_chandelier() -> void:
	var sec := _body.tune(&"conductor/stuck_sec")
	_look.pose(LOOK.Pose.STUCK, sec)
	Events.sfx.emit(&"conductor_break", _here())
	_enter(Step.STUCK, sec)


## Off the hero at once: his back is not to be had for free.
func _hop() -> void:
	var sec := _body.tune(&"conductor/hop_sec")
	Events.sfx.emit(&"conductor_hop", _here())
	_look.rest()
	_body.face(_to_hero())
	_steps.glide(_steps.away_from(_body.target.global_position, _body.tune(&"conductor/hop_m")), sec)
	_enter(Step.HOP, sec)
