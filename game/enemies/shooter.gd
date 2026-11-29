## Ranged enemy: keeps its distance, aims only with a clear line to the target
## (the aim line is drawn on the floor), locks the direction shortly before the
## shot and fires a slow projectile. Losing sight while aiming cancels the shot
## without spending the cooldown.
class_name Shooter
extends Enemy

enum State { IDLE, MOVE, AIM }
enum MoveMode { HOLD, APPROACH, RETREAT }

const PROJECTILE_SCENE := preload("res://enemies/enemy_projectile.tscn")
const TUNING: Dictionary[StringName, float] = {
	&"shooter/hp": 3.0,
	&"shooter/speed": 4.0,
	&"shooter/keep_min": 6.0,
	&"shooter/keep_max": 10.0,
	&"shooter/aim_time": 0.7,
	&"shooter/lock_before": 0.15,
	&"shooter/cooldown": 1.8,
	&"shooter/projectile_speed": 14.0,
	&"shooter/damage": 1.0,
	&"shooter/knockback": 2.0,
	# A shooter that carries cannot leave its room to come closer: it does not
	# aim at a target outside the room and further than this, metres. A shot
	# from beyond the edge of the screen is not a fair one.
	&"carrier/shooter_range": 14.0,
}
## Gap between "start moving" and "stop moving" distances, so it does not jitter at the edge.
const KEEP_HYSTERESIS := 1.0
const RETREAT_PROBE := 2.0
## An aim begun inside `carrier/shooter_range` is finished up to this much beyond it.
const RANGE_SLACK := 1.0
const RETREAT_ANGLES_DEG: Array[float] = [0.0, 35.0, -35.0, 70.0, -70.0, 100.0, -100.0]
const AIM_LINE_LENGTH := 40.0
const TIMER_EPSILON := 0.00001
const FLASH_COLOR := Color(2.5, 2.5, 2.5)

var state: State = State.IDLE
var move_mode: MoveMode = MoveMode.HOLD
var telegraph: Telegraph

var _cooldown_left: float = 0.0
var _aim_left: float = 0.0
var _aim_direction: Vector3 = Vector3.FORWARD
var _aim_locked: bool = false


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()
	# The body is nearly white, so the plain white hit flash would not show on
	# it: this one is brighter than white and blooms.
	if _flash_material != null:
		_flash_material.albedo_color = FLASH_COLOR


func cooldown_left() -> float:
	return _cooldown_left


func is_aim_locked() -> bool:
	return state == State.AIM and _aim_locked


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"shooter/hp")


func _tick(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if not has_live_target():
		if state != State.IDLE:
			_enter(State.IDLE)
		return
	var sees := has_clear_line(target.global_position)
	match state:
		State.IDLE:
			_enter(State.MOVE)
		State.MOVE:
			if sees and _cooldown_left <= 0.0 and _is_in_range(0.0):
				_enter(State.AIM)
			else:
				_reposition(sees, delta)
		State.AIM:
			_aim(sees and _is_in_range(RANGE_SLACK), delta)


## False only for a carrier whose target is outside its room and further than
## `carrier/shooter_range` plus `slack`.
func _is_in_range(slack: float) -> bool:
	if not is_outside_home(target.global_position):
		return true
	return distance_to_target() <= tune(&"carrier/shooter_range") + slack


func _enter(next: State) -> void:
	state = next
	match next:
		State.IDLE, State.MOVE:
			stop()
			telegraph.clear()
			separation_enabled = true
		State.AIM:
			stop()
			separation_enabled = false
			_aim_left = tune(&"shooter/aim_time")
			_aim_locked = false
			_aim_direction = direction_to_target()
			face(_aim_direction)
			_draw_aim_line()


func _aim(sees: bool, delta: float) -> void:
	if not sees:
		_enter(State.MOVE)
		return
	_aim_left -= delta
	if not _aim_locked:
		_aim_direction = direction_to_target()
		face(_aim_direction)
		_aim_locked = _aim_left <= tune(&"shooter/lock_before") + TIMER_EPSILON
	if _aim_left <= TIMER_EPSILON:
		_fire()
		_cooldown_left = tune(&"shooter/cooldown")
		_enter(State.MOVE)
	else:
		_draw_aim_line()


func _fire() -> void:
	var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
	projectile.launch(
		_aim_direction,
		tune(&"shooter/projectile_speed"),
		tune(&"shooter/damage"),
		tune(&"shooter/knockback"),
		self
	)
	# A sibling, not a child: the shot outlives the shooter.
	get_parent().add_child(projectile)
	# Starts at the shooter's centre, so no wall can already be behind it.
	projectile.global_position = _muzzle()
	projectile.reset_physics_interpolation()


func _muzzle() -> Vector3:
	return Vector3(global_position.x, EYE_HEIGHT, global_position.z)


func _draw_aim_line() -> void:
	var from := _muzzle()
	var to := from + _aim_direction * AIM_LINE_LENGTH
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		var wall_point: Variant = wall.get("position")
		if wall_point is Vector3:
			to = wall_point
	var alpha := Telegraph.ALPHA_STRONG if _aim_locked else Telegraph.ALPHA_ZONE
	telegraph.show_line(from, to, EnemyProjectile.RADIUS * 2.0, alpha)


func _reposition(sees: bool, delta: float) -> void:
	var distance := distance_to_target()
	var keep_min := tune(&"shooter/keep_min")
	var keep_max := tune(&"shooter/keep_max")
	match move_mode:
		MoveMode.HOLD:
			if distance < keep_min:
				move_mode = MoveMode.RETREAT
			elif distance > keep_max or not sees:
				move_mode = MoveMode.APPROACH
		MoveMode.APPROACH:
			if sees and distance <= keep_max - KEEP_HYSTERESIS:
				move_mode = MoveMode.HOLD
		MoveMode.RETREAT:
			if distance >= keep_min + KEEP_HYSTERESIS:
				move_mode = MoveMode.HOLD
	match move_mode:
		MoveMode.HOLD:
			stop()
			face(direction_to_target())
		MoveMode.APPROACH:
			walk_to(target.global_position, tune(&"shooter/speed"), delta)
			if move_velocity.length_squared() > 0.0001:
				face(move_velocity)
		MoveMode.RETREAT:
			_retreat()
			face(direction_to_target())


## Backs away from the target, turning aside when the room is in the way.
func _retreat() -> void:
	var away := -direction_to_target()
	for degrees in RETREAT_ANGLES_DEG:
		var direction := away.rotated(Vector3.UP, deg_to_rad(degrees))
		var probe := global_position + direction * RETREAT_PROBE
		if nav == null or nav.is_walkable_line(global_position, probe):
			move_velocity = direction * tune(&"shooter/speed")
			return
	stop()
