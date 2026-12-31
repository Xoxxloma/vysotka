## «Перемена» (§8л.13): in a rest room, the upgrades taken as the cards they came as - small in a grid, the one in focus
## large beside it (its poster, its level, its line of effect). The one chosen goes and the usual choice of three of its
## kind (§8б.14, CardChoiceScreen), a level lower, comes in its place. Once a rest, tree paused; Esc/B/Start - no swap.
## The grid scrolls when it is taller than the screen: by the focus, the wheel, its bar. Frame, heading, focus and bar
## in Palette.UI_HEAD. The screen of the run's swap offer (ui/screens.gd): its cards, the one chosen its answer, shut -
## closed.
class_name UpgradeSwapScreen
extends OfferScreen

## §8э.3: the device of an input event (the keys' line follows it).
const GROUP := &"upgrade_swap"
const TITLE := &"SWAP_TITLE"
const SUBTITLE := &"SWAP_SUBTITLE"
const KEYS := &"SWAP_KEYS"
const SMALL_CARD := preload("res://ui/small_card.gd")
const INK := Palette.UI_HEAD
const SWAP_OFFER := preload("res://run/director/swap_offer.gd")
## A small card's art, px across, and the gap between two.
const ART_WIDTH := 160.0
const CARD_GAP := 12
## The grid's columns: as few as keep the cards in WHOLE_ROWS rows, within these; past the most it scrolls.
const WHOLE_ROWS := 2
const COLUMNS_LEAST := 3
const COLUMNS_MOST := 6
const BAR_WIDTH := 12.0
## The panel's inner margin, its place off the screen's top and foot, the gaps in it.
const PAD := 24
const SCREEN_MARGIN := 20.0
const SEPARATION := 12
const DETAIL_GAP := 28
const STEPS: Dictionary[Key, Side] = {KEY_W: SIDE_TOP, KEY_S: SIDE_BOTTOM, KEY_A: SIDE_LEFT, KEY_D: SIDE_RIGHT}

## The offer shown (null while shut).
var _offer: SWAP_OFFER
var _ids: Array[StringName] = []
var _cards: Array[Dictionary] = []
var _buttons: Array[Button] = []
var _frozen_before: bool = false
var _scroll: ScrollContainer
var _grid: GridContainer
var _detail: Control
var _keys: Label
var _title: Label
var _subtitle: Label


func _ready() -> void:
	if name.is_empty() or name.begins_with("@"):
		name = "UpgradeSwapScreen"
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	Settings.device_changed.connect(_refresh_keys.unbind(1))


## §8э.3: the keys' line by the device of the last input.
func _refresh_keys() -> void:
	_keys.text = UiFocus.keys(KEYS)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
		return
	var key := event as InputEventKey
	if key == null:
		return
	if key.physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		return
	if key.pressed and STEPS.has(key.physical_keycode):
		get_viewport().set_input_as_handled()
		_step(STEPS[key.physical_keycode])


## The focus to the card on `side` of the one that has it, as the arrows and the stick go; the first with none.
func _step(side: Side) -> void:
	if _buttons.is_empty():
		return
	var index := _buttons.find(get_viewport().gui_get_focus_owner())
	_buttons[_neighbour(index, side) if index >= 0 else 0].grab_focus()


## The index of the card on `side` of card `index` in the grid, itself at the grid's edge. Down onto a row that is not
## full - its last card.
func _neighbour(index: int, side: Side) -> int:
	var columns := _grid.columns
	var column := index % columns
	var last := _buttons.size() - 1
	match side:
		SIDE_LEFT:
			return index - 1 if column > 0 else index
		SIDE_RIGHT:
			return index + 1 if column < columns - 1 and index < last else index
		SIDE_TOP:
			return index - columns if index >= columns else index
	return mini(index + columns, last) if index - column + columns <= last else index


## Shows the swap offer's upgrades: each {"id", "title", "line", "count"} (Upgrades.card; a bare count is read as
## its level). Another kind is not this screen's.
func show_offer(offer: Offer) -> bool:
	var swap := offer as SWAP_OFFER
	if swap == null:
		return false
	_offer = swap
	_title.text = Strings.of(TITLE)
	_subtitle.text = Strings.of(SUBTITLE)
	_fill(swap.cards)
	return true


func _fill(cards: Array[Dictionary]) -> void:
	if not visible:
		_frozen_before = get_tree().paused
	_ids.clear()
	_cards = cards
	_buttons.clear()
	_clear(_grid)
	for index in cards.size():
		var card := cards[index]
		var id: StringName = card.get("id", &"")
		_ids.append(id)
		var button := SMALL_CARD.build("Card_%s" % id, card, int(card.get("count", 1)), ART_WIDTH, true)
		button.pressed.connect(choose.bind(id))
		button.focus_entered.connect(_show_detail.bind(index))
		# Rules §8э.2: the mouse never steals the focus from the stick; nor from the keys as the grid scrolls under it.
		UiFocus.hover_moved(button)
		_grid.add_child(button)
		_buttons.append(button)
	_refresh_keys()
	_lay_grid()
	_clear(_detail)
	visible = true
	get_tree().paused = true
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


## The grid by its cards: its columns, each card's neighbours, its room - whole, or what the screen has for it.
func _lay_grid() -> void:
	var count := _buttons.size()
	_grid.columns = clampi(ceili(float(count) / WHOLE_ROWS), COLUMNS_LEAST, COLUMNS_MOST)
	for index in count:
		for side: Side in STEPS.values():
			_buttons[index].set_focus_neighbor(side, _buttons[index].get_path_to(_buttons[_neighbour(index, side)]))
	var card := SMALL_CARD.size_of(ART_WIDTH)
	var rows := ceili(float(count) / _grid.columns)
	var whole := rows * (card.y + CARD_GAP) - CARD_GAP
	_scroll.scroll_vertical = 0
	_scroll.custom_minimum_size = Vector2(_grid.columns * (card.x + CARD_GAP) + BAR_WIDTH, card.y)
	var room := get_viewport_rect().size.y - SCREEN_MARGIN * 2.0 - _height_without_grid()
	_scroll.custom_minimum_size.y = clampf(whole, card.y, maxf(room, card.y))


## The panel's height that is not the grid's: its margins, its heading and lines (the subtitle's wrapped in the width it
## is about to get: a hidden screen is not laid yet).
func _height_without_grid() -> float:
	var width := _scroll.custom_minimum_size.x + DETAIL_GAP + _detail.custom_minimum_size.x
	var subtitle := _subtitle.get_theme_font(&"font").get_multiline_string_size(_subtitle.text, HORIZONTAL_ALIGNMENT_LEFT, width, UiStyle.FONT_BODY).y
	return PAD * 2.0 + SEPARATION * 3.0 + _title.get_combined_minimum_size().y + subtitle + _keys.get_combined_minimum_size().y


## Card `index` large beside the grid, as the choice of cards shows it.
func _show_detail(index: int) -> void:
	_clear(_detail)
	var view := CardChoiceScreen.card_view(_cards[index])
	view.focus_mode = Control.FOCUS_NONE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.add_child(view)


static func _clear(holder: Control) -> void:
	for child in holder.get_children():
		holder.remove_child(child)
		child.queue_free()


## Esc: shut with no swap.
func back() -> void:
	close()


## Shut with no swap: its offer closed.
func close() -> void:
	if not visible:
		return
	var offer := _hide()
	if offer != null:
		offer.close()


## The upgrades shown, in order.
func ids() -> Array[StringName]:
	return _ids.duplicate()


## The small card of upgrade `id`; null for none.
func row(id: StringName) -> Button:
	return _grid.get_node_or_null(NodePath("Card_%s" % id)) as Button


## Gives up `id`: the screen shut, its offer answered (the run opens the choice of three).
func choose(id: StringName) -> bool:
	if not visible or not _ids.has(id):
		return false
	var offer := _hide()
	if offer != null:
		offer.choose(id)
	return true


## Shut: the tree as it was; the offer it showed (null none).
func _hide() -> SWAP_OFFER:
	visible = false
	get_tree().paused = _frozen_before
	_frozen_before = false
	_shut_hold()
	var offer := _offer
	_offer = null
	return offer


func _build_ui() -> void:
	var centre := UiStyle.modal_centre(self)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(Color(INK, 0.55)))
	centre.add_child(panel)
	var margin := UiStyle.margin(PAD)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", SEPARATION)
	margin.add_child(column)
	_title = UiStyle.label(Strings.of(TITLE), UiStyle.FONT_TITLE, INK)
	_title.name = "Title"
	column.add_child(_title)
	_subtitle = UiStyle.label(Strings.of(SUBTITLE), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	_subtitle.name = "Subtitle"
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_subtitle)
	column.add_child(_build_body())
	_keys = UiStyle.label(Strings.of(KEYS), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)


## The grid in its scroll and, beside it, the room of the card in focus.
func _build_body() -> HBoxContainer:
	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override(&"separation", DETAIL_GAP)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	UiStyle.scroll_bar(_scroll.get_v_scroll_bar(), INK, BAR_WIDTH)
	body.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_grid.add_theme_constant_override(&"h_separation", CARD_GAP)
	_grid.add_theme_constant_override(&"v_separation", CARD_GAP)
	_scroll.add_child(_grid)
	_detail = Control.new()
	_detail.name = "Detail"
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.custom_minimum_size = CardChoiceScreen.CARD_SIZE
	body.add_child(_detail)
	return body
