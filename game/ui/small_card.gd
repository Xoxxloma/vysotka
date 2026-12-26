## An upgrade taken as a small card: its art (its poster's top, or its frame with its name's first letter), its level's
## marks on a dark plate at the art's foot, its name under it - a button framed in the interface's ochre while it has the
## focus. The pause's «Прокачка» and «Перемена» lay their grids with it; the bare button and the frame serve the pause's
## other cells too. No class_name: preload("res://ui/small_card.gd").
extends RefCounted

const CARD_POSTER := preload("res://ui/card_poster.gd")
const KIT := preload("res://ui/pause_kit.gd")
const PIPS := preload("res://ui/level_pips.gd")
const LEVEL := preload("res://ui/card_level.gd")
## The art's height to its width: a poster is 2:3, its cream band is off.
const ART_RATIO := 1.5 * (1.0 - CARD_POSTER.BAND)
## A frame's side in an art box (a share of its width), its letter's height (a share of the frame's side).
const FRAME_SHARE := 0.873
const LETTER_SHARE := 0.42
## The name under the art: its lines, the room kept for them, and how much of the box no word takes - a word of the
## box's whole width breaks.
const NAME_LINES := 2
const NAME_ROOM := 50.0
const NAME_SLACK := 1.0
const NAME_FONT := UiStyle.FONT_SMALL - 2
## The name's two lines closer than the font has them: clear of the focus's rim.
const NAME_LINE_GAP := -4
## The button's rim round what is in it, the gap between its art and its name.
const RIM := 4.0
const GAP := 4
## The level's plate: its marks' radius, its place off the art's corner, its own margin, the gap before its words.
const PIP := 4.5
const PLATE_INSET := 4.0
const PLATE_MARGIN := 3.0
const PLATE_ALPHA := 0.88
const WORD_GAP := 6


## The size of the art's box `width` wide.
static func art_size(width: float) -> Vector2:
	return Vector2(width, floorf(width * ART_RATIO))


## The whole button of a card with its art `width` wide.
static func size_of(width: float) -> Vector2:
	return art_size(width) + Vector2(RIM * 2.0, NAME_ROOM + RIM * 2.0)


## The card of upgrade `card` (Upgrades.card's form) named `node_name`, its art `width` wide. `times`: the copies held,
## for a card that says no level; `worded`: «ур. N» by the marks.
static func build(node_name: String, card: Dictionary, times: int, width: float, worded: bool = false) -> Button:
	var button := bare(node_name, size_of(width) - Vector2.ONE * RIM * 2.0)
	var column := button.get_child(0) as VBoxContainer
	var title := str(card.get("title", ""))
	var box := art_size(width)
	var art_box := Control.new()
	art_box.custom_minimum_size = box
	art_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(art_box)
	var id: StringName = card.get("id", &"")
	var poster := CardChoiceScreen.poster_of(id)
	if poster != null:
		art_box.add_child(_poster_top(poster))
	else:
		var kind: StringName = card.get("kind", CardKind.UPGRADE)
		art_box.add_child(frame(kind, width * FRAME_SHARE, box, title.left(1).to_upper()))
	var level_info := LEVEL.info(card, times)
	if not level_info.is_empty():
		art_box.add_child(_level_plate(level_info, worded))
	var name_label := KIT.ink_label(title, NAME_FONT, KIT.PAPER)
	name_label.name = "Name"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.max_lines_visible = NAME_LINES
	name_label.add_theme_constant_override(&"line_spacing", NAME_LINE_GAP)
	name_label.custom_minimum_size.x = width
	UiStyle.fit_words(name_label, width - NAME_SLACK, CardChoiceScreen.NAME_FONT_MIN)
	column.add_child(name_label)
	return button


## A flat button for `inside` px of things in its column (its first child).
static func bare(node_name: String, inside: Vector2) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = inside + Vector2.ONE * RIM * 2.0
	button.focus_mode = Control.FOCUS_ALL
	var plain := UiStyle.panel_box(Color(0.0, 0.0, 0.0, 0.0), Color(1.0, 1.0, 1.0, 0.0), 0)
	var lit := UiStyle.panel_box(KIT.INK_HEAD, Color(KIT.INK_HEAD, 0.12), 2)
	for state: StringName in [&"normal", &"hover", &"disabled"]:
		button.add_theme_stylebox_override(state, plain)
	for state: StringName in [&"focus", &"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(state, lit)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = RIM
	column.offset_top = RIM
	column.offset_right = -RIM
	column.offset_bottom = -RIM
	column.add_theme_constant_override(&"separation", GAP)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	return button


## A card's frame (CardFrame) of `kind`, `side` px, centred in `box`, `letters` in it.
static func frame(kind: StringName, side: float, box: Vector2, letters: String) -> CardFrame:
	var out := CardFrame.new()
	out.name = "Frame"
	out.kind = kind
	out.size = Vector2.ONE * side
	out.position = (box - out.size) * 0.5
	if not letters.is_empty():
		var mark := KIT.ink_label(letters, roundi(side * LETTER_SHARE), KIT.PAPER, true)
		mark.name = "Mark"
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.size = out.size
		out.add_child(mark)
	return out


## The marks of `level_info` (CardLevel.info), the held ones in the paper's cream.
static func pips(level_info: Dictionary) -> PIPS:
	var out: PIPS = PIPS.new()
	out.name = "Pips"
	out.radius = PIP
	out.top = level_info["top"]
	out.held = level_info["from"]
	out.level = level_info["level"]
	out.cap = level_info["cap"]
	out.ink = KIT.PAPER
	return out


## A poster's picture over its band, filling the art's box.
static func _poster_top(poster: Texture2D) -> TextureRect:
	var top := AtlasTexture.new()
	top.atlas = poster
	top.region = Rect2(0.0, 0.0, poster.get_width(), poster.get_height() * (1.0 - CARD_POSTER.BAND))
	var art := TextureRect.new()
	art.name = "Art"
	art.texture = top
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art


## The level's marks (`worded`: and «ур. N») on a dark plate in the art's lower left corner: it grows from there.
static func _level_plate(level_info: Dictionary, worded: bool) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.name = "Level"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := UiStyle.chip_box(KIT.PAPER_DIM)
	back.bg_color = Color(UiStyle.COLOR_PANEL, PLATE_ALPHA)
	back.set_content_margin_all(PLATE_MARGIN)
	plate.add_theme_stylebox_override(&"panel", back)
	plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	plate.offset_left = PLATE_INSET
	plate.offset_top = -PLATE_INSET
	plate.offset_right = PLATE_INSET
	plate.offset_bottom = -PLATE_INSET
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", WORD_GAP)
	plate.add_child(row)
	row.add_child(pips(level_info))
	if worded:
		var word := KIT.ink_label(LEVEL.caption(level_info), NAME_FONT, KIT.PAPER)
		word.name = "Word"
		row.add_child(word)
	return plate
