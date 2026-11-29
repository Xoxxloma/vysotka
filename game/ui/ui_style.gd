## Colours, sizes and style boxes shared by the run UI, so every screen is styled
## from one place.
class_name UiStyle
extends RefCounted

const COLOR_TEXT := Color(0.9, 0.95, 1.0)
const COLOR_TEXT_DIM := Color(0.58, 0.66, 0.76)
const COLOR_PANEL := Color(0.035, 0.045, 0.075, 0.94)
const COLOR_DIM := Color(0.0, 0.0, 0.02, 0.6)
const COLOR_ACCENT := Color(0.1, 0.9, 1.0)
const COLOR_VICTORY := Color(0.35, 1.0, 0.6)
const COLOR_DEATH := Color(1.0, 0.25, 0.5)

const COLOR_HEALTH := Color(0.35, 1.0, 0.6)
const COLOR_HEALTH_LOW := Color(1.0, 0.25, 0.5)
const COLOR_AMMO := Color(1.0, 0.82, 0.2)
const COLOR_DASH := Color(0.1, 0.9, 1.0)
const COLOR_PIP_EMPTY := Color(0.55, 0.62, 0.72, 0.4)
## Where the enemies are (the arrow towards the nearest one): their own body colour.
const COLOR_ENEMY := Color(1.0, 0.25, 0.9)
## The hunt: the house is looking for the player.
const COLOR_HUNT := Color(1.0, 0.55, 0.15)
## A loudspeaker is calling. One colour for the call in the whole game: the
## speaker's own lamp, the arrow that points at it and the countdown.
const COLOR_HUNT_CALL := Loudspeaker.ALARM
## The colours that mean one thing in the whole game (levels design, rule 12):
## green is an exit, yellow an alarm, blue an implant. Nothing else uses them on a level.
const COLOR_EXIT := Color(0.2, 1.0, 0.45)
const COLOR_ALARM := Loudspeaker.ALARM
const COLOR_IMPLANT := ImplantCase.COLOR

## Text sizes at the 1600 x 900 base. 18 is the smallest that carries information.
const FONT_SMALL := 18
const FONT_BODY := 20
const FONT_HEADING := 28
const FONT_TITLE := 46

const TAG_NAMES: Dictionary[StringName, String] = {
	&"gun": "СТВОЛ", &"melee": "УДАР", &"dash": "РЫВОК", &"body": "ТЕЛО",
}
## The group is always written out too: colour is never the only signal.
const TAG_COLORS: Dictionary[StringName, Color] = {
	&"gun": Color(1.0, 0.82, 0.2),
	&"melee": Color(1.0, 0.3, 0.65),
	&"dash": Color(0.1, 0.9, 1.0),
	&"body": Color(0.35, 1.0, 0.6),
}


static func tag_name(tag: StringName) -> String:
	return TAG_NAMES.get(tag, String(tag).to_upper())


static func tag_color(tag: StringName) -> Color:
	return TAG_COLORS.get(tag, COLOR_ACCENT)


static func panel_box(border: Color, background: Color = COLOR_PANEL, border_width: int = 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(0.0)
	return box


## A small filled label background (implant group chips, key hints).
static func chip_box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color, 0.16)
	box.border_color = color
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 3.0
	box.content_margin_bottom = 3.0
	return box


static func label(text: String, font_size: int, color: Color = COLOR_TEXT) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override(&"font_size", font_size)
	node.add_theme_color_override(&"font_color", color)
	node.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	node.add_theme_constant_override(&"outline_size", 4)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func chip(text: String, color: Color, font_size: int = FONT_SMALL) -> Label:
	var node := label(text, font_size, color)
	node.add_theme_stylebox_override(&"normal", chip_box(color))
	return node


static func margin(all: int) -> MarginContainer:
	var node := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		node.add_theme_constant_override(side, all)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Minutes and seconds: 65.4 -> "1:05".
static func clock_text(seconds: float) -> String:
	var whole := maxi(roundi(seconds), 0)
	@warning_ignore("integer_division")
	return "%d:%02d" % [whole / 60, whole % 60]
