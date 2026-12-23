## The hero's aim (§9, §8е): the mouse's floor point or the stick (by the device touched last), an override over
## both, and the aim put on the nodes that turn with it. Player holds it; it sees him as a Hero (engineering
## §14, П1). No class_name.
extends RefCounted

## The cursor closer than this to the hero keeps the previous aim direction.
const MIN_AIM_DISTANCE := 0.05
## How far ahead the aim point sits when the aim comes from an override or the stick.
const OVERRIDE_REACH := 5.0
## The right stick aims from this deflection on.
const STICK_MIN := 0.3

var _body: Hero
## The nodes that turn with the aim (his weapon's mount, his aim's pivot): turns_with().
var _turned: Array[Node3D] = []
var _aim_direction: Vector3 = Vector3.FORWARD
var _aim_point: Vector3 = Vector3.ZERO
var _has_aim_point: bool = false
## Non-zero: the aim comes from here instead of the mouse (bots).
var _aim_override: Vector3 = Vector3.ZERO
## The gamepad was touched last: the aim follows the sticks, not the mouse.
var _gamepad: bool = false


func _init(body: Hero) -> void:
	_body = body


## The nodes the aim turns from now on (their basis looks along it).
func turns_with(nodes: Array[Node3D]) -> void:
	_turned = nodes


## Flat, normalized direction from the hero to the cursor. Never zero.
func get_aim_direction() -> Vector3:
	return _aim_direction


## Cursor position projected onto the floor. Before the first camera ray it is one metre ahead.
func get_aim_point() -> Vector3:
	if _has_aim_point:
		return _aim_point
	return Flat.of(_body.global_position) + _aim_direction


## Aims along `along` (flattened, normalized) and ignores the mouse until clear_aim_override(). A zero
## direction clears the override. False when it was cleared (the aim not taken anew).
func set_aim_override(along: Vector3) -> bool:
	var flat := Flat.of(along)
	if flat.length() < 0.001:
		clear_aim_override()
		return false
	_aim_override = flat.normalized()
	return true


func clear_aim_override() -> void:
	_aim_override = Vector3.ZERO


func has_aim_override() -> bool:
	return not _aim_override.is_zero_approx()


## True while the gamepad aims (it was touched last); false while the mouse does.
func is_gamepad() -> bool:
	return _gamepad


## Which device aims: the last one touched.
func read_device(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_gamepad = false
	elif event is InputEventJoypadButton:
		_gamepad = true
	elif event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		if absf(motion.axis_value) >= STICK_MIN:
			_gamepad = true


## The aim now: nothing while `in_control` is off, else the override, the gamepad or the mouse's ray cut at
## the height `plane_y` (`player/aim_plane_height`); then put on the nodes.
func update(in_control: bool, plane_y: float) -> void:
	if not in_control:
		pass
	elif has_aim_override():
		_aim_direction = _aim_override
		_aim_point = Flat.of(_body.global_position) + _aim_direction * OVERRIDE_REACH
		_has_aim_point = true
	elif not _aim_by_gamepad():
		var viewport := _body.get_viewport()
		var camera: Camera3D = viewport.get_camera_3d() if viewport != null else null
		if camera != null:
			var mouse := viewport.get_mouse_position()
			var at := ray_to_floor(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse), plane_y)
			if at.is_finite():
				_aim_point = Flat.of(at)
				_has_aim_point = true
				var to_point := Flat.of(at - _body.global_position)
				if to_point.length() >= MIN_AIM_DISTANCE:
					_aim_direction = to_point.normalized()
	apply()


## Where a ray meets the horizontal plane y = floor_y. Returns Vector3.INF (check with
## is_finite()) when the ray is parallel to the plane or points away from it.
static func ray_to_floor(origin: Vector3, direction_of: Vector3, floor_y: float = 0.0) -> Vector3:
	if absf(direction_of.y) < 0.00001:
		return Vector3.INF
	var distance := (floor_y - origin.y) / direction_of.y
	if distance < 0.0:
		return Vector3.INF
	var at := origin + direction_of * distance
	at.y = floor_y
	return at


## Gamepad aim (rules, section 9): the right stick when it is deflected, otherwise
## the direction of movement. False: the mouse aims.
func _aim_by_gamepad() -> bool:
	var stick := Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
	if stick.length() >= STICK_MIN:
		# Only the stick is bound to these actions: it has been touched.
		_gamepad = true
	if not _gamepad:
		return false
	var wanted := Vector3(stick.x, 0.0, stick.y)
	if stick.length() < STICK_MIN:
		var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		wanted = Vector3(move.x, 0.0, move.y)
	if wanted.length() >= STICK_MIN:
		_aim_direction = wanted.normalized()
	_aim_point = Flat.of(_body.global_position) + _aim_direction * OVERRIDE_REACH
	_has_aim_point = true
	return true


## The aim put on the nodes that turn with it.
func apply() -> void:
	var aim_basis := Basis.looking_at(_aim_direction, Vector3.UP)
	for node in _turned:
		node.global_basis = aim_basis
