## «Перед подъёмом» (§8а.14а): before a run's first room, spend the meta file's scrap on a starting module,
## +health for the run, or nothing. The screen of the run's climb offer (ui/screens.gd): it buys by the offer, shuts
## as the run closes it; works on pause; keys 1-3. The HUD stays seen under it.
class_name BeforeClimbScreen
extends OfferScreen

const CLIMB_OFFER := preload("res://run/director/climb_offer.gd")

const TITLE := &"CLIMB_TITLE"
const SCRAP_TEXT := &"CLIMB_SCRAP"
const MODULE_TEXT := &"CLIMB_MODULE"
const HP_TEXT := &"CLIMB_HP"
const NOTHING_TEXT := &"CLIMB_NOTHING"
## §8в.16в: after a purchase, with another left, the third button starts the climb.
const START_TEXT := &"CLIMB_START"
const SHORT_TEXT := &"CLIMB_SHORT"
const BOUGHT_TEXT := &"CLIMB_BOUGHT"
const KEYS_TEXT := &"CLIMB_KEYS"
const KEYS_MANY_TEXT := &"CLIMB_KEYS_MANY"
const BUTTON_SIZE := Vector2(560.0, 56.0)

## The offer shown (null while shut).
var _offer: CLIMB_OFFER
var _scrap: Label
var _module: Button
var _hp: Button
var _nothing: Button
var _keys: Label


## §8э.3: the keys' line by the device of the last input.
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


## Shows the climb offer: the meta file's scrap, the two prices; what the run bought already (`meta/purchases`,
## §8в.16в) stands greyed as bought. Another kind is not this screen's.
func show_offer(offer: Offer) -> bool:
	var climb := offer as CLIMB_OFFER
	if climb == null:
		return false
	_offer = climb
	climb.closed.connect(_on_offer_closed.bind(climb))
	var scrap := climb.scrap
	var module_price := climb.price_of(CLIMB_OFFER.MODULE)
	var hp_price := climb.price_of(CLIMB_OFFER.HP)
	var bought := climb.bought
	_scrap.text = Strings.of(SCRAP_TEXT) % scrap
	_module.text = Strings.of(MODULE_TEXT) % module_price + _note(scrap < module_price, bought.has(CLIMB_OFFER.MODULE))
	_module.disabled = scrap < module_price or bought.has(CLIMB_OFFER.MODULE)
	_hp.text = Strings.of(HP_TEXT) % [climb.hp_bonus, hp_price] + _note(scrap < hp_price, bought.has(CLIMB_OFFER.HP))
	_hp.disabled = scrap < hp_price or bought.has(CLIMB_OFFER.HP)
	_nothing.text = Strings.of(START_TEXT) if not bought.is_empty() else Strings.of(NOTHING_TEXT)
	_purchases = climb.purchases
	_redraw_keys()
	visible = true
	(_nothing if _module.disabled and _hp.disabled else (_module if not _module.disabled else _hp)).grab_focus()
	return true


## The HUD stays seen under it.
func covers() -> bool:
	return false


func buy_module() -> bool:
	return _may_answer(_module) and _offer.buy(CLIMB_OFFER.MODULE)


func buy_hp() -> bool:
	return _may_answer(_hp) and _offer.buy(CLIMB_OFFER.HP)


func skip() -> bool:
	return _may_answer(_nothing) and _offer.buy(CLIMB_OFFER.START)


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


## The run closed `offer` (its turn over: another offer, the install, the climb; whoever answered): shut, unless a
## newer one is shown.
func _on_offer_closed(offer: CLIMB_OFFER) -> void:
	if offer != _offer:
		return
	_offer = null
	if visible:
		visible = false
		_shut_hold()


func _may_answer(button: Button) -> bool:
	return visible and not button.disabled and _offer != null


func _note(short: bool, bought: bool) -> String:
	if bought:
		return Strings.of(BOUGHT_TEXT)
	return Strings.of(SHORT_TEXT) if short else ""


func _build_ui() -> void:
	var centre := UiStyle.modal_centre(self)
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
