## Melee rusher: runs at the target, winds up in place (the zone is drawn on the
## floor), lunges along the direction fixed at the start of the windup and
## damages what its arc sweeps over. A player melee hit during the windup or
## the lunge staggers it and cancels the attack.
class_name Raider
extends Enemy

enum State { IDLE, CHASE, WINDUP, LUNGE, RECOVERY, STAGGER }

const TUNING: Dictionary[StringName, float] = {
	&"raider/hp": 4.0,
	&"raider/speed": 5.5,
	&"raider/attack_range": 2.0,
	&"raider/windup": 0.4,
	&"raider/lunge_speed": 12.0,
	&"raider/lunge_duration": 0.2,
	&"raider/hit_range": 1.6,
	&"raider/hit_arc_deg": 100.0,
	&"raider/damage": 1.0,
	&"raider/recovery": 0.6,
	&"raider/stagger": 0.3,
	&"raider/knockback": 4.0,
}
const TIMER_EPSILON := 0.00001

var state: State = State.IDLE
var telegraph: Telegraph

var _state_left: float = 0.0
var _attack_direction: Vector3 = Vector3.FORWARD
## The telegraphed zone as (x, z) points: hits never land outside it.
var _zone: PackedVector2Array = PackedVector2Array()
var _struck: Array[Hurtbox] = []


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"raider/hp")


## As a carrier it strikes a target in its doorway and hides from one further out.
func _home_reach() -> float:
	return tune(&"raider/attack_range")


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
		State.RECOVERY, State.STAGGER:
			if _timer_done(delta):
				_enter(State.CHASE)


func _on_hit_taken(hit: HitInfo) -> void:
	if hit.kind == HitInfo.KIND_MELEE and (state == State.WINDUP or state == State.LUNGE):
		_enter(State.STAGGER)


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
				tune(&"raider/hit_range"),
				_half_arc(),
				tune(&"raider/lunge_speed") * tune(&"raider/lunge_duration")
			)
			_zone = PackedVector2Array()
			for point in outline:
				_zone.append(Vector2(point.x, point.z))
			telegraph.show_polygon(outline)
			_state_left = tune(&"raider/windup")
		State.LUNGE:
			move_velocity = _attack_direction * tune(&"raider/lunge_speed")
			_state_left = tune(&"raider/lunge_duration")
		State.RECOVERY:
			stop()
			telegraph.clear()
			_state_left = tune(&"raider/recovery")
		State.STAGGER:
			stop()
			telegraph.clear()
			_state_left = tune(&"raider/stagger")


func _chase(delta: float) -> void:
	if distance_to_target() <= tune(&"raider/attack_range") and has_clear_line(target.global_position):
		_enter(State.WINDUP)
		return
	walk_to(target.global_position, tune(&"raider/speed"), delta)
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)
	else:
		face(direction_to_target())


## Damages each player hurtbox inside the arc in front of the raider, once per attack.
func _strike() -> void:
	var half_arc := _half_arc()
	for found in player_hurtboxes_near(global_position, tune(&"raider/hit_range")):
		if _struck.has(found):
			continue
		var offset := flat(found.global_position) - flat(global_position)
		if offset.length() > 0.05 and _attack_direction.angle_to(offset) > half_arc:
			continue
		var centre := Vector2(found.global_position.x, found.global_position.z)
		if not Geometry2D.is_point_in_polygon(centre, _zone):
			continue
		var hit := HitInfo.make(
			tune(&"raider/damage"), HitInfo.KIND_MELEE, self, _attack_direction, tune(&"raider/knockback")
		)
		if found.take_hit(hit):
			_struck.append(found)


func _half_arc() -> float:
	return deg_to_rad(tune(&"raider/hit_arc_deg")) * 0.5


func _timer_done(delta: float) -> bool:
	_state_left -= delta
	return _state_left <= TIMER_EPSILON
