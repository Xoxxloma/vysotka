## The menu of the one of the three in reach: «Поговорить» and his action (BasementTalk.menu_items).
## Mirrors BasementTalk's state each frame: the item E picks is marked (menu_focus); a click picks either;
## hidden in a talk, with no one in reach, under a film or a screen.
class_name AllyMenu
extends Control

## An item picked here (a click, choose()): &"talk", &"remind" or &"act".
signal chosen(what: StringName)

## §8яд.7, §8н.8: the story on the screen - a film, the summary plate.
const STORY_LIVE := preload("res://core/story_live.gd")
## §8л.5: a modal window's key is no key of what is under it.
const MODAL_HOLD := preload("res://core/modal_hold.gd")
## §8э.3: the device of an input event (the keys' line follows it).
const INPUT_DEVICE := preload("res://core/input_device.gd")
const GROUP := &"ally_menu"
const BOTTOM := 140.0
const WIDTH := 340.0
const FONT := 26

var _box: PanelContainer
var _title: Label
var _buttons: Dictionary[StringName, Button] = {}
var _gamepad: bool = false
## The basement's talk (BasementTalk.GROUP): read once and again on a change, not searched in the tick (§11.2).
var _talks: GroupList


func _ready() -> void:
	name = "AllyMenu"
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	visible = false


func _input(event: InputEvent) -> void:
	var device := INPUT_DEVICE.device_of(event)
	if device != INPUT_DEVICE.DEVICE_NONE:
		_gamepad = device == INPUT_DEVICE.DEVICE_GAMEPAD


func _process(_delta: float) -> void:
	var talk := _talk()
	var ally := talk.menu_ally() if talk != null else null
	visible = ally != null and not STORY_LIVE.film_in(get_tree()) and not MODAL_HOLD.holds(get_tree())
	if not visible:
		return
	_title.text = ally.title()
	var items := talk.menu_items(ally)
	var key := Settings.key_name(&"interact", _gamepad)
	for what: StringName in _buttons:
		var button := _buttons[what]
		button.visible = items.has(what)
		var focused := what == talk.menu_focus
		var words := BasementTalk.menu_word(ally, what)
		button.text = "%s — %s" % [key, words] if focused else words
		button.add_theme_color_override(&"font_color", UiStyle.COLOR_TEXT if focused else UiStyle.COLOR_TEXT_DIM)


## What is shown now (the tests): {who, items: [words], focus}; {} hidden.
func shown() -> Dictionary:
	var talk := _talk()
	if not visible or talk == null or talk.menu_ally() == null:
		return {}
	var words: Array[String] = []
	for what: StringName in _buttons:
		if _buttons[what].visible:
			words.append(BasementTalk.menu_word(talk.menu_ally(), what))
	return {"who": talk.menu_ally().who, "items": words, "focus": talk.menu_focus}


## Picks `what` (&"talk", &"remind", &"act") - a click's way.
func choose(what: StringName) -> void:
	var talk := _talk()
	if talk == null or talk.menu_ally() == null:
		return
	chosen.emit(what)
	talk.choose(what)


func _talk() -> BasementTalk:
	if _talks == null:
		_talks = GroupList.new(get_tree(), BasementTalk.GROUP)
	var talk := _talks.first() as BasementTalk
	return talk if talk != null and talk.is_inside_tree() and not talk.is_queued_for_deletion() else null


func _build() -> void:
	_box = PanelContainer.new()
	_box.name = "Box"
	_box.add_theme_stylebox_override(&"panel", UiStyle.panel_box(Color(UiStyle.COLOR_ACCENT, 0.35)))
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_left = -WIDTH * 0.5
	_box.offset_right = WIDTH * 0.5
	_box.offset_bottom = -BOTTOM
	add_child(_box)
	var margin := UiStyle.margin(14)
	_box.add_child(margin)
	var column := VBoxContainer.new()
	column.name = "Items"
	column.add_theme_constant_override(&"separation", 6)
	margin.add_child(column)
	_title = UiStyle.label("", UiStyle.FONT_HEADING, Palette.ALLY)
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	for pair: Array in [[BasementTalk.MENU_TALK, "Talk"], [BasementTalk.MENU_REMIND, "Remind"], [BasementTalk.MENU_ACT, "Act"]]:
		var button := Button.new()
		button.name = pair[1]
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override(&"font_size", FONT)
		button.pressed.connect(choose.bind(pair[0]))
		column.add_child(button)
		_buttons[pair[0]] = button
