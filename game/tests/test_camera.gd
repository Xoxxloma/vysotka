extends TestCase

const RIG_SCENE := preload("res://camera/camera_rig.tscn")
const DT := 1.0 / 60.0


class AimingTarget:
	extends Node3D

	var aim_point: Vector3 = Vector3.ZERO

	func get_aim_point() -> Vector3:
		return aim_point


func _spawn_target(at: Vector3 = Vector3.ZERO) -> Node3D:
	var target := Node3D.new()
	add_node(target)
	target.global_position = at
	return target


func _spawn_rig(target: Node3D) -> CameraRig:
	var rig := RIG_SCENE.instantiate() as CameraRig
	rig.target = target
	add_node(rig)
	return rig


func _advance(rig: CameraRig, duration: float, dt: float = DT) -> void:
	for i in roundi(duration / dt):
		rig.advance(dt)


func test_starts_on_the_target() -> bool:
	var rig := _spawn_rig(_spawn_target(Vector3(4.0, 0.0, -3.0)))
	check(rig.get_focus().is_equal_approx(Vector3(4.0, 0.0, -3.0)), "no slide-in on spawn")
	check(rig.global_position.is_equal_approx(rig.get_focus()), "the rig sits on its focus")
	return true


func test_camera_looks_at_the_focus_from_the_tuned_angle() -> bool:
	var rig := _spawn_rig(_spawn_target(Vector3(2.0, 0.0, 1.0)))
	var camera := rig.camera
	var forward := -camera.global_basis.z
	var distance: float = Tuning.f(&"camera/distance", 0.0)
	var pitch: float = Tuning.f(&"camera/pitch_deg", 0.0)
	check(distance > 1.0, "camera/distance is registered")
	var looked_at := camera.global_position + forward * distance
	check(looked_at.distance_to(rig.get_focus()) < 0.001, "the camera axis passes through the focus")
	check_near(rad_to_deg(asin(-forward.y)), pitch, "tilt below the horizon", 0.01)
	check_near(forward.x, 0.0, "no yaw")
	check_near(camera.fov, Tuning.f(&"camera/fov", 0.0), "fov comes from Tuning")
	check(camera.current, "the rig camera is the current one")
	return true


func test_follow_is_smooth_and_converges() -> bool:
	var target := _spawn_target()
	var rig := _spawn_rig(target)
	target.global_position = Vector3(6.0, 0.0, -4.0)
	rig.advance(DT)
	var after_one := rig.get_focus()
	check(after_one.x > 0.0 and after_one.x < 6.0, "the first step moves part of the way")
	_advance(rig, 3.0)
	check(rig.get_focus().distance_to(Vector3(6.0, 0.0, -4.0)) < 0.001, "converges on the target")
	check_near(rig.get_focus().y, 0.0, "the focus stays on the floor")
	return true


func test_follow_does_not_depend_on_frame_rate() -> bool:
	var lags: Array[float] = []
	for dt: float in [1.0 / 30.0, 1.0 / 144.0]:
		var target := _spawn_target()
		var rig := _spawn_rig(target)
		for i in roundi(2.0 / dt):
			target.global_position.x += 5.0 * dt
			rig.advance(dt)
		lags.append(target.global_position.x - rig.get_focus().x)
	check(lags[0] > 0.2 and lags[1] > 0.2, "the camera trails a moving target")
	var ratio := lags[0] / lags[1]
	# A per-frame lerp with a constant weight gives a ratio near 5 here.
	check(ratio > 0.8 and ratio < 1.25, "trailing distance at 30 and 144 fps differs by %s" % ratio)
	return true


func test_bounds_limit_the_rig_centre() -> bool:
	var target := _spawn_target()
	var rig := _spawn_rig(target)
	rig.set_bounds(Rect2(-2.0, -1.0, 4.0, 2.0))
	target.global_position = Vector3(10.0, 0.0, 10.0)
	var escaped := false
	for i in 180:
		rig.advance(DT)
		var focus := rig.get_focus()
		escaped = escaped or focus.x > 2.0001 or focus.z > 1.0001
	check(not escaped, "the focus never leaves the bounds")
	check(rig.get_focus().is_equal_approx(Vector3(2.0, 0.0, 1.0)), "rests on the nearest corner")
	target.global_position = Vector3(-10.0, 0.0, -10.0)
	_advance(rig, 3.0)
	check(rig.get_focus().is_equal_approx(Vector3(-2.0, 0.0, -1.0)), "min corner is respected too")
	rig.clear_bounds()
	_advance(rig, 3.0)
	check(rig.get_focus().distance_to(Vector3(-10.0, 0.0, -10.0)) < 0.001, "clear_bounds frees it")
	return true


func test_leads_toward_the_aim_point() -> bool:
	var target := AimingTarget.new()
	add_node(target)
	var rig := _spawn_rig(target)
	var lead: float = Tuning.f(&"camera/aim_lead", 0.0)
	var lead_range: float = Tuning.f(&"camera/aim_lead_range", 0.0)
	check(lead > 0.0 and lead_range > 0.0, "lead keys are registered")
	target.aim_point = Vector3(lead_range * 3.0, 0.0, 0.0)
	_advance(rig, 3.0)
	check_near(rig.get_focus().x, lead, "a far cursor gives the full lead")
	target.aim_point = Vector3(lead_range * 0.5, 0.0, 0.0)
	_advance(rig, 3.0)
	check_near(rig.get_focus().x, lead * 0.5, "a near cursor gives a proportional lead")
	check_near(rig.get_focus().z, 0.0, "lead is along the aim only")
	return true


func test_shake_adds_up_and_decays_to_rest() -> bool:
	var rig := _spawn_rig(_spawn_target())
	Events.camera_shake_requested.emit(0.6)
	check_near(rig.get_trauma(), 0.6, "the rig listens to camera_shake_requested")
	Events.camera_shake_requested.emit(0.8)
	check_near(rig.get_trauma(), 1.0, "trauma adds up and is capped at 1")
	var focus_before := rig.get_focus()
	var moved := false
	for i in 10:
		rig.advance(DT)
		moved = moved or absf(rig.camera.h_offset) > 0.001 or absf(rig.camera.v_offset) > 0.001
	check(moved, "shake offsets the camera")
	check(rig.get_focus().is_equal_approx(focus_before), "shake does not move the follow point")
	_advance(rig, 3.0)
	check_near(rig.get_trauma(), 0.0, "trauma decays to zero")
	check_near(rig.camera.h_offset, 0.0, "horizontal offset returns to rest")
	check_near(rig.camera.v_offset, 0.0, "vertical offset returns to rest")
	check_near(rig.camera.rotation.z, 0.0, "roll returns to rest")
	return true


func test_tuning_keys_are_registered_on_ready() -> bool:
	_spawn_rig(_spawn_target())
	for key: StringName in CameraRig.TUNING_DEFAULTS:
		check(Tuning.has_key(key), "`%s` is registered in _ready" % key)
	return true


func test_rig_is_not_physics_interpolated() -> bool:
	var rig := _spawn_rig(_spawn_target())
	check_eq(rig.physics_interpolation_mode, Node.PHYSICS_INTERPOLATION_MODE_OFF, "the rig moves in _process, interpolation is off")
	check(not rig.camera.is_physics_interpolated(), "the camera inherits it")
	return true


func test_snap_follows_a_teleported_target() -> bool:
	var target := _spawn_target()
	var rig := _spawn_rig(target)
	await physics_frames(2)
	target.global_position = Vector3(9.0, 0.0, -5.0)
	target.reset_physics_interpolation()
	rig.snap_to_target()
	check(rig.get_focus().is_equal_approx(Vector3(9.0, 0.0, -5.0)), "snap lands on the new position at once")
	rig.advance(DT)
	check(rig.get_focus().distance_to(Vector3(9.0, 0.0, -5.0)) < 0.001, "and the next step does not slide back")
	return true
