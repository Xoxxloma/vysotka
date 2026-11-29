## Slow bruiser: walks at the target and slams the area around itself. The
## circle is fixed where the heavy stood when the telegraph began and grows on
## the floor until it lands: hitting it up close is fine, staying is not.
## Barely pushed by knockback and never staggered.
class_name Heavy
extends Enemy

enum State { IDLE, CHASE, TELEGRAPH, RECOVERY }

const TUNING: Dictionary[StringName, float] = {
	&"heavy/hp": 12.0,
	&"heavy/speed": 2.8,
	&"heavy/attack_range": 3.0,
	&"heavy/telegraph": 0.9,
	&"heavy/slam_radius": 3.2,
	&"heavy/damage": 2.0,
	&"heavy/recovery": 1.2,
	&"heavy/knockback_scale": 0.25,
	&"heavy/knockback": 8.0,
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


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()


## Centre of the slam being telegraphed.
func slam_centre() -> Vector3:
	return _slam_centre


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"heavy/hp")


## As a carrier it strikes a target in its doorway and hides from one further out.
func _home_reach() -> float:
	return tune(&"heavy/attack_range")


func _knockback_scale() -> float:
	return tune(&"heavy/knockback_scale")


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
			if distance_to_target() <= tune(&"heavy/attack_range") and has_clear_line(target.global_position):
				_enter(State.TELEGRAPH)
				return
			walk_to(target.global_position, tune(&"heavy/speed"), delta)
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
			_slam_outline = blast_outline(_slam_centre, tune(&"heavy/slam_radius"))
			_state_total = tune(&"heavy/telegraph")
			_state_left = _state_total
			_draw_circle()
		State.RECOVERY:
			stop()
			telegraph.clear()
			_state_left = tune(&"heavy/recovery")


func _draw_circle() -> void:
	var done := 1.0 if _state_total <= 0.0 else 1.0 - _state_left / _state_total
	telegraph.show_blast(_slam_centre, _slam_outline, tune(&"heavy/slam_radius"), done)


func _slam() -> void:
	for found in player_hurtboxes_near(_slam_centre, tune(&"heavy/slam_radius")):
		var outward := flat(found.global_position) - _slam_centre
		var direction := outward.normalized() if outward.length_squared() > 0.0001 else facing
		found.take_hit(HitInfo.make(
			tune(&"heavy/damage"), HitInfo.KIND_MELEE, self, direction, tune(&"heavy/knockback")
		))
	# The ground shakes whether or not anyone was hit.
	Events.camera_shake_requested.emit(SLAM_SHAKE)
