## Rules §8л.5 (task 17, D-054): the screen of one of the three in the shelter -
## the doctor's and the engineer's permanent upgrades, the teacher's notebook
## (§8л.12: his purchases, the tasks of the pages bought, the pages of lore).
## E in a talk to any of the three opens it («E — улучшения», «E — тетрадь»);
## the game stands still (the tree paused, put back as the screen found it); Esc
## closes it and the talk goes on.
##
## The ally's name in the ochre of our own, the player's scrap in the dim amber of
## the world's technology; a row a purchase, a line each: its name, the effect of
## its next step, its steps (●●○, drawn), its price and its state - «купить»,
## «мало лома», «всё куплено», «откроется после победы над Трёхликой» / «на ярусе
## 3» (grey, with a lock). The engineer's last row returns the scrap spent on all
## but the notebook (§8л.6), asked first. The teacher's tasks and pages of lore
## under his rows. No red, teal or violet: none of it is a danger, the hero or a
## glitch.
##
## Keys: the arrows, W/S, a gamepad's stick and cross move between the rows;
## Enter, A or a click buys the row in focus (a step only for the scrap: «мало
## лома» takes nothing) or opens the page; Space does nothing (the dash by
## reflex); Esc, B or Start - back:
## from the reset's question or a page to the list, from the list out of the screen.
##
## It knows no director: the owner opens it with open() and hears buy_asked(),
## reset_confirmed() and closed(); after a purchase it gives the screen its rows
## anew with refresh() (the focus stays on the same row).
##
## §8ч.3 (task 21, idea 9): the teacher's notebook in three tabs - «Задания»
## (his purchases, the tasks, the pages of lore), «Записки» (the residents' notes
## found), «Картотека» (the enemies' cards open); Tab / Shift+Tab, a gamepad's
## LB / RB switch them (E on a screen is «выбрать»). A tab of the archive: its
## list on the left (two columns, no scrolling), the text of the one in focus on
## the right; an unread one marked by a dot (and its tab), read as it is shown -
## archive_read() tells the owner.
##
## §8м.1 (task 18; §8л.15, task 44.6: 21, the lead's «Б») the engineer's rows and the doctor's 9 (MetaPerks.ROWS:
## at once, tier 2, tiers 3-4) on 1280 × 720 - the 1600 × 900 of the canvas -
## with no scrolling: one table still, its rows denser (ROW_HEIGHT 28), a line
## each; up and down the only way to go, as with a gamepad's cross. Task 50 (§8яу.21:
## 25 rows): a row 25 px, 1 apart, all its words FONT_SMALL; the name, gaps smaller.
class_name PerkShopScreen
extends Control

## E (Enter, A, a click) on a row with a step to sell («купить», «мало лома»).
signal buy_asked(id: StringName)
## The reset confirmed (the engineer's, §8л.6).
signal reset_confirmed
## The screen closed (Esc): the talk goes on.
signal closed
## §8ч.3: a note or a card shown for the first time - `kind` TAB_NOTES / TAB_CARDS,
## `id` its page's "id" (the owner marks it read: Archive.read_note / read_card).
signal archive_read(kind: StringName, id: String)

const GROUP := &"perk_shop"
const DOCTOR := &"doctor"
const ENGINEER := &"engineer"
const TEACHER := &"teacher"
## A row's state, as the owner gives it (MetaPerks.rows).
const STATE_BUY := &"buy"
const STATE_SHORT := &"short"
const STATE_DONE := &"done"
const STATE_LOCKED := &"locked"
## The notebook with its two pages bought: pages 3-5 later (§8л.12).
const STATE_SOON := &"soon"
## The rows Enter asks the owner to buy (it decides by the scrap it has now).
const SELLING: Array[StringName] = [STATE_BUY, STATE_SHORT]
## A task's state on the teacher's screen.
const TASK_ACTIVE := &"active"
const TASK_DONE := &"done"
const TASK_QUEUED := &"queued"

const TEXT_BUY := &"SHOP_TEXT_BUY"
const TEXT_SHORT := &"SHOP_TEXT_SHORT"
const TEXT_DONE := &"SHOP_TEXT_DONE"
## §8л.3: «ярус 2» is the first win over the boss of tier 1.
const TEXT_LOCKED_BOSS := &"SHOP_TEXT_LOCKED_BOSS"
const TEXT_LOCKED_TIER := &"SHOP_TEXT_LOCKED_TIER"
const TEXT_NOTEBOOK_SOON := &"SHOP_TEXT_NOTEBOOK_SOON"
const SCRAP_TEXT := &"SHOP_SCRAP_TEXT"
const PRICE_TEXT := &"SHOP_PRICE_TEXT"
const SUBTITLES: Dictionary[StringName, StringName] = {
	DOCTOR: &"SHOP_SUB_DOCTOR",
	ENGINEER: &"SHOP_SUB_ENGINEER",
	TEACHER: &"SHOP_SUB_TEACHER",
}
const RESET_TEXT := &"SHOP_RESET_TEXT"
const RESET_QUESTION := &"SHOP_RESET_QUESTION"
## §8л.6 (9730ca5): all but the notebook.
const RESET_NOTE := &"SHOP_RESET_NOTE"
const RESET_YES := &"SHOP_RESET_YES"
const RESET_NO := &"SHOP_RESET_NO"
const TASKS_TITLE := &"SHOP_TASKS_TITLE"
const PAGES_TITLE := &"SHOP_PAGES_TITLE"
const NO_TASKS := &"SHOP_NO_TASKS"
const NO_PAGES := &"SHOP_NO_PAGES"
const TASK_PERK := &"SHOP_TASK_PERK"
const TASK_LORE := &"SHOP_TASK_LORE"
const TASK_DONE_TEXT := &"SHOP_TASK_DONE_TEXT"
const TASK_QUEUED_TEXT := &"SHOP_TASK_QUEUED_TEXT"
const KEYS := &"SHOP_KEYS"
const KEYS_TEACHER := &"SHOP_KEYS_TEACHER"
const KEYS_RESET := &"SHOP_KEYS_RESET"
const KEYS_PAGE := &"SHOP_KEYS_PAGE"
## §8ч.3: the notebook's tabs, their titles, the archive's words and keys.
const TAB_TASKS := &"tasks"
const TAB_NOTES := &"notes"
const TAB_CARDS := &"cards"
const TABS: Array[StringName] = [TAB_TASKS, TAB_NOTES, TAB_CARDS]
const TAB_TITLES: Dictionary[StringName, StringName] = {
	TAB_TASKS: &"ARCHIVE_TAB_TASKS", TAB_NOTES: &"ARCHIVE_TAB_NOTES", TAB_CARDS: &"ARCHIVE_TAB_CARDS",
}
## An item's button: Note_<id>, Card_<id>.
const ITEM_PREFIX: Dictionary[StringName, String] = {TAB_NOTES: "Note", TAB_CARDS: "Card"}
const ARCHIVE_COUNT: Dictionary[StringName, StringName] = {
	TAB_NOTES: &"ARCHIVE_NOTES_COUNT", TAB_CARDS: &"ARCHIVE_CARDS_COUNT",
}
const NO_NOTES := &"ARCHIVE_NO_NOTES"
const KEYS_ARCHIVE := &"ARCHIVE_KEYS"
## The archive's list: one column up to this many, two halves past it; an item
## this wide; the text right of the two columns.
const ARCHIVE_COLUMN_ROWS := 12
const ARCHIVE_ITEM_WIDTH := 300.0
const ARCHIVE_COLUMN_GAP := 16
const ARCHIVE_GAP := 40
const ARCHIVE_TEXT_WIDTH := WIDTH - PADDING * 2.0 - ARCHIVE_ITEM_WIDTH * 2.0 - ARCHIVE_COLUMN_GAP - ARCHIVE_GAP
const DOT_RADIUS := 5.0
## Task 27, §9: the card's picture - this big (3:4, the concepts' own), on this
## dark plate; a card not met yet its picture darkened to this (a silhouette, no detail).
const PICTURE_SIZE := Vector2(240.0, 320.0)
const PICTURE_PLATE := Color(0.11, 0.12, 0.15, 1.0)
const PICTURE_EDGE := Color(0.27, 0.31, 0.37)
const SILHOUETTE := Color(0.0, 0.0, 0.0)
## A tab's own margins: its dot in the right one.
const TAB_MARGIN := 10.0
const TAB_MARGIN_RIGHT := 28.0
## The teacher's panel at least this high (its tallest tab: all 24 notes, the
## longest of them) - its tabs change, its head stays.
const TEACHER_HEIGHT := 760.0
## Our own (§8и.6): the name, the focus, the steps bought.
const COLOR_OURS := Palette.ALLY
## The world's technology (art bible §2.7), dim: the scrap.
const COLOR_SCRAP := Color(1.0, 0.62, 0.25)
const COLOR_LOCKED := Color(0.5, 0.54, 0.6)
const COLOR_DONE := Palette.GREEN
const COLOR_ROW := Color(1.0, 1.0, 1.0, 0.035)
const COLOR_ROW_FOCUS := Color(0.8, 0.63, 0.28, 0.12)

## One width for the three: the engineer's twenty-one rows (§8м.1, §8л.15) fit a 900 px
## screen a line each, the lock's «откроется после победы над Трёхликой» a line too.
const WIDTH := 1560.0
const PADDING := 16
## Plan 26, А8: the panel within the screen, this much off its top and foot; a
## list taller than that scrolls (the focus followed, the wheel, the right stick
## STICK_SCROLL px a second).
const SCREEN_MARGIN := 10.0
const MIN_LIST := 120.0
const STICK_SCROLL := 900.0
const ROW_HEIGHT := 25.0
const ROW_GAP := 1
## The space above and below a row's words, inside its height (§8л.15: none - the label's own leading).
const ROW_INSET := 0
## Between the head, its rule, the list and the keys (task 50: 4, was 8).
const BLOCK_GAP := 4
## The ally's name over his rows (task 50: was FONT_TITLE).
const NAME_FONT := UiStyle.FONT_HEADING + 8
## The columns of a row: its name, its next step's effect, its steps, its price,
## its state. §8м.1: the effect a line wide for «Шлейф»'s and «Пневмоудар»'s,
## the state for «откроется после победы над Трёхликой» with its lock.
const COLUMNS: Array[float] = [260.0, 560.0, 96.0, 104.0, 408.0]
const COLUMN_GAP := 14
const ROW_MARGIN := 14
## The teacher's tasks and pages under his rows (§8л.12).
const TASKS_WIDTH := 900.0
const TASK_NOTE_WIDTH := 310.0
## Plan 26: the teacher's observation in line with the task's words (its mark's
## width and the gap after it).
const OBSERVATION_INDENT := 30
const PIP_RADIUS := 6.0
const PIP_STEP := 19.0

var _who: StringName = &""
var _page: Dictionary = {}
var _rows: Dictionary[StringName, Dictionary] = {}
## What can take the focus, in the order W/S walk it.
var _focusables: Array[Control] = []
var _frozen_before: bool = false
var _gamepad: bool = false
var _closed_frame: int = -100
var _reading_id: StringName = &""

var _panel: PanelContainer
var _name: Label
var _subtitle: Label
## Rules §8о.2 (task 20): the ally's line of «задания и покупки» over the list,
## one at random each time the screen opens.
var _said: Label
## A purchase asked: its line («Подкрутил…») once the rows come anew.
var _bought: bool = false
var _scrap: Label
## What the list shows: the rows, the reset, the teacher's tasks and pages.
var _main: VBoxContainer
## Plan 26, А8: the list's scroll (its height the screen's room at most) and
## what it holds - the list (_main) and a page of lore read (_reading); the
## frames its height is fitted again on (the containers' sizes settle a frame on).
var _scroll: ScrollContainer
var _body: VBoxContainer
var _fit_left: int = 0
var _list: VBoxContainer
var _reset: Button
var _notebook: HBoxContainer
var _tasks: VBoxContainer
var _pages: VBoxContainer
var _question: VBoxContainer
var _question_text: Label
var _question_yes: Button
var _reading: VBoxContainer
var _reading_title: Label
var _reading_text: Label
var _keys: Label
## §8ч.3: the tab shown, the tabs' strip, the archive's list and text.
var _tab: StringName = TAB_TASKS
var _tabs: HBoxContainer
var _archive: HBoxContainer
var _archive_count: Label
var _archive_columns: HBoxContainer
var _archive_title: Label
var _archive_text: Label
## Task 27, §9: the card's picture (EnemyPortraits) on its plate.
var _archive_picture: Panel
var _picture_plate: StyleBoxFlat
var _portrait: TextureRect
var _archive_items: Array[Control] = []
var _shown_item: String = ""


func _ready() -> void:
	if name.is_empty() or name.begins_with("@"):
		name = "PerkShopScreen"
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	# §8э.3: its keys' line by the device of the last input.
	Settings.device_changed.connect(_on_device_changed)


func _on_device_changed(gamepad: bool) -> void:
	if gamepad != _gamepad:
		_gamepad = gamepad
		if visible:
			_refresh_keys()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var device := GameHud.device_of(event)
	if device != GameHud.DEVICE_NONE and (device == GameHud.DEVICE_GAMEPAD) != _gamepad:
		_gamepad = device == GameHud.DEVICE_GAMEPAD
		_refresh_keys()
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
		return
	# §8ч.3: the teacher's tabs (Tab is no focus's step on his screen).
	var tab_step := tab_step_of(event)
	if tab_step != 0 and _who == TEACHER:
		get_viewport().set_input_as_handled()
		step_tab(tab_step)
		return
	var key := event as InputEventKey
	if key == null:
		return
	if key.physical_keycode == KEY_SPACE:
		# Space is the dash, pressed by reflex, and Godot's ui_accept: it buys nothing.
		get_viewport().set_input_as_handled()
		return
	if not key.pressed:
		return
	if key.physical_keycode == KEY_W:
		get_viewport().set_input_as_handled()
		_step_focus(-1)
	elif key.physical_keycode == KEY_S:
		get_viewport().set_input_as_handled()
		_step_focus(1)


## Shows the screen of `page`:
##   "who": DOCTOR / ENGINEER / TEACHER, "title": the ally's name ("Врач"),
##   "scrap": the player's scrap,
##   "rows": MetaPerks.rows(who) - [{"id", "title", "line" (the next step's
##     effect; the last one's when all is bought), "bought", "steps", "price" (the
##     next step's), "state" (STATE_*), "tier" (the tier a locked row waits for:
##     2, 3, 4), "note" (optional: the state's words instead of the usual)}],
##   "reset": the scrap the reset returns (the engineer's; absent or -1: no reset),
##   "tasks": TeacherTasks.tasks() - [{"id", "kind" («урок»), "text", "note" (the
##     teacher's observation over it, "" for none), "perk" (its name, "" for
##     none), "state" (TASK_*)}],
##   "pages": the pages of lore open - [{"id", "title", "text"}] (the teacher's).
## The tree is paused while it is open.
func open(page: Dictionary) -> void:
	if not visible:
		_frozen_before = get_tree().paused
	# §8ч.3: the notebook opens on «Задания».
	_tab = TAB_TASKS
	_gamepad = Settings.is_gamepad()
	_fill(page)
	# §8о.2: his line of «задания и покупки», another each time it opens.
	_said.text = Dialogues.shop_line(_who, Dialogues.OPEN)
	_said.visible = not _said.text.is_empty()
	_question.visible = false
	_reading.visible = false
	_main.visible = true
	_tabs.visible = _who == TEACHER
	visible = true
	get_tree().paused = true
	_refresh_keys()
	_focus_first()


## The same screen with its rows anew (after a purchase or a reset); the focus
## stays on the row it was on.
func refresh(page: Dictionary) -> void:
	# §8о.2: after a purchase his line of it in the top line's place.
	if _bought:
		_bought = false
		var said := Dialogues.shop_line(_who, Dialogues.BOUGHT)
		if not said.is_empty():
			_said.text = said
			_said.visible = true
	if not visible:
		return
	var focused := _focused_name()
	_fill(page)
	if not _focus_named(focused):
		_focus_first()


## Esc: one step back - the page or the question to the list, the list out.
func back() -> void:
	if not visible:
		return
	if _reading.visible:
		close_page()
	elif is_asking_reset():
		cancel_reset()
	else:
		close()


func close() -> void:
	if not visible:
		return
	visible = false
	_question.visible = false
	_reading.visible = false
	get_tree().paused = _frozen_before
	_frozen_before = false
	_closed_frame = Engine.get_physics_frames()
	closed.emit()


func is_open() -> bool:
	return visible


# --- the notebook's tabs (§8ч.3) ------------------------------------------------

## -1 / 1 for a tab's key - §8э's ui_tab_left (Shift+Tab, LB) / ui_tab_right
## (Tab, RB); 0 for any other event.
static func tab_step_of(event: InputEvent) -> int:
	# Left first: a Shift+Tab is a Tab too to an action that names no Shift.
	if event.is_action_pressed(&"ui_tab_left"):
		return -1
	if event.is_action_pressed(&"ui_tab_right"):
		return 1
	return 0


## The tab shown (TAB_*; the teacher's screen only has others).
func tab() -> StringName:
	return _tab


## Shows the notebook's tab `tab`: the focus on its first unread (else its
## first); false when not the teacher's, not a tab, or a page or the question open.
func show_tab(tab_id: StringName) -> bool:
	if not visible or _who != TEACHER or not TABS.has(tab_id) or _reading.visible or is_asking_reset():
		return false
	_tab = tab_id
	_apply_tab()
	_focus_first()
	_refresh_keys()
	return true


## The next tab (`step` 1) or the one before (-1), round.
func step_tab(step: int) -> void:
	var at := TABS.find(_tab)
	show_tab(TABS[posmod(at + step, TABS.size())])


## The archive's item `id` of the tab shown (Note_<id> / Card_<id>), null if none.
func archive_button(id: String) -> Button:
	if not ITEM_PREFIX.has(_tab) or _archive_columns == null:
		return null
	return _archive_columns.find_child("%s_%s" % [ITEM_PREFIX[_tab], id], true, false) as Button


## The ids of the tab shown's items, in their order.
func archive_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for item: Dictionary in _page.get(String(_tab), []):
		out.append(str(item.get("id", "")))
	return out


## True while `id` of the tab shown is unread (its dot on).
func is_unread(id: String) -> bool:
	var button := archive_button(id)
	var dot := button.get_node_or_null(^"Dot") as Control if button != null else null
	return dot != null and dot.visible


## True while tab `tab_id`'s strip shows a dot (something unread in it).
func tab_has_new(tab_id: StringName) -> bool:
	var button := _tabs.get_node_or_null(NodePath("Tab_%s" % tab_id)) as Button if _tabs != null else null
	var dot := button.get_node_or_null(^"Dot") as Control if button != null else null
	return dot != null and dot.visible


## The title and the text shown on the right of the archive's tab; "" for none.
func archive_text() -> String:
	if _archive == null or not _archive.is_visible_in_tree() or _shown_item.is_empty():
		return ""
	return "%s\n%s" % [_archive_title.text, _archive_text.text]


## Whose screen it is: DOCTOR, ENGINEER or TEACHER; empty before the first open.
func who() -> StringName:
	return _who


## True while a screen in `tree` is open, or one closed on this physics frame or
## the one before: the key that closed it is no key of the talk under it
## (BasementTalk reads Esc by polling).
static func holds_input(tree: SceneTree) -> bool:
	for node in tree.get_nodes_in_group(GROUP):
		var screen := node as PerkShopScreen
		if screen != null and (screen.visible or Engine.get_physics_frames() - screen._closed_frame <= 1):
			return true
	return false


## Buys the row `id` as Enter on it would: buy_asked() for a row that has a step
## to sell - «купить» or «мало лома» (the scrap may have come since the rows were
## given: F1, a test; the owner's MetaPerks.buy decides). A locked row, one all
## bought and the notebook's «скоро» ask nothing.
func buy(id: StringName) -> bool:
	if not visible or is_asking_reset() or _reading.visible or not _rows.has(id):
		return false
	if not SELLING.has(_rows[id].get("state", &"")):
		return false
	_bought = true
	buy_asked.emit(id)
	return true


func row(id: StringName) -> Button:
	return _list.get_node_or_null(NodePath("RowBox_%s/Row_%s" % [id, id])) as Button


## What the row `id` shows: the owner's fields and "state_text".
func row_info(id: StringName) -> Dictionary:
	if not _rows.has(id):
		return {}
	var info := _rows[id].duplicate()
	info["state_text"] = state_text(info)
	return info


## The steps of the row `id` as text: «●●○» for two of three bought.
func pips_text(id: StringName) -> String:
	if not _rows.has(id):
		return ""
	var info := _rows[id]
	var bought := int(info.get("bought", 0))
	var steps := int(info.get("steps", 0))
	return "●".repeat(bought) + "○".repeat(maxi(steps - bought, 0))


## Everything the row `id` says, a line each.
func row_text(id: StringName) -> String:
	var button := row(id)
	if button == null:
		return ""
	var parts := PackedStringArray()
	for node in button.get_parent().find_children("*", "Label", true, false):
		if (node as Label).visible and not (node as Label).text.is_empty():
			parts.append((node as Label).text)
	return "\n".join(parts)


func scrap_text() -> String:
	return _scrap.text


## The reset's row (the engineer's); null on the others' screens.
func reset_button() -> Button:
	return _reset if _reset.visible else null


## The reset's question: «Сбросить …?» and its two answers, in place of the list.
func ask_reset() -> bool:
	if not visible or not _reset.visible or _reset.disabled or _reading.visible:
		return false
	_question.visible = true
	_main.visible = false
	_question_yes.grab_focus()
	_refresh_keys()
	return true


func is_asking_reset() -> bool:
	return visible and _question.visible


func confirm_reset() -> bool:
	if not is_asking_reset():
		return false
	cancel_reset()
	reset_confirmed.emit()
	return true


func cancel_reset() -> void:
	if not _question.visible:
		return
	_question.visible = false
	_main.visible = true
	if _reset.visible and not _reset.disabled:
		_reset.grab_focus()
	else:
		_focus_first()
	_refresh_keys()


## The teacher's task `id` on the screen: {"text", "state"}; empty without it.
func task_info(id: StringName) -> Dictionary:
	for task: Dictionary in _page.get("tasks", []):
		if task.get("id", &"") == id:
			return {"text": task_line(task), "state": task.get("state", TASK_ACTIVE)}
	return {}


## A task as the teacher's screen and the pause write it: its words, his
## observation of the house (rules §8о.3, task 20: no «урок», «упражнение»,
## «контрольная» shown - its kind stays in the data only).
static func task_line(task: Dictionary) -> String:
	return str(task.get("text", ""))


## The button of the page of lore `id` (a task done); null without it.
func page_button(id: StringName) -> Button:
	return _pages.get_node_or_null(NodePath("Page_%s" % id)) as Button


## Opens the page of lore `id` to read, in place of the list; Esc back to it.
func open_page(id: StringName) -> bool:
	if not visible:
		return false
	for page: Dictionary in _page.get("pages", []):
		if page.get("id", &"") == id:
			_reading_id = id
			_reading_title.text = str(page.get("title", ""))
			_reading_text.text = str(page.get("text", ""))
			_reading.visible = true
			_main.visible = false
			_tabs.visible = false
			_refresh_keys()
			fit_height()
			return true
	return false


func close_page() -> void:
	if not _reading.visible:
		return
	_reading.visible = false
	_main.visible = true
	_tabs.visible = _who == TEACHER
	var button := page_button(_reading_id)
	_reading_id = &""
	fit_height()
	if button != null:
		button.grab_focus()
	_refresh_keys()


## The page being read; empty when none is open.
func page_text() -> String:
	return _reading_text.text if _reading.visible else ""


## The words of a row's state, as the screen shows them.
static func state_text(info: Dictionary) -> String:
	if info.has("note") and not str(info["note"]).is_empty():
		return str(info["note"])
	match info.get("state", &""):
		STATE_BUY:
			return Strings.of(TEXT_BUY)
		STATE_SHORT:
			return Strings.of(TEXT_SHORT)
		STATE_DONE:
			return Strings.of(TEXT_DONE)
		STATE_SOON:
			return Strings.of(TEXT_NOTEBOOK_SOON)
		STATE_LOCKED:
			var tier := int(info.get("tier", 2))
			return Strings.of(TEXT_LOCKED_BOSS) if tier <= 2 else Strings.of(TEXT_LOCKED_TIER) % tier
	return ""


## All the text on the screen (for tests).
func get_text() -> String:
	var parts := PackedStringArray()
	for node in find_children("*", "Label", true, false):
		var label := node as Label
		if label.is_visible_in_tree() and not label.text.is_empty():
			parts.append(label.text)
	for node in find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree() and not button.text.is_empty():
			parts.append(button.text)
	return "\n".join(parts)


# --- filling ------------------------------------------------------------------

func _fill(page: Dictionary) -> void:
	_page = page.duplicate(true)
	_who = page.get("who", &"")
	var teacher := _who == TEACHER
	_name.text = str(page.get("title", ""))
	_subtitle.text = tr(SUBTITLES[_who]) if SUBTITLES.has(_who) else ""
	_scrap.text = Strings.of(SCRAP_TEXT) % int(page.get("scrap", 0))
	_rows.clear()
	_focusables.clear()
	_clear(_list)
	for info: Dictionary in page.get("rows", []):
		var id: StringName = info.get("id", &"")
		_rows[id] = info.duplicate()
		var box := _row(id, info)
		_list.add_child(box)
		_focusables.append(box.get_node(NodePath("Row_%s" % id)) as Button)
	var refund := int(page.get("reset", -1))
	_reset.visible = refund >= 0
	if _reset.visible:
		_reset.text = Strings.of(RESET_TEXT) % refund
		_reset.disabled = refund <= 0
		_reset.focus_mode = Control.FOCUS_NONE if _reset.disabled else Control.FOCUS_ALL
		_question_text.text = Strings.of(RESET_QUESTION) % refund
		if not _reset.disabled:
			_focusables.append(_reset)
	_clear(_tasks)
	_clear(_pages)
	if teacher:
		_fill_tasks(page.get("tasks", []))
		_fill_pages(page.get("pages", []))
	else:
		_tab = TAB_TASKS
	_apply_tab()


## §8ч.3: what the tab shown shows - «Задания» the rows, the tasks and the pages;
## an archive's its list and text; the strip the teacher's only.
func _apply_tab() -> void:
	var teacher := _who == TEACHER
	var tasks := not teacher or _tab == TAB_TASKS
	_tabs.visible = teacher and not _reading.visible
	_list.visible = tasks
	_notebook.visible = teacher and tasks
	_archive.visible = teacher and not tasks
	# One height for all his tabs: the head stays where it is as they change.
	_panel.custom_minimum_size.y = TEACHER_HEIGHT if teacher else 0.0
	_refresh_tab_dots()
	if teacher and not tasks:
		_fill_archive()
	else:
		_clear(_archive_columns)
		_archive_items.clear()
		_shown_item = ""
	fit_height()


## Plan 26, А8: the list as tall as it is, the screen's room at most (SCREEN_MARGIN
## off its top and foot): a longer one scrolls. Its min sizes are its children's
## (they are taken out at once, not left to be freed): no frame to wait.
func fit_height() -> void:
	if _scroll == null:
		return
	_scroll.scroll_vertical = 0
	_fit_now()
	_fit_left = 2


func _fit_now() -> void:
	var content := _body.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = content
	var limit := get_viewport().get_visible_rect().size.y - SCREEN_MARGIN * 2.0
	var excess := _panel.get_combined_minimum_size().y - limit
	if excess > 0.0:
		_scroll.custom_minimum_size.y = maxf(content - excess, MIN_LIST)


## True when the list scrolls (taller than the room it has).
func list_scrolls() -> bool:
	return _scroll != null and _body.get_combined_minimum_size().y > _scroll.custom_minimum_size.y + 1.0


## Plan 26, А8: the right stick (the aim's actions) scrolls a list taller than the
## screen - the tasks are no buttons, the focus never comes to them.
func _process(delta: float) -> void:
	if _fit_left > 0 and _scroll != null:
		_fit_left -= 1
		_fit_now()
	if not visible or _scroll == null or not _body.is_visible_in_tree():
		return
	var axis := Input.get_axis(&"aim_up", &"aim_down")
	if absf(axis) > 0.25:
		_scroll.scroll_vertical += roundi(axis * STICK_SCROLL * delta)


## The archive's tab shown: its items in columns (a dot on each unread), the
## count over them; nothing shown on the right till one is in focus.
func _fill_archive() -> void:
	_clear(_archive_columns)
	_archive_items.clear()
	_shown_item = ""
	_archive_title.text = ""
	_archive_text.text = ""
	_archive_picture.visible = false
	var items: Array = _page.get(String(_tab), [])
	var total := int(_page.get("%s_total" % _tab, items.size()))
	# §9: the cards not met yet are listed too - the count the met ones'.
	var met := items.filter(func(item: Dictionary) -> bool: return bool(item.get("met", true))).size()
	_archive_count.text = Strings.of(ARCHIVE_COUNT[_tab]) % [met, total]
	if items.is_empty():
		_archive_columns.add_child(_wrapped(Strings.of(NO_NOTES), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM, ARCHIVE_ITEM_WIDTH * 2.0))
		return
	var per_column := items.size() if items.size() <= ARCHIVE_COLUMN_ROWS else ceili(items.size() / 2.0)
	var column: VBoxContainer = null
	for index in items.size():
		if index % per_column == 0:
			column = VBoxContainer.new()
			column.name = "Column%d" % (index / per_column)
			column.mouse_filter = Control.MOUSE_FILTER_IGNORE
			column.add_theme_constant_override(&"separation", ROW_GAP)
			_archive_columns.add_child(column)
		var item: Dictionary = items[index]
		var id := str(item.get("id", ""))
		var button := _flat_button("%s_%s" % [ITEM_PREFIX[_tab], id], str(item.get("title", "")), UiStyle.FONT_BODY)
		button.custom_minimum_size = Vector2(ARCHIVE_ITEM_WIDTH, ROW_HEIGHT)
		button.clip_text = true
		var dot := Dot.new()
		dot.name = "Dot"
		dot.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		dot.offset_left = -ROW_MARGIN - DOT_RADIUS * 2.0
		dot.offset_right = -ROW_MARGIN
		dot.offset_top = -DOT_RADIUS
		dot.offset_bottom = DOT_RADIUS
		dot.visible = not bool(item.get("read", false))
		button.add_child(dot)
		button.focus_entered.connect(_show_item.bind(id))
		column.add_child(button)
		_archive_items.append(button)


## Item `id` of the archive's tab on the right; read now if it was not (its
## dot off, the owner told a frame on - not inside the focus's change).
func _show_item(id: String) -> void:
	for item: Dictionary in _page.get(String(_tab), []):
		if str(item.get("id", "")) != id:
			continue
		_shown_item = id
		_archive_title.text = str(item.get("title", ""))
		_archive_text.text = str(item.get("text", ""))
		_show_picture(id, bool(item.get("met", true)))
		if not bool(item.get("read", false)):
			item["read"] = true
			var button := archive_button(id)
			if button != null:
				(button.get_node(^"Dot") as Control).visible = false
			_refresh_tab_dots()
			_tell_read.call_deferred(_tab, id)
		return


## §9: a card's picture (EnemyPortraits: its concept once met, else rendered the
## first time), a silhouette for one not met; no picture on the notes' tab.
func _show_picture(id: String, met: bool) -> void:
	_archive_picture.visible = _tab == TAB_CARDS
	_portrait.texture = null
	_portrait.modulate = Color.WHITE if met else SILHOUETTE
	# The elite's plate rimmed red, once met (more red: gold is ours, art bible §2).
	_picture_plate.border_color = Palette.DANGER if met and EnemyPortraits.red_rim(StringName(id)) else PICTURE_EDGE
	if _tab != TAB_CARDS:
		return
	var shown := func(picture: Texture2D) -> void:
		if _shown_item == id and is_instance_valid(_portrait):
			_portrait.texture = picture
	EnemyPortraits.request(StringName(id), self, shown, met)


## The rim of the shown card's plate.
func picture_rim() -> Color:
	return _picture_plate.border_color


func is_shown_silhouette() -> bool:
	return _archive_picture.visible and _portrait.modulate != Color.WHITE


func _tell_read(kind: StringName, id: String) -> void:
	archive_read.emit(kind, id)


## The tabs drawn: the one shown ours, a dot on one while something of it is unread.
func _refresh_tab_dots() -> void:
	for tab_id in TABS:
		var unread := false
		for item: Dictionary in _page.get(String(tab_id), []) if tab_id != TAB_TASKS else []:
			unread = unread or not bool(item.get("read", false))
		var button := _tabs.get_node(NodePath("Tab_%s" % tab_id)) as Button
		(button.get_node(^"Dot") as Control).visible = _who == TEACHER and unread
		_style_tab(button, tab_id == _tab, unread)


func _fill_tasks(tasks: Array) -> void:
	if tasks.is_empty():
		_tasks.add_child(_wrapped(Strings.of(NO_TASKS), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM, TASKS_WIDTH))
		return
	for task: Dictionary in tasks:
		_tasks.add_child(_task(task))


func _fill_pages(pages: Array) -> void:
	var side := WIDTH - PADDING * 2.0 - TASKS_WIDTH - 40.0
	if pages.is_empty():
		_pages.add_child(_wrapped(Strings.of(NO_PAGES), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM, side))
		return
	for page: Dictionary in pages:
		var id: StringName = page.get("id", &"")
		var button := _flat_button("Page_%s" % id, str(page.get("title", "")), UiStyle.FONT_BODY)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(side, ROW_HEIGHT)
		button.pressed.connect(open_page.bind(id))
		_pages.add_child(button)
		_focusables.append(button)


## A row: its name, its next step's effect, its steps, its price, its state - a
## line over a button the size of the row (a container lays both on one rect, so
## the row is as tall as its tallest cell: an effect may take two lines).
func _row(id: StringName, info: Dictionary) -> MarginContainer:
	var state: StringName = info.get("state", &"")
	var locked := state == STATE_LOCKED
	var box := UiStyle.margin(0)
	box.name = "RowBox_%s" % id
	var button := Button.new()
	button.name = "Row_%s" % id
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size.y = ROW_HEIGHT
	_style_row(button)
	button.pressed.connect(_on_row_pressed.bind(id))
	# §8э.2: the mouse takes the focus, never from the stick.
	UiFocus.hover(button)
	box.add_child(button)
	var inset := UiStyle.margin(ROW_INSET)
	inset.add_theme_constant_override(&"margin_left", ROW_MARGIN)
	inset.add_theme_constant_override(&"margin_right", ROW_MARGIN)
	box.add_child(inset)
	var line := HBoxContainer.new()
	line.name = "Line"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", COLUMN_GAP)
	inset.add_child(line)
	var title := _cell(str(info.get("title", "")), UiStyle.FONT_SMALL, COLOR_LOCKED if locked else UiStyle.COLOR_TEXT, COLUMNS[0])
	title.name = "Title"
	line.add_child(title)
	var effect := _cell(CardChoiceScreen.typeset(str(info.get("line", ""))), UiStyle.FONT_SMALL, COLOR_LOCKED if locked else UiStyle.COLOR_TEXT_DIM, COLUMNS[1])
	effect.name = "Effect"
	CardChoiceScreen._fit_lines(effect, COLUMNS[1], 1, UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - 4)  # Task 62.3: a longer line («…выше уровня кобальта») smaller, a line still.
	line.add_child(effect)
	var pips := Pips.new()
	pips.name = "Pips"
	pips.bought = int(info.get("bought", 0))
	pips.steps = int(info.get("steps", 0))
	pips.locked = locked
	pips.custom_minimum_size = Vector2(COLUMNS[2], 0.0)
	pips.size_flags_vertical = Control.SIZE_FILL
	line.add_child(pips)
	var price_text := ""
	if state != STATE_DONE and state != STATE_SOON and int(info.get("price", 0)) > 0:
		price_text = Strings.of(PRICE_TEXT) % int(info["price"])
	var price := _cell(price_text, UiStyle.FONT_SMALL, COLOR_LOCKED if locked or state == STATE_SHORT else UiStyle.COLOR_TEXT, COLUMNS[3])
	price.name = "Price"
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(price)
	var status := HBoxContainer.new()
	status.name = "Status"
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.alignment = BoxContainer.ALIGNMENT_END
	status.add_theme_constant_override(&"separation", 8)
	status.custom_minimum_size.x = COLUMNS[4]
	line.add_child(status)
	if locked:
		var lock := Lock.new()
		lock.name = "Lock"
		lock.custom_minimum_size = Vector2(14.0, 18.0)
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		status.add_child(lock)
	var said := _cell(state_text(info), UiStyle.FONT_SMALL, _state_color(state), COLUMNS[4] - (22.0 if locked else 0.0))
	said.name = "State"
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.add_child(said)
	return box


## A task: its mark, its words, what it gives (or that it is done), a line.
## A task: the teacher's observation over it (plan 26, step 2, §8н.3 - an active
## one's only, the whole column wide: the notebook fits the screen as written,
## plan 26 А8), then its mark, its words and what it gives or its state.
func _task(task: Dictionary) -> Control:
	var state: StringName = task.get("state", TASK_ACTIVE)
	var line := HBoxContainer.new()
	line.name = "Line"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 12)
	var mark := Mark.new()
	mark.name = "Mark"
	mark.state = state
	mark.custom_minimum_size = Vector2(18.0, 26.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(mark)
	var queued := state == TASK_QUEUED
	var words := _cell(task_line(task), UiStyle.FONT_BODY, COLOR_LOCKED if queued else UiStyle.COLOR_TEXT, TASKS_WIDTH - TASK_NOTE_WIDTH - 42.0)
	words.name = "Text"
	line.add_child(words)
	var perk := str(task.get("perk", ""))
	var gives := Strings.of(TASK_PERK) % perk if not perk.is_empty() else Strings.of(TASK_LORE)
	var note := gives
	match state:
		TASK_DONE:
			note = Strings.of(TASK_DONE_TEXT) % gives
		TASK_QUEUED:
			note = Strings.of(TASK_QUEUED_TEXT)
	var under := _cell(note, UiStyle.FONT_SMALL, COLOR_DONE if state == TASK_DONE else UiStyle.COLOR_TEXT_DIM, TASK_NOTE_WIDTH)
	under.name = "Note"
	under.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(under)
	var block := VBoxContainer.new()
	block.name = "Task_%s" % task.get("id", &"")
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_theme_constant_override(&"separation", 2)
	var observation := str(task.get("note", ""))
	if not observation.is_empty() and state == TASK_ACTIVE:
		var indent := UiStyle.margin(0)
		indent.name = "Indent"
		indent.add_theme_constant_override(&"margin_left", OBSERVATION_INDENT)
		var seen := _wrapped(observation, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM, TASKS_WIDTH - OBSERVATION_INDENT - 12.0)
		seen.name = "Observation"
		indent.add_child(seen)
		block.add_child(indent)
	block.add_child(line)
	return block


func _state_color(state: StringName) -> Color:
	match state:
		STATE_BUY:
			return COLOR_OURS
		STATE_LOCKED:
			return COLOR_LOCKED
	return UiStyle.COLOR_TEXT_DIM


func _on_row_pressed(id: StringName) -> void:
	buy(id)


# --- focus ----------------------------------------------------------------------

func _focus_first() -> void:
	# §8ч.3: an archive's tab - its first unread, else its first.
	if _archive.visible:
		for control in _archive_items:
			if (control.get_node(^"Dot") as Control).visible:
				control.grab_focus()
				return
		if not _archive_items.is_empty():
			_archive_items[0].grab_focus()
		return
	for control in _focusables:
		var id := StringName(control.name.trim_prefix("Row_"))
		if control.name.begins_with("Row_") and _rows.has(id) and _rows[id].get("state", &"") == STATE_BUY:
			control.grab_focus()
			return
	if not _focusables.is_empty():
		_focusables[0].grab_focus()


## The rows, the reset, the pages and (§8ч.3) the archive's items, in order.
func _all_focusables() -> Array[Control]:
	var out: Array[Control] = _focusables.duplicate()
	out.append_array(_archive_items)
	return out


func _focused_name() -> String:
	var owner_now := get_viewport().gui_get_focus_owner()
	return String(owner_now.name) if owner_now != null and is_ancestor_of(owner_now) else ""


func _focus_named(control_name: String) -> bool:
	for control in _all_focusables():
		if String(control.name) == control_name and control.is_visible_in_tree():
			control.grab_focus()
			return true
	return false


func _step_focus(step: int) -> void:
	if is_asking_reset() or _reading.visible:
		return
	var shown: Array[Control] = []
	for control in _all_focusables():
		if control.is_visible_in_tree():
			shown.append(control)
	if shown.is_empty():
		return
	var index := shown.find(get_viewport().gui_get_focus_owner())
	index = clampi(index + step, 0, shown.size() - 1) if index >= 0 else 0
	shown[index].grab_focus()


# --- building -------------------------------------------------------------------

func _refresh_keys() -> void:
	if _reading.visible:
		_keys.text = UiFocus.keys_for(KEYS_PAGE, _gamepad)
	elif _question.visible:
		_keys.text = UiFocus.keys_for(KEYS_RESET, _gamepad)
	elif _who == TEACHER and _tab != TAB_TASKS:
		_keys.text = UiFocus.keys_for(KEYS_ARCHIVE, _gamepad)
	elif _who == TEACHER:
		_keys.text = UiFocus.keys_for(KEYS_TEACHER, _gamepad)
	else:
		_keys.text = UiFocus.keys_for(KEYS, _gamepad)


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
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(Color(COLOR_OURS, 0.55)))
	_panel.custom_minimum_size.x = WIDTH
	centre.add_child(_panel)
	var margin := UiStyle.margin(PADDING)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", BLOCK_GAP)
	margin.add_child(column)
	# The head: the ally's name and what he sells, the player's scrap on the right.
	var head := HBoxContainer.new()
	head.name = "Head"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", 18)
	column.add_child(head)
	_name = UiStyle.label("", NAME_FONT, COLOR_OURS)
	_name.name = "Name"
	head.add_child(_name)
	_subtitle = UiStyle.label("", UiStyle.FONT_HEADING, UiStyle.COLOR_TEXT_DIM)
	_subtitle.name = "Subtitle"
	_subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subtitle.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_subtitle)
	_scrap = UiStyle.label("", UiStyle.FONT_HEADING, COLOR_SCRAP)
	_scrap.name = "Scrap"
	_scrap.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_scrap)
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.color = Color(COLOR_OURS, 0.35)
	rule.custom_minimum_size.y = 2.0
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)
	_said = UiStyle.label("", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	_said.name = "Said"
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.visible = false
	column.add_child(_said)
	# §8ч.3: the teacher's tabs - «Задания · Записки · Картотека», a click one too.
	_tabs = HBoxContainer.new()
	_tabs.name = "Tabs"
	_tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tabs.add_theme_constant_override(&"separation", 6)
	_tabs.visible = false
	column.add_child(_tabs)
	for tab_id in TABS:
		if tab_id != TABS[0]:
			var between := UiStyle.label("·", UiStyle.FONT_HEADING, UiStyle.COLOR_TEXT_DIM)
			between.name = "Between_%s" % tab_id
			between.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_tabs.add_child(between)
		var button := Button.new()
		button.name = "Tab_%s" % tab_id
		button.text = Strings.of(TAB_TITLES[tab_id])
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override(&"font_size", UiStyle.FONT_HEADING)
		button.pressed.connect(func() -> void: show_tab(tab_id))
		var dot := Dot.new()
		dot.name = "Dot"
		dot.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		dot.offset_left = -TAB_MARGIN_RIGHT * 0.5 - DOT_RADIUS
		dot.offset_right = -TAB_MARGIN_RIGHT * 0.5 + DOT_RADIUS
		dot.offset_top = -DOT_RADIUS
		dot.offset_bottom = DOT_RADIUS
		dot.visible = false
		button.add_child(dot)
		_tabs.add_child(button)
	# The list: the rows, the engineer's reset, the teacher's tasks and pages.
	# Plan 26, А8: in a scroll - the teacher's tasks with his notes, an ally's
	# rows of longer words grow past the screen.
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	_main = VBoxContainer.new()
	_main.name = "Main"
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_main.add_theme_constant_override(&"separation", BLOCK_GAP)
	_body.add_child(_main)
	_list = VBoxContainer.new()
	_list.name = "Rows"
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override(&"separation", ROW_GAP)
	_main.add_child(_list)
	_reset = _flat_button("Reset", "", UiStyle.FONT_BODY)
	_reset.custom_minimum_size.y = ROW_HEIGHT + 4.0
	_reset.pressed.connect(ask_reset)
	_reset.visible = false
	_main.add_child(_reset)
	_notebook = HBoxContainer.new()
	_notebook.name = "Notebook"
	_notebook.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notebook.add_theme_constant_override(&"separation", 40)
	_notebook.visible = false
	_main.add_child(_notebook)
	var tasks_column := VBoxContainer.new()
	tasks_column.name = "TasksColumn"
	tasks_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tasks_column.custom_minimum_size.x = TASKS_WIDTH
	tasks_column.add_theme_constant_override(&"separation", 8)
	_notebook.add_child(tasks_column)
	tasks_column.add_child(_heading("TasksTitle", Strings.of(TASKS_TITLE)))
	_tasks = VBoxContainer.new()
	_tasks.name = "Tasks"
	_tasks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Plan 26, А8: his notes over the active tasks - the notebook fits as written.
	_tasks.add_theme_constant_override(&"separation", 4)
	tasks_column.add_child(_tasks)
	var pages_column := VBoxContainer.new()
	pages_column.name = "PagesColumn"
	pages_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages_column.add_theme_constant_override(&"separation", 8)
	_notebook.add_child(pages_column)
	pages_column.add_child(_heading("PagesTitle", Strings.of(PAGES_TITLE)))
	_pages = VBoxContainer.new()
	_pages.name = "Pages"
	_pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pages.add_theme_constant_override(&"separation", ROW_GAP)
	pages_column.add_child(_pages)
	# §8ч.3: an archive's tab - the count and the list in two columns on the left,
	# the text of the one in focus on the right.
	_archive = HBoxContainer.new()
	_archive.name = "Archive"
	_archive.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_archive.add_theme_constant_override(&"separation", ARCHIVE_GAP)
	_archive.visible = false
	_main.add_child(_archive)
	var list_side := VBoxContainer.new()
	list_side.name = "ListSide"
	list_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list_side.add_theme_constant_override(&"separation", 8)
	_archive.add_child(list_side)
	_archive_count = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_archive_count.name = "Count"
	list_side.add_child(_archive_count)
	_archive_columns = HBoxContainer.new()
	_archive_columns.name = "Items"
	_archive_columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_archive_columns.add_theme_constant_override(&"separation", ARCHIVE_COLUMN_GAP)
	# Two columns' room always: the text stays where it is however many there are.
	_archive_columns.custom_minimum_size.x = ARCHIVE_ITEM_WIDTH * 2.0 + ARCHIVE_COLUMN_GAP
	list_side.add_child(_archive_columns)
	var text_side := VBoxContainer.new()
	text_side.name = "TextSide"
	text_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_side.add_theme_constant_override(&"separation", 12)
	_archive.add_child(text_side)
	# Task 27, §9: a card's picture over its title, on a dark plate.
	_archive_picture = Panel.new()
	_archive_picture.name = "ItemPicture"
	_archive_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_archive_picture.custom_minimum_size = PICTURE_SIZE
	_archive_picture.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_picture_plate = StyleBoxFlat.new()
	_picture_plate.bg_color = PICTURE_PLATE
	_picture_plate.border_color = PICTURE_EDGE
	_picture_plate.set_border_width_all(2)
	_picture_plate.set_corner_radius_all(8)
	_archive_picture.add_theme_stylebox_override(&"panel", _picture_plate)
	_archive_picture.visible = false
	text_side.add_child(_archive_picture)
	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_archive_picture.add_child(_portrait)
	_archive_title = UiStyle.label("", UiStyle.FONT_HEADING, COLOR_OURS)
	_archive_title.name = "ItemTitle"
	text_side.add_child(_archive_title)
	_archive_text = _wrapped("", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT, ARCHIVE_TEXT_WIDTH)
	_archive_text.name = "ItemText"
	text_side.add_child(_archive_text)
	# The reset's question, in place of the list.
	_question = VBoxContainer.new()
	_question.name = "ResetQuestion"
	_question.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_question.add_theme_constant_override(&"separation", 18)
	_question.visible = false
	column.add_child(_question)
	var top := Control.new()
	top.custom_minimum_size.y = 40.0
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_question.add_child(top)
	_question_text = UiStyle.label("", UiStyle.FONT_HEADING)
	_question_text.name = "Ask"
	_question_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_question.add_child(_question_text)
	var note := UiStyle.label(Strings.of(RESET_NOTE), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	note.name = "Note"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_question.add_child(note)
	var answers := HBoxContainer.new()
	answers.name = "Answers"
	answers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	answers.alignment = BoxContainer.ALIGNMENT_CENTER
	answers.add_theme_constant_override(&"separation", 32)
	_question.add_child(answers)
	_question_yes = _flat_button("Yes", Strings.of(RESET_YES), UiStyle.FONT_HEADING)
	_question_yes.custom_minimum_size = Vector2(220.0, 56.0)
	_question_yes.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_question_yes.pressed.connect(confirm_reset)
	answers.add_child(_question_yes)
	var no := _flat_button("No", Strings.of(RESET_NO), UiStyle.FONT_HEADING)
	no.custom_minimum_size = Vector2(220.0, 56.0)
	no.alignment = HORIZONTAL_ALIGNMENT_CENTER
	no.pressed.connect(cancel_reset)
	answers.add_child(no)
	var bottom := Control.new()
	bottom.custom_minimum_size.y = 40.0
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_question.add_child(bottom)
	# A page of lore, in place of the list.
	_reading = VBoxContainer.new()
	_reading.name = "Reading"
	_reading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reading.add_theme_constant_override(&"separation", 14)
	_reading.visible = false
	# Plan 26, А8: in the scroll too - a page of lore may be taller than the screen.
	_body.add_child(_reading)
	_reading_title = UiStyle.label("", UiStyle.FONT_HEADING, COLOR_OURS)
	_reading_title.name = "PageTitle"
	_reading.add_child(_reading_title)
	_reading_text = _wrapped("", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT, WIDTH - PADDING * 2.0 - 40.0)
	_reading_text.name = "PageText"
	_reading.add_child(_reading_text)
	# The keys' line at the panel's foot (the teacher's panel is taller than a tab).
	var foot := Control.new()
	foot.name = "Foot"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(foot)
	_keys = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Plan 26, А8: longer words wrap, never widen the panel.
	_keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_keys)


func _heading(node_name: String, text: String) -> Label:
	var label := UiStyle.label(text, UiStyle.FONT_HEADING, COLOR_OURS)
	label.name = node_name
	return label


## A cell of a row: its words wrapped to its column, in the middle of the line.
func _cell(text: String, font_size: int, color: Color, width: float) -> Label:
	var label := _wrapped(text, font_size, color, width)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_FILL
	return label


func _wrapped(text: String, font_size: int, color: Color, width: float) -> Label:
	var label := UiStyle.label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	return label


func _flat_button(button_name: String, text: String, font_size: int) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override(&"font_size", font_size)
	_style_row(button)
	UiFocus.hover(button)
	return button


static func _style_row(button: Button) -> void:
	var normal := UiStyle.panel_box(Color(0.0, 0.0, 0.0, 0.0), COLOR_ROW, 0)
	var focus := UiStyle.panel_box(COLOR_OURS, COLOR_ROW_FOCUS, 2)
	var pressed := UiStyle.panel_box(COLOR_OURS, Color(COLOR_OURS, 0.22), 2)
	var off := UiStyle.panel_box(Color(0.0, 0.0, 0.0, 0.0), Color(1.0, 1.0, 1.0, 0.015), 0)
	for box: StyleBoxFlat in [normal, focus, pressed, off]:
		box.content_margin_left = float(ROW_MARGIN)
		box.content_margin_right = float(ROW_MARGIN)
	button.add_theme_stylebox_override(&"normal", normal)
	button.add_theme_stylebox_override(&"hover", normal)
	button.add_theme_stylebox_override(&"focus", focus)
	button.add_theme_stylebox_override(&"pressed", pressed)
	button.add_theme_stylebox_override(&"hover_pressed", pressed)
	button.add_theme_stylebox_override(&"disabled", off)
	button.add_theme_color_override(&"font_color", UiStyle.COLOR_TEXT)
	button.add_theme_color_override(&"font_focus_color", UiStyle.COLOR_TEXT)
	button.add_theme_color_override(&"font_hover_color", UiStyle.COLOR_TEXT)
	button.add_theme_color_override(&"font_pressed_color", UiStyle.COLOR_TEXT)
	button.add_theme_color_override(&"font_disabled_color", COLOR_LOCKED)


## §8ч.3: a tab of the strip - the one shown in our ochre, underlined; the
## others dim; no box round either; room on the right for its dot when it has one.
static func _style_tab(button: Button, active: bool, dot: bool) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	box.border_color = COLOR_OURS
	box.border_width_bottom = 3 if active else 0
	box.content_margin_left = TAB_MARGIN
	box.content_margin_right = TAB_MARGIN_RIGHT if dot else TAB_MARGIN
	box.content_margin_top = 2.0
	box.content_margin_bottom = 4.0
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
		button.add_theme_stylebox_override(state, box)
	var color := COLOR_OURS if active else UiStyle.COLOR_TEXT_DIM
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		button.add_theme_color_override(state, color)


static func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


## The steps of a purchase: a filled ochre circle a step bought, a ring a step left.
class Pips extends Control:
	var bought: int = 0
	var steps: int = 0
	var locked: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := size.y * 0.5
		var ring := Color(COLOR_LOCKED, 0.8)
		for step in steps:
			var centre := Vector2(PIP_RADIUS + 1.0 + step * PIP_STEP, y)
			if step < bought and not locked:
				draw_circle(centre, PIP_RADIUS, COLOR_OURS)
			else:
				draw_arc(centre, PIP_RADIUS - 0.75, 0.0, TAU, 20, ring, 1.5, true)


## §8ч.3: an unread one's mark - a small dot in our ochre.
class Dot extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(size * 0.5, DOT_RADIUS, COLOR_OURS, true, -1.0, true)


## A padlock: its body and its shackle, in the grey of what is shut.
class Lock extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var body := Rect2(Vector2(1.0, size.y * 0.45), Vector2(size.x - 2.0, size.y * 0.55))
		draw_rect(body, COLOR_LOCKED)
		draw_arc(Vector2(size.x * 0.5, size.y * 0.45), size.x * 0.32, PI, TAU, 14, COLOR_LOCKED, 2.0, true)


## A task's mark: a tick for one done, an ochre ring for one under way, a grey
## ring for one waiting its turn.
class Mark extends Control:
	var state: StringName = &""

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var centre := Vector2(size.x * 0.5, 14.0)
		match state:
			TASK_DONE:
				draw_polyline(PackedVector2Array([centre + Vector2(-6.0, 0.0), centre + Vector2(-1.5, 5.0), centre + Vector2(7.0, -6.0)]), COLOR_DONE, 2.5, true)
			TASK_QUEUED:
				draw_arc(centre, 6.0, 0.0, TAU, 20, COLOR_LOCKED, 1.5, true)
			_:
				draw_arc(centre, 6.0, 0.0, TAU, 20, COLOR_OURS, 2.0, true)


## Rules §8о.2: the ally's line over the list now ("" with none).
func said_text() -> String:
	return _said.text if _said != null and _said.visible else ""
