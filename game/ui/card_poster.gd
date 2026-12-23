## An upgrade's poster (§8б.21) as the choice of cards and the pause's «Прокачка» both show it: the picture at
## its size, its name and slogan set in its cream band; and the fitting of a card's lines to their room. No class_name:
## preload("res://ui/card_poster.gd").
extends RefCounted

## The poster's size on a card (2:3, small enough for the level row under it), its band's share (the tool's BAND), the
## band's inks (a dark brown on the cream: no red) and type sizes; the name's size down to NAME_MIN to fit.
const SIZE := Vector2(240.0, 360.0)
const BAND := 0.16
const INK := Color(0.17, 0.12, 0.08)
const INK_SOFT := Color(0.33, 0.24, 0.15)
const NAME_FONT := 21
const NAME_MIN := 15
const SLOGAN_FONT := 16
const PAD := 10.0


## A poster with `title_text` and `slogan_text` set in its cream band.
static func poster(texture: Texture2D, title_text: String, slogan_text: String) -> TextureRect:
	var art := TextureRect.new()
	art.name = "Poster"
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.custom_minimum_size = SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band := VBoxContainer.new()
	band.name = "Band"
	band.anchor_left = 0.0
	band.anchor_right = 1.0
	band.anchor_top = 1.0 - BAND
	band.anchor_bottom = 1.0
	band.offset_left = PAD
	band.offset_right = -PAD
	band.alignment = BoxContainer.ALIGNMENT_CENTER
	band.add_theme_constant_override(&"separation", 0)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(band)
	var title := UiStyle.label(title_text, NAME_FONT, INK)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override(&"font", HudDial.plate_font(true, false))
	title.add_theme_constant_override(&"outline_size", 0)
	fit_line(title, SIZE.x - PAD * 2.0, NAME_FONT, NAME_MIN)
	band.add_child(title)
	var slogan := UiStyle.label(slogan_text, SLOGAN_FONT, INK_SOFT)
	slogan.name = "Slogan"
	slogan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slogan.add_theme_constant_override(&"outline_size", 0)
	slogan.visible = not slogan_text.is_empty()
	fit_line(slogan, SIZE.x - PAD * 2.0, SLOGAN_FONT, NAME_MIN - 2)
	band.add_child(slogan)
	return art


## One line in `width`: its font smaller down to `least` while it is wider.
static func fit_line(label: Label, width: float, most: int, least: int) -> void:
	var font := label.get_theme_font(&"font")
	var px := most
	while px > least and font != null and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	label.add_theme_font_size_override(&"font_size", px)


## Wrapped in `width`: its font smaller down to `least` while it takes more than `lines` lines.
static func fit_lines(label: Label, width: float, lines: int, most: int, least: int) -> void:
	var font := label.get_theme_font(&"font")
	var px := most
	while px > least and font != null and font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, width, px).y > font.get_height(px) * lines + 0.5:
		px -= 1
	label.add_theme_font_size_override(&"font_size", px)
