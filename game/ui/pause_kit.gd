## The pause's inks and plates (§8н.3), which its screens, the settings, the menus and the plates over the game write
## in: a cream for the words, its dim, and the UI's muted ochre (Palette.UI_HEAD, never the three's gold) for the
## headings, the focus and the leading style. No white, no signal colour. Knows no screen.
## No class_name: preload("res://ui/pause_kit.gd").
extends RefCounted

const PAPER := Color(0.92, 0.89, 0.76)
const PAPER_DIM := Color(0.66, 0.63, 0.55)
const INK_HEAD := Palette.UI_HEAD
## The word of «Назад».
const BACK_KEY := &"SET_BACK"


## A button of the menus (the main menu, the pause and its screens, the warning, the settings): a flat dark row,
## cream words, our ochre's frame when focused - none of the signal colours.
static func style_button(button: Button, font_size: int = UiStyle.FONT_HEADING) -> void:
	var normal := UiStyle.panel_box(Color(0.0, 0.0, 0.0, 0.0), Color(1.0, 1.0, 1.0, 0.05), 0)
	var focus := UiStyle.panel_box(INK_HEAD, Color(INK_HEAD, 0.16), 2)
	var pressed := UiStyle.panel_box(INK_HEAD, Color(INK_HEAD, 0.28), 2)
	var off := UiStyle.panel_box(Color(0.0, 0.0, 0.0, 0.0), Color(1.0, 1.0, 1.0, 0.02), 0)
	for box: StyleBoxFlat in [normal, focus, pressed, off]:
		box.content_margin_left = 14.0
		box.content_margin_right = 14.0
	button.add_theme_stylebox_override(&"normal", normal)
	button.add_theme_stylebox_override(&"hover", normal)
	button.add_theme_stylebox_override(&"focus", focus)
	button.add_theme_stylebox_override(&"pressed", pressed)
	button.add_theme_stylebox_override(&"hover_pressed", pressed)
	button.add_theme_stylebox_override(&"disabled", off)
	button.add_theme_font_size_override(&"font_size", font_size)
	for colour: StringName in [&"font_color", &"font_focus_color", &"font_hover_color", &"font_pressed_color"]:
		button.add_theme_color_override(colour, PAPER)
	button.add_theme_color_override(&"font_disabled_color", PAPER_DIM)
	button.focus_mode = Control.FOCUS_ALL


## A label in one of the inks (`bold`: the plate's heavy face).
static func ink_label(text: String, font_size: int, color: Color, bold: bool = false) -> Label:
	var label := UiStyle.label(text, font_size, color)
	if bold:
		label.add_theme_font_override(&"font", HudDial.plate_font(true, false))
	return label


## The foot of a pause's screen, the last row of `column`: «Назад» for the mouse (Back, it calls `close`) and the
## line of its keys (Keys, the screen writes it).
static func back_row(column: Container, close: Callable) -> HBoxContainer:
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override(&"separation", 24)
	column.add_child(bottom)
	var back := Button.new()
	back.name = "Back"
	back.text = Strings.of(BACK_KEY)
	back.custom_minimum_size = Vector2(200.0, 46.0)
	style_button(back, UiStyle.FONT_BODY + 2)
	back.pressed.connect(close)
	UiFocus.hover(back)
	bottom.add_child(back)
	var keys := ink_label("", UiStyle.FONT_SMALL, PAPER_DIM)
	keys.name = "Keys"
	keys.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(keys)
	return bottom


## The plate of the pause's screens: the panel's dark, solid (the HUD does not show through), our ochre's rim.
static func panel_box() -> StyleBoxFlat:
	return UiStyle.panel_box(Color(INK_HEAD, 0.7), Color(UiStyle.COLOR_PANEL, 1.0), 2)
