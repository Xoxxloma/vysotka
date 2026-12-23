## §8э.3: which device an input event comes from - the screens' and the shelter's keys' lines follow the device
## touched last. A core contract below the interface; no class_name: preload("res://core/input_device.gd").
extends RefCounted

## What device_of() says of an input event.
const DEVICE_NONE := -1
const DEVICE_KEYBOARD := 0
const DEVICE_GAMEPAD := 1
## A stick moved less than this is no touch of the gamepad (drift).
const STICK_TOUCH := 0.5


## Which device an input event comes from: DEVICE_GAMEPAD for a button or a
## stick pushed past STICK_TOUCH, DEVICE_KEYBOARD for a key or the mouse,
## DEVICE_NONE for anything else (a stick resting, a touch of the screen).
static func device_of(event: InputEvent) -> int:
	if event is InputEventJoypadButton:
		return DEVICE_GAMEPAD
	if event is InputEventJoypadMotion:
		return DEVICE_GAMEPAD if absf((event as InputEventJoypadMotion).axis_value) >= STICK_TOUCH else DEVICE_NONE
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		return DEVICE_KEYBOARD
	return DEVICE_NONE
