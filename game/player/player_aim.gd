## The hero's aim (rules §9, §8е; task 46 T4 - out of player.gd): the mouse's point on the
## floor or the stick's way (the gamepad by the last input), a test's or a scene's
## override over both, and the aim's way put on the nodes that turn with it. Player
## holds it (_aim). No class_name: preload("res://player/player_aim.gd").
extends RefCounted

var p: Player
var _aim_direction: Vector3 = Vector3.FORWARD
var _aim_point: Vector3 = Vector3.ZERO
var _has_aim_point: bool = false
## Non-zero: the aim comes from here instead of the mouse (bots).
var _aim_override: Vector3 = Vector3.ZERO


func _init(host: Player) -> void:
	p = host


## Flat, normalized direction from the player to the cursor. Never zero.
func get_aim_direction() -> Vector3:
	return _aim_direction


## Cursor position projected onto the floor. The cursor ray is cut at the height
## `player/aim_plane_height`. Before the first camera ray it is one metre ahead.
func get_aim_point() -> Vector3:
	if _has_aim_point:
		return _aim_point
	return Player._flat(p.global_position) + _aim_direction


## Aims along `direction` (flattened, normalized) and ignores the mouse until
## clear_aim_override(). A zero direction clears the override.
func set_aim_override(direction: Vector3) -> void:
	var flat := Player._flat(direction)
	if flat.length() < 0.001:
		clear_aim_override()
		return
	_aim_override = flat.normalized()
	_update_aim()


func clear_aim_override() -> void:
	_aim_override = Vector3.ZERO


func has_aim_override() -> bool:
	return not _aim_override.is_zero_approx()


func _update_aim() -> void:
	if not p._in_control():
		pass
	elif has_aim_override():
		_aim_direction = _aim_override
		_aim_point = Player._flat(p.global_position) + _aim_direction * Player.AIM_OVERRIDE_REACH
		_has_aim_point = true
	elif not _aim_by_gamepad():
		var viewport := p.get_viewport()
		var camera: Camera3D = viewport.get_camera_3d() if viewport != null else null
		if camera != null:
			var mouse := viewport.get_mouse_position()
			var point := Player.ray_to_floor(
				camera.project_ray_origin(mouse),
				camera.project_ray_normal(mouse),
				Player.FLOOR_Y + p._tuned(&"player/aim_plane_height")
			)
			if point.is_finite():
				_aim_point = Player._flat(point)
				_has_aim_point = true
				var to_point := Player._flat(point - p.global_position)
				if to_point.length() >= Player.MIN_AIM_DISTANCE:
					_aim_direction = to_point.normalized()
	_apply_aim_to_nodes()


## Gamepad aim (rules, section 9): the right stick when it is deflected, otherwise
## the direction of movement. False: the mouse aims.
func _aim_by_gamepad() -> bool:
	var stick := Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
	if stick.length() >= Player.AIM_STICK_MIN:
		# Only the stick is bound to these actions: it has been touched.
		p._gamepad = true
	if not p._gamepad:
		return false
	var wanted := Vector3(stick.x, 0.0, stick.y)
	if stick.length() < Player.AIM_STICK_MIN:
		var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		wanted = Vector3(move.x, 0.0, move.y)
	if wanted.length() >= Player.AIM_STICK_MIN:
		_aim_direction = wanted.normalized()
	_aim_point = Player._flat(p.global_position) + _aim_direction * Player.AIM_OVERRIDE_REACH
	_has_aim_point = true
	return true


func _apply_aim_to_nodes() -> void:
	var aim_basis := Basis.looking_at(_aim_direction, Vector3.UP)
	p.weapon_mount.global_basis = aim_basis
	p._aim_pivot.global_basis = aim_basis
