## Task 48.5 (the author: «карточка, которая после игры отображается, её бы тоже в
## общем дизайне отрисовать»): the run's cards at its end - on the shelter's
## summary plate (SummaryPlate) and on EndScreen - as the pause's «Прокачка» draws
## them (pause_build_screen.gd): an upgrade's poster top (CardChoiceScreen's
## posters), a card with none its frame with its name's first letter, its level's
## marks at its foot (task 67: the copies' «×N» became a level), its name under it; «Улучшения» over them. Only shown: no focus, no
## mouse. From the summary's "cards" ({id: times}, RunDirector.summary(), in the
## order taken); the first `most` shown, «и ещё N» for the rest beside «Улучшения»;
## hidden with none.
## Task 55 (§8яф.6): the bosses' trophies' four slots as the run ended (the
## summary's "trophies": the slots' ids) - a group of their own on the heading's
## line, at its right (the plate no taller: it stands over «Дом помнит»), the held
## ones' names beside the sockets; none while no trophy was taken. The names keep
## to a box NAMES_WIDTH wide (the final pass: «Код вахты» · «Перекур» reached the
## plate's edge, «Таран-привод» · «Встречный план» is a third longer): one line
## while it fits, else packed in lines of smaller letters (names_lines), a name
## never cut nor shortened; the row as tall as its sockets whatever the lines.
extends VBoxContainer

const TROPHY := preload("res://ui/trophy_slots.gd")
## A slot's socket in the row.
const SLOT_SIDE := 28.0
## The trophies' names' box (px): a line of them no wider; in more lines than one
## their letters NAMES_FONT_LINES, the lines this much closer.
const NAMES_WIDTH := 190.0
const NAMES_FONT_LINES := UiStyle.FONT_SMALL - 5
const NAMES_LINE_GAP := -4
const NAMES_SEP := " · "

const HEAD_KEY := &"BUILD_UPGRADES"
const TIMES := "×%d"
## Task 67: the level's marks on a card's art (their radius).
const PIPS := preload("res://ui/level_pips.gd")
const LEVEL := preload("res://ui/card_level.gd")
const LEVEL_PIP := 3.5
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
var _slots: HBoxContainer
var _slot_ids: Array[StringName] = []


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
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	_slots = HBoxContainer.new()
	_slots.name = "Trophies"
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots.add_theme_constant_override(&"separation", 6)
	top.add_child(_slots)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_theme_constant_override(&"h_separation", GAP)
	_grid.add_theme_constant_override(&"v_separation", GAP)
	add_child(_grid)
	visible = false


## Fills it from `cards` ({id: times}) and `trophies` (the four slots' ids, &"" an
## empty one); hidden with neither.
func show_cards(cards: Dictionary, trophies: Array = []) -> void:
	_show_trophies(trophies)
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
	_head.visible = not _ids.is_empty()
	visible = not _ids.is_empty() or _slots.visible


## Task 55: the trophies' group - «Трофеи», the four sockets, the held ones' names.
func _show_trophies(trophies: Array) -> void:
	for child in _slots.get_children():
		_slots.remove_child(child)
		child.queue_free()
	_slot_ids.clear()
	for id: Variant in trophies:
		if ModuleDb.is_trophy(StringName(id)):
			_slot_ids.append(StringName(id))
	_slots.visible = not _slot_ids.is_empty()
	if not _slots.visible:
		return
	var head := PauseOverlay.ink_label(TROPHY.heading(), UiStyle.FONT_BODY, PauseOverlay.INK_HEAD)
	head.name = "Head"
	_slots.add_child(head)
	for index in Drum.TROPHY_SLOTS:
		var view := TROPHY.View.new()
		view.name = "Slot_%d" % index
		view.info = TROPHY.info_of(trophies, index)
		view.custom_minimum_size = Vector2.ONE * SLOT_SIDE
		view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_slots.add_child(view)
	_slots.add_child(_names_view())


## The held trophies' names beside the sockets: a box as tall as a socket (the row
## no taller for two lines), the words centred on it - one line of NAME_FONT while
## it fits NAMES_WIDTH, else names_lines' in NAMES_FONT_LINES.
func _names_view() -> Control:
	var names := PauseOverlay.ink_label(trophies_text(), NAME_FONT, PauseOverlay.PAPER)
	names.name = "Names"
	var font := names.get_theme_font(&"font")
	if font == null:
		font = ThemeDB.fallback_font
	var width := font.get_string_size(names.text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT).x
	if width > NAMES_WIDTH:
		var titles := PackedStringArray()
		for id in _slot_ids:
			titles.append("«%s»" % ModuleDb.get_def(id).title)
		var px := NAMES_FONT_LINES
		var lines := names_lines(titles, font, px, NAMES_WIDTH)
		# A name wider than the box by itself: its letters smaller, never below the cards' smallest.
		while px > NAME_FONT_MIN and _widest(lines, font, px) > NAMES_WIDTH:
			px -= 1
			lines = names_lines(titles, font, px, NAMES_WIDTH)
		names.text = "\n".join(lines)
		names.add_theme_font_size_override(&"font_size", px)
		names.add_theme_constant_override(&"line_spacing", NAMES_LINE_GAP)
		width = _widest(lines, font, px)
	# The words' own height never the row's: centred on a box a socket tall.
	var box := Control.new()
	box.name = "NamesBox"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(ceilf(width), SLOT_SIDE)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(names)
	names.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	names.grow_vertical = Control.GROW_DIRECTION_BOTH
	names.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return box


## `titles` packed in lines no wider than `width` in letters of `px`: «A» · «B» on a
## line while both fit, the separator kept at the line's end; a name is never cut.
static func names_lines(titles: PackedStringArray, font: Font, px: int, width: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for index in titles.size():
		var word := titles[index] + (NAMES_SEP.rstrip(" ") if index < titles.size() - 1 else "")
		var longer := word if line.is_empty() else line + " " + word
		if not line.is_empty() and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
			lines.append(line)
			longer = word
		line = longer
	if not line.is_empty():
		lines.append(line)
	return lines


static func _widest(lines: PackedStringArray, font: Font, px: int) -> float:
	var most := 0.0
	for line in lines:
		most = maxf(most, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return most


## The trophies shown, tier 1's boss's first (tests).
func trophies() -> Array[StringName]:
	return _slot_ids.duplicate()


## «Код вахты» · «Перекур» - the held trophies' names; "" none.
func trophies_text() -> String:
	var names := PackedStringArray()
	for id in _slot_ids:
		names.append("«%s»" % ModuleDb.get_def(id).title)
	return " · ".join(names)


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
	var lines := PackedStringArray()
	if not _ids.is_empty():
		var names := PackedStringArray()
		for view in _grid.get_children():
			names.append(String(view.get_meta(&"words", "")))
		lines.append("%s: %s" % [_head.text, " · ".join(names)] + (" · " + _more.text if _more.visible else ""))
	if not _slot_ids.is_empty():
		lines.append("%s: %s" % [TROPHY.heading(), trophies_text()])
	return "\n".join(lines)


## A card as «Прокачка» draws it, small: its art (a poster's top, or a frame with
## its name's first letter), its level's marks, its name under it.
static func card_view(id: StringName, times: int) -> Control:
	var card := Upgrades.held_card(id, times)  # Task 67 (game-developer): the run's level, not the last apply's.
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
	# Task 67: its level's marks at its art's foot (the copies' «×N» became a level).
	var level_info := LEVEL.info(card, times)
	if not level_info.is_empty():
		art_box.add_child(_level_plate(level_info))
	var name_label := PauseOverlay.ink_label(title, NAME_FONT, PauseOverlay.PAPER)
	name_label.name = "Name"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.max_lines_visible = NAME_LINES
	name_label.custom_minimum_size = Vector2(NAME_WIDTH, NAME_HEIGHT)
	fit_name(name_label)
	column.add_child(name_label)
	return column


## Task 67: a dark plate at the art's foot with `level_info`'s marks (LevelPips), held
## in the paper's cream.
static func _level_plate(level_info: Dictionary) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.name = "Level"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := UiStyle.chip_box(PauseOverlay.PAPER_DIM)
	box.bg_color = Color(UiStyle.COLOR_PANEL, 0.88)
	box.set_content_margin_all(2.0)
	plate.add_theme_stylebox_override(&"panel", box)
	var pips := PIPS.new() as Control
	pips.name = "Pips"
	pips.set(&"radius", LEVEL_PIP)
	pips.set(&"top", int(level_info["top"]))
	pips.set(&"held", int(level_info["from"]))
	pips.set(&"level", int(level_info["level"]))
	pips.set(&"cap", int(level_info["cap"]))
	pips.set(&"ink", PauseOverlay.PAPER)
	plate.add_child(pips)
	plate.size = Vector2(PIPS.width_of(int(level_info["top"]), LEVEL_PIP) + 2.0, LEVEL_PIP * 2.0 + 2.0) + Vector2.ONE * 4.0
	plate.position = Vector2(3.0, ART_SIZE.y - plate.size.y - 3.0)
	return plate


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
