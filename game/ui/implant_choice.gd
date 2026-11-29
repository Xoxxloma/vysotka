## The implant choice: up to three cards, picked with a mouse click or the keys
## 1, 2, 3. It only reports the pick through `chosen`. It opens after a cleared
## floor, or in the middle of one, when the player took the case of a carrier;
## then it says whom the part was taken from.
##
## It keeps working while the tree is paused: its owner (RunOverlay) always
## processes, and the game stands still during a choice in the middle of a floor.
##
## Mouse clicks are ignored for a short moment after the screen opens: the
## player is usually still clicking to attack when the last enemy dies.
class_name ImplantChoice
extends Control

signal chosen(index: int)

const CLICK_GUARD_SEC := 0.3
const CARD_SIZE := Vector2(400.0, 290.0)
const TITLE_CLEARED := "ЭТАЖ ЗАЧИЩЕН"
const TITLE_CASE := "ДЕТАЛЬ СНЯТА"

var _cards: Array[Button] = []
var _card_row: HBoxContainer
var _title: Label
var _note: Label
var _open_for: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _process(delta: float) -> void:
	if not visible or is_accepting_clicks():
		return
	_open_for += delta
	if is_accepting_clicks():
		_card_row.modulate = Color.WHITE


## `from_case`: the offer comes from the case of a carrier, in the middle of a
## floor. `note` says whom the part was taken from; empty shows no such line.
func show_offer(implants: Array[ImplantDef], from_case: bool = false, note: String = "") -> void:
	_title.text = TITLE_CASE if from_case else TITLE_CLEARED
	_note.text = note
	_note.visible = not note.is_empty()
	for card in _cards:
		_card_row.remove_child(card)
		card.queue_free()
	_cards.clear()
	for index in implants.size():
		var card := _make_card(index, implants[index])
		_card_row.add_child(card)
		_cards.append(card)
	_open_for = 0.0
	# Dimmed until clicks count, so the guard is visible, not a silent dead zone.
	_card_row.modulate = Color(1.0, 1.0, 1.0, 0.55)
	visible = true


func close() -> void:
	visible = false


func is_open() -> bool:
	return visible


func is_accepting_clicks() -> bool:
	return visible and _open_for >= CLICK_GUARD_SEC


func get_title_text() -> String:
	return _title.text


## Whom the part was taken from; empty when the line is not shown.
func get_note_text() -> String:
	return _note.text if _note.visible else ""


func card_count() -> int:
	return _cards.size()


func get_card(index: int) -> Button:
	return _cards[index] if index >= 0 and index < _cards.size() else null


## All the text on one card, for tests and screen readers.
func get_card_text(index: int) -> String:
	var card := get_card(index)
	if card == null:
		return ""
	var parts := PackedStringArray()
	for node in card.find_children("*", "Label", true, false):
		parts.append((node as Label).text)
	return "\n".join(parts)


## A pick from the keyboard. Keys are not used in the fight, so there is no guard.
func choose_by_key(index: int) -> bool:
	if not visible or index < 0 or index >= _cards.size():
		return false
	chosen.emit(index)
	return true


func _on_card_pressed(index: int) -> void:
	if is_accepting_clicks():
		chosen.emit(index)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = UiStyle.COLOR_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 18)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(column)

	_title = UiStyle.label(TITLE_CLEARED, UiStyle.FONT_TITLE, UiStyle.COLOR_ACCENT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_note = UiStyle.label("", UiStyle.FONT_BODY)
	_note.name = "Note"
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.visible = false
	column.add_child(_note)
	var hint := UiStyle.label("Выбери имплант: клик или клавиши 1, 2, 3", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)

	_card_row = HBoxContainer.new()
	_card_row.name = "Cards"
	_card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_row.add_theme_constant_override(&"separation", 24)
	_card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_card_row)


func _make_card(index: int, implant: ImplantDef) -> Button:
	var color := UiStyle.tag_color(implant.tag)
	var card := Button.new()
	card.name = "Card%d" % (index + 1)
	card.custom_minimum_size = CARD_SIZE
	# No keyboard focus: Space is the dash key and must never confirm a card.
	card.focus_mode = Control.FOCUS_NONE
	card.add_theme_stylebox_override(&"normal", UiStyle.panel_box(Color(color, 0.55)))
	card.add_theme_stylebox_override(&"hover", UiStyle.panel_box(color, Color(0.07, 0.09, 0.14, 0.97), 3))
	card.add_theme_stylebox_override(&"pressed", UiStyle.panel_box(color, Color(0.1, 0.13, 0.2, 0.97), 3))
	card.pressed.connect(_on_card_pressed.bind(index))

	var margin := UiStyle.margin(22)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 10)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	header.add_child(UiStyle.chip(str(index + 1), UiStyle.COLOR_TEXT, UiStyle.FONT_BODY))
	header.add_child(UiStyle.chip(UiStyle.tag_name(implant.tag), color))

	var title := UiStyle.label(implant.title, UiStyle.FONT_HEADING)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title)

	# A no-break space keeps "25 %" on one line.
	var text := UiStyle.label(implant.text.replace(" %", " %"), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(text)
	return card
