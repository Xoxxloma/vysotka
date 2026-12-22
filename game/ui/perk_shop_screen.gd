## The shelter screen of one of the three (§8л.5): the doctor's and the engineer's permanent upgrades, the teacher's
## notebook (§8л.12; tabs «Задания», «Записки», «Картотека», §8ч.3). Tree paused while open; Esc closes it and the
## talk goes on. All rows fit 1280 × 720 unscrolled (§8м.1, §8яу.21); no red or teal: nothing here is a danger or the hero.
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
const SUBTITLES: Dictionary[StringName, StringName] = {
	DOCTOR: &"SHOP_SUB_DOCTOR",
	ENGINEER: &"SHOP_SUB_ENGINEER",
	TEACHER: &"SHOP_SUB_TEACHER",
}
const RESET_TEXT := &"SHOP_RESET_TEXT"
const KEYS := &"SHOP_KEYS"
const KEYS_TEACHER := &"SHOP_KEYS_TEACHER"
const KEYS_RESET := &"SHOP_KEYS_RESET"
const KEYS_PAGE := &"SHOP_KEYS_PAGE"
## §8ч.3: the notebook's tabs, their titles, the archive's keys.
const TAB_TASKS := &"tasks"
const TAB_NOTES := &"notes"
const TAB_CARDS := &"cards"
const TABS: Array[StringName] = [TAB_TASKS, TAB_NOTES, TAB_CARDS]
const TAB_TITLES: Dictionary[StringName, StringName] = {
	TAB_TASKS: &"ARCHIVE_TAB_TASKS", TAB_NOTES: &"ARCHIVE_TAB_NOTES", TAB_CARDS: &"ARCHIVE_TAB_CARDS",
}
const KEYS_ARCHIVE := &"ARCHIVE_KEYS"
## An unread one's dot (the parts' MARKS.Dot); a card's plate's plain rim (an elite met: red).
const DOT_RADIUS := 5.0
const PICTURE_EDGE := Color(0.27, 0.31, 0.37)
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

## One width for the three: the engineer's rows (§8м.1, §8л.15) fit a 900 px screen a line each, the lock's
## «откроется после победы над Трёхликой» a line too.
const WIDTH := 1560.0
const PADDING := 16
## The panel within the screen, this much off its top and foot; a taller list scrolls (the focus followed, the
## wheel, the right stick STICK_SCROLL px a second).
const SCREEN_MARGIN := 10.0
const MIN_LIST := 120.0
const STICK_SCROLL := 900.0
const ROW_HEIGHT := 25.0
const ROW_GAP := 1
## Between the head, its rule, the list and the keys.
const BLOCK_GAP := 4
## The ally's name over his rows.
const NAME_FONT := UiStyle.FONT_HEADING + 8
## A row's words this far in from its edges.
const ROW_MARGIN := 14
## The parts: a row's line, the teacher's notebook and tabs, the archive's tab, the reset's question.
const ROW := preload("res://ui/perk_shop_row.gd")
const NOTEBOOK := preload("res://ui/perk_shop_notebook.gd")
const TABS_STRIP := preload("res://ui/perk_shop_tabs.gd")
const ARCHIVE := preload("res://ui/perk_shop_archive.gd")
const QUESTION := preload("res://ui/perk_shop_question.gd")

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
## §8о.2: the ally's line of «задания и покупки» over the list, one at random each time the screen opens.
var _said: Label
## A purchase asked: its line («Подкрутил…») once the rows come anew.
var _bought: bool = false
var _scrap: Label
## What the list shows: the rows, the reset, the teacher's tasks and pages.
var _main: VBoxContainer
## The list's scroll (its height the screen's room at most) and what it holds - the list (_main) and a page of
## lore read (_reading); the frames its height is fitted again on (the containers' sizes settle a frame on).
var _scroll: ScrollContainer
var _body: VBoxContainer
var _fit_left: int = 0
var _list: VBoxContainer
var _reset: Button
var _notebook: NOTEBOOK
var _question: QUESTION
var _reading: VBoxContainer
var _reading_title: Label
var _reading_text: Label
var _keys: Label
## §8ч.3: the tab shown, the tabs' strip, the archive's tab.
var _tab: StringName = TAB_TASKS
var _tabs: TABS_STRIP
var _archive: ARCHIVE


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
	return _archive.button(_tab, id) if _archive != null else null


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
	return _tabs != null and _tabs.has_new(tab_id)


## The title and the text shown on the right of the archive's tab; "" for none.
func archive_text() -> String:
	return _archive.text() if _archive != null else ""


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
	_question.focus_yes()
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


## A task as the teacher's screen and the pause write it: its words, his observation of the house (§8о.3: no
## «урок», «упражнение», «контрольная» shown - its kind stays in the data only).
static func task_line(task: Dictionary) -> String:
	return str(task.get("text", ""))


## The button of the page of lore `id` (a task done); null without it.
func page_button(id: StringName) -> Button:
	return _notebook.page_button(id)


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
	clear_box(_list)
	for info: Dictionary in page.get("rows", []):
		var id: StringName = info.get("id", &"")
		_rows[id] = info.duplicate()
		var button := _row_button(id)
		_list.add_child(ROW.build(id, info, button))
		_focusables.append(button)
	var refund := int(page.get("reset", -1))
	_reset.visible = refund >= 0
	if _reset.visible:
		_reset.text = Strings.of(RESET_TEXT) % refund
		_reset.disabled = refund <= 0
		_reset.focus_mode = Control.FOCUS_NONE if _reset.disabled else Control.FOCUS_ALL
		_question.ask_of(refund)
		if not _reset.disabled:
			_focusables.append(_reset)
	_notebook.clear()
	if teacher:
		var tasks: Array = page.get("tasks", [])
		var pages: Array = page.get("pages", [])
		_focusables.append_array(_notebook.fill(tasks, pages, open_page))
	else:
		_tab = TAB_TASKS
	_apply_tab()


## A row's button, under its words: the focus, the press that buys (§8л.5), the row's frame.
func _row_button(id: StringName) -> Button:
	var button := Button.new()
	button.name = "Row_%s" % id
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size.y = ROW_HEIGHT
	_style_row(button)
	button.pressed.connect(buy.bind(id))
	# §8э.2: the mouse takes the focus, never from the stick.
	UiFocus.hover(button)
	return button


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
	_tabs.refresh(_page, _tab, teacher)
	if teacher and not tasks:
		var items: Array = _page.get(String(_tab), [])
		_archive.fill(_tab, items, int(_page.get("%s_total" % _tab, items.size())))
	else:
		_archive.clear()
	fit_height()


## The list as tall as it is, the screen's room at most (SCREEN_MARGIN off its top and foot): a longer one
## scrolls. Its min sizes are its children's (they are taken out at once, not left to be freed): no frame to wait.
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


## The right stick (the aim's actions) scrolls a list taller than the screen - the tasks are no buttons, the focus
## never comes to them.
func _process(delta: float) -> void:
	if _fit_left > 0 and _scroll != null:
		_fit_left -= 1
		_fit_now()
	if not visible or _scroll == null or not _body.is_visible_in_tree():
		return
	var axis := Input.get_axis(&"aim_up", &"aim_down")
	if absf(axis) > 0.25:
		_scroll.scroll_vertical += roundi(axis * STICK_SCROLL * delta)


## The rim of the shown card's plate.
func picture_rim() -> Color:
	return _archive.picture_rim()


func is_shown_silhouette() -> bool:
	return _archive.is_shown_silhouette()


## §8ч.3: an archive's item read for the first time - its tab's dot anew, the owner told a frame on (not inside
## the focus's change).
func _on_item_read(id: String) -> void:
	_tabs.refresh(_page, _tab, _who == TEACHER)
	archive_read.emit.call_deferred(_tab, id)


# --- focus ----------------------------------------------------------------------

func _focus_first() -> void:
	# §8ч.3: an archive's tab - its first unread, else its first.
	if _archive.visible:
		_archive.focus_first()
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
	out.append_array(_archive.buttons())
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


## The screen's blocks top to bottom: the frame, the head, the teacher's tabs, the list, the reset's question, the
## page of lore, the keys.
func _build_ui() -> void:
	var column := _build_frame()
	_build_head(column)
	# §8ч.3: the teacher's tabs - «Задания · Записки · Картотека», a click one too.
	_tabs = TABS_STRIP.new(show_tab)
	column.add_child(_tabs)
	_build_list(column)
	# The reset's question, in place of the list.
	_question = QUESTION.new(confirm_reset, cancel_reset)
	column.add_child(_question)
	_build_reading()
	_build_foot(column)


## The dimmed screen and the panel in its middle; its column.
func _build_frame() -> VBoxContainer:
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
	return column


## The head: the ally's name and what he sells, the player's scrap on the right; its rule; his line (§8о.2).
func _build_head(column: VBoxContainer) -> void:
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


## The list: the rows, the engineer's reset, the teacher's notebook or an archive's tab - in a scroll, as the
## teacher's tasks with his notes or an ally's longer words grow past the screen.
func _build_list(column: VBoxContainer) -> void:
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
	_reset = flat_button("Reset", "", UiStyle.FONT_BODY)
	_reset.custom_minimum_size.y = ROW_HEIGHT + 4.0
	_reset.pressed.connect(ask_reset)
	_reset.visible = false
	_main.add_child(_reset)
	_notebook = NOTEBOOK.new()
	_main.add_child(_notebook)
	_archive = ARCHIVE.new(self)
	_archive.item_read.connect(_on_item_read)
	_main.add_child(_archive)


## A page of lore, in place of the list - in the scroll too: a page may be taller than the screen.
func _build_reading() -> void:
	_reading = VBoxContainer.new()
	_reading.name = "Reading"
	_reading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reading.add_theme_constant_override(&"separation", 14)
	_reading.visible = false
	_body.add_child(_reading)
	_reading_title = UiStyle.label("", UiStyle.FONT_HEADING, COLOR_OURS)
	_reading_title.name = "PageTitle"
	_reading.add_child(_reading_title)
	_reading_text = wrapped("", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT, WIDTH - PADDING * 2.0 - 40.0)
	_reading_text.name = "PageText"
	_reading.add_child(_reading_text)


## The keys' line at the panel's foot (the teacher's panel is taller than a tab).
func _build_foot(column: VBoxContainer) -> void:
	var foot := Control.new()
	foot.name = "Foot"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(foot)
	_keys = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Longer words wrap, never widen the panel.
	_keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_keys)


# --- the screen's widgets, its parts' too ----------------------------------------

## A cell of a row: its words wrapped to its column, in the middle of the line.
static func cell(text: String, font_size: int, color: Color, width: float) -> Label:
	var label := wrapped(text, font_size, color, width)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_FILL
	return label


static func wrapped(text: String, font_size: int, color: Color, width: float) -> Label:
	var label := UiStyle.label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	return label


## A button framed as a row: the focus and the mouse's hover take it (§8э.2).
static func flat_button(button_name: String, text: String, font_size: int) -> Button:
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


static func clear_box(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


## Rules §8о.2: the ally's line over the list now ("" with none).
func said_text() -> String:
	return _said.text if _said != null and _said.visible else ""
