## Tenant who does not fight: once awake it runs to a loudspeaker and asks the
## house for reinforcements, then holds the line while the call counts down.
## A bullet in the loudspeaker only delays it (it is stunned and runs to another
## one); killing the snitch is what ends the threat.
##
## It talks to the hunt through Events only: hunt_runner_started when it sets
## off, hunt_call_requested when it stands at the loudspeaker. Loudspeakers are
## found through the group Loudspeaker.GROUP; with none it stays at its post.
class_name Snitch
extends Enemy

enum State { IDLE, RUN, ASK, HOLD, WAIT, STOPPED }
## What the snitch does when a WAIT runs out.
enum Then { ASK_AGAIN, RUN_ELSEWHERE }

const TUNING: Dictionary[StringName, float] = {
	&"snitch/hp": 2.0,
	&"snitch/speed": 6.0,
	&"snitch/stun": 1.0,
	&"snitch/rest": 2.0,
	&"snitch/retry": 1.0,
	# Loudspeakers closer than this by route are passed over: the run has to be seen.
	&"snitch/min_run": 14.0,
}
## How long an asked call may stay unanswered before it counts as refused.
const ANSWER_SEC := 0.5
## The post at a loudspeaker: this far from its wall and this far to the side of
## its axis. A shot at the loudspeaker passes the snitch from straight ahead and
## from up to about 40 degrees on the snitch's own side; the other side is open.
const POST_FORWARD := 0.9
const POST_SIDE := 1.0
const ARRIVE_RADIUS := 0.2
## Within this of the post the snitch is on it.
const LANDING_EPS := 0.02
## Pushed further than this from the post, the snitch walks back to it.
const POST_RADIUS := 0.4
const TIMER_EPSILON := 0.00001
const TIP_GLOW_DORMANT := 0.5
const TIP_GLOW_CALM := 1.5
const TIP_GLOW_PEAK := 6.0
const TIP_PULSE_HZ := 5.0
const STUN_SWAY_HZ := 6.0
const STUN_SWAY_RAD := 0.3

var state: State = State.IDLE
## The loudspeaker it runs to or stands at. Null in IDLE.
var speaker: Node3D

var _post: Vector3 = Vector3.ZERO
## How far from the post the snitch was a tick ago while landing on it; INF when it is not.
var _landing_from: float = INF
var _state_left: float = 0.0
var _then: Then = Then.ASK_AGAIN
## True while WAIT is a stun (the body sways).
var _stunned: bool = false
## The loudspeaker a call is running on right now, whoever started it.
var _calling: Node3D
var _pulse: float = 0.0
var _tip_material: StandardMaterial3D

@onready var _rod: GeometryInstance3D = $Visual/Rod
@onready var _tip: GeometryInstance3D = $Visual/Tip


func _init() -> void:
	# Nimble: it runs against the stream of its own group and through halls
	# full of dormant enemies, and must not get stuck in either.
	slips_through = true


func _ready() -> void:
	super._ready()
	_tip_material = StandardMaterial3D.new()
	_tip_material.albedo_color = Loudspeaker.ALARM
	_tip_material.emission_enabled = true
	_tip_material.emission = Loudspeaker.ALARM
	_tip_material.emission_energy_multiplier = TIP_GLOW_CALM
	_tip.material_override = _tip_material
	Events.hunt_call_started.connect(_on_call_started)
	Events.hunt_call_interrupted.connect(_on_call_interrupted)
	Events.hunt_reinforcements_called.connect(_on_reinforcements_called)
	Events.hunt_stopped.connect(_on_hunt_stopped)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"snitch/hp")


## The antenna stays on a dormant snitch: it is how a player who looks closely
## tells it from the rest of its group.
func spawn_dormant() -> void:
	super.spawn_dormant()
	_rod.visible = true
	_tip.visible = true
	_tip_material.emission_energy_multiplier = TIP_GLOW_DORMANT


func wake(delay_sec: float) -> void:
	var was_dormant := is_dormant()
	super.wake(delay_sec)
	if was_dormant:
		_tip_material.emission_energy_multiplier = TIP_GLOW_CALM


func _tick(delta: float) -> void:
	_show_state(delta)
	if speaker != null and state != State.STOPPED and not _is_usable(speaker):
		# The loudspeaker is gone (the floor changed under it): start over.
		_enter_idle()
	if not _hunt_enabled():
		# The hunt is switched off: a floor without a snitch. It stands where
		# this found it and says nothing.
		if state != State.STOPPED:
			_stand_down()
		stop()
		return
	match state:
		State.IDLE:
			stop()
			if speaker != null and flat_distance(global_position, _post) <= POST_RADIUS:
				# Still at the loudspeaker it stood at when the hunt was switched off.
				_ask()
			else:
				_set_off(null)
		State.RUN:
			_run(delta)
		State.ASK:
			if _left_the_post():
				return
			if _timer_done(delta):
				_wait(tune(&"snitch/retry"), Then.ASK_AGAIN, false)
		State.HOLD:
			_left_the_post()
		State.WAIT:
			stop()
			if _timer_done(delta):
				_stunned = false
				if _then == Then.RUN_ELSEWHERE:
					_set_off(speaker)
				elif _left_the_post():
					pass
				else:
					_ask()
		State.STOPPED:
			stop()


# --- steps -------------------------------------------------------------------

## Picks a loudspeaker (see _choose_speaker) and runs to it. With no loudspeaker
## the snitch stays where it is.
func _set_off(avoid: Node3D) -> void:
	var chosen := _choose_speaker(avoid)
	if chosen == null:
		_enter_idle()
		return
	speaker = chosen
	_post = _post_at(chosen)
	state = State.RUN
	Events.hunt_runner_started.emit(self, chosen)


func _run(delta: float) -> void:
	var distance := flat_distance(global_position, _post)
	if distance <= ARRIVE_RADIUS:
		# The last steps go straight onto the post, so where the snitch stands
		# does not depend on which way it came or on which tick it got this
		# close. No headway (somebody stands on the post): this is near enough.
		if distance <= LANDING_EPS or distance >= _landing_from - LANDING_EPS * 0.1:
			_landing_from = INF
			_arrive()
			return
		_landing_from = distance
		var step := (flat(_post) - flat(global_position)) / delta
		move_velocity = step.limit_length(tune(&"snitch/speed"))
		return
	_landing_from = INF
	walk_to(_post, tune(&"snitch/speed"), delta)
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)


## At the post: turn to the loudspeaker, then ask unless its call already runs.
func _arrive() -> void:
	stop()
	_face_speaker()
	if _calling == speaker:
		state = State.HOLD
	else:
		_ask()


func _ask() -> void:
	# The state first: the answer may come from inside the emit.
	state = State.ASK
	_state_left = ANSWER_SEC
	stop()
	_face_speaker()
	Events.hunt_call_requested.emit(self, speaker)


func _wait(duration: float, then: Then, stunned: bool) -> void:
	state = State.WAIT
	_state_left = duration
	_then = then
	_stunned = stunned
	stop()


## A push moved the snitch off its post: it walks back. True when that happened.
func _left_the_post() -> bool:
	stop()
	if flat_distance(global_position, _post) <= POST_RADIUS:
		_face_speaker()
		return false
	state = State.RUN
	return true


func _enter_idle() -> void:
	state = State.IDLE
	speaker = null
	_stunned = false
	stop()


## Drops the errand but remembers the loudspeaker, in case the snitch is still
## standing at it when the hunt comes back.
func _stand_down() -> void:
	state = State.IDLE
	_stunned = false
	stop()


## The hunt's own switch. The key and its default belong to HuntDirector.
func _hunt_enabled() -> bool:
	return Tuning.f(&"hunt/enabled", HuntDirector.TUNING[&"hunt/enabled"]) >= 0.5


# --- hunt events -------------------------------------------------------------

func _on_call_started(started: Node3D, _duration_sec: float) -> void:
	_calling = started
	if state == State.ASK and speaker != null and started == speaker:
		state = State.HOLD


## A bullet in its loudspeaker: stunned, then off to another one. A snitch that
## was pushed away and is walking back just asks again when it gets there.
func _on_call_interrupted(interrupted: Node3D) -> void:
	if _calling == interrupted:
		_calling = null
	if speaker != null and interrupted == speaker and (state == State.ASK or state == State.HOLD):
		_wait(tune(&"snitch/stun"), Then.RUN_ELSEWHERE, true)


func _on_reinforcements_called(called: Node3D, _count: int) -> void:
	if _calling == called:
		_calling = null
	if speaker != null and called == speaker and (state == State.ASK or state == State.HOLD):
		_wait(tune(&"snitch/rest"), Then.RUN_ELSEWHERE, false)


## The hunt dropped whatever was going on. With nobody left to hunt (the player
## is dead) the snitch stands where it is for good. Otherwise the call was cut
## by somebody else: a snitch at its loudspeaker waits `snitch/retry` and asks
## again, one on its way just goes on. One that has not set off yet (dormant,
## spawning, no loudspeaker) has nothing to drop.
func _on_hunt_stopped() -> void:
	_calling = null
	if state == State.IDLE or state == State.STOPPED:
		return
	if not has_live_target():
		state = State.STOPPED
		_stunned = false
		stop()
	elif state == State.ASK or state == State.HOLD:
		_wait(tune(&"snitch/retry"), Then.ASK_AGAIN, false)


# --- loudspeakers ------------------------------------------------------------

func _is_usable(candidate: Node3D) -> bool:
	return is_instance_valid(candidate) and candidate.is_inside_tree() and not candidate.is_queued_for_deletion()


## Which loudspeaker to run to. Not the one next to it: the run must be long
## enough for the player to see it and act. Among the loudspeakers at least
## `snitch/min_run` away by route it takes the nearest; when all are closer, the
## farthest. `avoid` is left out when there is a choice. One no route leads to is
## taken only when there is no other.
func _choose_speaker(avoid: Node3D) -> Node3D:
	var found: Array[Node3D] = []
	for node: Node in get_tree().get_nodes_in_group(Loudspeaker.GROUP):
		var candidate := node as Node3D
		if candidate != null and _is_usable(candidate):
			found.append(candidate)
	if found.size() > 1 and avoid != null:
		found.erase(avoid)
	var min_run := tune(&"snitch/min_run")
	var far_enough: Node3D = null
	var far_enough_length := INF
	var farthest: Node3D = null
	var farthest_length := -1.0
	var cut_off: Node3D = null
	var cut_off_distance := INF
	for candidate in found:
		var post := _post_at(candidate)
		var length := _route_length(post)
		if length == INF:
			var straight := flat(global_position).distance_to(post)
			if straight < cut_off_distance:
				cut_off = candidate
				cut_off_distance = straight
			continue
		if length >= min_run and length < far_enough_length:
			far_enough = candidate
			far_enough_length = length
		if length > farthest_length:
			farthest = candidate
			farthest_length = length
	if far_enough != null:
		return far_enough
	if farthest != null:
		return farthest
	return cut_off


## Length of the route to `goal`; a straight line without a route grid. INF when
## no route leads there.
func _route_length(goal: Vector3) -> float:
	var here := flat(global_position)
	var straight := here.distance_to(flat(goal))
	if nav == null:
		return straight
	var route := nav.find_path(here, goal)
	if route.is_empty():
		return straight if straight <= ARRIVE_RADIUS else INF
	var length := 0.0
	var from := here
	for point in route:
		length += from.distance_to(flat(point))
		from = flat(point)
	return length


## Where to stand at `at`: in front of its wall and to one side of its axis, on
## the side nearer to the snitch when both are free.
func _post_at(at: Node3D) -> Vector3:
	var inward := flat(-at.global_basis.z)
	inward = inward.normalized() if inward.length_squared() > 0.0001 else Vector3.FORWARD
	var aside := inward.cross(Vector3.UP)
	var front := flat(at.global_position) + inward * POST_FORWARD
	var here := flat(global_position)
	var near := front + aside * POST_SIDE
	var far := front - aside * POST_SIDE
	if here.distance_squared_to(far) < here.distance_squared_to(near):
		var swap := near
		near = far
		far = swap
	for option: Vector3 in [near, far]:
		if nav == null or nav.is_walkable_line(front, option):
			return option
	return front


func _face_speaker() -> void:
	if _is_usable(speaker):
		face(flat(speaker.global_position) - flat(global_position))


# --- looks -------------------------------------------------------------------

## The antenna tip pulses while the snitch is on its errand; a stunned one sways.
func _show_state(delta: float) -> void:
	var busy := state == State.RUN or state == State.ASK or state == State.HOLD
	if busy:
		_pulse += delta * TAU * TIP_PULSE_HZ
		var wave := 0.5 + 0.5 * cos(_pulse)
		_tip_material.emission_energy_multiplier = lerpf(TIP_GLOW_CALM, TIP_GLOW_PEAK, wave)
	else:
		_pulse = 0.0
		_tip_material.emission_energy_multiplier = TIP_GLOW_CALM
	if visual != null:
		if _stunned:
			visual.rotation.z = sin(_state_left * TAU * STUN_SWAY_HZ) * STUN_SWAY_RAD
		else:
			visual.rotation.z = 0.0


func _timer_done(delta: float) -> bool:
	_state_left -= delta
	return _state_left <= TIMER_EPSILON
