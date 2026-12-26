## Colours, sizes and style boxes shared by the run UI, so every screen is styled
## from one place.
class_name UiStyle
extends RefCounted

const COLOR_TEXT := Color(0.9, 0.95, 1.0)
const COLOR_TEXT_DIM := Color(0.58, 0.66, 0.76)
const COLOR_PANEL := Color(0.035, 0.045, 0.075, 0.94)
const COLOR_DIM := Color(0.0, 0.0, 0.02, 0.6)
## A neutral accent: pale steel, none of the signal colours (Palette).
const COLOR_ACCENT := Color(0.72, 0.8, 0.95)
## The end of a run is not a danger: a neutral warning, not red.
const COLOR_DEATH := Palette.ORANGE
## A warning that is not a danger (the install of the level is spent).
const COLOR_WARN := Palette.ORANGE

const COLOR_HEALTH := Palette.GREEN
## Low health is a danger: red, one of the two reds of the interface.
const COLOR_HEALTH_LOW := Palette.DANGER
## The dash is the hero's: his teal.
const COLOR_DASH := Palette.HERO
const COLOR_PIP_EMPTY := Color(0.55, 0.62, 0.72, 0.4)
## What cannot be taken yet: an off row's text, a locked mark.
const COLOR_LOCKED := Color(0.5, 0.54, 0.6)
## A choice row's faint fill and its text's inset from the row's sides.
const COLOR_ROW := Color(1.0, 1.0, 1.0, 0.035)
const ROW_MARGIN := 14

## Text sizes at the 1600 x 900 base. 18 is the smallest that carries information.
const FONT_SMALL := 18
const FONT_BODY := 20
const FONT_HEADING := 28
const FONT_TITLE := 46
## words_of: a Chinese sign with the stops after it, or signs up to a space or such a sign.
const WORD := "[\\x{2e80}-\\x{9fff}\\x{f900}-\\x{faff}\\x{ff00}-\\x{ffef}][\\x{3001}\\x{3002}\\x{ff01}\\x{ff0c}\\x{ff1a}\\x{ff1b}\\x{ff1f}]*|[^ \\x{2e80}-\\x{9fff}\\x{f900}-\\x{faff}\\x{ff00}-\\x{ffef}]+"


static func panel_box(border: Color, background: Color = COLOR_PANEL, border_width: int = 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(0.0)
	return box


## A small filled label background (key hints).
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


## A modal's back, added to `host`: a dim over the screen that takes every click beside the panel (the
## game is on pause) and the centre for the panel, returned.
static func modal_centre(host: Node, dim_color: Color = COLOR_DIM) -> CenterContainer:
	screen_dim(host, dim_color)
	return screen_centre(host)


## The dim of a modal over the whole screen, added to `host`: it takes every click beside the panel.
static func screen_dim(host: Node, dim_color: Color = COLOR_DIM) -> ColorRect:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = dim_color
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(dim)
	return dim


## A centre over the whole of `host` for a panel, added to it; clicks go through it.
static func screen_centre(host: Node) -> CenterContainer:
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(centre)
	return centre


## A choice list's row button: flat, framed in `accent` on focus and press, its text dim when it is off.
static func row_button(button: Button, accent: Color) -> void:
	var normal := panel_box(Color(0.0, 0.0, 0.0, 0.0), COLOR_ROW, 0)
	var focus := panel_box(accent, Color(accent, 0.12), 2)
	var pressed := panel_box(accent, Color(accent, 0.22), 2)
	var off := panel_box(Color(0.0, 0.0, 0.0, 0.0), Color(1.0, 1.0, 1.0, 0.015), 0)
	for box: StyleBoxFlat in [normal, focus, pressed, off]:
		box.content_margin_left = float(ROW_MARGIN)
		box.content_margin_right = float(ROW_MARGIN)
	button.add_theme_stylebox_override(&"normal", normal)
	button.add_theme_stylebox_override(&"hover", normal)
	button.add_theme_stylebox_override(&"focus", focus)
	button.add_theme_stylebox_override(&"pressed", pressed)
	button.add_theme_stylebox_override(&"hover_pressed", pressed)
	button.add_theme_stylebox_override(&"disabled", off)
	for colour: StringName in [&"font_color", &"font_focus_color", &"font_hover_color", &"font_pressed_color"]:
		button.add_theme_color_override(colour, COLOR_TEXT)
	button.add_theme_color_override(&"font_disabled_color", COLOR_LOCKED)


## A list's scroll bar seen on the panel's dark: its way faint, its grip in `accent`, `width` px across.
static func scroll_bar(bar: ScrollBar, accent: Color, width: float) -> void:
	bar.custom_minimum_size.x = width
	bar.add_theme_stylebox_override(&"scroll", panel_box(Color(accent, 0.0), Color(accent, 0.14), 0))
	bar.add_theme_stylebox_override(&"grabber", panel_box(accent, Color(accent, 0.75), 0))
	for state: StringName in [&"grabber_highlight", &"grabber_pressed"]:
		bar.add_theme_stylebox_override(state, panel_box(accent, accent, 0))


## One line in `width`: its letters `most` high, smaller down to `least` while it is wider.
static func fit_line(line: Label, width: float, most: int, least: int) -> void:
	var font := line.get_theme_font(&"font")
	var px := most
	while px > least and font != null and font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	line.add_theme_font_size_override(&"font_size", px)


## No word of `of` wider than `width` - its letters smaller till each fits (`least` at least); the words wrap
## between them, with `at_hyphens` at their hyphens too.
static func fit_words(of: Label, width: float, least: int, at_hyphens: bool = false) -> void:
	var font := of.get_theme_font(&"font")
	if font == null:
		font = ThemeDB.fallback_font
	var size := of.get_theme_font_size(&"font_size")
	for word in words_of(of.text.replace("-", "- ") if at_hyphens else of.text):
		while size > least and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			size -= 1
	of.add_theme_font_size_override(&"font_size", size)


## The parts of `text` a line is not broken inside: its words, and each Chinese sign by itself - that text has no
## spaces.
static func words_of(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for found in RegEx.create_from_string(WORD).search_all(text):
		out.append(found.get_string())
	return out


## Minutes and seconds: 65.4 -> "1:05".
static func clock_text(seconds: float) -> String:
	var whole := maxi(roundi(seconds), 0)
	@warning_ignore("integer_division")
	return "%d:%02d" % [whole / 60, whole % 60]
