## Task 48.5 (the author: «карточка, которая после игры отображается, её бы тоже в
## общем дизайне отрисовать»): the run's cards at its end - on the shelter's
## summary plate (SummaryPlate) and on EndScreen - as the pause's «Прокачка» draws
## them (pause_build_screen.gd): an upgrade's poster top (CardChoiceScreen's
## posters), a card with none its frame with its name's first letter, «×N» on one
## taken again, its name under it; «Улучшения» over them. Only shown: no focus, no
## mouse. From the summary's "cards" ({id: times}, RunDirector.summary(), in the
## order taken); the first `most` shown, «и ещё N» for the rest beside «Улучшения»;
## hidden with none.
extends VBoxContainer

const HEAD_KEY := &"BUILD_UPGRADES"
const TIMES := "×%d"
## A card: its art's box (a poster's top: 2:3 less its band), a frame's side, its
## name's lines.
const ART_SIZE := Vector2(72.0, 90.0)
const FRAME_SIZE := 64.0
## A name's box (wider than the art) and lines; a word wider still - its letters
## smaller down to NAME_FONT_MIN (fit_name), never cut («Сервошарнир», «Туполинский»).
const NAME_WIDTH := 96.0
const NAME_FONT := UiStyle.FONT_SMALL - 3
const NAME_FONT_MIN := 12
## The words' outline and the wrap's own margin, kept free in a name's box (px).
const NAME_SLACK := 8.0
const NAME_LINES := 2
const NAME_HEIGHT := 36.0
const GAP := 10

## Cards a row, and the most shown (the rest «и ещё N»).
var columns: int = 6
var most: int = 12

var _head: Label
var _grid: GridContainer
var _more: Label
var _ids: Array[StringName] = []


func _init() -> void:
	name = "RunCards"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 8)
	var top := HBoxContainer.new()
	top.name = "Top"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override(&"separation", 14)
	add_child(top)
	_head = PauseOverlay.ink_label(Strings.of(HEAD_KEY), UiStyle.FONT_BODY, PauseOverlay.INK_HEAD)
	_head.name = "Head"
	top.add_child(_head)
	_more = PauseOverlay.ink_label("", UiStyle.FONT_SMALL, PauseOverlay.PAPER_DIM)
	_more.name = "More"
	_more.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(_more)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_theme_constant_override(&"h_separation", GAP)
	_grid.add_theme_constant_override(&"v_separation", GAP)
	add_child(_grid)
	visible = false


## Fills it from `cards` ({id: times}); hidden with none.
func show_cards(cards: Dictionary) -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_ids.clear()
	_grid.columns = maxi(columns, 1)
	for id: Variant in cards.keys():
		var times := int(cards[id])
		if times <= 0:
			continue
		if _ids.size() < most:
			_grid.add_child(card_view(StringName(id), times))
		_ids.append(StringName(id))
	var rest := _ids.size() - mini(_ids.size(), most)
	_more.text = RunStatsView.fmt(RunStatsView.DAMAGE_MORE, [rest]) if rest > 0 else ""
	_more.visible = rest > 0
	visible = not _ids.is_empty()


## The cards' ids, all of them, in order (tests).
func ids() -> Array[StringName]:
	return _ids.duplicate()


## The cards shown (tests): each card's node (its "Art" a poster's top, or its "Frame").
func views() -> Array[Node]:
	return _grid.get_children()


## «Улучшения: «Карепин» ×2 · «Синапс»» - its words for the screens' get_text; "" none.
func get_text() -> String:
	if not visible:
		return ""
	var names := PackedStringArray()
	for view in _grid.get_children():
		names.append(String(view.get_meta(&"words", "")))
	var line := "%s: %s" % [_head.text, " · ".join(names)]
	return line + (" · " + _more.text if _more.visible else "")


## A card as «Прокачка» draws it, small: its art (a poster's top, or a frame with
## its name's first letter), «×N», its name under it.
static func card_view(id: StringName, times: int) -> Control:
	var card := Upgrades.card(id)
	var title := String(card["title"])
	var column := VBoxContainer.new()
	column.name = "Card_%s" % id
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 4)
	column.set_meta(&"words", "«%s»%s" % [title, " " + TIMES % times if times > 1 else ""])
	var art_box := Control.new()
	art_box.custom_minimum_size = ART_SIZE
	art_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(art_box)
	var poster := CardChoiceScreen.poster_of(id)
	if poster != null:
		var top := AtlasTexture.new()
		top.atlas = poster
		top.region = Rect2(0.0, 0.0, poster.get_width(), poster.get_height() * (1.0 - CardChoiceScreen.POSTER_BAND))
		var art := TextureRect.new()
		art.name = "Art"
		art.texture = top
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_box.add_child(art)
	else:
		art_box.add_child(_frame(card["kind"], title.left(1).to_upper()))
	if times > 1:
		var chip := UiStyle.chip(TIMES % times, PauseOverlay.INK_HEAD, UiStyle.FONT_SMALL - 2)
		chip.name = "Times"
		chip.add_theme_color_override(&"font_color", PauseOverlay.PAPER)
		# On a poster's light: its plate dark, solid.
		var plate := UiStyle.chip_box(PauseOverlay.INK_HEAD)
		plate.bg_color = Color(UiStyle.COLOR_PANEL, 0.92)
		plate.content_margin_left = 6.0
		plate.content_margin_right = 6.0
		chip.add_theme_stylebox_override(&"normal", plate)
		chip.position = Vector2(ART_SIZE.x - 40.0, 3.0)
		art_box.add_child(chip)
	var name_label := PauseOverlay.ink_label(title, NAME_FONT, PauseOverlay.PAPER)
	name_label.name = "Name"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.max_lines_visible = NAME_LINES
	name_label.custom_minimum_size = Vector2(NAME_WIDTH, NAME_HEIGHT)
	fit_name(name_label)
	column.add_child(name_label)
	return column


## No word of a card's name wider than its box: the letters smaller till each fits
## (NAME_FONT_MIN at least); the words wrap between them.
static func fit_name(label: Label) -> void:
	var font := label.get_theme_font(&"font")
	if font == null:
		font = ThemeDB.fallback_font
	var px := NAME_FONT
	for word in label.text.split(" ", false):
		while px > NAME_FONT_MIN and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > NAME_WIDTH - NAME_SLACK:
			px -= 1
	label.add_theme_font_size_override(&"font_size", px)


## A card's frame (CardFrame) of `kind` centred in the art's box, `letters` in it.
static func _frame(kind: StringName, letters: String) -> CardFrame:
	var frame := CardFrame.new()
	frame.name = "Frame"
	frame.kind = kind
	frame.size = Vector2.ONE * FRAME_SIZE
	frame.position = (ART_SIZE - frame.size) * 0.5
	var mark := PauseOverlay.ink_label(letters, roundi(FRAME_SIZE * 0.42), PauseOverlay.PAPER, true)
	mark.name = "Mark"
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.size = frame.size
	frame.add_child(mark)
	return frame
