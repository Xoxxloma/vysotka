## Task 62.3 (the author, 15 Dec 2026: «кажется всю эту механику должны рассказывать в
## убежище и где то в настройках еще раз объясняться»): «Как это работает» - the
## mechanics in the order the player meets them (SECTIONS; their words HELP_<ID>_TITLE
## and HELP_<ID>_TEXT of the strings table, the scriptwriter's, the game's keys in them
## by Settings.hint). Their titles a list on the left, the one picked its text on the
## right: the arrows, the stick or the mouse go along the list, the text follows the
## focus. The pause's «Как это работает» (pause_help_screen.gd) and the settings' tab
## of that name show it. Cream and ochre, as the pause (no white). No class_name:
## preload("res://ui/help_view.gd").
extends HBoxContainer

## Its sections in the order the player meets them (the drafts' §3).
const SECTIONS: Array[StringName] = [
	&"FIGHT", &"DRUM", &"SPIN", &"CHAMBERS", &"MODULES", &"OVERCLOCK", &"PSY", &"LADDER",
	&"FLOOR", &"AMPOULE", &"BREAK", &"PHANTOM", &"ENEMY_ARMOR", &"HERO_ARMOR", &"CARDS",
	&"RARITY", &"STYLES", &"TROPHY", &"ROOMS", &"NORMA", &"SCRAP", &"SHELTER", &"DEATH",
]
const LIST_WIDTH := 330.0
const TEXT_WIDTH := 720.0
const GAP := 28

var _list: VBoxContainer
var _heading: Label
var _text: Label
var _picked: int = 0
var _gamepad: bool = false


## The view `height` px tall (its list scrolls within it).
func _init(height: float = 520.0) -> void:
	name = "HelpView"
	add_theme_constant_override(&"separation", GAP)
	custom_minimum_size.y = height
	_build(height)


func _ready() -> void:
	_gamepad = Settings.is_gamepad()
	Settings.device_changed.connect(func(gamepad: bool) -> void:
		_gamepad = gamepad
		pick(_picked))
	pick(0)


static func title_key(id: StringName) -> StringName:
	return StringName("HELP_%s_TITLE" % id)


static func text_key(id: StringName) -> StringName:
	return StringName("HELP_%s_TEXT" % id)


## The words of section `id` as shown (its keys by the device now).
func words_of(id: StringName) -> String:
	return Settings.hint(Strings.of(text_key(id)), _gamepad)


## Section `index` shown: its title lit in the list, its text on the right.
func pick(index: int) -> void:
	_picked = clampi(index, 0, SECTIONS.size() - 1)
	var id := SECTIONS[_picked]
	_heading.text = Strings.of(title_key(id))
	_text.text = words_of(id)
	for each in _list.get_child_count():
		var button := _list.get_child(each) as Button
		var lit := each == _picked
		button.add_theme_color_override(&"font_color", PauseOverlay.INK_HEAD if lit else PauseOverlay.PAPER_DIM)
		button.add_theme_color_override(&"font_focus_color", PauseOverlay.INK_HEAD if lit else PauseOverlay.PAPER)
		button.add_theme_color_override(&"font_hover_color", PauseOverlay.INK_HEAD if lit else PauseOverlay.PAPER)


## The section shown now (its index in SECTIONS).
func picked() -> int:
	return _picked


## The text shown now (the tests).
func text() -> String:
	return _text.text


## The list's button of section `index` (the first: the focus as the view opens).
func button(index: int = 0) -> Button:
	return _list.get_child(index) as Button if index >= 0 and index < _list.get_child_count() else null


func _build(height: float) -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "List"
	scroll.custom_minimum_size = Vector2(LIST_WIDTH, height)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "Titles"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 2)
	scroll.add_child(_list)
	for index in SECTIONS.size():
		var item := Button.new()
		item.name = "Section_%s" % SECTIONS[index]
		item.text = Strings.of(title_key(SECTIONS[index]))
		item.flat = true
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.focus_mode = Control.FOCUS_ALL
		item.add_theme_font_size_override(&"font_size", UiStyle.FONT_BODY)
		# The focus is the one picked: its ochre says it (no white rim, the pause's «без белого»).
		item.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
		item.focus_entered.connect(pick.bind(index))
		item.pressed.connect(pick.bind(index))
		_list.add_child(item)
	var column := VBoxContainer.new()
	column.name = "Page"
	column.custom_minimum_size = Vector2(TEXT_WIDTH, height)
	column.add_theme_constant_override(&"separation", 14)
	add_child(column)
	_heading = PauseOverlay.ink_label("", UiStyle.FONT_HEADING + 4, PauseOverlay.INK_HEAD, true)
	_heading.name = "Heading"
	column.add_child(_heading)
	_text = PauseOverlay.ink_label("", UiStyle.FONT_BODY + 2, PauseOverlay.PAPER)
	_text.name = "Text"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = TEXT_WIDTH
	column.add_child(_text)
