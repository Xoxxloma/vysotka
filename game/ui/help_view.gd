## «Как это работает»: the mechanics in the order the player meets them (SECTIONS, words HELP_<ID>_TITLE /
## HELP_<ID>_TEXT), titles listed left, the picked one's text right; shown by the pause and the settings.
## Cream and ochre as the pause. No class_name: preload("res://ui/help_view.gd").
extends HBoxContainer

## The pause's inks and plates (§8н.3).
const PAUSE_KIT := preload("res://ui/pause_kit.gd")
## Its sections in the order the player meets them.
const SECTIONS: Array[StringName] = [
	&"FIGHT", &"DRUM", &"CHAMBERS", &"MODULES", &"OVERCLOCK", &"PSY", &"LADDER",
	&"FLOOR", &"AMPOULE", &"BREAK", &"PHANTOM", &"ENEMY_ARMOR", &"HERO_ARMOR", &"CARDS",
	&"RARITY", &"WEAK", &"STYLES", &"BOSSES", &"TROPHY", &"ROOMS", &"NORMA", &"SCRAP", &"SHELTER", &"DEATH",
]
const LIST_WIDTH := 330.0
const TEXT_WIDTH := 720.0
const GAP := 28

var _list: VBoxContainer
var _heading: Label
var _text: Label
var _picked: int = 0


## The view `height` px tall (its list scrolls within it).
func _init(height: float = 520.0) -> void:
	name = "HelpView"
	add_theme_constant_override(&"separation", GAP)
	custom_minimum_size.y = height
	_build(height)


func _ready() -> void:
	Settings.device_changed.connect(func(_gamepad: bool) -> void: pick(_picked))
	pick(0)


static func title_key(id: StringName) -> StringName:
	return StringName("HELP_%s_TITLE" % id)


static func text_key(id: StringName) -> StringName:
	return StringName("HELP_%s_TEXT" % id)


## The words of section `id` as shown (its keys by the device now).
func words_of(id: StringName) -> String:
	return Settings.hint(Strings.of(text_key(id)), Settings.is_gamepad())


## Section `index` shown: its title lit in the list, its text on the right.
func pick(index: int) -> void:
	_picked = clampi(index, 0, SECTIONS.size() - 1)
	var id := SECTIONS[_picked]
	_heading.text = Strings.of(title_key(id))
	_text.text = words_of(id)
	for each in _list.get_child_count():
		var button := _list.get_child(each) as Button
		var lit := each == _picked
		button.add_theme_color_override(&"font_color", PAUSE_KIT.INK_HEAD if lit else PAUSE_KIT.PAPER_DIM)
		button.add_theme_color_override(&"font_focus_color", PAUSE_KIT.INK_HEAD if lit else PAUSE_KIT.PAPER)
		button.add_theme_color_override(&"font_hover_color", PAUSE_KIT.INK_HEAD if lit else PAUSE_KIT.PAPER)


## Section `id` is listed: the ampoule's only while the run gives ampoules.
static func _listed(id: StringName) -> bool:
	return id != &"AMPOULE" or roundi(PsychosisLoop.tuned(&"psychosis/ampoules")) > 0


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
		item.visible = _listed(SECTIONS[index])
		item.flat = true
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.focus_mode = Control.FOCUS_ALL
		item.add_theme_font_size_override(&"font_size", UiStyle.FONT_BODY)
		# The focus is the one picked: its ochre says it, so no white rim.
		item.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
		item.focus_entered.connect(pick.bind(index))
		item.pressed.connect(pick.bind(index))
		_list.add_child(item)
	var column := VBoxContainer.new()
	column.name = "Page"
	column.custom_minimum_size = Vector2(TEXT_WIDTH, height)
	column.add_theme_constant_override(&"separation", 14)
	add_child(column)
	_heading = PAUSE_KIT.ink_label("", UiStyle.FONT_HEADING + 4, PAUSE_KIT.INK_HEAD, true)
	_heading.name = "Heading"
	column.add_child(_heading)
	_text = PAUSE_KIT.ink_label("", UiStyle.FONT_BODY + 2, PAUSE_KIT.PAPER)
	_text.name = "Text"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = TEXT_WIDTH
	column.add_child(_text)
