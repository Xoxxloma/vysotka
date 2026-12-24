## The stamp on the drum widget while F is sealed (§8яэ.4, prototype): a red frame and «ОПЕЧАТАНО» over the drum.
## The widget lays it on and takes it off by DrumLive.is_sealed. No class_name: preload("res://ui/seal_stamp.gd").
extends Control

const TEXT := "ОПЕЧАТАНО"
const INK := Color(0.95, 0.13, 0.1)
const PAPER := Color(0.1, 0.02, 0.02, 0.55)

## Its word (made in _ready, never replaced).
var _word: Label


func _ready() -> void:
	name = "SealStamp"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.name = "Word"
	label.text = TEXT
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.add_theme_color_override(&"font_color", INK)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 6)
	label.add_theme_font_size_override(&"font_size", 22)
	label.rotation_degrees = -18.0
	add_child(label)
	_word = label


func _process(_delta: float) -> void:
	if _word != null:
		_word.pivot_offset = size * 0.5
	queue_redraw()


func _draw() -> void:
	var inset := size * 0.12
	var box := Rect2(inset, size - inset * 2.0)
	draw_rect(box, PAPER, true)
	draw_rect(box, INK, false, 3.0)
