## The brute: walks at the target and slams the area around itself. The circle
## is fixed where the brute stood when the telegraph began and grows on the
## floor until it lands: hitting it up close is fine, staying is not. On the
## Bottom it hurts and pushes the brute's own in the circle too (rules §7.4).
##
## Further off, `brute/piston_range_min`..`brute/piston_range_max` metres, the
## piston (rules §7, D-035): a windup of `brute/piston_windup` with a strip of
## `brute/piston_width` x `brute/piston_length` on the floor towards the target,
## fixed at the start; then the blow to everybody in the strip, the brute's own
## too, and the piston is jammed for `brute/piston_jam`: the main window.
## Pushed four times weaker than others, never staggered by punches and never
## grabbed; a thrown enemy stops at it. Modules stun it like anybody else.
class_name Brute
extends Enemy

enum State { IDLE, CHASE, TELEGRAPH, RECOVERY, PISTON, JAMMED }

const TUNING: Dictionary[StringName, float] = {
	&"brute/hp": 120.0,
	&"brute/speed": 5.0,
	&"brute/attack_range": 3.0,
	&"brute/telegraph": 0.8,
	&"brute/slam_radius": 3.2,
	&"brute/damage": 25.0,
	&"brute/recovery": 0.8,
	&"brute/knockback_scale": 0.25,
	&"brute/knockback": 8.0,
	&"brute/piston_range_min": 3.0,
	&"brute/piston_range_max": 7.0,
	&"brute/piston_windup": 0.9,
	&"brute/piston_width": 1.6,
	&"brute/piston_length": 7.0,
	&"brute/piston_damage": 20.0,
	&"brute/piston_knockback": 14.0,
	&"brute/piston_jam": 1.4,
}
const SLAM_SHAKE := 0.6
const PISTON_SHAKE := 0.45
const PISTON_TAG := &"piston"
const TIMER_EPSILON := 0.00001

var state: State = State.IDLE
var telegraph: Telegraph

var _state_left: float = 0.0
var _state_total: float = 0.0
var _slam_centre: Vector3 = Vector3.ZERO
## The slam's circle cut by walls: what is drawn and what is hit.
var _slam_outline: PackedVector3Array = PackedVector3Array()
## The piston's strip: where it starts on the floor and which way it goes.
var _piston_from: Vector3 = Vector3.ZERO
var _piston_direction: Vector3 = Vector3.FORWARD


func _init() -> void:
	role = &"brute"


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()


## Centre of the slam being telegraphed.
func slam_centre() -> Vector3:
	return _slam_centre


## The piston's strip on the floor (flat world points, in order round it).
func piston_outline() -> PackedVector3Array:
	var side := _piston_direction.cross(Vector3.UP) * tune(&"brute/piston_width") * 0.5
	var to := _piston_from + _piston_direction * tune(&"brute/piston_length")
	return PackedVector3Array([_piston_from - side, _piston_from + side, to + side, to - side])


## Seconds of the piston's windup left before the blow; 0 when no piston is wound up.
func piston_left() -> float:
	return maxf(_state_left, 0.0) if state == State.PISTON else 0.0


## Which way the piston being wound up will strike.
func piston_direction() -> Vector3:
	return _piston_direction


## True when `point` (flat) lies in the piston's strip.
func in_piston_strip(point: Vector3) -> bool:
	var offset := flat(point) - _piston_from
	var along := offset.dot(_piston_direction)
	var across := absf(offset.dot(_piston_direction.cross(Vector3.UP)))
	return along >= 0.0 and along <= tune(&"brute/piston_length") and across <= tune(&"brute/piston_width") * 0.5


## Too heavy to lift: the player's grab is refused.
func can_be_grabbed() -> bool:
	return false


func stops_thrown() -> bool:
	return true


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"brute/hp")


func _knockback_scale() -> float:
	return tune(&"brute/knockback_scale")


## Stunned by a module: the slam being telegraphed never lands.
func _interrupt() -> void:
	_enter(State.IDLE)


func _tick(delta: float) -> void:
	if not has_live_target():
		if state != State.IDLE:
			_enter(State.IDLE)
		return
	match state:
		State.IDLE:
			_enter(State.CHASE)
		State.CHASE:
			# A wall in between stops the blow: keep to the route, it leads round the wall.
			var distance := distance_to_target()
			if distance <= tune(&"brute/attack_range") and has_clear_line(target.global_position):
				_enter(State.TELEGRAPH)
				return
			if distance >= tune(&"brute/piston_range_min") and distance <= tune(&"brute/piston_range_max") \
					and has_clear_line(target.global_position):
				_enter(State.PISTON)
				return
			walk_to(target.global_position, tune(&"brute/speed") * pace(), delta)
			if move_velocity.length_squared() > 0.0001:
				face(move_velocity)
		State.TELEGRAPH:
			_state_left -= delta
			if _state_left <= TIMER_EPSILON:
				_slam()
				_enter(State.RECOVERY)
			else:
				_draw_circle()
		State.RECOVERY, State.JAMMED:
			_state_left -= delta
			if _state_left <= TIMER_EPSILON:
				_enter(State.CHASE)
		State.PISTON:
			_state_left -= delta
			if _state_left <= TIMER_EPSILON:
				_piston()
				_enter(State.JAMMED)
			else:
				_draw_strip()


func _enter(next: State) -> void:
	state = next
	match next:
		State.IDLE, State.CHASE:
			stop()
			telegraph.clear()
			separation_enabled = true
		State.TELEGRAPH:
			stop()
			separation_enabled = false
			face(direction_to_target())
			_slam_centre = flat(global_position)
			_slam_outline = blast_outline(_slam_centre, tune(&"brute/slam_radius"))
			_state_total = tune(&"brute/telegraph")
			_state_left = _state_total
			_draw_circle()
		State.RECOVERY:
			stop()
			telegraph.clear()
			_state_left = tune(&"brute/recovery") * rest_scale()
		State.PISTON:
			stop()
			separation_enabled = false
			_piston_direction = direction_to_target()
			face(_piston_direction)
			_piston_from = flat(global_position)
			_state_total = tune(&"brute/piston_windup")
			_state_left = _state_total
			_draw_strip()
		State.JAMMED:
			stop()
			telegraph.clear()
			separation_enabled = true
			_state_left = tune(&"brute/piston_jam") * rest_scale()


func _draw_circle() -> void:
	var done := 1.0 if _state_total <= 0.0 else 1.0 - _state_left / _state_total
	telegraph.show_blast(_slam_centre, _slam_outline, tune(&"brute/slam_radius"), done)


func _slam() -> void:
	for found in player_hurtboxes_near(_slam_centre, tune(&"brute/slam_radius")):
		found.take_hit(_slam_hit(found.global_position))
	# On the Bottom the slam hurts the brute's own as well, pushing them outward
	# into walls (rules §2.15) and down the shaft (§2.14): rules §7.
	for other in enemies_in(_slam_outline):
		other.hurtbox.take_hit(_slam_hit(other.global_position))
	# The ground shakes whether or not anyone was hit.
	Events.camera_shake_requested.emit(SLAM_SHAKE)


## The strip, and over it a second one that grows from the brute: the timer.
func _draw_strip() -> void:
	var done := 1.0 if _state_total <= 0.0 else clampf(1.0 - _state_left / _state_total, 0.0, 1.0)
	var length := tune(&"brute/piston_length")
	var to := _piston_from + _piston_direction * length
	var grown := _piston_from + _piston_direction * maxf(length * done, 0.05)
	telegraph.show_lines(
		PackedVector3Array([_piston_from, _piston_from]), PackedVector3Array([to, grown]),
		tune(&"brute/piston_width"), Telegraph.ALPHA_ZONE * 0.6
	)


## The blow of the piston: everybody in the strip and not behind a wall, the
## brute's own too (rules §7), damage and a push along the strip.
func _piston() -> void:
	var length := tune(&"brute/piston_length")
	var middle := _piston_from + _piston_direction * length * 0.5
	var reach := Vector2(length * 0.5, tune(&"brute/piston_width") * 0.5).length()
	for found in player_hurtboxes_near(middle, reach):
		if in_piston_strip(found.global_position) and has_clear_line(found.global_position):
			found.take_hit(_piston_hit())
	for other in enemies_in(piston_outline(), global_position):
		other.hurtbox.take_hit(_piston_hit())
	Events.camera_shake_requested.emit(PISTON_SHAKE)


func _piston_hit() -> HitInfo:
	return HitInfo.make(
		tune(&"brute/piston_damage"), HitInfo.KIND_AREA, self, _piston_direction, tune(&"brute/piston_knockback"), PISTON_TAG
	)


## The slam's blow on whoever stands at `at`: `brute/damage`, pushed away from
## the centre at `brute/knockback`.
func _slam_hit(at: Vector3) -> HitInfo:
	var outward := flat(at) - _slam_centre
	var direction := outward.normalized() if outward.length_squared() > 0.0001 else facing
	return HitInfo.make(tune(&"brute/damage"), HitInfo.KIND_AREA, self, direction, tune(&"brute/knockback"))
