## Rules §8л.12 (task 17): a task of the teacher's done in the run - «ЗАДАНИЕ
## УЧИТЕЛЯ: «Пробей броню громилы выстрелом барабана» — выполнено» for 2 s, a
## banner at the top of the screen under the room's line, in the ochre of our own
## (§8и.6). Its own place, not the big caption's (ShotCaption): the caption keeps
## telling the fight (a module, a misfire, a glitch), and a task's words are too
## long for its one big line. Counts game time: the pause holds it.
class_name TaskBanner
extends PanelContainer

const GROUP := &"task_banner"
const TEXT := &"BANNER_TASK_DONE"
const SHOW_SEC := 2.0
const FADE_SEC := 0.3
## Its middle this share of the screen's height down: under the room's line.
const TOP_SHARE := 0.11
const FONT := 26

var _label: Label
var _left: float = 0.0


func _ready() -> void:
	name = "TaskBanner"
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_theme_stylebox_override(&"panel", UiStyle.panel_box(Color(Palette.ALLY, 0.7)))
	var margin := UiStyle.margin(14)
	margin.add_theme_constant_override(&"margin_left", 26)
	margin.add_theme_constant_override(&"margin_right", 26)
	add_child(margin)
	_label = UiStyle.label("", FONT, Palette.ALLY)
	_label.name = "Line"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	margin.add_child(_label)
	visible = false
	get_viewport().size_changed.connect(_layout)


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	modulate.a = clampf(_left / FADE_SEC, 0.0, 1.0)
	if _left <= 0.0:
		visible = false


## Shows the task `words` done (its words without the kind: «Пробей броню …»).
func show_done(words: String) -> void:
	_label.text = tr(TEXT) % words.trim_prefix("«").trim_suffix("»")
	_left = SHOW_SEC
	modulate.a = 1.0
	visible = true
	_layout()


## Rules §8ч.1 (task 21): any line of the same kind for SHOW_SEC - a note
## picked up: «Записка: <title>».
func show_text(line: String) -> void:
	_label.text = line
	_left = SHOW_SEC
	modulate.a = 1.0
	visible = true
	_layout()


func is_showing() -> bool:
	return visible and _left > 0.0


func text() -> String:
	return _label.text if is_showing() else ""


func _layout() -> void:
	reset_size()
	var screen := get_viewport_rect().size
	size = get_combined_minimum_size()
	position = Vector2((screen.x - size.x) * 0.5, screen.y * TOP_SHARE - size.y * 0.5)
