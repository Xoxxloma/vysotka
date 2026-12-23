## Fixed tilted follow camera: the rig sits on the floor where the camera looks, follows exponentially
## with a lead toward the aim point, and adds trauma shake last. Its physics interpolation is off in the
## scene: it reads the target's interpolated transform and must not be smoothed twice.
class_name CameraRig
extends Node3D

const CAMERA_VIEW := preload("res://core/camera_view.gd")
## The one place where the defaults of the camera's Tuning keys live (the lens' pitch and distance: CAMERA_VIEW's,
## the rooms read them too).
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	&"camera/follow_sharpness": 10.0,
	&"camera/aim_lead": 1.0,
	&"camera/aim_lead_range": 8.0,
	&"camera/distance": CAMERA_VIEW.DISTANCE,
	## §8з: in the basement the camera comes this share nearer, so the small room fills the frame.
	&"camera/basement_distance": 0.7,
	&"camera/pitch_deg": CAMERA_VIEW.PITCH_DEG,
	&"camera/fov": 38.0,
	&"camera/shake_decay": 1.6,
	&"camera/shake_frequency": 18.0,
	&"camera/shake_max_offset": 0.35,
	&"camera/shake_max_roll_deg": 1.2,
}

@export var target: Node3D
## True in the basement (rules §8з): the camera `camera/basement_distance` nearer.
var close: bool = false
## §8яп.2: the room's own share of the distance (EventRoom.camera_share).
var near: float = 1.0
## §8яяа.7: straight down - the room's info says so (`camera_top`: the Night shift's room), each room anew.
var top: bool = false

var _focus: Vector3 = Vector3.ZERO
var _bounds: Rect2 = Rect2()
var _has_bounds: bool = false
var _trauma: float = 0.0
var _shake_time: float = 0.0
var _shake_roll: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()
var _last_real_usec: int = 0

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	Events.camera_shake_requested.connect(add_trauma)
	Events.tier_room_started.connect(_on_room_started)
	_last_real_usec = Time.get_ticks_usec()
	snap_to_target()


func _process(delta: float) -> void:
	# Shake decays in unscaled time so it keeps settling during hit-stop.
	var now := Time.get_ticks_usec()
	var real_delta := clampf(float(now - _last_real_usec) / 1_000_000.0, 0.0, 0.1)
	_last_real_usec = now
	if Engine.time_scale > 0.001:
		real_delta = delta / Engine.time_scale  # exact, also in fixed-fps runs
	advance(delta, real_delta)


## One camera step. `real_delta` drives the shake; it defaults to `delta`.
func advance(delta: float, real_delta: float = -1.0) -> void:
	if real_delta < 0.0:
		real_delta = delta
	if _has_target():
		var desired := _clamp_to_bounds(_desired_focus(_target_position(true)))
		var weight := 1.0 - exp(-_tuned(&"camera/follow_sharpness") * delta)
		_focus = _focus.lerp(desired, weight)
	_focus = _clamp_to_bounds(_focus)
	global_position = _focus
	_update_shake(real_delta)
	_apply_lens()


## Confines the rig centre to `rect` on the floor: rect.position is (min x, min z).
func set_bounds(rect: Rect2) -> void:
	_bounds = rect.abs()
	_has_bounds = true
	_focus = _clamp_to_bounds(_focus)


func clear_bounds() -> void:
	_has_bounds = false


## Hard cut to the target with no smoothing (spawn, restart, teleport). Uses the
## target's real position, not the interpolated one, which still trails after a teleport.
func snap_to_target() -> void:
	if _has_target():
		_focus = _clamp_to_bounds(_desired_focus(_target_position(false)))
	global_position = _focus
	_apply_lens()


## The smoothed point on the floor the camera looks at.
func get_focus() -> Vector3:
	return _focus


## Hits add trauma, capped at 1; shake strength is trauma squared.
## A room of the run begins: straight down in a room whose info has `camera_top` (§8яяа.7), tilted in any other.
func _on_room_started(info: Dictionary) -> void:
	top = info.get("camera_top", false) as bool


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func get_trauma() -> float:
	return _trauma


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_DEFAULTS[key])


func _has_target() -> bool:
	return is_instance_valid(target) and target.is_inside_tree()


func _target_position(interpolated: bool) -> Vector3:
	if interpolated:
		return target.get_global_transform_interpolated().origin
	return target.global_position


func _desired_focus(target_position: Vector3) -> Vector3:
	var desired := Vector3(target_position.x, 0.0, target_position.z)
	if target is Hero:
		var aim_point := (target as Hero).get_aim_point()
		var to_aim := Vector3(aim_point.x - desired.x, 0.0, aim_point.z - desired.z)
		# Full lead only when the cursor is far away, so it does not swing near the player.
		var lead_range := maxf(_tuned(&"camera/aim_lead_range"), 0.01)
		desired += to_aim.limit_length(lead_range) / lead_range * _tuned(&"camera/aim_lead")
	return desired


func _clamp_to_bounds(point: Vector3) -> Vector3:
	if not _has_bounds:
		return point
	return Vector3(
		clampf(point.x, _bounds.position.x, _bounds.end.x),
		point.y,
		clampf(point.z, _bounds.position.y, _bounds.end.y)
	)


func _update_shake(real_delta: float) -> void:
	if _trauma <= 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		_shake_roll = 0.0
		return
	_trauma = maxf(_trauma - _tuned(&"camera/shake_decay") * real_delta, 0.0)
	_shake_time += real_delta * _tuned(&"camera/shake_frequency")
	var shake := _trauma * _trauma
	var max_offset := _tuned(&"camera/shake_max_offset")
	camera.h_offset = _noise.get_noise_2d(_shake_time, 0.0) * shake * max_offset
	camera.v_offset = _noise.get_noise_2d(_shake_time, 100.0) * shake * max_offset
	_shake_roll = (
		deg_to_rad(_tuned(&"camera/shake_max_roll_deg"))
		* shake
		* _noise.get_noise_2d(_shake_time, 200.0)
	)


func _apply_lens() -> void:
	var pitch := deg_to_rad(90.0 if top else clampf(_tuned(&"camera/pitch_deg"), 10.0, 89.0))
	var distance := maxf(_tuned(&"camera/distance"), 1.0)
	if close:
		distance *= clampf(_tuned(&"camera/basement_distance"), 0.2, 1.0)
	distance *= clampf(near, 0.2, 1.0)
	camera.fov = clampf(_tuned(&"camera/fov"), 5.0, 120.0)
	camera.position = Vector3(0.0, sin(pitch), cos(pitch)) * distance
	camera.rotation = Vector3(-pitch, 0.0, _shake_roll)
