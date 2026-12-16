## Rules §8л.13 (task 17, the teacher's perk «Перемена»): in a rest room «E —
## обменять улучшение» opens this list of the upgrades the run has taken; the one
## chosen goes, and the usual choice of three of its kind comes in its place
## (§8б.14, CardChoiceScreen). Once a rest. The game stands still (the tree
## paused, put back as found); Esc, B or Start - no swap.
##
## Keys: the arrows, W/S, a gamepad's stick move between the rows; Enter, A or a
## click swaps the row in focus; Space does nothing (the dash by reflex).
##
## Task 50 (§8яу.28, «Модернизация»): the same list for one taken card to raise a
## rarity step - open_refine(ids): the card's name and line over the rows, no way
## out but a pick (the card is spent on it), refined() for the pick.
## Task 67 (the cards' levels; «Перемена» an action of the rest, the moonshiner's
## exchange): each row wears its card's level by its name - the marks ●●○ and «ур. N»
## (CardLevel; the copies' «×N» and the rarity's stamps gone); the card given away
## comes back as a choice of three a level lower (the core's; the choice's cards say
## «новая, сразу ур. N»). The frame and the heading in our UI's ochre (Palette.UI_HEAD;
## the allies' gold is the three's alone).
##
## It knows no director: the owner opens it with open() / open_refine() and hears
## chosen(), refined() or closed().
class_name UpgradeSwapScreen
extends Control

## The upgrade `id` to give up for a choice of three.
signal chosen(id: StringName)
## Shut without a swap.
signal closed
## «Модернизация»: upgrade `id` picked to raise a rarity step.
signal refined(id: StringName)

const GROUP := &"upgrade_swap"
const TITLE := &"SWAP_TITLE"
const SUBTITLE := &"SWAP_SUBTITLE"
const KEYS := &"SWAP_KEYS"
const KEYS_PAD := &"SWAP_KEYS_PAD"
## «Модернизация»: no exchange, no way out - the menu's «выбор · выбрать».
const REFINE_KEYS := &"MENU_KEYS"
## Wide enough for the longest card's line on one line («Отличник»'s).
const WIDTH := 1100.0
const ROW_HEIGHT := 48.0
## «Модернизация»'s card: its name and line head the list.
const REFINE := &"refine"
const PIPS := preload("res://ui/level_pips.gd")
const LEVEL := preload("res://ui/card_level.gd")
## The level's column by a row's name: the marks and «ур. N», the same width in every row.
const LEVEL_WIDTH := 130.0
const INK := Palette.UI_HEAD

var _ids: Array[StringName] = []
var _rows: Array[Button] = []
var _frozen_before: bool = false
var _gamepad: bool = false
var _list: VBoxContainer
var _keys: Label
var _title: Label
var _subtitle: Label
## Open for «Модернизация» (open_refine).
var _refine: bool = false


func _ready() -> void:
	if name.is_empty() or name.begins_with("@"):
		name = "UpgradeSwapScreen"
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var device := GameHud.device_of(event)
	if device != GameHud.DEVICE_NONE and (device == GameHud.DEVICE_GAMEPAD) != _gamepad:
		_gamepad = device == GameHud.DEVICE_GAMEPAD
		_keys.text = UiFocus.keys_for(REFINE_KEYS if _refine else KEYS, _gamepad)
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if not _refine:
			close()
		return
	var key := event as InputEventKey
	if key == null:
		return
	if key.physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		return
	if not key.pressed:
		return
	if key.physical_keycode == KEY_W or key.physical_keycode == KEY_S:
		get_viewport().set_input_as_handled()
		var index := _rows.find(get_viewport().gui_get_focus_owner())
		var step := -1 if key.physical_keycode == KEY_W else 1
		if not _rows.is_empty():
			_rows[clampi(index + step, 0, _rows.size() - 1) if index >= 0 else 0].grab_focus()


## Shows the upgrades taken: each {"id", "title", "line", "count"} (Upgrades.card
## and, the old runs', how many times the run took it - read as its level).
func open(cards: Array[Dictionary]) -> void:
	_refine = false
	_title.text = Strings.of(TITLE)
	_subtitle.text = Strings.of(SUBTITLE)
	_fill(cards)


## §8яу.28: the taken upgrades `ids` «Модернизация» may raise (the director's
## refine_choices), each as Upgrades.card shows it; nothing opens for none.
func open_refine(ids: Array[StringName]) -> void:
	var cards: Array[Dictionary] = []
	for id in ids:
		cards.append(Upgrades.card(id))
	if cards.is_empty():
		return
	_refine = true
	_title.text = Upgrades.title_of(REFINE)
	_subtitle.text = Upgrades.line(REFINE)
	_fill(cards)


func is_refining() -> bool:
	return visible and _refine


func _fill(cards: Array[Dictionary]) -> void:
	if not visible:
		_frozen_before = get_tree().paused
	_ids.clear()
	_rows.clear()
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for card in cards:
		var id: StringName = card.get("id", &"")
		_ids.append(id)
		var button := _row(id, card)
		_list.add_child(button)
		_rows.append(button)
	_keys.text = UiFocus.keys_for(REFINE_KEYS if _refine else KEYS, _gamepad)
	visible = true
	get_tree().paused = true
	if not _rows.is_empty():
		_rows[0].grab_focus()


func close() -> void:
	if not visible:
		return
	_hide()
	closed.emit()


func is_open() -> bool:
	return visible


## The upgrades on the list, in order.
func ids() -> Array[StringName]:
	return _ids.duplicate()


func row(id: StringName) -> Button:
	return _list.get_node_or_null(NodePath("Row_%s" % id)) as Button


## Gives up `id`: chosen(), the list shut (the owner opens the choice of three).
func choose(id: StringName) -> bool:
	if not visible or not _ids.has(id):
		return false
	var refining := _refine
	_hide()
	if refining:
		refined.emit(id)
	else:
		chosen.emit(id)
	return true


func _hide() -> void:
	visible = false
	_refine = false
	get_tree().paused = _frozen_before
	_frozen_before = false


func _row(id: StringName, card: Dictionary) -> Button:
	var button := Button.new()
	button.name = "Row_%s" % id
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	PerkShopScreen._style_row(button)
	button.pressed.connect(choose.bind(id))
	# Rules §8э.2: the mouse never steals the focus from the stick.
	UiFocus.hover(button)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 16.0
	line.offset_right = -16.0
	line.add_theme_constant_override(&"separation", 16)
	button.add_child(line)
	var title := UiStyle.label(CardChoiceScreen.TITLE_FORMAT % str(card.get("title", "")), UiStyle.FONT_BODY)
	title.custom_minimum_size.x = 260.0
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_vertical = Control.SIZE_FILL
	line.add_child(title)
	# Task 67: its level (none for a card without: a teacher's perk).
	var level := HBoxContainer.new()
	level.name = "Level"
	level.custom_minimum_size.x = LEVEL_WIDTH
	level.add_theme_constant_override(&"separation", 8)
	level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(level)
	var level_info := LEVEL.info(card, int(card.get("count", 1)))
	if not level_info.is_empty():
		var pips := PIPS.new() as Control
		pips.name = "Pips"
		pips.set(&"top", int(level_info["top"]))
		pips.set(&"held", int(level_info["from"]))
		pips.set(&"level", int(level_info["level"]))
		pips.set(&"cap", int(level_info["cap"]))
		pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		level.add_child(pips)
		var word := UiStyle.label(LEVEL.caption(level_info), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
		word.name = "Word"
		word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		word.size_flags_vertical = Control.SIZE_FILL
		level.add_child(word)
	var effect := UiStyle.label(str(card.get("line", "")), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	effect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	effect.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	effect.size_flags_vertical = Control.SIZE_FILL
	effect.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(effect)
	return button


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
	panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(Color(INK, 0.55)))
	panel.custom_minimum_size.x = WIDTH
	centre.add_child(panel)
	var margin := UiStyle.margin(24)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 12)
	margin.add_child(column)
	_title = UiStyle.label(Strings.of(TITLE), UiStyle.FONT_TITLE, INK)
	_title.name = "Title"
	column.add_child(_title)
	_subtitle = UiStyle.label(Strings.of(SUBTITLE), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	_subtitle.name = "Subtitle"
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_subtitle)
	_list = VBoxContainer.new()
	_list.name = "Rows"
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override(&"separation", 4)
	column.add_child(_list)
	_keys = UiStyle.label(Strings.of(KEYS), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)
