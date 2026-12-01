## The big line in the middle of the screen for one second: the name of the
## module that fired, a misfire, a glitch, a skip or a note of the run.
## Shows whatever Events.caption_requested asks for; a new line replaces the old.
## Give it the rect of the screen: the line sits in the upper part of the
## control's own `size`.
## Rules: docs/features/drum-brawl/design.md, section 10.5.
class_name ShotCaption
extends Control

## How long a line stays (section 10.5).
const SHOW_SEC := 1.0
const FONT_SIZE := 64
## The line is centred on this share of the height: above the hero, not on him.
const HEIGHT_SHARE := 0.3

## A module is the hero's teal, a glitch violet, a misfire and a skip grey,
## the caption of an elite gold, a note of the run white (art bible, section 2).
const COLOR_BY_KIND: Dictionary[StringName, Color] = {
	&"module": Palette.HERO,
	&"misfire": Palette.GREY,
	&"glitch": Palette.GLITCH,
	&"skip": Palette.GREY,
	&"info": Palette.WHITE,
	# Rules §7 (D-043): no gold any more - more red is more danger.
	&"elite": Palette.DANGER,
}

var _label: Label
var _left: float = 0.0
var _kind: StringName = &""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_label = UiStyle.label("", FONT_SIZE)
	_label.name = "Line"
	_label.uppercase = true
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_constant_override(&"outline_size", 10)
	_label.visible = false
	add_child(_label)
	resized.connect(_layout)
	Events.caption_requested.connect(show_caption)
	Events.caption_requested_for.connect(show_caption)
	_layout()


func _process(delta: float) -> void:
	# Hit-stop slows the game, not the second a line is shown for.
	advance(delta / Engine.time_scale if Engine.time_scale > 0.0 else delta)


## Shows `text` for `seconds` (SHOW_SEC unless told) in the colour of `kind`
## (&"module", &"misfire", &"glitch", &"skip", &"info").
func show_caption(text: String, kind: StringName, seconds: float = SHOW_SEC) -> void:
	if _label == null:
		return
	_kind = kind
	_left = maxf(seconds, 0.0)
	_label.text = text
	_label.add_theme_color_override(&"font_color", color_of(kind))
	_label.visible = true


## Moves the timer by `delta` seconds.
func advance(delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	if _left <= 0.0:
		_label.visible = false


func is_showing() -> bool:
	return _left > 0.0


## The text as requested; the label draws it in capitals.
func shown_text() -> String:
	return _label.text if is_showing() else ""


func shown_kind() -> StringName:
	return _kind if is_showing() else &""


func time_left() -> float:
	return _left


func get_label() -> Label:
	return _label


static func color_of(kind: StringName) -> Color:
	return COLOR_BY_KIND.get(kind, COLOR_BY_KIND[&"info"])


func _layout() -> void:
	if _label == null:
		return
	# A band across the whole width, centred on HEIGHT_SHARE of the height.
	var band := size.y * 0.2
	_label.position = Vector2(0.0, size.y * HEIGHT_SHARE - band / 2.0)
	_label.size = Vector2(size.x, band)
