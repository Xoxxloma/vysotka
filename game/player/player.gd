## The player actor: 8-way movement on the XZ plane, a dash with i-frames and
## mouse aim on a horizontal plane.
##
## Public contract (docs/ARCHITECTURE.md): get_aim_direction(), get_aim_point(),
## apply_knockback(), control_enabled and the child nodes Health, Hurtbox, WeaponMount.
## Every tunable number is read from Tuning at the moment it is used; implants
## change behaviour only through those keys.
class_name Player
extends CharacterBody3D

## The number of dash charges or its maximum changed (HUD pips).
signal dash_charges_changed(current: int, maximum: int)

const FLOOR_Y := 0.0
const ENEMY_GROUP := &"enemies"
## The cursor closer than this to the player keeps the previous aim direction.
const MIN_AIM_DISTANCE := 0.05
## How far ahead the aim point sits when the aim comes from set_aim_override().
const AIM_OVERRIDE_REACH := 5.0
## White flash right after a hit, then blinking for the rest of the hurt i-frames.
const HURT_FLASH_SEC := 0.1
const HURT_BLINK_HZ := 10.0
## Extra time a dash that cuts through enemies may run to get clear of their bodies.
const DASH_OVERTIME_MAX := 0.15

## The one place where the defaults of the player's Tuning keys live.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	&"player/speed": 7.0,
	&"player/accel": 70.0,
	&"player/friction": 60.0,
	&"player/max_hp": 6.0,
	&"player/dash_speed": 22.0,
	&"player/dash_duration": 0.16,
	&"player/dash_cooldown": 0.6,
	&"player/dash_buffer": 0.1,
	&"player/dash_charges": 1.0,
	&"player/hurt_invuln": 0.6,
	&"player/aim_plane_height": 0.0,
	## Implant keys, off by default.
	&"dash/damage": 0.0,
	&"player/hurt_shockwave": 0.0,
	&"player/shockwave_radius": 4.0,
	&"player/shockwave_knockback": 12.0,
}

## False stops movement, dash and aim input (death, cutscenes). A dash in progress finishes.
var control_enabled: bool = true

var _aim_direction: Vector3 = Vector3.FORWARD
var _aim_point: Vector3 = Vector3.ZERO
var _has_aim_point: bool = false
## Non-zero: the aim comes from here instead of the mouse (bots, later a gamepad stick).
var _aim_override: Vector3 = Vector3.ZERO
## Game time in seconds, advanced in the physics step, so buffers freeze with the game.
var _clock: float = 0.0

var _dash_pressed_at: float = -INF
var _dashing: bool = false
var _dash_time_left: float = 0.0
var _dash_overtime: float = 0.0
var _dash_direction: Vector3 = Vector3.FORWARD
var _dash_charges: int = 1
var _dash_max_charges: int = 1
## Seconds collected toward the next charge.
var _dash_recharge: float = 0.0
## This dash passes through enemies and cuts them (dash/damage > 0 when it started).
var _dash_cuts: bool = false
## Instance ids of the hurtboxes this dash has already damaged.
var _dash_cut_done: Dictionary[int, bool] = {}
var _body_layer: int = 0
var _body_mask: int = 0

## Two independent reasons to be invulnerable; Health.invulnerable is their OR.
var _dash_invulnerable: bool = false
## The dash has ended; its i-frames are dropped at the start of the next physics tick.
var _dash_invuln_ending: bool = false
var _hurt_invuln_left: float = 0.0
## Seconds of invulnerability given from outside (grant_invulnerability) that are left.
var _granted_invuln_left: float = 0.0
var _hurt_flash_left: float = 0.0
var _flash_material: StandardMaterial3D
var _dim_material: StandardMaterial3D

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var weapon_mount: Node3D = $WeaponMount
@onready var _aim_pivot: Node3D = $AimPivot
@onready var _body: MeshInstance3D = $Body
@onready var _body_shape: CollisionShape3D = $CollisionShape3D
@onready var _hurt_shape: CollisionShape3D = $Hurtbox/CollisionShape3D


func _ready() -> void:
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)
	_body_layer = collision_layer
	_body_mask = collision_mask
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color.WHITE
	_dim_material = StandardMaterial3D.new()
	_dim_material.albedo_color = Color(0.0, 0.3, 0.35)
	_dim_material.emission_enabled = true
	_dim_material.emission = Color(0.0, 0.9, 1.0)
	_dim_material.emission_energy_multiplier = 0.12

	health.max_hp = _max_hp()
	health.reset()
	_dash_max_charges = _max_dash_charges()
	_dash_charges = _dash_max_charges
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	Tuning.value_changed.connect(_on_tuning_changed)
	_apply_aim_to_nodes()


func _process(_delta: float) -> void:
	_update_hurt_visual()


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return  # time scale 0: nothing moves
	_clock += delta
	if _dash_invuln_ending:
		# The dash i-frames cover its whole last tick, whatever acts after the player in it.
		_dash_invuln_ending = false
		_dash_invulnerable = false
		_refresh_invulnerability()
	_tick_hurt_invulnerability(delta)
	_tick_dash_charges(delta)
	# Aim is updated in the physics step only: WeaponMount is physics-interpolated,
	# so turning it from _process would fight the interpolation.
	_update_aim()
	var input_direction := _read_move_input()
	if control_enabled:
		if Input.is_action_just_pressed(&"dash"):
			_dash_pressed_at = _clock
	else:
		_dash_pressed_at = -INF
	if not _dashing and _can_start_dash():
		_start_dash(input_direction)
	if _dashing:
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


## Aims along `direction` (flattened, normalized) and ignores the mouse until
## clear_aim_override(). A zero direction clears the override.
func set_aim_override(direction: Vector3) -> void:
	var flat := _flat(direction)
	if flat.length() < 0.001:
		clear_aim_override()
		return
	_aim_override = flat.normalized()
	_update_aim()


func clear_aim_override() -> void:
	_aim_override = Vector3.ZERO


func has_aim_override() -> bool:
	return not _aim_override.is_zero_approx()


func is_dashing() -> bool:
	return _dashing


func get_dash_charges() -> int:
	return _dash_charges


func get_max_dash_charges() -> int:
	return _dash_max_charges


## True while the i-frames after a hit are running.
func is_hurt_invulnerable() -> bool:
	return _hurt_invuln_left > 0.0


## Nothing hurts the player for `seconds` of game time from now: the breath after
## an implant choice in the middle of a fight. A longer grant still running is
## kept; zero or less does nothing. The body blinks as after a hit.
func grant_invulnerability(seconds: float) -> void:
	if seconds <= 0.0 or health.is_dead():
		return
	_granted_invuln_left = maxf(_granted_invuln_left, seconds)
	_refresh_invulnerability()


## True while invulnerability given by grant_invulnerability() is running.
func is_granted_invulnerable() -> bool:
	return _granted_invuln_left > 0.0


## Adds a flat velocity impulse in m/s. Ignored during the dash.
func apply_knockback(impulse: Vector3) -> void:
	if _dashing:
		return
	velocity += Vector3(impulse.x, 0.0, impulse.z)


## Instant move with no smoothing (floor change, respawn). Stops the body and
## tells physics interpolation not to slide from the old place.
func teleport(to: Vector3) -> void:
	global_position = Vector3(to.x, FLOOR_Y, to.z)
	_finish_dash_state()
	_dash_invuln_ending = false
	_dash_invulnerable = false
	_refresh_invulnerability()
	velocity = Vector3.ZERO
	_dash_pressed_at = -INF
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


func _max_hp() -> float:
	return maxf(_tuned(&"player/max_hp"), 1.0)


func _max_dash_charges() -> int:
	return maxi(roundi(_tuned(&"player/dash_charges")), 1)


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


# --- dash ---------------------------------------------------------------------

## Charges come back one at a time, each after player/dash_cooldown, and not during a dash.
func _tick_dash_charges(delta: float) -> void:
	var maximum := _max_dash_charges()
	if maximum != _dash_max_charges:
		# A new charge (implant) arrives full; a lost one is simply cut off.
		_dash_charges = clampi(_dash_charges + maxi(maximum - _dash_max_charges, 0), 0, maximum)
		_dash_max_charges = maximum
		dash_charges_changed.emit(_dash_charges, _dash_max_charges)
	if _dash_charges >= _dash_max_charges:
		_dash_recharge = 0.0
		return
	if _dashing:
		return
	_dash_recharge += delta
	if _dash_recharge >= _tuned(&"player/dash_cooldown") - 0.00001:
		_dash_recharge = 0.0
		_dash_charges += 1
		dash_charges_changed.emit(_dash_charges, _dash_max_charges)


func _can_start_dash() -> bool:
	if not control_enabled or _dash_charges <= 0:
		return false
	return _clock - _dash_pressed_at <= _tuned(&"player/dash_buffer")


func _start_dash(input_direction: Vector3) -> void:
	_dash_pressed_at = -INF  # one press fires one dash
	var duration := _tuned(&"player/dash_duration")
	if duration <= 0.0:
		return
	_dash_direction = _aim_direction
	if not input_direction.is_zero_approx():
		_dash_direction = input_direction.normalized()
	_dashing = true
	_dash_time_left = duration
	_dash_overtime = 0.0
	_dash_charges -= 1
	dash_charges_changed.emit(_dash_charges, _dash_max_charges)
	_dash_invulnerable = true
	_dash_invuln_ending = false
	_refresh_invulnerability()
	_dash_cuts = _tuned(&"dash/damage") > 0.0
	_dash_cut_done.clear()
	if _dash_cuts:
		# Off the body layers for the dash: the player passes through enemies and
		# enemies do not push against the player. The Hurtbox is a separate area.
		collision_layer = 0
		collision_mask = Layers.WORLD
		_cut_enemies()
	Events.player_dashed.emit()


func _dash_step(delta: float) -> void:
	var in_overtime := _dash_time_left <= 0.00001
	# The last tick is shortened, so the distance is dash_speed * dash_duration
	# at any physics rate.
	var step := delta if in_overtime else minf(_dash_time_left, delta)
	velocity = _dash_direction * _tuned(&"player/dash_speed") * (step / delta)
	move_and_slide()
	if in_overtime:
		_dash_overtime += delta
	else:
		_dash_time_left = maxf(_dash_time_left - step, 0.0)
	if _dash_cuts:
		_cut_enemies()
	if _dash_time_left > 0.00001:
		return
	# A cutting dash must not end inside an enemy: it runs a little longer to get clear.
	if _dash_cuts and _dash_overtime < DASH_OVERTIME_MAX and _overlaps_enemy_body():
		return
	_end_dash()


func _end_dash() -> void:
	_finish_dash_state()
	# Leave the dash at run speed: holding the direction keeps running without a hitch.
	velocity = _dash_direction * _tuned(&"player/speed")


## Everything a dash switched on is switched off here, however the dash ends.
func _finish_dash_state() -> void:
	_dashing = false
	_dash_time_left = 0.0
	_dash_overtime = 0.0
	_dash_cuts = false
	_dash_cut_done.clear()
	collision_layer = _body_layer
	collision_mask = _body_mask
	_dash_invuln_ending = _dash_invulnerable


## Damages every enemy Hurtbox the player overlaps right now, once per dash each.
func _cut_enemies() -> void:
	var damage := _tuned(&"dash/damage")
	if damage <= 0.0:
		return
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _hurt_shape.shape
	query.transform = _hurt_shape.global_transform
	query.collision_mask = Layers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var target := result["collider"] as Hurtbox
		if target == null or _dash_cut_done.has(target.get_instance_id()):
			continue
		var hit := HitInfo.make(damage, HitInfo.KIND_DASH, self, _dash_direction, 0.0)
		if target.take_hit(hit):
			_dash_cut_done[target.get_instance_id()] = true


func _overlaps_enemy_body() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _body_shape.shape
	query.transform = _body_shape.global_transform
	query.collision_mask = Layers.ENEMY_BODY
	query.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


# --- health and i-frames --------------------------------------------------------

## Follows player/max_hp. A higher maximum heals by the gain, a lower one cuts hp.
func _apply_max_hp() -> void:
	health.set_max_hp(_max_hp(), true)


func _tick_hurt_invulnerability(delta: float) -> void:
	_hurt_flash_left = maxf(_hurt_flash_left - delta, 0.0)
	if _hurt_invuln_left > 0.0:
		_hurt_invuln_left = maxf(_hurt_invuln_left - delta, 0.0)
		if _hurt_invuln_left <= 0.0:
			_refresh_invulnerability()
	if _granted_invuln_left > 0.0:
		_granted_invuln_left = maxf(_granted_invuln_left - delta, 0.0)
		if _granted_invuln_left <= 0.0:
			_refresh_invulnerability()


func _refresh_invulnerability() -> void:
	health.invulnerable = _dash_invulnerable or _hurt_invuln_left > 0.0 or _granted_invuln_left > 0.0


## The body is never hidden: the hurt i-frames blink between the normal and a dim look.
func _update_hurt_visual() -> void:
	var material: Material = null
	if _hurt_flash_left > 0.0:
		material = _flash_material
	elif not health.is_dead() and maxf(_hurt_invuln_left, _granted_invuln_left) > 0.0:
		if int(maxf(_hurt_invuln_left, _granted_invuln_left) * HURT_BLINK_HZ * 2.0) % 2 == 1:
			material = _dim_material
	_body.material_override = material


## Implant "grounding": pushes every enemy around the player away. No damage.
func _shockwave() -> void:
	var radius := _tuned(&"player/shockwave_radius")
	var force := _tuned(&"player/shockwave_knockback")
	var origin := _flat(global_position)
	for node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var enemy := node as Node3D
		if enemy == null or not enemy.has_method(&"apply_knockback"):
			continue
		var offset := _flat(enemy.global_position) - origin
		if offset.length() > radius:
			continue
		var direction := offset.normalized() if offset.length() > 0.01 else _aim_direction
		enemy.call(&"apply_knockback", direction * force)


# --- aim --------------------------------------------------------------------------

func _update_aim() -> void:
	if control_enabled and has_aim_override():
		_aim_direction = _aim_override
		_aim_point = _flat(global_position) + _aim_direction * AIM_OVERRIDE_REACH
		_has_aim_point = true
	elif control_enabled:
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


# --- signals ----------------------------------------------------------------------

func _on_damaged(hit: HitInfo) -> void:
	_hurt_invuln_left = maxf(_tuned(&"player/hurt_invuln"), 0.0)
	_hurt_flash_left = HURT_FLASH_SEC
	_refresh_invulnerability()
	Events.player_hit.emit(hit)
	if hit.knockback > 0.0 and not hit.direction.is_zero_approx():
		apply_knockback(hit.direction * hit.knockback)
	if _tuned(&"player/hurt_shockwave") > 0.0:
		_shockwave()


func _on_died(hit: HitInfo) -> void:
	control_enabled = false
	Events.player_died.emit(hit)


func _on_tuning_changed(key: StringName, _value: float) -> void:
	if key == &"player/max_hp":
		_apply_max_hp()


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, FLOOR_Y, vector.z)
