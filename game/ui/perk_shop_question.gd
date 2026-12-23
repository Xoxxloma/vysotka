## The engineer's reset asked first (§8л.6), in place of the list: «Сбросить …?», what it keeps (all
## but the notebook) and its two answers.
extends VBoxContainer

## «Да»: reset.
signal confirmed
## «Нет»: back to the list.
signal cancelled

const KIT := preload("res://ui/perk_shop_kit.gd")
const RESET_QUESTION := &"SHOP_RESET_QUESTION"
const RESET_NOTE := &"SHOP_RESET_NOTE"
const RESET_YES := &"SHOP_RESET_YES"
const RESET_NO := &"SHOP_RESET_NO"

var _ask: Label
var _yes: Button


func _init() -> void:
	name = "ResetQuestion"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 18)
	visible = false
	add_child(_spacer(40.0))
	_ask = UiStyle.label("", UiStyle.FONT_HEADING)
	_ask.name = "Ask"
	_ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_ask)
	var note := UiStyle.label(Strings.of(RESET_NOTE), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	note.name = "Note"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(note)
	var answers := HBoxContainer.new()
	answers.name = "Answers"
	answers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	answers.alignment = BoxContainer.ALIGNMENT_CENTER
	answers.add_theme_constant_override(&"separation", 32)
	add_child(answers)
	_yes = _answer("Yes", RESET_YES, confirmed.emit)
	answers.add_child(_yes)
	answers.add_child(_answer("No", RESET_NO, cancelled.emit))
	add_child(_spacer(40.0))


## The question of a reset returning `refund` scrap.
func ask_of(refund: int) -> void:
	_ask.text = Strings.of(RESET_QUESTION) % refund


func focus_yes() -> void:
	_yes.grab_focus()


static func _answer(node_name: String, text: StringName, pick: Callable) -> Button:
	var button := KIT.flat_button(node_name, Strings.of(text), UiStyle.FONT_HEADING)
	button.custom_minimum_size = Vector2(220.0, 56.0)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(pick)
	return button


static func _spacer(height: float) -> Control:
	var space := Control.new()
	space.custom_minimum_size.y = height
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return space
