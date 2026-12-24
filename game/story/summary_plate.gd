## Rules §8н.8, §8н.15а-б, §8яж: the run's summary over the shelter after a return -
## the line (SUMMARY_LINE), the run's results, cards and what it opened, on the pause's
## plate; shut by E, a punch or Esc after LOCK_SEC (by itself after SHOW_SEC without results).
class_name SummaryPlate
extends CanvasLayer

signal closed

## The pause's inks and plates (§8н.3).
const PAUSE_KIT := preload("res://ui/pause_kit.gd")
const RunCards := preload("res://ui/run_cards.gd")
const UNLOCK := preload("res://ui/unlock_note.gd")
const ALARM_NOTE := preload("res://ui/alarm_note.gd")
const SHOW_SEC := 6.0
const LOCK_SEC := 1.0
const LAYER := 40
const LINE_KEY := "SUMMARY_LINE"
const LINE := "Ярус %d · комнат %d · лом +%d · психоз %d"
## Rules §8с.8: the line of a tier with a name (SUMMARY_LINE_NAMED).
const NAMED_KEY := "SUMMARY_LINE_NAMED"
const NAMED := "Ярус %d · %s · комнат %d · лом +%d · психоз %d"
const CLOSE_ACTIONS: Array[StringName] = [&"interact", &"punch", &"pause"]
## §8яж: its last line, how to shut it (the key by the device).
const CLOSE_KEY := &"STATS_CLOSE"
## The plate's top (px of the 1600 x 900 base, under the room's name).
const TOP := 84.0
## The line's parts and a tile's: «комнат 11» - its word and its number.
const PART_SEP := " · "
const TILE_PATTERN := "^(.*\\S)\\s+([+\\-]?\\d+)$"
## The results' values' width beside the cards (RunStatsView.value_width).
const VALUE_WIDTH_CARDS := 470.0
## The cards: a row's, the most shown.
const CARD_COLUMNS := 7
const CARDS_MOST := 14

var panel: PanelContainer
## The place of the line («Ярус 2 · Цеха»), its heading.
var label: Label
## The line's numbers, a tile each.
var tiles: HBoxContainer
## §8яж: the results and the line how to shut it (hidden with no results).
var stats: RunStatsView
## The run's cards.
var cards: RunCards
## What the run opened (hidden with none).
var unlock: UNLOCK
## §8яю.2: «Дом помнит», the tiers' alarms (hidden before the first win over the Three-faced one).
var alarm: ALARM_NOTE
var close_hint: Label
var _line: String = ""
var _open: bool = false
var _age: float = 0.0
## §8яж: results shown - it waits for the player, no SHOW_SEC.
var _held: bool = false


func _ready() -> void:
	layer = LAYER
	name = "SummaryPlate"
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.device_changed.connect(_write_close.unbind(1))
	panel = PanelContainer.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.position.y = TOP
	var style := PAUSE_KIT.panel_box()
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override(&"panel", style)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 12)
	panel.add_child(column)
	column.add_child(_head_row())
	column.add_child(_rule())
	unlock = UNLOCK.new()
	column.add_child(unlock)
	alarm = ALARM_NOTE.new()
	column.add_child(alarm)
	var body := HBoxContainer.new()
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override(&"separation", 36)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(body)
	stats = RunStatsView.new()
	stats.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(stats)
	cards = RunCards.new()
	cards.columns = CARD_COLUMNS
	cards.most = CARDS_MOST
	cards.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(cards)
	close_hint = PAUSE_KIT.ink_label("", UiStyle.FONT_SMALL, PAUSE_KIT.PAPER_DIM)
	close_hint.name = "Close"
	close_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(close_hint)
	add_child(panel)
	panel.visible = false


## The place's heading and the numbers' tiles, side by side.
func _head_row() -> HBoxContainer:
	var head := HBoxContainer.new()
	head.name = "Head"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override(&"separation", 40)
	label = PAUSE_KIT.ink_label("", UiStyle.FONT_HEADING + 6, PAUSE_KIT.INK_HEAD, true)
	label.name = "Line"
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(label)
	tiles = HBoxContainer.new()
	tiles.name = "Tiles"
	tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tiles.add_theme_constant_override(&"separation", 30)
	head.add_child(tiles)
	return head


## A thin ochre rule under the head.
func _rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.color = Color(PAUSE_KIT.INK_HEAD, 0.35)
	rule.custom_minimum_size.y = 2.0
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


## The line of `summary` (RunDirector.summary()).
static func line_of(summary: RunSummary) -> String:
	var text := String(TranslationServer.translate(LINE_KEY))
	if text == LINE_KEY or text.is_empty():
		text = LINE
	# Rules §8с.8: a tier with a name - «Ярус 2 · Цеха · комнат N ...» (tier 1 has none).
	if Tiers.def(summary.tier).name_key != &"" and not summary.tier_name.is_empty():
		var named := String(TranslationServer.translate(NAMED_KEY))
		if named.is_empty() or named == String(NAMED_KEY):
			named = NAMED
		return named % [summary.level, summary.tier_name, summary.rooms_done, summary.scrap, roundi(summary.psychosis)]
	return text % [summary.level, summary.rooms_done, summary.scrap, roundi(summary.psychosis)]


## `line` cut into its place and its tiles - [place, [[word, number], ...]]:
## a part ending in a number («комнат 11», «лом +140») a tile, the rest the place
## («Ярус 2 · Цеха»; a tier's own number stays in it). No tile: the whole line the place.
static func split_line(line: String) -> Array:
	var tile := RegEx.create_from_string(TILE_PATTERN)
	var place := PackedStringArray()
	var out: Array[Array] = []
	var parts := line.split(PART_SEP)
	for index in parts.size():
		var found: RegExMatch = tile.search(parts[index]) if index > 0 else null
		if found != null:
			out.append([found.get_string(1), found.get_string(2)])
		else:
			place.append(parts[index])
	return [PART_SEP.join(place), out]


## How to shut it, by the device touched last (§8э.3).
func _write_close() -> void:
	close_hint.text = Strings.hint(CLOSE_KEY, Settings.is_gamepad())


func show_summary(summary: RunSummary) -> void:
	_line = line_of(summary)
	var parts := split_line(_line)
	label.text = String(parts[0])
	_fill_tiles(parts[1])
	unlock.show_for(summary)
	alarm.show_now()
	# §8яж: the results under it, short; with them it waits for the player.
	cards.show_cards(summary.cards, summary.trophies)
	stats.value_width = VALUE_WIDTH_CARDS if cards.visible else RunStatsView.VALUE_WIDTH
	stats.show_stats(summary, RunStatsView.Mode.SHORT)
	_held = stats.visible
	close_hint.visible = _held
	_write_close()
	panel.visible = true
	# A Label never shrinks below its text: centred again on it.
	panel.reset_size()
	panel.position.x = (panel.get_viewport_rect().size.x - panel.size.x) * 0.5
	_open = true
	_age = 0.0


## A tile a number of the line: the number large in cream, its word under it.
func _fill_tiles(pairs: Array) -> void:
	for child in tiles.get_children():
		tiles.remove_child(child)
		child.queue_free()
	for pair: Array in pairs:
		var tile := VBoxContainer.new()
		tile.name = "Tile"
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_theme_constant_override(&"separation", -4)
		var number := PAUSE_KIT.ink_label(String(pair[1]), UiStyle.FONT_HEADING + 2, PAUSE_KIT.PAPER, true)
		number.name = "Number"
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(number)
		var word := PAUSE_KIT.ink_label(String(pair[0]), UiStyle.FONT_SMALL, PAUSE_KIT.PAPER_DIM)
		word.name = "Word"
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(word)
		tiles.add_child(tile)
	tiles.visible = not pairs.is_empty()


func is_open() -> bool:
	return _open


## What the run opened as the strip says it ("" none).
func unlock_text() -> String:
	return unlock.text() if unlock != null else ""


## The summary's line (§8н.8), as before the results.
func text() -> String:
	return _line


## §8яж: the results under it, row by row; "" with none.
func stats_text() -> String:
	return stats.get_text() if stats != null and stats.visible else ""


## The run's cards on it («Улучшения: «…» · …»); "" with none.
func cards_text() -> String:
	return cards.get_text() if cards != null else ""


## §8яж: it waits for E, a punch or Esc (results shown).
func is_held() -> bool:
	return _held


func close() -> void:
	if not _open:
		return
	_open = false
	panel.visible = false
	closed.emit()


func _process(delta: float) -> void:
	if not _open:
		return
	_age += delta
	if _age >= SHOW_SEC and not _held:
		close()
		return
	if _age < LOCK_SEC:
		return
	for action in CLOSE_ACTIONS:
		if Input.is_action_just_pressed(action):
			close()
			return


func _unhandled_input(event: InputEvent) -> void:
	# Esc after the first second shuts the summary, not the game into its pause.
	if _open and _age >= LOCK_SEC and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close()
