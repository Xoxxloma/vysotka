## The player actor: 8-way movement on the XZ plane, a dash with i-frames and
## mouse aim on the floor plane.
##
## Public contract (docs/ARCHITECTURE.md): get_aim_direction(), get_aim_point(),
## apply_knockback(), control_enabled and the child nodes Health, Hurtbox, WeaponMount.
## Every tunable number is read from Tuning at the moment it is used.
class_name Player
extends CharacterBody3D

const FLOOR_Y := 0.0
## The cursor closer than this to the player keeps the previous aim direction.
const MIN_AIM_DISTANCE := 0.05

## False stops movement, dash and aim input (death, cutscenes). A dash in progress finishes.
var control_enabled: bool = true

var _aim_direction: Vector3 = Vector3.FORWARD
var _aim_point: Vector3 = Vector3.ZERO
var _has_aim_point: bool = false
## Game time in seconds, advanced in the physics step, so buffers freeze with the game.
var _clock: float = 0.0
var _dash_pressed_at: float = -INF
var _dash_ended_at: float = -INF
var _dash_time_left: float = 0.0
var _dash_direction: Vector3 = Vector3.FORWARD

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var weapon_mount: Node3D = $WeaponMount
@onready var _aim_pivot: Node3D = $AimPivot


func _ready() -> void:
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_apply_aim_to_nodes()


func _process(_delta: float) -> void:
	# Also updated per rendered frame so the weapon turns smoothly above 60 fps.
	_update_aim()


func _physics_process(delta: float) -> void:
	_clock += delta
	_update_aim()
	var input_direction := _read_move_input()
	if control_enabled:
		if Input.is_action_just_pressed(&"dash"):
			_dash_pressed_at = _clock
	else:
		_dash_pressed_at = -INF
	if not is_dashing() and _can_start_dash():
		_start_dash(input_direction)
	if is_dashing():
		_dash_step(delta)
	else:
		_walk_step(input_direction, delta)


## Flat, normalized direction from the player to the cursor. Never zero.
func get_aim_direction() -> Vector3:
	return _aim_direction


## Cursor position on the floor plane. Before the first camera ray it is one metre ahead.
func get_aim_point() -> Vector3:
	if _has_aim_point:
		return _aim_point
	return _flat(global_position) + _aim_direction


func is_dashing() -> bool:
	return _dash_time_left > 0.0


## Adds a flat velocity impulse in m/s. Ignored during the dash.
func apply_knockback(impulse: Vector3) -> void:
	if is_dashing():
		return
	velocity += Vector3(impulse.x, 0.0, impulse.z)


## Where a ray meets the horizontal plane y = floor_y. Returns Vector3.INF (check with
## is_finite()) when the ray is parallel to the plane or points away from it.
static func ray_to_floor(origin: Vector3, direction: Vector3, floor_y: float = 0.0) -> Vector3:
	if absf(direction.y) < 0.00001:
		return Vector3.INF
	var distance := (floor_y - origin.y) / direction.y
	if distance < 0.0:
		return Vector3.INF
	var point := origin + direction * distance
	point.y = floor_y
	return point


func _read_move_input() -> Vector3:
	if not control_enabled:
		return Vector3.ZERO
	# get_vector caps the length at 1, so a diagonal is not faster than a straight line.
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return Vector3(input.x, 0.0, input.y)


func _walk_step(input_direction: Vector3, delta: float) -> void:
	var speed: float = Tuning.f(&"player/speed", 7.0)
	var rate: float = Tuning.f(&"player/friction", 60.0)
	if not input_direction.is_zero_approx():
		rate = Tuning.f(&"player/accel", 70.0)
	velocity = velocity.move_toward(input_direction * speed, rate * delta)
	velocity.y = 0.0
	move_and_slide()


func _can_start_dash() -> bool:
	if not control_enabled:
		return false
	if _clock - _dash_pressed_at > Tuning.f(&"player/dash_buffer", 0.1):
		return false
	return _clock - _dash_ended_at >= Tuning.f(&"player/dash_cooldown", 0.6)


func _start_dash(input_direction: Vector3) -> void:
	_dash_pressed_at = -INF  # one press fires one dash
	_dash_direction = _aim_direction
	if not input_direction.is_zero_approx():
		_dash_direction = input_direction.normalized()
	_dash_time_left = maxf(Tuning.f(&"player/dash_duration", 0.16), 0.0)
	if is_dashing():
		health.invulnerable = true


func _dash_step(delta: float) -> void:
	# The last tick is shortened, so the distance is dash_speed * dash_duration
	# at any physics rate.
	var step := minf(_dash_time_left, delta)
	velocity = _dash_direction * Tuning.f(&"player/dash_speed", 22.0) * (step / delta)
	move_and_slide()
	_dash_time_left -= step
	if _dash_time_left <= 0.00001:
		_end_dash()


func _end_dash() -> void:
	_dash_time_left = 0.0
	_dash_ended_at = _clock
	health.invulnerable = false
	# Leave the dash at run speed: holding the direction keeps running without a hitch.
	velocity = _dash_direction * Tuning.f(&"player/speed", 7.0)


func _update_aim() -> void:
	if control_enabled:
		var viewport := get_viewport()
		var camera: Camera3D = viewport.get_camera_3d() if viewport != null else null
		if camera != null:
			var mouse := viewport.get_mouse_position()
			var point := ray_to_floor(
				camera.project_ray_origin(mouse), camera.project_ray_normal(mouse), FLOOR_Y
			)
			if point.is_finite():
				_aim_point = point
				_has_aim_point = true
				var to_point := _flat(point - global_position)
				if to_point.length() >= MIN_AIM_DISTANCE:
					_aim_direction = to_point.normalized()
	_apply_aim_to_nodes()


func _apply_aim_to_nodes() -> void:
	var aim_basis := Basis.looking_at(_aim_direction, Vector3.UP)
	weapon_mount.global_basis = aim_basis
	_aim_pivot.global_basis = aim_basis


func _on_damaged(hit: HitInfo) -> void:
	Events.player_hit.emit(hit)
	if hit.knockback > 0.0 and not hit.direction.is_zero_approx():
		apply_knockback(hit.direction * hit.knockback)


func _on_died(hit: HitInfo) -> void:
	control_enabled = false
	Events.player_died.emit(hit)


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
