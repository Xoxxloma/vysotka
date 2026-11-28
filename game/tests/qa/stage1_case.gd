## Base of the stage 1 acceptance tests (QA). Runs the real res://playground.tscn (the grey room) and
## drives it the way a person does: key and mouse events bound to the named
## actions, and a mouse position projected from a point on the floor.
##
## Arranging a situation (teleporting an actor, emptying the magazine by firing)
## may touch nodes directly; the rule under test is always triggered by input.
extends TestCase

const MAIN_SCENE := "res://playground.tscn"
const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down",
	&"dash", &"melee", &"shoot", &"restart", &"pause", &"debug_toggle",
]
## How close get_aim_point() must come to the requested floor point, metres.
## Tight on purpose: the camera leads toward the cursor, so the aim point keeps
## drifting under a still mouse until the camera has come to rest.
const AIM_TOLERANCE := 0.002
const AIM_MAX_TICKS := 240
## The camera counts as resting when it moves less than this per tick, metres.
const CAMERA_REST := 0.0005
const BODY_RADIUS := 0.4
## Slack for a body resting against a wall (collision safe margin), metres.
const WALL_SLACK := 0.05
## Headless starts with a 64x64 window; the game is designed for this one.
const WINDOW_SIZE := Vector2i(1600, 900)

var main: Node
var player: Player
var loadout: Loadout
var gun: Gun
var melee: MeleeWeapon
var hud: DebugHud
var arena: Arena
## Sorted west to east: [0] x = -4, [1] x = 0, [2] x = 4 in the default room.
var dummies: Array[Dummy] = []

var _held: Dictionary[StringName, bool] = {}
var _listeners: Array[Array] = []
var _window_size_before: Vector2i = Vector2i.ZERO


# --- lifecycle ---------------------------------------------------------------

## Loads the main scene as the current scene and waits until it has settled.
func start_game() -> bool:
	# Two game scenes at once would share the input, the player group and the Events.
	if tree.current_scene != null:
		await stop_game()
	if _window_size_before == Vector2i.ZERO:
		_window_size_before = tree.root.size
	tree.root.size = WINDOW_SIZE
	_reset_input()
	Tuning.clear_modifiers()
	Tuning.reset_all()
	prepare()
	var packed := load(scene_path()) as PackedScene
	if packed == null:
		failures.append("cannot load %s" % scene_path())
		return false
	var scene := packed.instantiate()
	tree.root.add_child(scene)
	tree.current_scene = scene
	await physics_frames(3)
	return bind()


## Called after Tuning is back to its defaults and before the scene is loaded:
## the place to tune what the scene reads in its first tick. Other bases override it.
func prepare() -> void:
	pass


## The scene these tests run. Other bases override it.
func scene_path() -> String:
	return MAIN_SCENE


## Removes the scene before the test ends (to look at what it left behind).
func stop_game() -> void:
	_reset_input()
	if is_instance_valid(tree.current_scene):
		var scene := tree.current_scene
		tree.current_scene = null
		scene.queue_free()
	main = null
	await frames(3)


## Re-reads the nodes of the current scene (call again after a restart).
func bind() -> bool:
	main = tree.current_scene
	dummies.clear()
	if main == null:
		failures.append("there is no current scene")
		return false
	player = tree.get_first_node_in_group(&"player") as Player
	hud = _first_child_of_type(main, "DebugHud") as DebugHud
	arena = _first_child_of_type(main, "Arena") as Arena
	loadout = null
	if player != null:
		loadout = _first_child_of_type(player.weapon_mount, "Loadout") as Loadout
	if player == null or hud == null or arena == null or loadout == null:
		failures.append("main scene is missing player, HUD, arena or loadout")
		return false
	gun = loadout.gun
	melee = loadout.melee
	for node in tree.get_nodes_in_group(&"enemies"):
		if node is Dummy and not node.is_queued_for_deletion():
			dummies.append(node)
	dummies.sort_custom(func(a: Dummy, b: Dummy) -> bool: return a.global_position.x < b.global_position.x)
	return true


func cleanup() -> void:
	_reset_input()
	for listener in _listeners:
		var sig: Signal = listener[0]
		var callable: Callable = listener[1]
		if sig.get_object() != null and sig.is_connected(callable):
			sig.disconnect(callable)
	_listeners.clear()
	if tree != null and is_instance_valid(tree.current_scene):
		var scene := tree.current_scene
		tree.current_scene = null
		scene.queue_free()
	# Implants taken in a run stay in Tuning until the next run starts: not past this test.
	Tuning.clear_modifiers()
	Tuning.reset_all()
	if tree != null and _window_size_before != Vector2i.ZERO:
		tree.root.size = _window_size_before
		_window_size_before = Vector2i.ZERO
	main = null
	player = null
	loadout = null
	gun = null
	melee = null
	hud = null
	arena = null
	dummies.clear()
	super.cleanup()


# --- input -------------------------------------------------------------------

## Presses the key or mouse button bound to `action` in project.godot.
func press(action: StringName) -> void:
	_send(action, true)
	_held[action] = true


func release(action: StringName) -> void:
	if _held.get(action, false):
		_send(action, false)
	_held.erase(action)


## A short press: held for `ticks` physics ticks, then released.
func tap(action: StringName, ticks: int = 2) -> void:
	press(action)
	await physics_frames(ticks)
	release(action)


func release_all() -> void:
	for action: StringName in _held.keys():
		release(action)


## `screen` is in viewport coordinates, the ones Camera3D.unproject_position() returns.
func move_mouse(screen: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = tree.root.get_final_transform() * screen
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()


func mouse_position() -> Vector2:
	return tree.root.get_mouse_position()


## Moves the cursor over a point on the floor and waits until the player really
## aims there and the camera has come to rest. The camera leads toward the
## cursor, so under a still mouse the aim point keeps sliding until it settles.
func aim_at(world: Vector3) -> bool:
	var target := Vector3(world.x, 0.0, world.z)
	var camera := tree.root.get_camera_3d()
	if camera == null:
		failures.append("no current camera")
		return false
	var steady := 0
	var camera_was := camera.global_position
	for i in AIM_MAX_TICKS:
		move_mouse(camera.unproject_position(target))
		await physics_frames(1)
		var camera_moved := camera.global_position.distance_to(camera_was)
		camera_was = camera.global_position
		if player.get_aim_point().distance_to(target) <= AIM_TOLERANCE and camera_moved <= CAMERA_REST:
			steady += 1
			if steady >= 3:
				return true
		else:
			steady = 0
	failures.append("could not aim at %s (aim point %s)" % [target, player.get_aim_point()])
	return false


# --- arranging ---------------------------------------------------------------

## Puts the player on a floor point with no velocity and cuts the camera there.
func place_player(x: float, z: float) -> void:
	player.global_position = Vector3(x, 0.0, z)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	var rig := _first_child_of_type(main, "CameraRig") as CameraRig
	if rig != null:
		rig.snap_to_target()
	await physics_frames(2)


## Fires at the south wall (away from every dummy) until `rounds` are left.
func burn_ammo_down_to(rounds: int) -> bool:
	var south := Vector3(player.global_position.x, 0.0, arena.get_bounds().end.y)
	if not await aim_at(south):
		return false
	for i in 40:
		if gun.ammo <= rounds:
			break
		await tap(&"shoot")
		await physics_frames(ticks_for(tuned(&"gun/cooldown")) + 1)
	if gun.ammo != rounds:
		failures.append("could not bring ammo down to %d, it is %d" % [rounds, gun.ammo])
		return false
	return true


# --- reading -----------------------------------------------------------------

## Connects for the length of one test. Use it for every signal: the autoloads
## (Events, Tuning) outlive the test, and a forgotten lambda would keep firing.
func listen(sig: Signal, callable: Callable) -> void:
	sig.connect(callable)
	_listeners.append([sig, callable])


## A Tuning value the game has already registered. Never registers a default itself.
func tuned(key: StringName) -> float:
	if not Tuning.has_key(key):
		failures.append("Tuning key `%s` was never read by the game" % key)
		return 0.0
	return Tuning.f(key, 0.0)


func ticks_for(duration: float) -> int:
	return ceili(duration * Engine.physics_ticks_per_second - 0.0001)


func flat(position: Vector3) -> Vector2:
	return Vector2(position.x, position.z)


## True while the body centre is inside the room, a body radius away from the walls.
func is_inside_room(position: Vector3) -> bool:
	return arena.get_bounds().grow(-(BODY_RADIUS - WALL_SLACK)).has_point(flat(position))


func player_hit(amount: float = 1.0) -> bool:
	return player.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_CONTACT))


# --- internals ---------------------------------------------------------------

func _send(action: StringName, pressed: bool) -> void:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		failures.append("action `%s` has no event bound in project.godot" % action)
		return
	var event := events[0].duplicate() as InputEvent
	if event is InputEventKey:
		var key: InputEventKey = event
		key.pressed = pressed
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		button.pressed = pressed
		button.position = tree.root.get_final_transform() * mouse_position()
		button.global_position = button.position
	else:
		failures.append("action `%s` is bound to an unsupported event" % action)
		return
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _reset_input() -> void:
	for action: StringName in _held.keys():
		_send(action, false)
	_held.clear()
	for action in ACTIONS:
		Input.action_release(action)
	move_mouse(Vector2.ZERO)


func _first_child_of_type(parent: Node, type_name: String) -> Node:
	for child in parent.get_children():
		var script := child.get_script() as Script
		if script != null and script.get_global_name() == type_name:
			return child
	return null
