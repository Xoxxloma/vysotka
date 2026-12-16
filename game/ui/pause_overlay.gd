## Pause (Esc, Start; rules §8н.3, task 19): freezes the tree and shows
## Продолжить · Прокачка · Управление · Как это работает (task 62.3: HelpScreen, the
## mechanics explained) · Настройки · Выйти в меню, and the room's
## decree when it has one - nothing else (task 47.3, the author: «на паузе меню
## должно быть достаточно чистым»). «Прокачка» (BuildScreen: the run's cards,
## styles, drum and the teacher's tasks) and «Управление» (ControlsScreen: the
## keys) are screens of their own over it; Esc or B on them is back here. Cream
## and ochre (INK_*), no white (the author: «без белого шрифта»). Esc closes what
## is open first (a shop, a choice, a talk read the key ahead of this menu); the
## pause comes when nothing is open.
##
## «Выйти в меню» mid-run asks first - «Выйти? Забег засчитается как смерть» - and
## the yes ends the run as a death (RunDirector.quit_run(): the modules, the run's
## upgrades and psychosis gone, the run's scrap kept, the log's end `quit`), then
## the main menu (boot.tscn). From the basement no question. The question's
## focus starts on «Остаться»; Esc or B is «Остаться» too.
##
## «Управление» names the keys the actions have now (Settings.hint), a gamepad's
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
## Task 47.3: «Прокачка» and «Управление».
const BuildScreen := preload("res://ui/pause_build_screen.gd")
const ControlsScreen := preload("res://ui/pause_controls_screen.gd")
const HelpScreen := preload("res://ui/pause_help_screen.gd")
## §8яс.17 (task 63.2): «Стиль забега», under the buttons (not one of buttons()).
const RunStyleButton := preload("res://ui/run_style_button.gd")
## Rules §8л.12: the teacher's tasks under way («Прокачка» lists them).
const TASK_LINE := "• %s"
## Task 47.3 (the author: «без белого шрифта»): the pause's inks - a cream for the
## words (the posters' paper: Palette's pale yellow into its white), its dim, and
## the interface's muted ochre for the headings, the focus and the leading style
## (Palette.UI_HEAD; QA's find: not the allies' gold, the three's alone, §8н.3).
## No signal colour.
const PAPER := Color(0.92, 0.89, 0.76)
const PAPER_DIM := Color(0.66, 0.63, 0.55)
const INK_HEAD := Palette.UI_HEAD
## Control groups (control_groups): moving, the fight, the drum, the pause's own.
const GROUP_MOVE := &"move"
const GROUP_FIGHT := &"fight"
const GROUP_DRUM := &"drum"
const GROUP_MENU := &"menu"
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
var _question: VBoxContainer
var _settings: SettingsScreen
var _build: BuildScreen
var _controls: ControlsScreen
var _help: HelpScreen
var _style: RunStyleButton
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
	var title := _label("Title", tr(&"PAUSE_TITLE"), UiStyle.FONT_TITLE, INK_HEAD)
	title.add_theme_font_override(&"font", HudDial.plate_font(true, false))
	_menu.add_child(title)
	_menu.add_child(_decree_panel())
	_buttons = VBoxContainer.new()
	_buttons.name = "Buttons"
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override(&"separation", 8)
	_buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu.add_child(_buttons)
	_buttons.add_child(_button("Resume", &"PAUSE_RESUME", resume))
	_buttons.add_child(_button("Build", &"PAUSE_BUILD", open_build))
	_buttons.add_child(_button("Controls", &"PAUSE_CONTROLS", open_controls))
	_buttons.add_child(_button("Help", &"PAUSE_HELP", open_help))
	_buttons.add_child(_button("Settings", &"PAUSE_SETTINGS", open_settings))
	_buttons.add_child(_button("ToMenu", &"PAUSE_TO_MENU", to_menu))
	_style = RunStyleButton.new()
	style_button(_style, UiStyle.FONT_BODY)
	_style.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu.add_child(_style)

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
	_build = BuildScreen.new()
	_dim.add_child(_build)
	_build.closed.connect(_on_screen_closed.bind(^"Build"))
	_controls = ControlsScreen.new()
	_dim.add_child(_controls)
	_controls.closed.connect(_on_screen_closed.bind(^"Controls"))
	_help = HelpScreen.new()
	_dim.add_child(_help)
	_help.closed.connect(_on_screen_closed.bind(^"Help"))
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
	if is_settings_open() or is_build_open() or is_controls_open() or is_help_open():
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
		_refresh_decree()
		_refresh_style()
	else:
		_settings.close()
		_build.close()
		_controls.close()
		_help.close()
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


## The buttons in order: "Resume", "Build", "Controls", "Help", "Settings", "ToMenu".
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


## Task 47.3: «Прокачка» over the pause; closing it comes back here.
func open_build() -> void:
	if not is_paused():
		return
	_show_question(false)
	_menu.visible = false
	_refresh_taken()
	_build.open()


## Task 47.3: «Управление» over the pause; closing it comes back here.
func open_controls() -> void:
	if not is_paused():
		return
	_show_question(false)
	_menu.visible = false
	_refresh_text()
	_controls.open()


## Task 62.3: «Как это работает» over the pause; closing it comes back here.
func open_help() -> void:
	if not is_paused():
		return
	_show_question(false)
	_menu.visible = false
	_help.open()


func is_help_open() -> bool:
	return _help.is_open()


## The pause's «Как это работает».
func help_screen() -> HelpScreen:
	return _help


func is_build_open() -> bool:
	return _build.is_open()


func is_controls_open() -> bool:
	return _controls.is_open()


## The pause's «Прокачка» (its cards, chambers and words; tests).
func build_screen() -> BuildScreen:
	return _build


## The pause's «Управление».
func controls_screen() -> ControlsScreen:
	return _controls


## A screen of the pause closed: the menu back, the focus on its button.
func _on_screen_closed(button: NodePath) -> void:
	_menu.visible = true
	if is_paused():
		(_buttons.get_node(button) as Button).grab_focus()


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


## The controls «Управление» shows now (the old pause's words: the lines, the
## menu's apart; ControlsScreen.get_text).
func get_controls_text() -> String:
	return _controls.get_text()


## Task 67: the pause's drum line by the HUD's loop line (no Q under the wheel, or «Q —
## перещёлкнуть» with `drum/wheel_q_click`).
const LOOP_CONTROLS: Dictionary[StringName, StringName] = {
	&"HINT_LOOP": &"PAUSE_CONTROLS_LOOP",
	&"HINT_LOOP_WHEEL": &"PAUSE_CONTROLS_LOOP_WHEEL",
	&"HINT_LOOP_WHEEL_Q": &"PAUSE_CONTROLS_LOOP_WHEEL_Q",
}


## The controls by group, [group id, its line of pairs]: moving, the fight (a
## strike on the grab's button with the grab off, §8в.1), the drum's keys only
## with a drum, Q and R only in the revolver mode, the pause's own - on a gamepad
## its buttons alone (the author, 11 Dec: no Esc or F11 there), on keys Esc and
## F11. Each key the one its action has now, a gamepad's buttons for a gamepad
## (Settings.hint).
static func control_groups(drum_on: bool, revolver: bool, gamepad: bool = false) -> Array[Array]:
	var fight := Strike.controls(_tr(&"PAUSE_CONTROLS_MOVE") + "\n" + _tr(&"PAUSE_CONTROLS_FIGHT")).split("\n")
	var groups: Array[Array] = [[GROUP_MOVE, fight[0]], [GROUP_FIGHT, fight[1]]]
	if drum_on and Guards.loop_on():
		# Task 67: under the wheel no «Q — случайный выстрел» (GameHud.loop_hint_key's choice).
		groups.append([GROUP_DRUM, _tr(LOOP_CONTROLS[GameHud.loop_hint_key()])])
	elif drum_on:
		groups.append([GROUP_DRUM, _tr(&"PAUSE_CONTROLS_DRUM")])
		if revolver:
			groups.append([GROUP_DRUM, _tr(&"PAUSE_CONTROLS_REVOLVER")])
	groups.append([GROUP_MENU, _tr(&"PAUSE_MENU_KEYS_PAD" if gamepad else &"PAUSE_MENU_KEYS")])
	var settings := _settings_node()
	if settings != null:
		for group: Array in groups:
			group[1] = String(settings.call(&"hint", group[1], gamepad))
	return groups


## The controls as one text: the title, the lines, the menu's apart (as the pause
## once showed them; the HUD's and the tests' words).
static func controls_text(drum_on: bool, revolver: bool, gamepad: bool = false) -> String:
	var lines := PackedStringArray([_tr(&"PAUSE_TITLE"), ""])
	var last := &""
	for group: Array in control_groups(drum_on, revolver, gamepad):
		if group[0] == GROUP_MENU and last != GROUP_MENU:
			lines.append("")
		lines.append(group[1])
		last = group[0]
	return "\n".join(lines)


func is_gamepad() -> bool:
	return _gamepad


func _refresh_text() -> void:
	var drum_on := Tuning.f(ENABLED_KEY, DrumController.TUNING[ENABLED_KEY]) > 0.5
	var revolver := drum_on and Tuning.f(MODE_KEY, DrumController.TUNING[MODE_KEY]) > 0.5
	# The title is the menu's own: the controls' words start under it.
	var text := controls_text(drum_on, revolver, _gamepad)
	_controls.show_controls(control_groups(drum_on, revolver, _gamepad), text.substr(text.find("\n") + 2))


## §8яс.17: «Стиль забега» - mid-run against the run's own.
func _refresh_style() -> void:
	var director := get_tree().get_first_node_in_group(&"run_director") as RunDirector
	_style.run = director.run if director != null and is_mid_run() else null
	_style.refresh()


## The pause's «Стиль забега» button (tests).
func run_style_button() -> Button:
	return _style


## What the run has taken, as «Прокачка» lists it (BuildScreen.taken_text: the
## old pause's words, §8б.22); "" when nothing.
func get_taken_text() -> String:
	return _build.taken_text()


func _refresh_taken() -> void:
	var drum := get_tree().get_first_node_in_group(DrumController.GROUP) as DrumController
	_build.refresh(get_tree().get_first_node_in_group(&"run_director"), drum)


static func tasks_text(active: Array) -> String:
	if active.is_empty():
		return ""
	var lines := PackedStringArray([_tr(&"PAUSE_TASKS_TITLE")])
	for task: Dictionary in active:
		lines.append(TASK_LINE % PerkShopScreen.task_line(task))
	return "\n".join(lines)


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


func _label(node_name: String, text: String, font_size: int, color: Color = PAPER) -> Label:
	var label := UiStyle.label(text, font_size, color)
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _button(node_name: String, key: StringName, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = tr(key)
	button.custom_minimum_size = BUTTON_SIZE
	style_button(button, UiStyle.FONT_HEADING)
	button.pressed.connect(action)
	# Rules §8э.2: the mouse never steals the focus from the stick.
	UiFocus.hover(button)
	return button


## Task 47.3: a button of the pause and its screens - the settings' shape
## (SettingsScreen.style_button), its words cream, its focus our ochre.
static func style_button(button: Button, font_size: int) -> void:
	SettingsScreen.style_button(button, font_size)
	var focus := UiStyle.panel_box(INK_HEAD, Color(INK_HEAD, 0.16), 2)
	var pressed := UiStyle.panel_box(INK_HEAD, Color(INK_HEAD, 0.28), 2)
	for box: StyleBoxFlat in [focus, pressed]:
		box.content_margin_left = 14.0
		box.content_margin_right = 14.0
	button.add_theme_stylebox_override(&"focus", focus)
	button.add_theme_stylebox_override(&"pressed", pressed)
	button.add_theme_stylebox_override(&"hover_pressed", pressed)
	for colour: StringName in [&"font_color", &"font_focus_color", &"font_hover_color", &"font_pressed_color"]:
		button.add_theme_color_override(colour, PAPER)
	button.add_theme_color_override(&"font_disabled_color", PAPER_DIM)


## Task 47.3: a label in one of the pause's inks (`bold`: the plate's heavy face).
static func ink_label(text: String, font_size: int, color: Color, bold: bool = false) -> Label:
	var label := UiStyle.label(text, font_size, color)
	if bold:
		label.add_theme_font_override(&"font", HudDial.plate_font(true, false))
	return label


## Task 47.3: the plate of the pause's screens - the panel's dark, solid (the HUD
## under it does not show through), our ochre's rim.
static func panel_box() -> StyleBoxFlat:
	return UiStyle.panel_box(Color(INK_HEAD, 0.7), Color(UiStyle.COLOR_PANEL, 1.0), 2)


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
