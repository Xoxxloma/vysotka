## An input event: which device it comes from (§8э.3: every hint follows the one touched last), its key and its name
## for the player (§8н.4). A core contract below the interface; no class_name:
## preload("res://core/input_device.gd").
extends RefCounted

## What device_of() says of an input event.
const DEVICE_NONE := -1
const DEVICE_KEYBOARD := 0
const DEVICE_GAMEPAD := 1
## A stick moved less than this is no touch of the gamepad (drift).
const STICK_TOUCH := 0.5
## The gamepad's buttons by SDL's index, named as on an Xbox pad (rules §9).
const PAD_BUTTONS: Array[String] = ["A", "B", "X", "Y", "Back", "Guide", "Start", "LS", "RS", "LB", "RB", "D↑", "D↓", "D←", "D→"]


## Which device an input event comes from: DEVICE_GAMEPAD for a button or a
## stick pushed past STICK_TOUCH, DEVICE_KEYBOARD for a key or the mouse,
## DEVICE_NONE for anything else (a stick resting, a mouse that did not move, a touch of the screen).
static func device_of(event: InputEvent) -> int:
	if event is InputEventJoypadButton:
		return DEVICE_GAMEPAD
	if event is InputEventJoypadMotion:
		return DEVICE_GAMEPAD if absf((event as InputEventJoypadMotion).axis_value) >= STICK_TOUCH else DEVICE_NONE
	if event is InputEventMouseMotion:
		# The engine tells of a mouse at rest too (the window shown, a control moved under it).
		return DEVICE_NONE if (event as InputEventMouseMotion).relative.is_zero_approx() else DEVICE_KEYBOARD
	if event is InputEventKey or event is InputEventMouseButton:
		return DEVICE_KEYBOARD
	return DEVICE_NONE


## `action` pressed on this tick for the world under the screens - and not by the press that shut a screen (A of a
## choice is the dash too): the tree unpaused on the physics frame `unpaused_at` (the reader's NOTIFICATION_UNPAUSED),
## and the press may count on the next one.
static func pressed_in_world(action: StringName, unpaused_at: int) -> bool:
	return Engine.get_physics_frames() - unpaused_at > 1 and Input.is_action_just_pressed(action)


## `event` as the project keeps its keys: the physical key, the button, the axis
## and its side; any device, not pressed.
static func clean_event(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var key := InputEventKey.new()
		var source := event as InputEventKey
		key.physical_keycode = source.physical_keycode if source.physical_keycode != KEY_NONE else source.keycode
		return key
	if event is InputEventMouseButton:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = (event as InputEventMouseButton).button_index
		return mouse
	if event is InputEventJoypadButton:
		var button := InputEventJoypadButton.new()
		button.button_index = (event as InputEventJoypadButton).button_index
		return button
	if event is InputEventJoypadMotion:
		var motion := InputEventJoypadMotion.new()
		motion.axis = (event as InputEventJoypadMotion).axis
		motion.axis_value = signf((event as InputEventJoypadMotion).axis_value)
		return motion
	return null


## Two events of one key, button or axis side.
static func same(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return key_code(a as InputEventKey) == key_code(b as InputEventKey)
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		var first := a as InputEventJoypadMotion
		var second := b as InputEventJoypadMotion
		return first.axis == second.axis and signf(first.axis_value) == signf(second.axis_value)
	return false


## The key of an event: its place on the keyboard, or its letter where the place is not told.
static func key_code(key: InputEventKey) -> Key:
	return key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode


## An event's name for the player: the key as on a US keyboard (the game reads
## physical keys), the mouse's and the gamepad's buttons by their names.
static func event_name(event: InputEvent) -> String:
	if event is InputEventKey:
		var code := key_code(event as InputEventKey)
		# §8э: a key with Shift (Shift+Tab, the tabs back).
		if (event as InputEventKey).shift_pressed and code != KEY_SHIFT:
			var plain := (event as InputEventKey).duplicate() as InputEventKey
			plain.shift_pressed = false
			return "Shift+" + event_name(plain)
		match code:
			KEY_SPACE:
				return _word(&"KEY_SPACE")
			KEY_ESCAPE:
				return "Esc"
			KEY_UP:
				return "↑"
			KEY_DOWN:
				return "↓"
			KEY_LEFT:
				return "←"
			KEY_RIGHT:
				return "→"
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				return _word(&"KEY_MOUSE_LEFT")
			MOUSE_BUTTON_RIGHT:
				return _word(&"KEY_MOUSE_RIGHT")
			MOUSE_BUTTON_MIDDLE:
				return _word(&"KEY_MOUSE_MIDDLE")
		return _word(&"KEY_MOUSE_N") % int((event as InputEventMouseButton).button_index)
	if event is InputEventJoypadButton:
		var index := int((event as InputEventJoypadButton).button_index)
		return PAD_BUTTONS[index] if index >= 0 and index < PAD_BUTTONS.size() else "#%d" % index
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		var positive := motion.axis_value > 0.0
		match motion.axis:
			JOY_AXIS_LEFT_X:
				return _word(&"KEY_PAD_LEFT_STICK") + (" →" if positive else " ←")
			JOY_AXIS_LEFT_Y:
				return _word(&"KEY_PAD_LEFT_STICK") + (" ↓" if positive else " ↑")
			JOY_AXIS_RIGHT_X:
				return _word(&"KEY_PAD_RIGHT_STICK") + (" →" if positive else " ←")
			JOY_AXIS_RIGHT_Y:
				return _word(&"KEY_PAD_RIGHT_STICK") + (" ↓" if positive else " ↑")
			JOY_AXIS_TRIGGER_LEFT:
				return "LT"
			JOY_AXIS_TRIGGER_RIGHT:
				return "RT"
		return "axis %d" % int(motion.axis)
	return "—"


## The word `key` in the language now.
static func _word(key: StringName) -> String:
	return String(TranslationServer.translate(key))
