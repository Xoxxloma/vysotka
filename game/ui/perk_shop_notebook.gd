## The teacher's notebook under his rows (§8л.12): his tasks, his observation over an active one
## (§8н.3), and the pages of lore they opened - a button each, opened to read.
extends HBoxContainer

## A page's button pressed: the page of lore `id` to read.
signal page_picked(id: StringName)

const KIT := preload("res://ui/perk_shop_kit.gd")
const MARKS := preload("res://ui/perk_shop_marks.gd")
const TASKS_TITLE := &"SHOP_TASKS_TITLE"
const PAGES_TITLE := &"SHOP_PAGES_TITLE"
const NO_TASKS := &"SHOP_NO_TASKS"
const NO_PAGES := &"SHOP_NO_PAGES"
const TASK_PERK := &"SHOP_TASK_PERK"
const TASK_LORE := &"SHOP_TASK_LORE"
const TASK_DONE_TEXT := &"SHOP_TASK_DONE_TEXT"
const TASK_QUEUED_TEXT := &"SHOP_TASK_QUEUED_TEXT"
const TASKS_WIDTH := 900.0
const TASK_NOTE_WIDTH := 310.0
## The teacher's observation in line with the task's words (its mark's width and the gap after it).
const OBSERVATION_INDENT := 30
## Between the tasks' column and the pages'; the pages take the rest of the panel's width.
const GAP := 40
const PAGES_WIDTH := KIT.WIDTH - KIT.PADDING * 2.0 - TASKS_WIDTH - GAP

## A task's words as the screen writes them (task: Dictionary) -> String.
var _task_line: Callable
var _tasks: VBoxContainer
var _pages: VBoxContainer


## `task_line`: a task's words, the screen's (the pause writes them so too).
func _init(task_line: Callable) -> void:
	_task_line = task_line
	name = "Notebook"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	visible = false
	var tasks_column := VBoxContainer.new()
	tasks_column.name = "TasksColumn"
	tasks_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tasks_column.custom_minimum_size.x = TASKS_WIDTH
	tasks_column.add_theme_constant_override(&"separation", 8)
	add_child(tasks_column)
	tasks_column.add_child(_heading("TasksTitle", Strings.of(TASKS_TITLE)))
	_tasks = VBoxContainer.new()
	_tasks.name = "Tasks"
	_tasks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# His notes over the active tasks - the notebook fits as written.
	_tasks.add_theme_constant_override(&"separation", 4)
	tasks_column.add_child(_tasks)
	var pages_column := VBoxContainer.new()
	pages_column.name = "PagesColumn"
	pages_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages_column.add_theme_constant_override(&"separation", 8)
	add_child(pages_column)
	pages_column.add_child(_heading("PagesTitle", Strings.of(PAGES_TITLE)))
	_pages = VBoxContainer.new()
	_pages.name = "Pages"
	_pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pages.add_theme_constant_override(&"separation", KIT.ROW_GAP)
	pages_column.add_child(_pages)


## His tasks and pages (the screen's page's "tasks", "pages") anew; the pages' buttons, in order, each asking
## its page by page_picked.
func fill(tasks: Array, pages: Array) -> Array[Control]:
	clear()
	if tasks.is_empty():
		_tasks.add_child(KIT.wrapped(Strings.of(NO_TASKS), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM, TASKS_WIDTH))
	for task: Dictionary in tasks:
		_tasks.add_child(_task(task))
	var buttons: Array[Control] = []
	if pages.is_empty():
		_pages.add_child(KIT.wrapped(Strings.of(NO_PAGES), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM, PAGES_WIDTH))
	for page: Dictionary in pages:
		var id: StringName = page.get("id", &"")
		var button := KIT.flat_button("Page_%s" % id, str(page.get("title", "")), UiStyle.FONT_BODY)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(PAGES_WIDTH, KIT.ROW_HEIGHT)
		button.pressed.connect(page_picked.emit.bind(id))
		_pages.add_child(button)
		buttons.append(button)
	return buttons


func clear() -> void:
	KIT.clear_box(_tasks)
	KIT.clear_box(_pages)


static func _heading(node_name: String, text: String) -> Label:
	var label := UiStyle.label(text, UiStyle.FONT_HEADING, KIT.COLOR_OURS)
	label.name = node_name
	return label


## The button of the page of lore `id`; null without it.
func page_button(id: StringName) -> Button:
	return _pages.get_node_or_null(NodePath("Page_%s" % id)) as Button


## A task: the teacher's observation over it (§8н.3 - an active one's only, the whole column wide), then its mark,
## its words and what it gives or its state.
func _task(task: Dictionary) -> Control:
	var state: StringName = task.get("state", KIT.TASK_ACTIVE)
	var line := HBoxContainer.new()
	line.name = "Line"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 12)
	var mark := MARKS.Mark.new()
	mark.name = "Mark"
	mark.state = state
	mark.custom_minimum_size = Vector2(18.0, 26.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(mark)
	var queued := state == KIT.TASK_QUEUED
	var said: String = _task_line.call(task)
	var words := KIT.cell(said, UiStyle.FONT_BODY, KIT.COLOR_LOCKED if queued else UiStyle.COLOR_TEXT, TASKS_WIDTH - TASK_NOTE_WIDTH - 42.0)
	words.name = "Text"
	line.add_child(words)
	var under := KIT.cell(_task_note(task, state), UiStyle.FONT_SMALL, KIT.COLOR_DONE if state == KIT.TASK_DONE else UiStyle.COLOR_TEXT_DIM, TASK_NOTE_WIDTH)
	under.name = "Note"
	under.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(under)
	var block := VBoxContainer.new()
	block.name = "Task_%s" % task.get("id", &"")
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_theme_constant_override(&"separation", 2)
	var observation := str(task.get("note", ""))
	if not observation.is_empty() and state == KIT.TASK_ACTIVE:
		var indent := UiStyle.margin(0)
		indent.name = "Indent"
		indent.add_theme_constant_override(&"margin_left", OBSERVATION_INDENT)
		var seen := KIT.wrapped(observation, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM, TASKS_WIDTH - OBSERVATION_INDENT - 12.0)
		seen.name = "Observation"
		indent.add_child(seen)
		block.add_child(indent)
	block.add_child(line)
	return block


## What a task gives (its perk, else a page of lore), or its state's words.
static func _task_note(task: Dictionary, state: StringName) -> String:
	var perk := str(task.get("perk", ""))
	var gives := Strings.of(TASK_PERK) % perk if not perk.is_empty() else Strings.of(TASK_LORE)
	match state:
		KIT.TASK_DONE:
			return Strings.of(TASK_DONE_TEXT) % gives
		KIT.TASK_QUEUED:
			return Strings.of(TASK_QUEUED_TEXT)
	return gives
