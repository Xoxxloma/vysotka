## The player actor: 8-way movement on the XZ plane, a dash with i-frames and
## mouse aim on a horizontal plane.
##
## Public contract (docs/ARCHITECTURE.md): get_aim_direction(), get_aim_point(),
## apply_knockback(), control_enabled and the child nodes Health, Hurtbox, WeaponMount.
## Every tunable number is read from Tuning at the moment it is used.
class_name Player
extends CharacterBody3D

const FLOOR_Y := 0.0
## The cursor closer than this to the player keeps the previous aim direction.
const MIN_AIM_DISTANCE := 0.05
## White flash right after a hit, then blinking for the rest of the hurt i-frames.
const HURT_FLASH_SEC := 0.1
const HURT_BLINK_HZ := 10.0

## The one place where the defaults of the player's Tuning keys live.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	&"player/speed": 7.0,
	&"player/accel": 70.0,
	&"player/friction": 60.0,
	&"player/dash_speed": 22.0,
	&"player/dash_duration": 0.16,
	&"player/dash_cooldown": 0.6,
	&"player/dash_buffer": 0.1,
	&"player/hurt_invuln": 0.6,
	&"player/aim_plane_height": 0.0,
}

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
## Two independent reasons to be invulnerable; Health.invulnerable is their OR.
var _dash_invulnerable: bool = false
var _hurt_invuln_left: float = 0.0
var _hurt_flash_left: float = 0.0
var _flash_material: StandardMaterial3D

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var weapon_mount: Node3D = $WeaponMount
@onready var _aim_pivot: Node3D = $AimPivot
@onready var _body: MeshInstance3D = $Body


func _ready() -> void:
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color.WHITE
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_apply_aim_to_nodes()


func _process(_delta: float) -> void:
	_update_hurt_visual()


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return  # time scale 0: nothing moves
	_clock += delta
	_tick_hurt_invulnerability(delta)
	# Aim is updated in the physics step only: WeaponMount is physics-interpolated,
	# so turning it from _process would fight the interpolation.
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


## Cursor position projected onto the floor. The cursor ray is cut at the height
## `player/aim_plane_height`. Before the first camera ray it is one metre ahead.
func get_aim_point() -> Vector3:
	if _has_aim_point:
		return _aim_point
	return _flat(global_position) + _aim_direction


func is_dashing() -> bool:
	return _dash_time_left > 0.0


## True while the i-frames after a hit are running.
func is_hurt_invulnerable() -> bool:
	return _hurt_invuln_left > 0.0


## Adds a flat velocity impulse in m/s. Ignored during the dash.
func apply_knockback(impulse: Vector3) -> void:
	if is_dashing():
		return
	velocity += Vector3(impulse.x, 0.0, impulse.z)


## Instant move with no smoothing (floor change, respawn). Stops the body and
## tells physics interpolation not to slide from the old place.
func teleport(to: Vector3) -> void:
	global_position = Vector3(to.x, FLOOR_Y, to.z)
	velocity = Vector3.ZERO
	_dash_time_left = 0.0
	_dash_invulnerable = false
	_dash_pressed_at = -INF
	_refresh_invulnerability()
	reset_physics_interpolation()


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


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_DEFAULTS[key])


func _read_move_input() -> Vector3:
	if not control_enabled:
		return Vector3.ZERO
	# get_vector caps the length at 1, so a diagonal is not faster than a straight line.
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return Vector3(input.x, 0.0, input.y)


func _walk_step(input_direction: Vector3, delta: float) -> void:
	var rate := _tuned(&"player/friction")
	if not input_direction.is_zero_approx():
		rate = _tuned(&"player/accel")
	velocity = velocity.move_toward(input_direction * _tuned(&"player/speed"), rate * delta)
	velocity.y = 0.0
	move_and_slide()


func _can_start_dash() -> bool:
	if not control_enabled:
		return false
	if _clock - _dash_pressed_at > _tuned(&"player/dash_buffer"):
		return false
	return _clock - _dash_ended_at >= _tuned(&"player/dash_cooldown")


func _start_dash(input_direction: Vector3) -> void:
	_dash_pressed_at = -INF  # one press fires one dash
	_dash_direction = _aim_direction
	if not input_direction.is_zero_approx():
		_dash_direction = input_direction.normalized()
	_dash_time_left = maxf(_tuned(&"player/dash_duration"), 0.0)
	if is_dashing():
		_dash_invulnerable = true
		_refresh_invulnerability()


func _dash_step(delta: float) -> void:
	# The last tick is shortened, so the distance is dash_speed * dash_duration
	# at any physics rate.
	var step := minf(_dash_time_left, delta)
	velocity = _dash_direction * _tuned(&"player/dash_speed") * (step / delta)
	move_and_slide()
	_dash_time_left -= step
	if _dash_time_left <= 0.00001:
		_end_dash()


func _end_dash() -> void:
	_dash_time_left = 0.0
	_dash_ended_at = _clock
	_dash_invulnerable = false
	_refresh_invulnerability()
	# Leave the dash at run speed: holding the direction keeps running without a hitch.
	velocity = _dash_direction * _tuned(&"player/speed")


func _tick_hurt_invulnerability(delta: float) -> void:
	_hurt_flash_left = maxf(_hurt_flash_left - delta, 0.0)
	if _hurt_invuln_left > 0.0:
		_hurt_invuln_left = maxf(_hurt_invuln_left - delta, 0.0)
		if _hurt_invuln_left <= 0.0:
			_refresh_invulnerability()


func _refresh_invulnerability() -> void:
	health.invulnerable = _dash_invulnerable or _hurt_invuln_left > 0.0


func _update_hurt_visual() -> void:
	_body.material_override = _flash_material if _hurt_flash_left > 0.0 else null
	var blink_off := false
	if _hurt_invuln_left > 0.0 and _hurt_flash_left <= 0.0 and not health.is_dead():
		blink_off = int(_hurt_invuln_left * HURT_BLINK_HZ * 2.0) % 2 == 1
	_body.visible = not blink_off


func _update_aim() -> void:
	if control_enabled:
		var viewport := get_viewport()
		var camera: Camera3D = viewport.get_camera_3d() if viewport != null else null
		if camera != null:
			var mouse := viewport.get_mouse_position()
			var point := ray_to_floor(
				camera.project_ray_origin(mouse),
				camera.project_ray_normal(mouse),
				FLOOR_Y + _tuned(&"player/aim_plane_height")
			)
			if point.is_finite():
				_aim_point = _flat(point)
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
	_hurt_invuln_left = maxf(_tuned(&"player/hurt_invuln"), 0.0)
	_hurt_flash_left = HURT_FLASH_SEC
	_refresh_invulnerability()
	Events.player_hit.emit(hit)
	if hit.knockback > 0.0 and not hit.direction.is_zero_approx():
		apply_knockback(hit.direction * hit.knockback)


func _on_died(hit: HitInfo) -> void:
	control_enabled = false
	Events.player_died.emit(hit)


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, FLOOR_Y, vector.z)
