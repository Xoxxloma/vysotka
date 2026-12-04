## Rules §8и.3-5 (task 15, D-052): the panel of a talk in the basement, at the
## bottom of the screen in its middle (health on the left, the drum on the
## right): the ally's name in the ochre of our own, its line (a stub for now,
## BasementLines), and the line of its purchase - «E — купить модуль · 60 лома»,
## «Модуль — куплено», «… — мало лома», «… — покупок больше нет»; none at the
## teacher. RunOverlay opens it on the director's talk_changed and closes it
## when the talk ends.
class_name TalkPanel
extends Control

const GROUP := &"talk_panel"
const WIDTH := 640.0
const BOTTOM := 28.0
const PADDING := 18
const NAME_COLOR := Palette.ALLY
const OFFER_OPEN_COLOR := UiStyle.COLOR_TEXT
const OFFER_SHUT_COLOR := UiStyle.COLOR_TEXT_DIM

var _box: PanelContainer
var _name: Label
var _line: Label
var _offer: Label


func _ready() -> void:
	name = "TalkPanel"
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = PanelContainer.new()
	_box.name = "Box"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override(&"panel", UiStyle.panel_box(Color(NAME_COLOR, 0.55)))
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.custom_minimum_size = Vector2(WIDTH, 0.0)
	_box.offset_left = -WIDTH * 0.5
	_box.offset_right = WIDTH * 0.5
	_box.offset_bottom = -BOTTOM
	_box.offset_top = -BOTTOM
	add_child(_box)
	var margin := UiStyle.margin(PADDING)
	_box.add_child(margin)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override(&"separation", 8)
	margin.add_child(rows)
	_name = UiStyle.label("", UiStyle.FONT_HEADING, NAME_COLOR)
	_name.name = "Name"
	rows.add_child(_name)
	_line = UiStyle.label("", UiStyle.FONT_BODY)
	_line.name = "Line"
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(WIDTH - PADDING * 2.0, 0.0)
	rows.add_child(_line)
	_offer = UiStyle.label("", UiStyle.FONT_BODY, OFFER_OPEN_COLOR)
	_offer.name = "Offer"
	rows.add_child(_offer)
	visible = false


## Shows the talk: the ally's name, its line, its purchase ("" for none;
## `open`: E buys it now).
func open(title: String, line: String, offer: String, offer_open: bool) -> void:
	_name.text = title
	_line.text = line
	_offer.text = offer
	_offer.visible = not offer.is_empty()
	_offer.add_theme_color_override(&"font_color", OFFER_OPEN_COLOR if offer_open else OFFER_SHUT_COLOR)
	visible = true
	# The box grows up from the bottom: its height from what it holds now.
	_box.reset_size()
	_box.offset_top = -BOTTOM - _box.get_combined_minimum_size().y


func close() -> void:
	visible = false


func is_shown() -> bool:
	return visible


func name_text() -> String:
	return _name.text


func line_text() -> String:
	return _line.text


func offer_text() -> String:
	return _offer.text if _offer.visible else ""


## The panel's box on the screen (the checks of its place).
func box_rect() -> Rect2:
	return _box.get_global_rect()
