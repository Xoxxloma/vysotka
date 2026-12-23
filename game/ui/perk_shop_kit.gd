## The shelter screen's kit (PerkShopScreen and its parts, §8л.5, §8л.12, §8ч.3): the words of its data - a row's
## state, a task's, the notebook's tabs - its sizes, our colours and its small widgets. Knows no part and no screen.
## No class_name: preload("res://ui/perk_shop_kit.gd").
extends RefCounted

## A row's state, as the owner gives it (MetaPerks.rows).
const STATE_BUY := &"buy"
const STATE_SHORT := &"short"
const STATE_DONE := &"done"
const STATE_LOCKED := &"locked"
## The notebook with its two pages bought: pages 3-5 later (§8л.12).
const STATE_SOON := &"soon"
## A task's state on the teacher's screen.
const TASK_ACTIVE := &"active"
const TASK_DONE := &"done"
const TASK_QUEUED := &"queued"
## §8ч.3: the notebook's tabs and their titles.
const TAB_TASKS := &"tasks"
const TAB_NOTES := &"notes"
const TAB_CARDS := &"cards"
const TABS: Array[StringName] = [TAB_TASKS, TAB_NOTES, TAB_CARDS]
const TAB_TITLES: Dictionary[StringName, StringName] = {
	TAB_TASKS: &"ARCHIVE_TAB_TASKS", TAB_NOTES: &"ARCHIVE_TAB_NOTES", TAB_CARDS: &"ARCHIVE_TAB_CARDS",
}

## Our own (§8и.6): the name, the focus, the steps bought.
const COLOR_OURS := Palette.ALLY
const COLOR_LOCKED := UiStyle.COLOR_LOCKED
const COLOR_DONE := Palette.GREEN
## A card's plate's plain rim (an elite met: red).
const PICTURE_EDGE := Color(0.27, 0.31, 0.37)

## One width for the three: the engineer's rows (§8м.1, §8л.15) fit a 900 px screen a line each, the lock's
## «откроется после победы над Трёхликой» a line too.
const WIDTH := 1560.0
const PADDING := 16
const ROW_HEIGHT := 25.0
const ROW_GAP := 1
## A row's words this far in from its edges: the inset of its button (UiStyle.row_button).
const ROW_MARGIN := UiStyle.ROW_MARGIN
## An unread one's dot (the marks' Dot).
const DOT_RADIUS := 5.0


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
	UiStyle.row_button(button, COLOR_OURS)
	UiFocus.hover(button)
	return button


## A task as the teacher's screen and the pause write it: its words, his observation of the house (§8о.3: no
## «урок», «упражнение», «контрольная» shown - its kind stays in the data only).
static func task_line(task: Dictionary) -> String:
	return str(task.get("text", ""))


static func clear_box(box: Node) -> void:
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()
