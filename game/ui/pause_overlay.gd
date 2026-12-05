## Pause (Esc, Start): freezes the tree and shows the controls. From the menu R
## starts the same run again and Enter (the key, not the gamepad's A) a new one;
## B goes back to the game. Leaving the game asks first: the button «Выйти из
## игры» or `quit_game` (Backspace) opens the question, Enter, A or «Выйти» quits,
## Esc, B or «Остаться» goes back to the menu. Q quits nothing: in the revolver
## mode it is a drum key. F11 toggles fullscreen at any time.
##
## The drum keys are named only when there is a drum, Q and R only in the
## revolver mode; the text is written anew each time the menu opens. A small
## line at the bottom tells the host's session, RunOverlay.session_text(), and
## its clock runs while the menu is open.
##
## The tree may already stand still when the menu opens (another screen paused
## it). Closing the menu then leaves the tree as it was found, so Esc never
## unfreezes the game under that screen. A restart always lets the tree run.
class_name PauseOverlay
extends CanvasLayer

## R or Enter pressed on the pause screen. The scene that owns the overlay
## restarts; while the tree is paused that scene gets no input of its own.
signal restart_requested
signal new_run_requested
## The player confirmed leaving the game. The game quits right after, unless
## `quits_game` is false (tests).
signal quit_confirmed

## The pause menu is in this group: other screens ask it whether it is open.
const GROUP := &"pause_menu"
const TITLE := "ПАУЗА"
const LINES_FIGHT := (
	"WASD — движение        мышь — прицел\n"
	+ "ЛКМ — удар        ПКМ — захват / бросок        пробел — рывок"
)
const LINE_DRUM := "F — выстрел барабана        E — подобрать модуль"
const LINE_REVOLVER := "Q — холостой щелчок        R — прокрутка барабана"
## The same for a gamepad (rules, section 9): named once the last device touched is one.
const LINES_FIGHT_PAD := (
	"левый стик — движение        правый стик — прицел\n"
	+ "X — удар        RT — захват / бросок        A — рывок"
)
const LINE_DRUM_PAD := "RB — выстрел барабана        Y — подобрать модуль"
const LINE_REVOLVER_PAD := "LB — холостой щелчок        LT — прокрутка барабана"
## Rules §8д.20 (task 13): the drum's loop - no F, no R; the shot is the strong
## strike's (the fight's line names it), Q turns the chamber on.
const LINE_LOOP := "Q — провернуть камору        E — подобрать"
const LINE_LOOP_PAD := "LB — провернуть камору        Y — подобрать"
const LINE_MENU_PAD := "B или Start — продолжить"
const LINES_MENU := (
	"в этом меню: R — заново с тем же сидом        Enter — новый забег\n"
	+ "Esc — продолжить        F11 — полный экран        Backspace — выйти из игры"
)
const QUIT_BUTTON := "Выйти из игры"
const QUIT_QUESTION := "Выйти из игры?"
const QUIT_YES := "Выйти"
const QUIT_NO := "Остаться"
const QUIT_KEYS := "Enter — выйти        Esc — остаться"
const FONT_TEXT := 24
const TAKEN_WIDTH := 900.0
## Rules §8л.12: the teacher's tasks under way.
const TASKS_TITLE := "Задания учителя:"
const TASK_LINE := "• %s"
## The knobs of the drum the controls hint follows; their defaults live in DrumController.
const ENABLED_KEY := &"drum/enabled"
const MODE_KEY := &"drum/mode"

## False: a confirmed exit only sends quit_confirmed (tests).
var quits_game: bool = true

var _dim: ColorRect
var _menu: VBoxContainer
var _text: Label
## The upgrades the run has taken (§8б.22); hidden when none.
var _taken: Label
## Rules §8л.12: the teacher's tasks under way; hidden when none.
var _tasks: Label
var _quit_button: Button
var _question: VBoxContainer
var _session: Label
## The tree was already paused by somebody else when the menu opened.
var _frozen_before: bool = false
## The last device touched was a gamepad: the menu names its buttons.
var _gamepad: bool = false


func _ready() -> void:
	layer = 90
	add_to_group(GROUP)
	# Keeps running while the tree is paused, otherwise it could never unpause.
	process_mode = Node.PROCESS_MODE_ALWAYS

	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0.0, 0.0, 0.02, 0.75)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.visible = false
	add_child(_dim)

	var centre := CenterContainer.new()
	centre.name = "Centre"
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.add_child(centre)

	_menu = VBoxContainer.new()
	_menu.name = "Menu"
	_menu.add_theme_constant_override(&"separation", 24)
	centre.add_child(_menu)
	_text = _label("Text", "", FONT_TEXT)
	_menu.add_child(_text)
	# Task 8 (rules §8б.22): what the run has taken.
	_taken = _label("Taken", "", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT)
	_taken.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_taken.custom_minimum_size.x = TAKEN_WIDTH
	_taken.visible = false
	_menu.add_child(_taken)
	# Task 17 (rules §8л.12): the teacher's tasks under way, by the upgrades.
	_tasks = _label("Tasks", "", UiStyle.FONT_BODY, Palette.ALLY)
	_tasks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tasks.custom_minimum_size.x = TAKEN_WIDTH
	_tasks.visible = false
	_menu.add_child(_tasks)
	_quit_button = _button("QuitButton", QUIT_BUTTON, ask_quit)
	_quit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu.add_child(_quit_button)

	_question = VBoxContainer.new()
	_question.name = "Question"
	_question.add_theme_constant_override(&"separation", 24)
	_question.visible = false
	centre.add_child(_question)
	_question.add_child(_label("Ask", QUIT_QUESTION, UiStyle.FONT_TITLE))
	var answers := HBoxContainer.new()
	answers.name = "Answers"
	answers.alignment = BoxContainer.ALIGNMENT_CENTER
	answers.add_theme_constant_override(&"separation", 32)
	answers.add_child(_button("Yes", QUIT_YES, confirm_quit))
	answers.add_child(_button("No", QUIT_NO, cancel_quit))
	_question.add_child(answers)
	_question.add_child(_label("Keys", QUIT_KEYS, UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM))

	_session = _label("Session", "", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_session.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_session.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_session.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_session.offset_bottom = -16.0
	_session.visible = false
	_dim.add_child(_session)
	_refresh_text()


func _exit_tree() -> void:
	# A scene reload while paused must not leave the next scene frozen.
	get_tree().paused = false


func _process(_delta: float) -> void:
	if is_paused():
		_refresh_session()


func _input(event: InputEvent) -> void:
	var device := GameHud.device_of(event)
	if device != GameHud.DEVICE_NONE and (device == GameHud.DEVICE_GAMEPAD) != _gamepad:
		_gamepad = device == GameHud.DEVICE_GAMEPAD
		_refresh_text()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		toggle_fullscreen()
	elif is_asking_to_quit():
		# The question takes every key: Enter or A leaves, Esc or B goes back,
		# nothing else counts.
		if event.is_action_pressed(&"confirm"):
			get_viewport().set_input_as_handled()
			confirm_quit()
		elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
			get_viewport().set_input_as_handled()
			cancel_quit()
		elif event.is_action_pressed(&"drum_spin") or event.is_action_pressed(&"quit_game"):
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"pause"):
		set_paused(not is_paused())
		get_viewport().set_input_as_handled()
	elif not is_paused():
		return
	elif event.is_action_pressed(&"ui_cancel"):
		# B on the gamepad: back to the game.
		get_viewport().set_input_as_handled()
		set_paused(false)
	elif event.is_action_pressed(&"quit_game"):
		get_viewport().set_input_as_handled()
		ask_quit()
	elif event.is_action_pressed(&"drum_spin"):
		_close_and_run()
		get_viewport().set_input_as_handled()
		restart_requested.emit()
	elif event.is_action_pressed(&"confirm") and event is not InputEventJoypadButton:
		# Enter only: A on a gamepad means "choose" and is pressed out of habit;
		# it must not throw the run away.
		_close_and_run()
		get_viewport().set_input_as_handled()
		new_run_requested.emit()


func is_paused() -> bool:
	return _dim.visible


## Opens or closes the menu. Opening freezes the tree and writes the controls as
## the drum stands now; closing puts the tree back the way the menu found it.
func set_paused(paused: bool) -> void:
	if paused == is_paused():
		return
	if paused:
		_frozen_before = get_tree().paused
		_refresh_text()
		_refresh_session()
		_refresh_taken()
		_refresh_tasks()
	_show_question(false)
	_dim.visible = paused
	get_tree().paused = paused or _frozen_before
	if not paused:
		_frozen_before = false


## True when some pause menu in `tree` is open.
static func is_menu_open(tree: SceneTree) -> bool:
	for node in tree.get_nodes_in_group(GROUP):
		var menu := node as PauseOverlay
		if menu != null and menu.is_paused():
			return true
	return false


## Asks whether to leave the game. Only from the open menu.
func ask_quit() -> void:
	if is_paused():
		_show_question(true)


func is_asking_to_quit() -> bool:
	return is_paused() and _question.visible


## The answer is yes: the game quits.
func confirm_quit() -> void:
	if not is_asking_to_quit():
		return
	quit_confirmed.emit()
	if quits_game:
		get_tree().quit()


## The answer is no: back to the menu, the game still paused.
func cancel_quit() -> void:
	_show_question(false)


## The controls the menu shows now (without the menu's own keys).
func get_controls_text() -> String:
	return _text.text


## The host's session line at the bottom of the menu as it is shown now.
func get_session_text() -> String:
	return _session.text


## The controls: the drum keys only with a drum, Q and R only in the revolver
## mode; a gamepad's buttons for a gamepad. The menu's own keys stay: they are
## the host's.
static func controls_text(drum_on: bool, revolver: bool, gamepad: bool = false) -> String:
	# Rules §8в.1: «сильный удар» on the grab's button with the grab off.
	var lines := PackedStringArray([TITLE, "", Strike.controls(LINES_FIGHT_PAD if gamepad else LINES_FIGHT)])
	if drum_on and Guards.loop_on():
		lines.append(LINE_LOOP_PAD if gamepad else LINE_LOOP)
	elif drum_on:
		lines.append(LINE_DRUM_PAD if gamepad else LINE_DRUM)
		if revolver:
			lines.append(LINE_REVOLVER_PAD if gamepad else LINE_REVOLVER)
	lines.append("")
	if gamepad:
		lines.append(LINE_MENU_PAD)
	lines.append(LINES_MENU)
	return "\n".join(lines)


func is_gamepad() -> bool:
	return _gamepad


func _refresh_text() -> void:
	var drum_on := Tuning.f(ENABLED_KEY, DrumController.TUNING[ENABLED_KEY]) > 0.5
	var revolver := Tuning.f(MODE_KEY, DrumController.TUNING[MODE_KEY]) > 0.5
	_text.text = controls_text(drum_on, drum_on and revolver, _gamepad)


## What the run has taken, as its director says (RunDirector.taken_text); hidden when nothing.
func get_taken_text() -> String:
	return _taken.text if _taken.visible else ""


func _refresh_taken() -> void:
	var text := ""
	var director := get_tree().get_first_node_in_group(&"run_director")
	if director != null and director.has_method(&"taken_text"):
		text = str(director.call(&"taken_text"))
	_taken.text = text
	_taken.visible = not text.is_empty()


## Rules §8л.12: «Задания учителя:» and a line a task under way («• Урок:
## «Выстрели проклятой каморой»»); "" with none.
func get_tasks_text() -> String:
	return _tasks.text if _tasks.visible else ""


static func tasks_text(active: Array) -> String:
	if active.is_empty():
		return ""
	var lines := PackedStringArray([TASKS_TITLE])
	for task: Dictionary in active:
		lines.append(TASK_LINE % PerkShopScreen.task_line(task))
	return "\n".join(lines)


func _refresh_tasks() -> void:
	_tasks.text = tasks_text(TeacherTasks.active())
	_tasks.visible = not _tasks.text.is_empty()


## The host's line: label, session, how long it has been going. Empty hides it.
func _refresh_session() -> void:
	var text := RunOverlay.session_text()
	if text != _session.text:
		_session.text = text
	_session.visible = not text.is_empty()


func _show_question(shown: bool) -> void:
	_question.visible = shown
	_menu.visible = not shown


## Leaving the run from the menu: whatever froze the tree belongs to the old run.
func _close_and_run() -> void:
	_frozen_before = false
	_show_question(false)
	_dim.visible = false
	get_tree().paused = false


func _label(node_name: String, text: String, font_size: int, color: Color = UiStyle.COLOR_TEXT) -> Label:
	var label := UiStyle.label(text, font_size, color)
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## A button for the mouse: it never takes the keyboard from the menu.
func _button(node_name: String, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", UiStyle.FONT_HEADING)
	button.pressed.connect(action)
	return button


static func toggle_fullscreen() -> void:
	var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN
	)
