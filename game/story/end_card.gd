## Rules §8н.12 (task 19): the slice build's end - «Продолжение следует» on black
## after the scene «Перед делом», SHOW_SEC or till E, a punch or Esc after its
## first LOCK_SEC; then the main menu (StoryDirector).
class_name EndCard
extends CanvasLayer

signal closed

const SHOW_SEC := 5.0
const LOCK_SEC := 1.0
const LAYER := 95
const TEXT_KEY := "SLICE_TO_BE_CONTINUED"
const TEXT := "Продолжение следует"
const CLOSE_ACTIONS: Array[StringName] = [&"interact", &"punch", &"pause"]

var label: Label
var _open: bool = false
var _age: float = 0.0


func _ready() -> void:
	layer = LAYER
	name = "EndCard"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	label = Label.new()
	label.name = "Text"
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 44)
	label.add_theme_color_override(&"font_color", Color(0.85, 0.87, 0.9))
	var text := String(TranslationServer.translate(TEXT_KEY))
	label.text = TEXT if text == TEXT_KEY or text.is_empty() else text
	add_child(label)
	_open = true


func is_open() -> bool:
	return _open


func _process(delta: float) -> void:
	if not _open:
		return
	_age += delta
	var done := _age >= SHOW_SEC
	if not done and _age >= LOCK_SEC:
		for action in CLOSE_ACTIONS:
			done = done or Input.is_action_just_pressed(action)
	if done:
		_open = false
		closed.emit()
