## Acceptance, rules section 9: the table of controls. Every key, mouse button,
## gamepad button and stick of the table is sent as the device's own event
## (InputEventKey, InputEventMouseButton, InputEventJoypadButton,
## InputEventJoypadMotion), never as an action, and the game must do what the
## table says. The aim follows the mouse, or on the gamepad the right stick when
## it is deflected and the movement otherwise.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const KEYS := &"keyboard"
const PAD := &"gamepad"
## The table of section 9: action -> the event of each device.
## ["key", Key] · ["mouse", MouseButton] · ["button", JoyButton] · ["axis", JoyAxis, value].
const TABLE: Dictionary[StringName, Dictionary] = {
	&"move_up": {KEYS: ["key", KEY_W], PAD: ["axis", JOY_AXIS_LEFT_Y, -1.0]},
	&"move_left": {KEYS: ["key", KEY_A], PAD: ["axis", JOY_AXIS_LEFT_X, -1.0]},
	&"move_down": {KEYS: ["key", KEY_S], PAD: ["axis", JOY_AXIS_LEFT_Y, 1.0]},
	&"move_right": {KEYS: ["key", KEY_D], PAD: ["axis", JOY_AXIS_LEFT_X, 1.0]},
	&"punch": {KEYS: ["mouse", MOUSE_BUTTON_LEFT], PAD: ["button", JOY_BUTTON_X]},
	&"grab": {KEYS: ["mouse", MOUSE_BUTTON_RIGHT], PAD: ["axis", JOY_AXIS_TRIGGER_RIGHT, 1.0]},
	&"dash": {KEYS: ["key", KEY_SPACE], PAD: ["button", JOY_BUTTON_A]},
	&"drum_fire": {KEYS: ["key", KEY_F], PAD: ["button", JOY_BUTTON_RIGHT_SHOULDER]},
	&"interact": {KEYS: ["key", KEY_E], PAD: ["button", JOY_BUTTON_Y]},
	&"drum_click": {KEYS: ["key", KEY_Q], PAD: ["button", JOY_BUTTON_LEFT_SHOULDER]},
	&"drum_spin": {KEYS: ["key", KEY_R], PAD: ["axis", JOY_AXIS_TRIGGER_LEFT, 1.0]},
	&"pause": {KEYS: ["key", KEY_ESCAPE], PAD: ["button", JOY_BUTTON_START]},
}
## What the table calls the keys, for the messages.
const NAMES: Dictionary[StringName, Dictionary] = {
	&"move_up": {KEYS: "W", PAD: "left stick up"}, &"move_left": {KEYS: "A", PAD: "left stick left"},
	&"move_down": {KEYS: "S", PAD: "left stick down"}, &"move_right": {KEYS: "D", PAD: "left stick right"},
	&"punch": {KEYS: "LMB", PAD: "X"}, &"grab": {KEYS: "RMB", PAD: "RT"}, &"dash": {KEYS: "Space", PAD: "A"},
	&"drum_fire": {KEYS: "F", PAD: "RB"}, &"interact": {KEYS: "E", PAD: "Y"},
	&"drum_click": {KEYS: "Q", PAD: "LB"}, &"drum_spin": {KEYS: "R", PAD: "LT"}, &"pause": {KEYS: "Esc", PAD: "Start"},
}

var grab: Grab


# --- the events of the devices -----------------------------------------------------

func _event(spec: Array, pressed: bool) -> InputEvent:
	match spec[0]:
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = spec[1]
			key.keycode = spec[1]
			key.pressed = pressed
			return key
		"mouse":
			var button := InputEventMouseButton.new()
			button.button_index = spec[1]
			button.pressed = pressed
			var centre := Vector2(tree.root.size) * 0.5
			button.position = centre
			button.global_position = centre
			return button
		"button":
			var pad := InputEventJoypadButton.new()
			pad.button_index = spec[1]
			pad.pressed = pressed
			pad.pressure = 1.0 if pressed else 0.0
			return pad
		_:
			var motion := InputEventJoypadMotion.new()
			motion.axis = spec[1]
			motion.axis_value = spec[2] if pressed else 0.0
			return motion


func _send(spec: Array, pressed: bool) -> void:
	Input.parse_input_event(_event(spec, pressed))
	Input.flush_buffered_events()


## Presses the control of `action` on `device` for two physics ticks.
func _press(action: StringName, device: StringName) -> void:
	_send(TABLE[action][device], true)
	await physics_frames(2)
	_send(TABLE[action][device], false)
	await physics_frames(1)


func _release_devices() -> void:
	for action: StringName in TABLE:
		for device: StringName in [KEYS, PAD]:
			_send(TABLE[action][device], false)
	for axis: JoyAxis in [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		_send(["axis", axis, 0.0], false)


func _label(action: StringName, device: StringName) -> String:
	return "%s (%s)" % [NAMES[action][device], device]


# --- the map --------------------------------------------------------------------------

func test_every_control_of_the_table_presses_its_own_action_and_no_other() -> bool:
	for device: StringName in [KEYS, PAD]:
		for action: StringName in TABLE:
			_send(TABLE[action][device], true)
			var pressed: Array[StringName] = []
			for other: StringName in TABLE:
				if Input.is_action_pressed(other):
					pressed.append(other)
			check_eq(pressed, [action] as Array[StringName], "§9 %s is «%s» and nothing else" % [_label(action, device), action])
			_send(TABLE[action][device], false)
			check(not Input.is_action_pressed(action), "§9 %s let go: «%s» is up" % [_label(action, device), action])
	_release_devices()
	return true


# --- the game answers -------------------------------------------------------------------

func _setup(run_seed: int) -> void:
	var knobs := {
		&"drum/mode": 1.0, &"drum/misfire_per_strong": 0.0, &"loot/module_chance": 1.0,
		&"creep/hp": 500.0, &"creep/damage": 0.0,
		&"psychosis/black_recharge_low": 100000.0, &"psychosis/black_recharge_high": 100000.0,
	}
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	grab = player.weapon_mount.get_node(^"Grab") as Grab
	spawn(&"creep", Vector3(10.0, 0.0, 6.0))
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## Plays the whole table on `device` and checks that the game does each thing.
func _play_the_table(device: StringName) -> void:
	# Movement: each control walks the hero its way.
	var ways: Dictionary[StringName, Vector3] = {
		&"move_up": Vector3.FORWARD, &"move_left": Vector3.LEFT, &"move_down": Vector3.BACK, &"move_right": Vector3.RIGHT,
	}
	for action: StringName in ways:
		place_player(HERO)
		await physics_frames(2)
		var from := player.global_position
		_send(TABLE[action][device], true)
		await game_seconds(0.3)
		_send(TABLE[action][device], false)
		var moved := flat(player.global_position - from)
		check(moved.length() > 1.0 and moved.normalized().dot(ways[action]) > 0.95, "§9 %s walks the hero %s: moved %s" % [_label(action, device), ways[action], moved])
		await physics_frames(10)
	place_player(HERO)
	await physics_frames(2)
	# Punch.
	var swung := swings.size()
	await _press(&"punch", device)
	check_eq(swings.size(), swung + 1, "§9 %s punches" % _label(&"punch", device))
	await game_seconds(0.7)
	# Grab, then throw.
	var held := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	await physics_frames(2)
	await _press(&"grab", device)
	check(grab.is_holding() and grab.held_enemy() == held, "§9 %s grabs" % _label(&"grab", device))
	await _press(&"grab", device)
	check(held.is_thrown(), "§9 %s again throws" % _label(&"grab", device))
	await game_seconds(1.5)
	# Dash.
	place_player(HERO)
	await physics_frames(2)
	_send(TABLE[&"dash"][device], true)
	var dashed := false
	for i in 4:
		await physics_frames(1)
		dashed = dashed or player.is_dashing()
	_send(TABLE[&"dash"][device], false)
	check(dashed, "§9 %s dashes" % _label(&"dash", device))
	await game_seconds(0.8)
	# The drum: F fires, Q skips, R spins (the revolver).
	var shots := fired.size()
	await _press(&"drum_fire", device)
	check(fired.size() == shots + 1 and fired[shots]["outcome"] != Drum.OUT_SKIP, "§9 %s fires the drum" % _label(&"drum_fire", device))
	drum.advance(drum.cooldown_left() + 0.001)
	await _press(&"drum_click", device)
	check(fired.size() == shots + 2 and fired[shots + 1]["outcome"] == Drum.OUT_SKIP, "§9 %s makes a dry click" % _label(&"drum_click", device))
	drum.advance(drum.cooldown_left() + 0.001)
	var spins := spun
	await _press(&"drum_spin", device)
	check_eq(spun, spins + 1, "§9 %s spins the drum" % _label(&"drum_spin", device))
	# A module dropped beside the hero is picked up.
	place_player(HERO)
	var elite := spawn(&"support", HERO + Vector3(0.0, 0.0, -1.0), false, true)
	await physics_frames(1)
	kill(elite)
	await physics_frames(2)
	check_eq(director.get_pickups().size(), 1, "control: a module lies beside the hero")
	await _press(&"interact", device)
	await frames(2)
	check_eq(director.state, RunDirector.State.INSTALL, "§9 %s picks the module up" % _label(&"interact", device))
	director.leave()
	await physics_frames(2)
	# Pause, and the same control closes it.
	await _press(&"pause", device)
	await frames(2)
	check(PauseOverlay.is_menu_open(tree) and tree.paused, "§9 %s pauses" % _label(&"pause", device))
	_send(TABLE[&"pause"][device], true)
	await frames(2)
	_send(TABLE[&"pause"][device], false)
	await frames(2)
	check(not PauseOverlay.is_menu_open(tree) and not tree.paused, "§9 %s again goes back to the fight" % _label(&"pause", device))


func test_the_keyboard_and_the_mouse_do_what_the_table_says() -> bool:
	await _setup(2601)
	await _play_the_table(KEYS)
	_release_devices()
	await finish()
	return true


func test_the_gamepad_does_what_the_table_says() -> bool:
	await _setup(2602)
	await _play_the_table(PAD)
	_release_devices()
	await finish()
	return true


# --- the aim --------------------------------------------------------------------------------

## Moves the mouse over the floor point `target`.
func _mouse_over(target: Vector3) -> void:
	var camera := main.get_viewport().get_camera_3d()
	var at := tree.root.get_final_transform() * camera.unproject_position(target)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await physics_frames(2)


func _aims_along(direction: Vector3) -> bool:
	return player.get_aim_direction().normalized().dot(direction.normalized()) > 0.98


func test_the_aim_follows_the_mouse_or_the_sticks() -> bool:
	await start_main(2603)
	no_hit_stop()
	await stage()
	place_player(HERO)
	player.clear_aim_override()
	await game_seconds(1.0)
	# The mouse.
	for offset: Vector3 in [Vector3(4.0, 0.0, 0.0), Vector3(-2.0, 0.0, 3.0), Vector3(1.0, 0.0, -4.0)]:
		await _mouse_over(player.global_position + offset)
		check(_aims_along(offset), "§9 the hero aims at the mouse: wanted %s, aims %s" % [offset, player.get_aim_direction()])
	# The right stick, when it is deflected.
	_send(["axis", JOY_AXIS_RIGHT_X, 1.0], true)
	await physics_frames(2)
	check(_aims_along(Vector3.RIGHT), "§9 the right stick deflected right aims right: %s" % player.get_aim_direction())
	_send(["axis", JOY_AXIS_RIGHT_X, 0.0], false)
	_send(["axis", JOY_AXIS_RIGHT_Y, 1.0], true)
	await physics_frames(2)
	check(_aims_along(Vector3.BACK), "§9 the right stick deflected down aims down: %s" % player.get_aim_direction())
	_send(["axis", JOY_AXIS_RIGHT_Y, 0.0], false)
	# The right stick let go: the aim follows the movement of the left one.
	_send(["axis", JOY_AXIS_LEFT_X, -1.0], true)
	await physics_frames(4)
	check(_aims_along(Vector3.LEFT), "§9 on the gamepad without the right stick the hero aims where he walks: %s" % player.get_aim_direction())
	_send(["axis", JOY_AXIS_LEFT_X, 0.0], false)
	await physics_frames(4)
	# The mouse takes the aim back.
	var offset := Vector3(0.0, 0.0, -4.0)
	await _mouse_over(player.global_position + offset)
	check(_aims_along(offset), "§9 the mouse moved again: the hero aims at it: %s" % player.get_aim_direction())
	_release_devices()
	await finish()
	return true
