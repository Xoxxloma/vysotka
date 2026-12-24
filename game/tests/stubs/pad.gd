## A gamepad for tests: its raw events through Input.parse_input_event, as the engine tells of a real one - no action
## pressed by name, so the project's own binding, the device truth and every screen's reading are played. No class_name:
## `const Pad := preload("res://tests/stubs/pad.gd")`; one per test, let_go() at its end.
extends RefCounted

## The game's own deadzone lies under a stick pushed home.
const PUSHED := 1.0

var _tree: SceneTree
var _buttons: Array[JoyButton] = []
var _axes: Array[JoyAxis] = []


func _init(tree: SceneTree) -> void:
	_tree = tree


func down(button: JoyButton) -> void:
	_buttons.append(button)
	_send_button(button, true)


func up(button: JoyButton) -> void:
	_buttons.erase(button)
	_send_button(button, false)


## A press and its release, `ticks` physics ticks (and at least a frame) between and after.
func tap(button: JoyButton, ticks: int = 2) -> void:
	down(button)
	await _wait(ticks)
	up(button)
	await _wait(ticks)


## `button` held for `sec` of the engine's time, or till `done` says so.
func hold(button: JoyButton, sec: float, done: Callable = Callable()) -> void:
	down(button)
	var left := sec
	while left > 0.0 and not (done.is_valid() and done.call()):
		await _tree.physics_frame
		left -= 1.0 / Engine.physics_ticks_per_second
	up(button)
	await _wait(2)


## The left stick along `way` (x - right, y - down the screen); zero lets it go.
func walk(way: Vector2) -> void:
	_axis(JOY_AXIS_LEFT_X, way.x)
	_axis(JOY_AXIS_LEFT_Y, way.y)


## The right stick, as walk().
func point(way: Vector2) -> void:
	_axis(JOY_AXIS_RIGHT_X, way.x)
	_axis(JOY_AXIS_RIGHT_Y, way.y)


## A trigger pulled and let go.
func pull(axis: JoyAxis, ticks: int = 2) -> void:
	_axis(axis, PUSHED)
	await _wait(ticks)
	_axis(axis, 0.0)
	await _wait(ticks)


## A stick's push and its release: a step of the focus on a screen.
func flick(way: Vector2) -> void:
	walk(way)
	await _wait(2)
	walk(Vector2.ZERO)
	await _wait(2)


## Everything held let go.
func let_go() -> void:
	for button: JoyButton in _buttons.duplicate():
		up(button)
	for axis: JoyAxis in _axes.duplicate():
		_axis(axis, 0.0)


func _axis(axis: JoyAxis, value: float) -> void:
	if value != 0.0 and not _axes.has(axis):
		_axes.append(axis)
	elif value == 0.0:
		_axes.erase(axis)
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _send_button(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	Input.parse_input_event(event)


func _wait(ticks: int) -> void:
	for i in ticks:
		await _tree.physics_frame
	await _tree.process_frame
