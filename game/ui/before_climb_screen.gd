## «Перед подъёмом» (rules §8а.14а, task 6, the author's review): before the
## first room of a run, the one spend of scrap - a starting module (put in as a
## module of an elite is), +health for this run, or nothing. The scrap is the
## meta file's (it lasts between launches); an option the scrap does not reach
## is greyed with its price. Opens on the director's before_climb_offered and
## answers with buy_module(), buy_hp() or skip_shop(). Works on pause.
## Keys: 1, 2, 3 (or the buttons with the mouse or a gamepad).
class_name BeforeClimbScreen
extends Control

const TITLE := &"CLIMB_TITLE"
const SCRAP_TEXT := &"CLIMB_SCRAP"
const MODULE_TEXT := &"CLIMB_MODULE"
const HP_TEXT := &"CLIMB_HP"
const NOTHING_TEXT := &"CLIMB_NOTHING"
## Rules §8в.16в: after a purchase, with another left, the third button starts the climb.
const START_TEXT := &"CLIMB_START"
const SHORT_TEXT := &"CLIMB_SHORT"
const BOUGHT_TEXT := &"CLIMB_BOUGHT"
const KEYS_TEXT := &"CLIMB_KEYS"
const KEYS_MANY_TEXT := &"CLIMB_KEYS_MANY"
const BUTTON_SIZE := Vector2(560.0, 56.0)

var _director: Node
var _scrap: Label
var _module: Button
var _hp: Button
var _nothing: Button
var _keys: Label


## Rules §8э.3 (task 21): the keys' line by the device of the last input.
var _purchases: int = 1


func _redraw_keys() -> void:
	if _keys != null:
		_keys.text = UiFocus.keys(KEYS_TEXT) if _purchases <= 1 else UiFocus.with_count(UiFocus.keys(KEYS_MANY_TEXT), _purchases)


func _ready() -> void:
	Settings.device_changed.connect(func(_gamepad: bool) -> void: _redraw_keys())
	name = "BeforeClimbScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_1, KEY_KP_1:
			get_viewport().set_input_as_handled()
			buy_module()
		KEY_2, KEY_KP_2:
			get_viewport().set_input_as_handled()
			buy_hp()
		KEY_3, KEY_KP_3:
			get_viewport().set_input_as_handled()
			skip()
		KEY_SPACE:
			# The dash by reflex: no choice by it.
			get_viewport().set_input_as_handled()


## The director: signal before_climb_offered(scrap, module_price, hp_price) and
## methods buy_module, buy_hp, skip_shop.
func bind(director: Node) -> void:
	_director = director
	if director != null and director.has_signal(&"before_climb_offered"):
		director.connect(&"before_climb_offered", open)
	if director != null and director.has_signal(&"state_changed"):
		# Answered past the screen (the gate's bot, a restart): it closes too.
		director.connect(&"state_changed", _on_director_state_changed)


## Shows the screen: `scrap` of the meta file, the two prices; what the run
## bought already (`meta/purchases` 2, §8в.16в) stands greyed as bought.
func open(scrap: int, module_price: int, hp_price: int) -> void:
	_scrap.text = Strings.of(SCRAP_TEXT) % scrap
	var bonus := roundi(TierRewards.tuned(&"meta/hp_bonus"))
	var bought: Array = _director.call(&"climb_bought_items") if is_instance_valid(_director) and _director.has_method(&"climb_bought_items") else []
	_module.text = Strings.of(MODULE_TEXT) % module_price + _note(scrap < module_price, bought.has(&"module"))
	_module.disabled = scrap < module_price or bought.has(&"module")
	_hp.text = Strings.of(HP_TEXT) % [bonus, hp_price] + _note(scrap < hp_price, bought.has(&"hp"))
	_hp.disabled = scrap < hp_price or bought.has(&"hp")
	_nothing.text = Strings.of(START_TEXT) if not bought.is_empty() else Strings.of(NOTHING_TEXT)
	var purchases := maxi(roundi(TierRewards.tuned(&"meta/purchases")), 1)
	_purchases = purchases
	_redraw_keys()
	visible = true
	(_nothing if _module.disabled and _hp.disabled else (_module if not _module.disabled else _hp)).grab_focus()


func is_open() -> bool:
	return visible


func buy_module() -> bool:
	return _answer(&"buy_module", _module)


func buy_hp() -> bool:
	return _answer(&"buy_hp", _hp)


func skip() -> bool:
	return _answer(&"skip_shop", _nothing)


func module_button() -> Button:
	return _module


func hp_button() -> Button:
	return _hp


func nothing_button() -> Button:
	return _nothing


## All the text on the screen (for tests).
func get_text() -> String:
	var parts := PackedStringArray()
	for node in find_children("*", "Label", true, false):
		parts.append((node as Label).text)
	for node in find_children("*", "Button", true, false):
		parts.append((node as Button).text)
	return "\n".join(parts)


func _on_director_state_changed(_state: Variant) -> void:
	if visible and is_instance_valid(_director) and _director.get(&"state") != RunDirector.State.PREPARE:
		visible = false


func _answer(method: StringName, button: Button) -> bool:
	if not visible or button.disabled or not is_instance_valid(_director) or not _director.has_method(method):
		return false
	var answer: Variant = _director.call(method)
	if answer is bool and not answer:
		return false
	# A purchase with another left (§8в.16в): the director offered the screen again.
	if _director.get(&"state") != RunDirector.State.PREPARE:
		visible = false
	return true


func _note(short: bool, bought: bool) -> String:
	if bought:
		return Strings.of(BOUGHT_TEXT)
	return Strings.of(SHORT_TEXT) if short else ""


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = UiStyle.COLOR_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size.x = 700.0
	centre.add_child(panel)
	var margin := UiStyle.margin(28)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	margin.add_child(column)
	var title := UiStyle.label(Strings.of(TITLE), UiStyle.FONT_TITLE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_scrap = UiStyle.label("", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	_scrap.name = "Scrap"
	_scrap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_scrap)
	_module = _button("Module")
	_module.pressed.connect(buy_module)
	column.add_child(_module)
	_hp = _button("Health")
	_hp.pressed.connect(buy_hp)
	column.add_child(_hp)
	_nothing = _button("Nothing")
	_nothing.text = Strings.of(NOTHING_TEXT)
	_nothing.pressed.connect(skip)
	column.add_child(_nothing)
	_keys = UiStyle.label(Strings.of(KEYS_TEXT), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)


func _button(button_name: String) -> Button:
	var button := Button.new()
	button.name = button_name
	button.custom_minimum_size = BUTTON_SIZE
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override(&"font_size", UiStyle.FONT_SMALL)
	return button
