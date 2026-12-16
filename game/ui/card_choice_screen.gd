## The choice of cards (rules §8б.21, task 8): an upgrade after every second
## fighting room (§8б.13), an augmentation from an elite (§8б.7, game-developer2).
## The game stands still. Each card: the frame of its kind (CardFrame) with the
## name in «ёлочки» inside, one line of effect under it; an augmentation says
## «активная» or «пассивная — занимает камору, осечка»; a teacher's perk «перк
## учителя» in ochre (§8л.12). An extra answer under the cards when the owner
## gives one («В ЛОМ», §8л: «Перебросить (1)»).
## Task 30 (the author's tasks/30_perks.md; the lead's slice A): an
## augmentation with its icon (ChamberIcon, the drum's own) wears it in its
## frame - an active one's teal, a passive one's dim white - and its name under
## the frame; a trophy wears its own icon in its gear (task 55: its slot's on the
## drum, TrophySlots), its name under it. Slice B: an upgrade is its poster
## (tools/art/upgrade_posters.py: art/ui/posters/<id>.jpg, 2:3, a plain cream
## band POSTER_BAND of it at the bottom) with its name and its slogan (the
## scriptwriter's, UPGRADE_<ID>_SLOGAN in strings.csv) set in that band, its
## line of effect under the poster.
##
## Task 50: a «перепрошитый» augmentation's card ("overclocked": true, §8яу.6) is
## rimmed with static, its frame wears the overclock's toothed ring and a cold white
## line says its price («перепрошит: +10 психоза за выстрел»; task 64.5: a passive
## card is never overclocked, §8яу.4а).
## Task 67 (the cards' levels; the rarity and its OTK stamps gone with the copies): a
## card with a level (an upgrade, an augmentation; CardLevel's keys) shows a row under
## its name - three marks ●●○ (LevelPips: held, brought in our ochre, open, locked
## over this run's ceiling) and «новая» or «ур. 2 → 3»; under it «ур. 3 откроется
## позже» at the ceiling. A rise's line writes the numbers that grow «было → станет»
## (its "line_from"). A trophy, a rung, a crossing, a teacher's perk: no row.
##
## Keys: 1-N a card, X the extra answer; Space and Esc do nothing (§10.7: the
## dash by reflex; the choice is to be made) - but Esc (a pad's B) declines when
## the owner lets it (open's `can_leave`: the storekeeper's exchange, §8ш.3,
## task 30.1). The mouse, and a gamepad by focus and confirm. The keys are read
## in _input, ahead of the pause menu and the GUI.
##
## It knows no director: the owner opens it with open() and hears chosen(),
## extra_chosen() or left(); the screen closes itself on each. close() closes it
## from outside (the owner's offer ended past it).
class_name CardChoiceScreen
extends Control

## A card was chosen: its index in the cards given to open() and its "id".
signal chosen(index: int, id: StringName)
## The extra answer was chosen.
signal extra_chosen
## Esc where the owner lets the choice be declined: nothing chosen.
signal left

const NOTE_ACTIVE := &"CARD_ACTIVE"
const NOTE_PASSIVE := &"CARD_PASSIVE"
## Rules §8л.12 (task 17): an upgrade a task of the teacher's opened ("teacher": true).
const NOTE_TEACHER := &"CARD_TEACHER"
const TITLE_FORMAT := "«%s»"
const KEYS_TEXT := &"CARD_KEYS"
const KEYS_EXTRA_TEXT := "  ·  X — %s"
const KEYS_LEAVE_TEXT := &"CARD_KEYS_LEAVE"
## Tall enough for the longest card: five lines of effect («Рекуператор»), or two
## of effect and two of the kind under them («Встречный»), and a margin below.
## Task 50: 600 (was 500) - a «перепрошитый» augmentation's price under its kind's
## note, the longest style's path under it (test_ui_wired50 fits every card); no
## taller than a poster's card, so the screen is no taller than it was.
const CARD_SIZE := Vector2(330.0, 600.0)
## The gap between a card's lines (was 12: task 50's rarity row and price fit in).
const CARD_GAP := 8
## A card with no poster: its line in this many lines, its font down from
## FONT_BODY to FONT_SMALL less LINE_SHRINK («Гарпун»'s, «Пулемётная лента»'s).
const FRAME_LINES := 4
const CARD_MARGIN := 16.0
const CARD_MARGIN_BOTTOM := 28.0
const EMBLEM_SIZE := 200.0
## Task 30: an augmentation's icon in its frame, a share of the frame.
const ICON_SHARE := 0.56
## Slice B: the posters, their size on a card (2:3), their band's share (the
## tool's BAND), a poster card's size (its line of effect under the poster), the
## band's inks (a dark brown on the cream: no red) and type sizes; the name's
## size down to POSTER_NAME_MIN to fit.
const POSTER_DIR := "res://art/ui/posters/"
## Task 50: 240 x 360 (was 256 x 384) - the rarity's row under it in the card's
## old 600, the screen no taller (its keys' line over the HUD's hints).
const POSTER_SIZE := Vector2(240.0, 360.0)
const POSTER_BAND := 0.16
const CARD_SIZE_POSTER := Vector2(330.0, 600.0)
## The effect's line under a poster: in this many lines, its font down to FONT_SMALL
## less LINE_SHRINK (task 44: «Нанорем»'s room cap made it six at FONT_SMALL). Task 62.3:
## a line of POSTER_LINES_SHORT at FONT_SMALL plus one a pixel smaller in that many first
## («Амплитуда»'s «…выше кобальта»: the card's room for three under its marks).
const POSTER_LINES := 5
const LINE_SHRINK := 3
const POSTER_LINES_SHORT := 3
## Task 62.3: the overclock's note («сразу перепрошьёт «…»») a line, down to FONT_SMALL less this.
const NOTE_SHRINK := 4
const POSTER_INK := Color(0.17, 0.12, 0.08)
const POSTER_INK_SOFT := Color(0.33, 0.24, 0.15)
const POSTER_NAME_FONT := 21
const POSTER_NAME_MIN := 15
const POSTER_SLOGAN_FONT := 16
const POSTER_PAD := 10.0
const SLOGAN_KEY := "UPGRADE_%s_SLOGAN"
const NAME_WIDTH := 172.0
## A trophy's gear (§8щ.4): its name inside the inner ring (0.7 of the frame's
## half), no word wider; a long one's letters smaller, down to NAME_FONT_MIN.
const NAME_WIDTH_GEAR := 124.0
const NAME_FONT_MIN := 13
## The no-break space of the typesetting of a card's lines (typeset).
const NBSP := "\u00a0"
## A word this short at the end of a line keeps to the word before it («лечение на 10»).
const SHORT_LAST := 3
## Task 50: the overclock's marks (§8яу.6).
const OVERCLOCK := preload("res://ui/overclock_look.gd")
## Task 55 (§8яф.6): a trophy's icon in its card's gear - inside the gear's inner
## ring (0.7 of the frame), a share of the frame.
const TROPHY := preload("res://ui/trophy_slots.gd")
const TROPHY_ICON_SHARE := 0.46
## Task 67: the level's marks and words (CardLevel's keys of the card), the gap
## between the marks and the words, the ceiling's line a little smaller.
const PIPS := preload("res://ui/level_pips.gd")
const LEVEL := preload("res://ui/card_level.gd")
const LEVEL_GAP := 6
const LOCKED_SHRINK := 4
const CARD_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
const CARD_PAD_KEYS: Array[Key] = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5]
const EXTRA_KEY := KEY_X

var _cards: Array[Dictionary] = []
var _title: Label
var _row: HBoxContainer
var _extra: Button
var _keys: Label


## Rules §8э.3 (task 21): the keys' line by the device of the last input.
var _extra_text: String = ""
var _can_leave: bool = false


func _redraw_keys() -> void:
	if _keys != null:
		_keys.text = UiFocus.with_count(UiFocus.keys(KEYS_TEXT), _cards.size()) + (KEYS_EXTRA_TEXT % _extra_text if _extra != null and _extra.visible else "") \
			+ (UiFocus.keys(KEYS_LEAVE_TEXT) if _can_leave else "")


func _ready() -> void:
	Settings.device_changed.connect(func(_gamepad: bool) -> void: _redraw_keys())
	if name.is_empty() or name.begins_with("@"):
		name = "CardChoiceScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _can_leave and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		leave()
		return
	if event.is_action_pressed(&"pause"):
		# Esc: the choice is to be made, the screen stays.
		get_viewport().set_input_as_handled()
		return
	# Rules §8э.1 (task 21): the extra answer (В ЛОМ, a reroll) by the pad's X too.
	if event.is_action_pressed(&"ui_scrap") and _extra.visible:
		get_viewport().set_input_as_handled()
		choose_extra()
		return
	var key := event as InputEventKey
	if key == null:
		return
	var code := key.physical_keycode
	if code == KEY_SPACE:
		# Space is the dash, pressed by reflex, and Godot's ui_accept: it must not
		# choose the focused card. Enter and the pad's confirm do.
		get_viewport().set_input_as_handled()
		return
	if not key.pressed or key.echo:
		return
	var index := CARD_KEYS.find(code)
	if index < 0:
		index = CARD_PAD_KEYS.find(code)
	if index >= 0:
		get_viewport().set_input_as_handled()
		choose(index)
	elif code == EXTRA_KEY and _extra.visible:
		get_viewport().set_input_as_handled()
		choose_extra()


## Shows the cards: each {"id": StringName, "kind": CardFrame.UPGRADE / ACTIVE /
## PASSIVE / ELITE, "title": the name without quotes, "line": one line of effect,
## "note": a line under it (optional; an active or a passive one has its own)}.
## `extra_text`: the extra answer's button (X), none when empty. `can_leave`:
## Esc declines (left()).
func open(title: String, cards: Array[Dictionary], extra_text: String = "", can_leave: bool = false) -> void:
	_cards = cards.duplicate(true)
	_can_leave = can_leave
	_title.text = title
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	for index in _cards.size():
		_row.add_child(_with_style(_card(index, _cards[index]), _cards[index]))
	_extra.text = extra_text
	_extra.visible = not extra_text.is_empty()
	_extra_text = extra_text
	_redraw_keys()
	visible = true
	if not _cards.is_empty():
		card_button(0).grab_focus()


func close() -> void:
	visible = false
	_cards.clear()
	_can_leave = false


## Declines the choice: left() and the screen closes. False when it is closed or
## the owner did not let it.
func leave() -> bool:
	if not visible or not _can_leave:
		return false
	close()
	left.emit()
	return true


## True while Esc declines the cards shown.
func can_leave() -> bool:
	return visible and _can_leave


func is_open() -> bool:
	return visible


## The cards shown, as open() got them.
func cards() -> Array[Dictionary]:
	return _cards.duplicate(true)


## Chooses the card `index`: chosen() and the screen closes. False when it is closed or there is no such card.
func choose(index: int) -> bool:
	if not visible or index < 0 or index >= _cards.size():
		return false
	Events.sfx.emit(&"card_pick", Vector3.INF)  # Task 47.7b, No. 76.
	var id: StringName = _cards[index].get("id", &"")
	close()
	chosen.emit(index, id)
	return true


## The extra answer: extra_chosen() and the screen closes. False without one.
func choose_extra() -> bool:
	if not visible or not _extra.visible:
		return false
	close()
	extra_chosen.emit()
	return true


func card_button(index: int) -> Button:
	return _row.get_child(index) as Button if index >= 0 and index < _row.get_child_count() else null


func extra_button() -> Button:
	return _extra


## The `index`-th card's icon (task 30: an augmentation's); null for none.
func card_icon(index: int) -> ChamberIcon:
	var button := card_button(index)
	return button.find_child("Icon", true, false) as ChamberIcon if button != null else null


## Slice B: the poster of upgrade `id`; null for none.
static func poster_of(id: StringName) -> Texture2D:
	var path := POSTER_DIR + String(id) + ".jpg"
	return load(path) as Texture2D if id != &"" and ResourceLoader.exists(path) else null


## Slice B: the slogan of upgrade `id` (strings.csv); "" for none.
static func slogan_of(id: StringName) -> String:
	var key := StringName(SLOGAN_KEY % String(id).to_upper())
	var text := Strings.of(key)
	return "" if text == String(key) else text


## The `index`-th card's poster (slice B); null for none.
func card_poster(index: int) -> TextureRect:
	var button := card_button(index)
	return button.find_child("Poster", true, false) as TextureRect if button != null else null


## Slice B: a poster with `title` and `slogan` set in its cream band.
static func _poster(texture: Texture2D, title_text: String, slogan_text: String) -> TextureRect:
	var art := TextureRect.new()
	art.name = "Poster"
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.custom_minimum_size = POSTER_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band := VBoxContainer.new()
	band.name = "Band"
	band.anchor_left = 0.0
	band.anchor_right = 1.0
	band.anchor_top = 1.0 - POSTER_BAND
	band.anchor_bottom = 1.0
	band.offset_left = POSTER_PAD
	band.offset_right = -POSTER_PAD
	band.alignment = BoxContainer.ALIGNMENT_CENTER
	band.add_theme_constant_override(&"separation", 0)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(band)
	var title := UiStyle.label(title_text, POSTER_NAME_FONT, POSTER_INK)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override(&"font", HudDial.plate_font(true, false))
	title.add_theme_constant_override(&"outline_size", 0)
	_fit_line(title, POSTER_SIZE.x - POSTER_PAD * 2.0, POSTER_NAME_FONT, POSTER_NAME_MIN)
	band.add_child(title)
	var slogan := UiStyle.label(slogan_text, POSTER_SLOGAN_FONT, POSTER_INK_SOFT)
	slogan.name = "Slogan"
	slogan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slogan.add_theme_constant_override(&"outline_size", 0)
	slogan.visible = not slogan_text.is_empty()
	_fit_line(slogan, POSTER_SIZE.x - POSTER_PAD * 2.0, POSTER_SLOGAN_FONT, POSTER_NAME_MIN - 2)
	band.add_child(slogan)
	return art


## One line in `width`: its font smaller down to `least` while it is wider.
static func _fit_line(label: Label, width: float, most: int, least: int) -> void:
	var font := label.get_theme_font(&"font")
	var px := most
	while px > least and font != null and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	label.add_theme_font_size_override(&"font_size", px)


## Wrapped in `width`: its font smaller down to `least` while it takes more than `lines` lines.
static func _fit_lines(label: Label, width: float, lines: int, most: int, least: int) -> void:
	var font := label.get_theme_font(&"font")
	var px := most
	while px > least and font != null and font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, width, px).y > font.get_height(px) * lines + 0.5:
		px -= 1
	label.add_theme_font_size_override(&"font_size", px)


## Slice B: under a poster (its name on it) the line smaller, in POSTER_LINES lines
## (task 44: «Нанорем»'s room cap); the keys' line over the HUD's hints. Task 62.3: in
## POSTER_LINES_SHORT a pixel smaller when that is enough («Амплитуда»'s «…выше уровня
## кобальта»); `noted` (the overclock's note under it, a line of its own) a line fewer.
static func _fit_poster_line(line: Label, noted: bool, extra: int = 0) -> void:
	var font := line.get_theme_font(&"font")
	var wide := CARD_SIZE.x - 40.0
	if extra > 0 and not noted:
		# Task 67: the level's block over it (a rise's «было → станет» longer) - `extra` lines fewer.
		# Its room: POSTER_LINES - `extra` lines of the smallest poster line's height.
		var least := UiStyle.FONT_SMALL - LINE_SHRINK - extra
		var room := font.get_height(UiStyle.FONT_SMALL - LINE_SHRINK) * (POSTER_LINES - extra) + 0.5 if font != null else INF
		var px := UiStyle.FONT_SMALL
		while px > least and font != null and font.get_multiline_string_size(line.text, HORIZONTAL_ALIGNMENT_CENTER, wide, px).y > room:
			px -= 1
		line.add_theme_font_size_override(&"font_size", px)
		return
	if noted:
		_fit_lines(line, wide, POSTER_LINES_SHORT - 1, UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - LINE_SHRINK)
		return
	var short := _fits_in(line.text, font, wide, UiStyle.FONT_SMALL - 1, POSTER_LINES_SHORT + 1) and not _fits_in(line.text, font, wide, UiStyle.FONT_SMALL, POSTER_LINES_SHORT + 1)
	_fit_lines(line, wide, POSTER_LINES_SHORT if short else POSTER_LINES, UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - (1 if short else LINE_SHRINK))


## True when `text` in `font` at `px` wraps in `width` to fewer than `lines` lines.
static func _fits_in(text: String, font: Font, width: float, px: int, lines: int) -> bool:
	return font != null and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, px).y < font.get_height(px) * lines - 0.5


## The frame of the card `index`.
func card_frame(index: int) -> CardFrame:
	var button := card_button(index)
	return button.find_child("Frame", true, false) as CardFrame if button != null else null


## The note an augmentation's card shows by its kind; empty for an upgrade.
static func note_of(card: Dictionary) -> String:
	if card.has("note"):
		return str(card["note"])
	if card.get("teacher", false):
		return Strings.of(NOTE_TEACHER)
	match card.get("kind", CardFrame.UPGRADE):
		CardFrame.ACTIVE:
			return Strings.of(NOTE_ACTIVE)
		CardFrame.PASSIVE:
			return Strings.of(NOTE_PASSIVE)
	return ""


## The lead (И11's cards): no word of `label` wider than `width` - its letters
## smaller till each fits (NAME_FONT_MIN at least); the words wrap between them.
static func fit_words(label: Label, width: float) -> void:
	var font := label.get_theme_font(&"font")
	if font == null:
		font = ThemeDB.fallback_font
	var size := label.get_theme_font_size(&"font_size")
	for word in label.text.split(" ", false):
		while size > NAME_FONT_MIN and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			size -= 1
	label.add_theme_font_size_override(&"font_size", size)


## A card's line as it is printed: a dash keeps to the word before it, a number
## to its unit («0,3 с», «2,8 м»), a short last word to the one before it - no
## «—», «с» or «10» alone on a line. The words stay the catalog's.
static func typeset(text: String) -> String:
	var out := text.replace(" — ", NBSP + "— ")
	var units := RegEx.create_from_string("(\\d) ([см])(?=[\\s),.]|$)")
	out = units.sub(out, "$1" + NBSP + "$2", true)
	var last := out.rfind(" ")
	if last > 0 and out.length() - last - 1 <= SHORT_LAST:
		out = out.substr(0, last) + NBSP + out.substr(last + 1)
	return out


## All the text on the screen (for tests).
func get_text() -> String:
	var parts := PackedStringArray()
	for node in find_children("*", "Label", true, false):
		if (node as Label).visible:
			parts.append((node as Label).text)
	if _extra.visible:
		parts.append(_extra.text)
	return "\n".join(parts)


func _card(index: int, card: Dictionary) -> Button:
	var button := card_view(card, index)
	button.pressed.connect(choose.bind(index))
	button.focus_entered.connect(func() -> void: Events.sfx.emit(&"card_hover", Vector3.INF))  # Task 47.7b, No. 75.
	return button


## Card `card` as a choice shows it (its poster or frame, its name, its line, its
## notes) - the choice's own (`index` its key's number) or another screen's (-1:
## no key; task 47.2, the card a deal gave shown after it, EventChoiceScreen).
static func card_view(card: Dictionary, index: int = -1) -> Button:
	var kind: StringName = card.get("kind", CardFrame.UPGRADE)
	var button := Button.new()
	button.name = "Card%d" % (index + 1) if index >= 0 else "Card"
	button.custom_minimum_size = CARD_SIZE
	button.focus_mode = Control.FOCUS_ALL
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = CARD_MARGIN
	column.offset_right = -CARD_MARGIN
	column.offset_top = CARD_MARGIN
	column.offset_bottom = -CARD_MARGIN_BOTTOM
	column.add_theme_constant_override(&"separation", CARD_GAP)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var key := UiStyle.label(str(index + 1), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	key.name = "Key"
	key.visible = index >= 0
	column.add_child(key)
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(holder)
	var id := StringName(card.get("id", &""))
	var poster := poster_of(id) if kind == CardFrame.UPGRADE else null
	_card_art(button, column, holder, card, kind, id, poster)
	# Task 67: the level under the name (the poster's band, the frame's inside).
	var level_info := LEVEL.info(card)
	var level_lines := 0
	if not level_info.is_empty():
		var block := level_block(level_info)
		column.add_child(block)
		# The block a row (4 lines of effect under it), with its ceiling's own line 3.
		level_lines = 2 if level_takes_a_line(block) else 1
	var line := UiStyle.label(typeset(LEVEL.line_of(card)), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT)
	line.name = "Line"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = CARD_SIZE.x - 40.0
	if poster != null:
		_fit_poster_line(line, bool(card.get("note_overclock", false)), level_lines)
	else:
		_fit_lines(line, CARD_SIZE.x - 40.0, FRAME_LINES, UiStyle.FONT_BODY, UiStyle.FONT_SMALL - LINE_SHRINK)
	column.add_child(line)
	var note_text := note_of(card)
	# The kind's colour, lit: the muted teal of a passive one is a frame's, not a text's.
	# A teacher's perk (§8л.12): the ochre of our own.
	var note_color := CardFrame.color_of(kind).lightened(0.3) if kind != CardFrame.UPGRADE else UiStyle.COLOR_TEXT_DIM
	if card.get("teacher", false):
		note_color = Palette.ALLY
	elif card.get("note_overclock", false):
		note_color = OVERCLOCK.NOTE_COLOR  # Task 62.3: the overclock the card makes - the static's cold white.
	var note := UiStyle.label(typeset(note_text), UiStyle.FONT_SMALL, note_color)
	note.name = "Note"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = CARD_SIZE.x - 40.0
	note.visible = not note_text.is_empty()
	if card.get("note_overclock", false):
		_fit_lines(note, CARD_SIZE.x - 40.0, 1, UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - NOTE_SHRINK)
	column.add_child(note)
	if bool(card.get("overclocked", false)) and kind == CardFrame.ACTIVE:
		_overclocked(button, column)
	# Rules §8ц.8 (task 21): the house's guard against the card's module - grey.
	var guard := str(card.get("guard", ""))
	if not guard.is_empty():
		var grey := UiStyle.label(typeset(guard), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
		grey.name = "HouseGuard"
		grey.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grey.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grey.custom_minimum_size.x = CARD_SIZE.x - 40.0
		column.add_child(grey)
	return button


## §8яу.6: a «перепрошитый» augmentation's card - rimmed with static (task 57;
## was violet), its frame's toothed ring, its price's line in cold white.
static func _overclocked(button: Button, column: VBoxContainer) -> void:
	OVERCLOCK.style_card(button)
	var frame := button.find_child("Frame", true, false) as CardFrame
	if frame != null:
		frame.overclocked = true
	var text := OVERCLOCK.note()
	var tag := UiStyle.label(typeset(text), UiStyle.FONT_SMALL, OVERCLOCK.NOTE_COLOR)
	tag.name = "Overclock"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag.custom_minimum_size.x = CARD_SIZE.x - CARD_MARGIN * 2.0
	tag.visible = not text.is_empty()
	column.add_child(tag)


## Task 67: the level's block of `level_info` (CardLevel.info) - the marks and the
## words in a row, the ceiling's words a little smaller at the row's end, or on a line
## of their own under it when the row has no room for them (`width`); `ink` the held
## marks' and `word_color` the words' (the pause's paper gives its own).
static func level_block(level_info: Dictionary, ink: Color = PIPS.STEEL, word_color: Color = UiStyle.COLOR_TEXT_DIM, font_size: int = UiStyle.FONT_SMALL, width: float = CARD_SIZE.x - CARD_MARGIN * 2.0) -> VBoxContainer:
	var block := VBoxContainer.new()
	block.name = "Level"
	block.add_theme_constant_override(&"separation", 0)
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.name = "Row"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", LEVEL_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(row)
	var pips := PIPS.new() as Control
	pips.name = "Pips"
	pips.set(&"top", int(level_info["top"]))
	pips.set(&"held", int(level_info["from"]))
	pips.set(&"level", int(level_info["level"]))
	pips.set(&"cap", int(level_info["cap"]))
	pips.set(&"ink", ink)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pips)
	var word := UiStyle.label(LEVEL.caption(level_info), font_size, word_color)
	word.name = "Word"
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(word)
	var locked := UiStyle.label(LEVEL.locked_caption(level_info), font_size - LOCKED_SHRINK, word_color)
	locked.name = "Locked"
	locked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	locked.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	locked.visible = not locked.text.is_empty()
	var font := word.get_theme_font(&"font")
	var whole := PIPS.width_of(int(level_info["top"]), PIPS.RADIUS) + 2.0 + LEVEL_GAP * 2.0
	if font != null:
		whole += font.get_string_size(word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + font.get_string_size(locked.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - LOCKED_SHRINK).x
	(row if whole <= width else block).add_child(locked)
	return block


## Task 67: true when `block`'s ceiling words stand on a line of their own (a line
## more under the name).
static func level_takes_a_line(block: Control) -> bool:
	var locked := block.find_child("Locked", true, false) as Label
	return locked != null and locked.visible and locked.get_parent() == block


## card_view's picture: an upgrade's poster (its name and slogan on it), or the
## kind's frame with the name in it (an augmentation's icon, its name under).
static func _card_art(button: Button, column: VBoxContainer, holder: CenterContainer, card: Dictionary, kind: StringName, id: StringName, poster: Texture2D) -> void:
	if poster != null:
		# Task 30, slice B: the upgrade's poster, its name and its slogan in its
		# cream band; its line of effect under it as ever.
		button.custom_minimum_size = CARD_SIZE_POSTER
		holder.add_child(_poster(poster, TITLE_FORMAT % str(card.get("title", "")), slogan_of(id)))
	else:
		var frame := CardFrame.new()
		frame.name = "Frame"
		frame.kind = kind
		frame.custom_minimum_size = Vector2(EMBLEM_SIZE, EMBLEM_SIZE)
		holder.add_child(frame)
		var title := UiStyle.label(TITLE_FORMAT % str(card.get("title", "")), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT)
		title.name = "Title"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var trophy_art := TROPHY.texture_of(id, "") if kind == CardFrame.ELITE else null
		var name_width := NAME_WIDTH_GEAR if kind == CardFrame.ELITE and trophy_art == null else NAME_WIDTH
		fit_words(title, name_width)
		title.custom_minimum_size.x = name_width
		var augment := kind == CardFrame.ACTIVE or kind == CardFrame.PASSIVE
		if trophy_art != null:
			# Task 55: the trophy's icon in its gear, cold white - the one its slot
			# of the drum will wear; its name under the gear.
			frame.add_child(trophy_icon(trophy_art, EMBLEM_SIZE))
			title.custom_minimum_size.x = CARD_SIZE.x - 40.0
			column.add_child(title)
		elif augment and ChamberIcon.has_icon(id):
			# Task 30: its icon in the frame, its name under it.
			var icon := ChamberIcon.new()
			icon.name = "Icon"
			icon.id = id
			icon.kind = ChamberIcon.ACTIVE if kind == CardFrame.ACTIVE else ChamberIcon.PASSIVE
			icon.glow = 0.5
			icon.size = Vector2.ONE * EMBLEM_SIZE * ICON_SHARE
			icon.position = (Vector2(EMBLEM_SIZE, EMBLEM_SIZE) - icon.size) * 0.5
			frame.add_child(icon)
			title.custom_minimum_size.x = CARD_SIZE.x - 40.0
			column.add_child(title)
		else:
			title.size = Vector2(name_width, EMBLEM_SIZE * 0.6)
			title.position = (Vector2(EMBLEM_SIZE, EMBLEM_SIZE) - title.size) * 0.5
			frame.add_child(title)


## Task 55: a trophy's picture `art` for a gear `frame_side` across, centred in it,
## in the trophies' cold white (the pause's «Прокачка» shows it the same).
static func trophy_icon(art: Texture2D, frame_side: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = "TrophyIcon"
	icon.texture = art
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = CardFrame.ELITE_COLOR
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = Vector2.ONE * frame_side * TROPHY_ICON_SHARE
	icon.position = (Vector2.ONE * frame_side - icon.size) * 0.5
	return icon


## Rules §8яс.2 (task 44.5): the card's style and the path to it («Стрелок 2/3»,
## Styles.marked: upgrade/styles 1) under its emblem - pale, of no signal colour (no
## red, teal, violet or amber: a style is no danger, no hero's, no glitch's); none
## without one (a neutral card, a psychosis one, the knob 0).
func _with_style(button: Button, card: Dictionary) -> Button:
	var text := str(card.get("style", ""))
	var column := button.get_child(0) as VBoxContainer
	if text.is_empty() or column == null:
		return button
	var style := UiStyle.label(text, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	style.name = "Style"
	style.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(style)
	# Under the emblem (the key, its holder; a frame's title under them when it
	# has an icon; task 67 the level's block under the name first).
	var above := column.get_node_or_null(^"Level")
	if above == null:
		above = column.get_node_or_null(^"Title")
	column.move_child(style, above.get_index() + 1 if above != null else 2)
	return button


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = UiStyle.COLOR_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override(&"separation", 22)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(column)
	_title = UiStyle.label("", UiStyle.FONT_TITLE)
	_title.name = "Heading"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_row = HBoxContainer.new()
	_row.name = "Cards"
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override(&"separation", 24)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_row)
	_extra = Button.new()
	_extra.name = "Extra"
	_extra.custom_minimum_size = Vector2(340.0, 56.0)
	_extra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_extra.focus_mode = Control.FOCUS_ALL
	_extra.add_theme_font_size_override(&"font_size", UiStyle.FONT_BODY)
	_extra.visible = false
	_extra.pressed.connect(choose_extra)
	column.add_child(_extra)
	_keys = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)
