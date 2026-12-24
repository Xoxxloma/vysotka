## «Hold a key to skip»: the words with their key by the device of the last input, and a ring to the right of them that
## fills while one of `actions` is held. Held HOLD_SEC, it says so once (`held_out`); let go, it empties. Its owner
## says when it counts (start, stop) and where it stands (place). While it counts the presses of its actions are its
## own: no pause and no talk under them.
class_name HoldSkip
extends Label

signal held_out

const HOLD_SEC := 1.0
const FONT := 20
const COLOUR := Color(0.75, 0.77, 0.8)
const RING_RADIUS := 11.0
## The ring's middle this far right of the words.
const RING_OFF := 24.0
const RING_BACK := Color(1.0, 1.0, 1.0, 0.25)
const RING_FILL := Color(0.9, 0.92, 0.95)

var _key: StringName
var _actions: Array[StringName] = []
var _counts: bool = false
var _held: float = 0.0
## This hold counts no more till it is let go: it has said so already, or it began before start().
var _spent: bool = false
var _gamepad: bool = false


## `key`: the strings key of its words; `actions`: any of them held counts.
func _init(key: StringName, actions: Array[StringName], colour: Color = COLOUR) -> void:
	name = "Skip"
	_key = key
	_actions = actions
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_font_size_override(&"font_size", FONT)
	add_theme_color_override(&"font_color", colour)


func _ready() -> void:
	_gamepad = Settings.is_gamepad()
	_write()


## Its box in shares of the screen, `from` its corner up left, `to` down right (the ring past its right side).
func place(from: Vector2, to: Vector2) -> void:
	anchor_left = from.x
	anchor_top = from.y
	anchor_right = to.x
	anchor_bottom = to.y


## Counts from now on; `anew`: a key held down already has to be let go first.
func start(anew: bool = false) -> void:
	_counts = true
	_spent = anew and _is_held()


func stop() -> void:
	_counts = false
	_held = 0.0
	queue_redraw()


## How far the hold has come (0..1).
func share() -> float:
	return clampf(_held / HOLD_SEC, 0.0, 1.0)


func _process(delta: float) -> void:
	if not _counts:
		return
	if not _is_held():
		_spent = false
		_held = 0.0
	elif not _spent:
		_held += delta
		if _held >= HOLD_SEC:
			_spent = true
			held_out.emit()
	queue_redraw()


func _is_held() -> bool:
	return _actions.any(func(action: StringName) -> bool: return Input.is_action_pressed(action))


func _input(event: InputEvent) -> void:
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	if pad != _gamepad and (pad or event is InputEventKey or event is InputEventMouseButton):
		_gamepad = pad
		_write()
	if _counts and _actions.any(func(action: StringName) -> bool: return event.is_action(action)):
		get_viewport().set_input_as_handled()


func _write() -> void:
	text = Strings.hint(_key, _gamepad)


func _draw() -> void:
	var centre := Vector2(size.x + RING_OFF, size.y * 0.5)
	draw_arc(centre, RING_RADIUS, 0.0, TAU, 32, RING_BACK, 2.0)
	if share() > 0.0:
		draw_arc(centre, RING_RADIUS, -PI * 0.5, -PI * 0.5 + TAU * share(), 32, RING_FILL, 3.0)
