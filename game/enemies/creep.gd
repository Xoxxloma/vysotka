## The creep: runs at the target, winds up in place (the zone is drawn on the
## floor), lunges along the direction fixed at the start of the windup and
## damages what its arc sweeps over. A punch of the player during the windup or
## the lunge cancels the attack and stuns it for `creep/stagger`.
##
## The windup starts from `creep/attack_range` (3.5 m), out of the reach of the
## fists (D-036): the player decides, to step in and break the lunge with a
## punch, or to step back and hit the creep while it stands after it.
class_name Creep
extends Enemy

enum State { IDLE, CHASE, WINDUP, LUNGE, RECOVERY }

const TUNING: Dictionary[StringName, float] = {
	&"creep/hp": 30.0,
	&"creep/speed": 5.5,
	&"creep/attack_range": 3.5,
	&"creep/windup": 0.5,
	&"creep/lunge_speed": 12.0,
	&"creep/lunge_duration": 0.2,
	&"creep/hit_range": 1.6,
	&"creep/hit_arc_deg": 100.0,
	&"creep/damage": 8.0,
	&"creep/recovery": 0.6,
	&"creep/stagger": 0.3,
	&"creep/knockback": 4.0,
}
const TIMER_EPSILON := 0.00001

var state: State = State.IDLE
var telegraph: Telegraph

var _state_left: float = 0.0
var _attack_direction: Vector3 = Vector3.FORWARD
## The telegraphed zone as (x, z) points: hits never land outside it.
var _zone: PackedVector2Array = PackedVector2Array()
var _struck: Array[Hurtbox] = []


func _init() -> void:
	role = &"creep"


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


## Seconds of the windup left; 0 outside the windup.
func windup_left() -> float:
	return maxf(_state_left, 0.0) if state == State.WINDUP else 0.0


func _max_hp() -> float:
	return tune(&"creep/hp")


func _tick(delta: float) -> void:
	if not has_live_target():
		if state != State.IDLE:
			_enter(State.IDLE)
		return
	match state:
		State.IDLE:
			_enter(State.CHASE)
		State.CHASE:
			_chase(delta)
		State.WINDUP:
			if _timer_done(delta):
				_enter(State.LUNGE)
		State.LUNGE:
			_strike()
			if _timer_done(delta):
				_enter(State.RECOVERY)
		State.RECOVERY:
			if _timer_done(delta):
				_enter(State.CHASE)


func _on_hit_taken(hit: HitInfo) -> void:
	if hit.kind == HitInfo.KIND_MELEE and (state == State.WINDUP or state == State.LUNGE):
		stun(tune(&"creep/stagger"))


## Stunned, grabbed or thrown: whatever it was doing is dropped.
func _interrupt() -> void:
	_enter(State.IDLE)


func _enter(next: State) -> void:
	state = next
	match next:
		State.IDLE, State.CHASE:
			stop()
			telegraph.clear()
			separation_enabled = true
		State.WINDUP:
			stop()
			separation_enabled = false
			_attack_direction = direction_to_target()
			face(_attack_direction)
			_struck.clear()
			var outline := Telegraph.sweep_outline(
				global_position,
				_attack_direction,
				tune(&"creep/hit_range"),
				_half_arc(),
				tune(&"creep/lunge_speed") * tune(&"creep/lunge_duration")
			)
			_zone = PackedVector2Array()
			for point in outline:
				_zone.append(Vector2(point.x, point.z))
			telegraph.show_polygon(outline)
			_state_left = tune(&"creep/windup")
		State.LUNGE:
			move_velocity = _attack_direction * tune(&"creep/lunge_speed")
			_state_left = tune(&"creep/lunge_duration")
		State.RECOVERY:
			stop()
			telegraph.clear()
			_state_left = tune(&"creep/recovery") * rest_scale()


func _chase(delta: float) -> void:
	if distance_to_target() <= tune(&"creep/attack_range") and has_clear_line(target.global_position):
		_enter(State.WINDUP)
		return
	walk_to(target.global_position, tune(&"creep/speed") * pace(), delta)
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)
	else:
		face(direction_to_target())


## Damages each player hurtbox inside the arc in front of the creep, once per attack.
func _strike() -> void:
	var half_arc := _half_arc()
	for found in player_hurtboxes_near(global_position, tune(&"creep/hit_range")):
		if _struck.has(found):
			continue
		var offset := flat(found.global_position) - flat(global_position)
		if offset.length() > 0.05 and _attack_direction.angle_to(offset) > half_arc:
			continue
		var centre := Vector2(found.global_position.x, found.global_position.z)
		if not Geometry2D.is_point_in_polygon(centre, _zone):
			continue
		var hit := HitInfo.make(
			tune(&"creep/damage"), HitInfo.KIND_CONTACT, self, _attack_direction, tune(&"creep/knockback")
		)
		# A target in its i-frames may still be caught later in the lunge; anything
		# else (a hit, or one absorbed by the target) is this attack's one strike.
		if found.health != null and found.health.invulnerable:
			continue
		_struck.append(found)
		found.take_hit(hit)


func _half_arc() -> float:
	return deg_to_rad(tune(&"creep/hit_arc_deg")) * 0.5


func _timer_done(delta: float) -> bool:
	_state_left -= delta
	return _state_left <= TIMER_EPSILON
