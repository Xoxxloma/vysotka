## The brute: walks at the target and slams the area around itself. The circle
## is fixed where the brute stood when the telegraph began and grows on the
## floor until it lands: hitting it up close is fine, staying is not. On the
## Bottom it hurts and pushes the brute's own in the circle too (rules §7.4).
## Pushed four times weaker than others, never staggered by punches and never
## grabbed; a thrown enemy stops at it. Modules stun it like anybody else.
class_name Brute
extends Enemy

enum State { IDLE, CHASE, TELEGRAPH, RECOVERY }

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
}
const SLAM_SHAKE := 0.6
const TIMER_EPSILON := 0.00001

var state: State = State.IDLE
var telegraph: Telegraph

var _state_left: float = 0.0
var _state_total: float = 0.0
var _slam_centre: Vector3 = Vector3.ZERO
## The slam's circle cut by walls: what is drawn and what is hit.
var _slam_outline: PackedVector3Array = PackedVector3Array()


func _init() -> void:
	role = &"brute"


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()


## Centre of the slam being telegraphed.
func slam_centre() -> Vector3:
	return _slam_centre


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
			if distance_to_target() <= tune(&"brute/attack_range") and has_clear_line(target.global_position):
				_enter(State.TELEGRAPH)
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
		State.RECOVERY:
			_state_left -= delta
			if _state_left <= TIMER_EPSILON:
				_enter(State.CHASE)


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


## The slam's blow on whoever stands at `at`: `brute/damage`, pushed away from
## the centre at `brute/knockback`.
func _slam_hit(at: Vector3) -> HitInfo:
	var outward := flat(at) - _slam_centre
	var direction := outward.normalized() if outward.length_squared() > 0.0001 else facing
	return HitInfo.make(tune(&"brute/damage"), HitInfo.KIND_AREA, self, direction, tune(&"brute/knockback"))
