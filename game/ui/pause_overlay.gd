## Pause (Esc, Start; rules §8н.3, task 19): freezes the tree and shows
## Продолжить · Настройки · Выйти в меню over the controls. Esc closes what is
## open first (a shop, a choice, a talk read the key ahead of this menu); the
## pause comes when nothing is open.
##
## «Выйти в меню» mid-run asks first - «Выйти? Забег засчитается как смерть» - and
## the yes ends the run as a death (RunDirector.quit_run(): the modules, the run's
## upgrades and psychosis gone, the run's scrap kept, the log's end `quit`), then
## the main menu (boot.tscn). From the basement no question. The question's
## focus starts on «Остаться»; Esc or B is «Остаться» too.
##
## The controls name the keys the actions have now (Settings.hint), a gamepad's
## once the last device touched is one; the drum's keys only with a drum, Q and
## R in the revolver. The host's tools (the session's line, the restarts, leaving
## the game) are in the F1 panel (§8н.3). F11 is the settings' (any screen).
##
## The tree may already stand still when the menu opens (another screen paused
## it). Closing the menu then leaves the tree as it was found, so Esc never
## unfreezes the game under that screen.
class_name PauseOverlay
extends CanvasLayer

## The way to the main menu was taken (after quit_run() mid-run).
signal menu_requested

## The pause menu is in this group: other screens ask it whether it is open.
const GROUP := &"pause_menu"
const FONT_TEXT := 24
const TAKEN_WIDTH := 900.0
## Rules §8л.12: the teacher's tasks under way.
const TASK_LINE := "• %s"
## The knobs of the drum the controls hint follows; their defaults live in DrumController.
const ENABLED_KEY := &"drum/enabled"
const MODE_KEY := &"drum/mode"
const BUTTON_SIZE := Vector2(380.0, 54.0)
## The question's key in the strings table («Выйти? Забег засчитается как смерть»).
const QUESTION_KEY := &"PAUSE_ASK"
## Task 31.10b: the decree's sign in the pause, px.
const DECREE_ICON := 56.0

## False: the way to the menu only sends menu_requested (tests); true: the
## director's quit_run() mid-run, then boot.tscn.
var leaves: bool = true

var _dim: ColorRect
var _menu: VBoxContainer
var _buttons: VBoxContainer
var _text: Label
## The upgrades the run has taken (§8б.22); hidden when none.
var _taken: Label
## Rules §8л.12: the teacher's tasks under way; hidden when none.
var _tasks: Label
var _question: VBoxContainer
var _settings: SettingsScreen
## The tree was already paused by somebody else when the menu opened.
var _frozen_before: bool = false
## The last device touched was a gamepad: the menu names its buttons.
var _gamepad: bool = false
## Task 31.10b (the critic: the rule is on the plate 3 s only - whoever missed it
## under the first wave did not know it till the room's end): the room's decree,
## its sign, name and rule (DECREE_<ID>_RULE) in the Housekeeper's amber, while
## its room lasts; hidden with none.
var _decree: PanelContainer
var _decree_icon: TextureRect
var _decree_name: Label
var _decree_rule: Label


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
	_menu.add_theme_constant_override(&"separation", 22)
	centre.add_child(_menu)
	_menu.add_child(_label("Title", tr(&"PAUSE_TITLE"), UiStyle.FONT_TITLE))
	_menu.add_child(_decree_panel())
	_buttons = VBoxContainer.new()
	_buttons.name = "Buttons"
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override(&"separation", 8)
	_buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu.add_child(_buttons)
	_buttons.add_child(_button("Resume", &"PAUSE_RESUME", resume))
	_buttons.add_child(_button("Settings", &"PAUSE_SETTINGS", open_settings))
	_buttons.add_child(_button("ToMenu", &"PAUSE_TO_MENU", to_menu))
	_text = _label("Text", "", FONT_TEXT, UiStyle.COLOR_TEXT_DIM)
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

	_question = VBoxContainer.new()
	_question.name = "Question"
	_question.add_theme_constant_override(&"separation", 24)
	_question.visible = false
	centre.add_child(_question)
	_question.add_child(_label("Ask", tr(QUESTION_KEY), UiStyle.FONT_TITLE))
	var answers := HBoxContainer.new()
	answers.name = "Answers"
	answers.alignment = BoxContainer.ALIGNMENT_CENTER
	answers.add_theme_constant_override(&"separation", 32)
	answers.add_child(_button("Yes", &"PAUSE_ASK_YES", confirm_to_menu))
	answers.add_child(_button("No", &"PAUSE_ASK_NO", cancel_to_menu))
	_question.add_child(answers)

	_settings = SettingsScreen.new()
	add_child(_settings)
	_settings.closed.connect(_on_settings_closed)
	Settings.controls_changed.connect(_refresh_text)
	_refresh_text()


func _exit_tree() -> void:
	# A scene change while paused must not leave the next scene frozen.
	get_tree().paused = false


func _input(event: InputEvent) -> void:
	var device := GameHud.device_of(event)
	if device != GameHud.DEVICE_NONE and (device == GameHud.DEVICE_GAMEPAD) != _gamepad:
		_gamepad = device == GameHud.DEVICE_GAMEPAD
		_refresh_text()


func _unhandled_input(event: InputEvent) -> void:
	if is_settings_open():
		return
	if is_asking():
		# Esc or B: «Остаться»; Enter or A press the focused answer.
		if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
			get_viewport().set_input_as_handled()
			cancel_to_menu()
		return
	if event.is_action_pressed(&"pause"):
		set_paused(not is_paused())
		get_viewport().set_input_as_handled()
	elif is_paused() and event.is_action_pressed(&"ui_cancel"):
		# B on the gamepad: back to the game.
		get_viewport().set_input_as_handled()
		set_paused(false)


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
		_refresh_taken()
		_refresh_tasks()
		_refresh_decree()
	else:
		_settings.close()
	_show_question(false)
	_dim.visible = paused
	get_tree().paused = paused or _frozen_before
	if not paused:
		_frozen_before = false
	else:
		(_buttons.get_node(^"Resume") as Button).grab_focus()


## True when some pause menu in `tree` is open.
static func is_menu_open(tree: SceneTree) -> bool:
	for node in tree.get_nodes_in_group(GROUP):
		var menu := node as PauseOverlay
		if menu != null and menu.is_paused():
			return true
	return false


## The buttons in order: "Resume", "Settings", "ToMenu".
func buttons() -> Array[Button]:
	var out: Array[Button] = []
	for button: Button in _buttons.get_children():
		out.append(button)
	return out


## «Продолжить».
func resume() -> void:
	set_paused(false)


## «Настройки»: the settings over the pause; closing them comes back here.
func open_settings() -> void:
	if not is_paused():
		return
	_show_question(false)
	_menu.visible = false
	_settings.open()


func is_settings_open() -> bool:
	return _settings.is_open()


## The settings' screen of the pause.
func settings_screen() -> SettingsScreen:
	return _settings


func _on_settings_closed() -> void:
	_menu.visible = true
	if is_paused():
		_refresh_text()
		(_buttons.get_node(^"Settings") as Button).grab_focus()


## «Выйти в меню»: mid-run the question first, from the basement straight out.
func to_menu() -> void:
	if not is_paused():
		return
	if is_mid_run():
		_show_question(true)
		return
	_leave()


## True while a run goes on (the way out counts as a death): the director's word
## (RunDirector.is_mid_run, game-developer's) or, before it, not the basement
## and not over.
func is_mid_run() -> bool:
	var node := get_tree().get_first_node_in_group(&"run_director")
	if node == null:
		return false
	if node.has_method(&"is_mid_run"):
		return bool(node.call(&"is_mid_run"))
	var director := node as RunDirector
	return director != null and not director.in_basement() \
			and not (director.state in [RunDirector.State.IDLE, RunDirector.State.DEAD, RunDirector.State.VICTORY])


func is_asking() -> bool:
	return is_paused() and _question.visible


## The question's words as shown.
func question_text() -> String:
	return (_question.get_node(^"Ask") as Label).text


## The answer is yes: the run counted as a death, the main menu.
func confirm_to_menu() -> void:
	if not is_asking():
		return
	_leave()


## The answer is no: back to the pause.
func cancel_to_menu() -> void:
	if not is_asking():
		return
	_show_question(false)
	(_buttons.get_node(^"ToMenu") as Button).grab_focus()


func _leave() -> void:
	menu_requested.emit()
	if not leaves:
		return
	var director := get_tree().get_first_node_in_group(&"run_director")
	if director != null and director.has_method(&"quit_run") and is_mid_run():
		director.call(&"quit_run")
	_frozen_before = false
	get_tree().paused = false
	get_tree().change_scene_to_file(Boot.SCENE)


## The controls the menu shows now.
func get_controls_text() -> String:
	return _text.text


## The controls: the drum keys only with a drum, Q and R only in the revolver
## mode; a gamepad's buttons for a gamepad. Each key the one its action has now.
static func controls_text(drum_on: bool, revolver: bool, gamepad: bool = false) -> String:
	var settings := _settings_node()
	# Rules §8в.1: «сильный удар» on the grab's button with the grab off.
	var lines := PackedStringArray([
		_tr(&"PAUSE_TITLE"), "",
		Strike.controls(_tr(&"PAUSE_CONTROLS_MOVE") + "\n" + _tr(&"PAUSE_CONTROLS_FIGHT")),
	])
	if drum_on and Guards.loop_on():
		lines.append(_tr(&"PAUSE_CONTROLS_LOOP"))
	elif drum_on:
		lines.append(_tr(&"PAUSE_CONTROLS_DRUM"))
		if revolver:
			lines.append(_tr(&"PAUSE_CONTROLS_REVOLVER"))
	lines.append("")
	if gamepad:
		lines.append(_tr(&"PAUSE_MENU_KEYS_PAD"))
	lines.append(_tr(&"PAUSE_MENU_KEYS"))
	var text := "\n".join(lines)
	if settings == null:
		return text
	# The menu's own line is the keyboard's even on a gamepad (F11, Esc).
	var cut := text.rfind("\n")
	return settings.call(&"hint", text.substr(0, cut), gamepad) + "\n" + settings.call(&"hint", text.substr(cut + 1), false)


func is_gamepad() -> bool:
	return _gamepad


func _refresh_text() -> void:
	var drum_on := Tuning.f(ENABLED_KEY, DrumController.TUNING[ENABLED_KEY]) > 0.5
	var revolver := Tuning.f(MODE_KEY, DrumController.TUNING[MODE_KEY]) > 0.5
	# The title is the menu's own label: the controls start under it.
	var text := controls_text(drum_on, drum_on and revolver, _gamepad)
	_text.text = text.substr(text.find("\n") + 2)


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
	var lines := PackedStringArray([_tr(&"PAUSE_TASKS_TITLE")])
	for task: Dictionary in active:
		lines.append(TASK_LINE % PerkShopScreen.task_line(task))
	return "\n".join(lines)


func _refresh_tasks() -> void:
	_tasks.text = tasks_text(TeacherTasks.active())
	_tasks.visible = not _tasks.text.is_empty()


## Task 31.10b: the room's decree as the pause shows it - its name and rule in
## two lines; "" with none.
func get_decree_text() -> String:
	return "%s\n%s" % [_decree_name.text, _decree_rule.text] if _decree.visible else ""


func _refresh_decree() -> void:
	var id := &""
	var director := get_tree().get_first_node_in_group(&"run_director")
	if director != null and director.has_method(&"decree_id"):
		id = StringName(director.call(&"decree_id"))
	_decree.visible = id != &""
	if id == &"":
		return
	_decree_icon.texture = Decree.icon(id)
	_decree_name.text = Decree.name_of(id)
	_decree_rule.text = Decree.rule_of(id)


## The decree's panel: as its plate on the HUD (DecreeHud), an amber frame.
func _decree_panel() -> PanelContainer:
	_decree = PanelContainer.new()
	_decree.name = "Decree"
	_decree.visible = false
	_decree.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var band := StyleBoxFlat.new()
	band.bg_color = UiStyle.COLOR_DIM
	band.border_color = Decree.AMBER
	band.set_border_width_all(2)
	band.content_margin_left = 18.0
	band.content_margin_right = 22.0
	band.content_margin_top = 8.0
	band.content_margin_bottom = 8.0
	_decree.add_theme_stylebox_override(&"panel", band)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	_decree.add_child(row)
	_decree_icon = TextureRect.new()
	_decree_icon.name = "Icon"
	_decree_icon.custom_minimum_size = Vector2(DECREE_ICON, DECREE_ICON)
	_decree_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_decree_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_decree_icon.modulate = Decree.AMBER
	row.add_child(_decree_icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_decree_name = UiStyle.label("", UiStyle.FONT_HEADING, Decree.AMBER)
	_decree_name.name = "Name"
	words.add_child(_decree_name)
	_decree_rule = UiStyle.label("", UiStyle.FONT_BODY + 2, Decree.AMBER)
	_decree_rule.name = "Rule"
	words.add_child(_decree_rule)
	return _decree


func _show_question(shown: bool) -> void:
	_question.visible = shown
	_menu.visible = not shown
	if shown:
		(_question.get_node(^"Answers/No") as Button).grab_focus()


func _label(node_name: String, text: String, font_size: int, color: Color = UiStyle.COLOR_TEXT) -> Label:
	var label := UiStyle.label(text, font_size, color)
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _button(node_name: String, key: StringName, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = tr(key)
	button.custom_minimum_size = BUTTON_SIZE
	SettingsScreen.style_button(button, UiStyle.FONT_HEADING)
	button.pressed.connect(action)
	# Rules §8э.2: the mouse never steals the focus from the stick.
	UiFocus.hover(button)
	return button


## F11 (the settings keep the window's mode).
static func toggle_fullscreen() -> void:
	var settings := _settings_node()
	if settings != null:
		settings.call(&"toggle_fullscreen")


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))


## The autoload Settings (by the tree: static functions here are called by tests
## that may run before it).
static func _settings_node() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null(^"Settings") if tree != null else null
