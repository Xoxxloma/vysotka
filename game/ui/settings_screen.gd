## The settings (rules §8н.4, task 19): opened from the main menu and from the
## pause, every change put on at once and written by the autoload Settings.
## Six sections by the tabs on top - «Звук», «Экран», «Управление»,
## «Доступность», «Язык», «Как это работает» (task 62.3: HelpView, the mechanics
## explained) - one shown at a time.
##
## Mouse, keyboard and gamepad: the arrows, W/S or the stick from row to row, ←/→
## change a slider or a choice, Enter or A presses; LB/RB the section; Esc, B or
## Start back (closed). Controls: a cell of a row pressed listens for the next key
## or mouse button (the left column) or the gamepad's button or stick (the right
## one); a key another action held changes places with it, and that action's row
## is lit. Esc while listening gives up (on the pause's own key cell it binds).
##
## Works on pause (another screen may have paused the tree; the settings leave it
## as it is).
class_name SettingsScreen
extends CanvasLayer

signal closed

const GROUP := &"settings_screen"
const AUDIO := &"audio"
const SCREEN := &"screen"
const CONTROLS := &"controls"
const ACCESS := &"access"
const LANGUAGE := &"language"
const HELP := &"help"
const SECTIONS: Array[StringName] = [AUDIO, SCREEN, CONTROLS, ACCESS, LANGUAGE, HELP]
const SECTION_TITLES: Dictionary[StringName, StringName] = {
	AUDIO: &"SET_TAB_AUDIO", SCREEN: &"SET_TAB_SCREEN", CONTROLS: &"SET_TAB_CONTROLS",
	ACCESS: &"SET_TAB_ACCESS", LANGUAGE: &"SET_TAB_LANGUAGE", HELP: &"SET_TAB_HELP",
}
const HelpView := preload("res://ui/help_view.gd")
## Task 62.3: the help's view this tall (the page as the tallest of the others).
const HELP_HEIGHT := 470.0
## Task 62.3: six tabs in the panel's width (were 200 px for five).
const TAB_WIDTH := 180.0
const BUS_TITLES: Dictionary[StringName, StringName] = {
	&"Master": &"SET_VOL_MASTER", &"Music": &"SET_VOL_MUSIC", &"SFX": &"SET_VOL_SFX",
	&"Ambience": &"SET_VOL_AMBIENCE", &"UI": &"SET_VOL_UI",
}
const ACTION_TITLES: Dictionary[StringName, StringName] = {
	&"move_up": &"ACT_MOVE_UP", &"move_down": &"ACT_MOVE_DOWN", &"move_left": &"ACT_MOVE_LEFT",
	&"move_right": &"ACT_MOVE_RIGHT", &"aim": &"ACT_AIM", &"punch": &"ACT_PUNCH",
	&"grab": &"ACT_GRAB", &"dash": &"ACT_DASH", &"drum_click": &"ACT_DRUM_CLICK",
	&"interact": &"ACT_INTERACT", &"pause": &"ACT_PAUSE", &"ampoule": &"ACT_AMPOULE",
}
## The rows of «Управление» (§8н.15б): every action of the player's, those that
## keep their keys (the stick's moving, the aim, the pause) shown, not pressable.
const BIND_ROWS: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right", &"aim",
	&"punch", &"grab", &"dash", &"drum_click", &"interact", &"ampoule", &"pause",
]
const LAYER := 95
const WIDTH := 1180.0
const LABEL_WIDTH := 440.0
const CONTROL_WIDTH := 560.0
const ROW_HEIGHT := 40.0
const BIND_ROW_HEIGHT := 34.0
const BIND_WIDTH := 270.0
## A stick pushed this far binds (a resting stick's drift never does).
const STICK_BIND := 0.6
## The pad's shoulder buttons switch the section.
const PREV_TAB_BUTTON := JOY_BUTTON_LEFT_SHOULDER
const NEXT_TAB_BUTTON := JOY_BUTTON_RIGHT_SHOULDER
const COLOR_LIT := Palette.ORANGE

var _root: Control
var _tabs: HBoxContainer
var _pages: Dictionary[StringName, Control] = {}
var _section: StringName = AUDIO
var _keys: Label
var _note: Label
var _gamepad: bool = false
## The control of each row by its id (a bus, "Mode", "Shake"...).
var _controls: Dictionary[String, Control] = {}
var _bind_rows: Dictionary[StringName, HBoxContainer] = {}
var _listen_action: StringName = &""
var _listen_pad: bool = false
var _lit: StringName = &""
var _warning: FlashWarning
var _volume_labels: Dictionary[StringName, Label] = {}
var _shake_label: Label


func _ready() -> void:
	if name.is_empty() or name.begins_with("@"):
		name = "SettingsScreen"
	layer = LAYER
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.visible = false
	Settings.controls_changed.connect(_refresh_binds)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _root != null:
		_retext()


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if _warning != null and _warning.is_open():
		return
	var device := GameHud.device_of(event)
	if device != GameHud.DEVICE_NONE and (device == GameHud.DEVICE_GAMEPAD) != _gamepad:
		_gamepad = device == GameHud.DEVICE_GAMEPAD
		_refresh_keys()
	if is_listening():
		_listen_input(event)
		return
	var language := _controls.get("Language") as OptionButton
	if language != null and language.get_popup().visible:
		return
	# Rules §8э.2 (task 21): the tabs by LB/RB or Tab/Shift+Tab (the actions;
	# Shift+Tab first - a Tab with Shift is a Tab too).
	var back := event.is_action_pressed(&"ui_tab_left")
	if back or event.is_action_pressed(&"ui_tab_right"):
		get_viewport().set_input_as_handled()
		show_section(SECTIONS[posmod(SECTIONS.find(_section) + (-1 if back else 1), SECTIONS.size())])
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
		return
	var key := event as InputEventKey
	if key != null and key.pressed and (key.physical_keycode == KEY_W or key.physical_keycode == KEY_S):
		# W and S walk the rows as the arrows do (the hand is on WASD).
		get_viewport().set_input_as_handled()
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null:
			var next := focused.find_valid_focus_neighbor(SIDE_TOP if key.physical_keycode == KEY_W else SIDE_BOTTOM)
			if next != null:
				next.grab_focus()


## Task 47.8: the dim under the panel this dark (the main menu's art through it).
func set_dim(alpha: float) -> void:
	(_root.get_node(^"Dim") as ColorRect).color.a = alpha


## Opens on `section` (the flash warning's «Настройки → Доступность»: ACCESS).
func open(section: StringName = AUDIO) -> void:
	_root.visible = true
	_stop_listening()
	_lit = &""
	_note.text = ""
	_refresh_all()
	show_section(section if SECTIONS.has(section) else AUDIO)


func close() -> void:
	if not is_open():
		return
	_stop_listening()
	_root.visible = false
	closed.emit()


func is_open() -> bool:
	return _root != null and _root.visible


## The section shown now.
func section() -> StringName:
	return _section


func show_section(id: StringName) -> void:
	if not SECTIONS.has(id):
		return
	_stop_listening()
	_section = id
	for each: StringName in _pages:
		_pages[each].visible = each == id
	for tab: Button in _tabs.get_children():
		tab.button_pressed = tab.name == "Tab_%s" % id
	_refresh_keys()
	var first := _first_focus(_pages[id])
	if first != null:
		first.grab_focus()


## The control of row `id`: a bus's slider ("Master", "Music", "SFX", "Ambience",
## "UI"), "Mode", "Resolution", "Vsync", "FpsCap", "Shake", "Flicker",
## "Glitches", "HitStop", "HealthBars" (§8яд, task 25), "CursorSize" (§8яд.5г), "ShowWarning",
## "Language", "ResetControls", "Back".
func control(id: String) -> Control:
	return _controls.get(id)


## The tab of `section` ("Tab_<id>").
func tab(id: StringName) -> Button:
	return _tabs.get_node_or_null(NodePath("Tab_%s" % id)) as Button


## The cell of `action`'s keyboard and mouse (`gamepad` false) or gamepad key.
func bind_button(action: StringName, gamepad: bool) -> Button:
	var row: HBoxContainer = _bind_rows.get(action)
	return row.get_node_or_null(^"Pad" if gamepad else ^"Keys") as Button if row != null else null


## The next key, mouse button (`gamepad` false) or gamepad button or stick goes
## to `action`.
func listen(action: StringName, gamepad: bool) -> void:
	if not can_bind(action, gamepad):
		return
	_stop_listening()
	_listen_action = action
	_listen_pad = gamepad
	var cell := bind_button(action, gamepad)
	if cell != null:
		cell.text = tr(&"SET_LISTEN_PAD" if gamepad else &"SET_LISTEN")
		cell.add_theme_color_override(&"font_color", COLOR_LIT)


## True when the player may give `action`'s key (`gamepad`: its gamepad's) another.
static func can_bind(action: StringName, gamepad: bool) -> bool:
	return Settings.REBINDABLE.has(action) and not (gamepad and Settings.KEYS_ONLY.has(action))


func is_listening() -> bool:
	return _listen_action != &""


func listening_action() -> StringName:
	return _listen_action


## The action whose key the last rebind gave to another (lit); &"" none.
func highlighted_action() -> StringName:
	return _lit


## The flash warning shown from «Доступность» (null before it is asked for).
func warning() -> FlashWarning:
	return _warning


## «Показать предупреждение о вспышках»: the warning over the settings; either
## of its buttons brings them back.
func show_warning() -> void:
	if _warning == null:
		_warning = FlashWarning.new()
		_warning.layer = LAYER + 1
		add_child(_warning)
		_warning.continued.connect(_on_warning_done)
		_warning.access_requested.connect(_on_warning_done)
	_warning.open()


func _on_warning_done() -> void:
	_warning.close()
	show_section(ACCESS)
	var again := control("ShowWarning")
	if again != null:
		again.grab_focus()


func _listen_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and (not key.pressed or key.echo):
		get_viewport().set_input_as_handled()
		return
	if key != null and key.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_stop_listening()
		return
	var take := false
	if _listen_pad:
		var button := event as InputEventJoypadButton
		var motion := event as InputEventJoypadMotion
		take = (button != null and button.pressed) or (motion != null and absf(motion.axis_value) >= STICK_BIND)
	else:
		var mouse := event as InputEventMouseButton
		take = key != null or (mouse != null and mouse.pressed)
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
	if not take or not Settings.bindable(event):
		return
	bind(_listen_action, event)


## Binds `event` to `action` (what listening does with the key it hears): the
## other action that gave it up is lit. Returns that action (&"" none).
func bind(action: StringName, event: InputEvent) -> StringName:
	var other := Settings.rebind(action, event)
	_stop_listening()
	_lit = other
	_note.text = tr(&"SET_SWAPPED") % tr(ACTION_TITLES[other]) if other != &"" else ""
	_refresh_binds()
	var cell := bind_button(action, Settings.is_pad(event))
	if cell != null:
		cell.grab_focus()
	return other


func _stop_listening() -> void:
	if _listen_action == &"":
		return
	_listen_action = &""
	_refresh_binds()


# --- refresh ----------------------------------------------------------------

func _refresh_all() -> void:
	for bus in Settings.BUSES:
		var slider := control(String(bus)) as HSlider
		slider.set_value_no_signal(Settings.volume(bus))
		_volume_labels[bus].text = "%d %%" % Settings.volume(bus)
	(control("Mode") as Choice).set_options(_mode_names(), Settings.window_mode())
	var sizes := Settings.resolutions()
	var names := PackedStringArray()
	for size in sizes:
		names.append("%d × %d" % [size.x, size.y])
	(control("Resolution") as Choice).set_options(names, maxi(sizes.find(Settings.resolution()), 0))
	(control("Vsync") as Choice).set_options(_on_off(), 0 if Settings.vsync() else 1)
	var caps := PackedStringArray()
	for cap in Settings.FPS_CAPS:
		caps.append(str(cap) if cap > 0 else tr(&"SET_FPS_NONE"))
	(control("FpsCap") as Choice).set_options(caps, maxi(Settings.FPS_CAPS.find(Settings.fps_cap()), 0))
	(control("Shake") as HSlider).set_value_no_signal(Settings.shake())
	_shake_label.text = "%d %%" % Settings.shake()
	(control("Flicker") as Choice).set_options(_on_off(), 0 if Settings.flicker() else 1)
	(control("Glitches") as Choice).set_options(PackedStringArray([tr(&"SET_GLITCH_FULL"), tr(&"SET_GLITCH_WEAK"), tr(&"SET_GLITCH_OFF")]), Settings.glitches())
	(control("HitStop") as Choice).set_options(_on_off(), 0 if Settings.hit_stop() else 1)
	(control("HealthBars") as Choice).set_options(PackedStringArray([tr(&"SET_HEALTH_BARS_ALWAYS"), tr(&"SET_HEALTH_BARS_HURT"), tr(&"SET_HEALTH_BARS_OFF")]), Settings.health_bars())
	(control("CursorSize") as Choice).set_options(PackedStringArray([tr(&"SET_CURSOR_SMALL"), tr(&"SET_CURSOR_MEDIUM"), tr(&"SET_CURSOR_LARGE")]), Settings.cursor_size())
	(control("Hints") as Choice).set_options(_on_off(), 0 if Settings.hints() else 1)
	var language := control("Language") as OptionButton
	language.clear()
	for code in Settings.LOCALES:
		language.add_item(tr(StringName("LANG_" + code.to_upper())))
	language.select(maxi(Settings.LOCALES.find(Settings.locale()), 0))
	_refresh_binds()


func _refresh_binds() -> void:
	if _root == null:
		return
	for action: StringName in _bind_rows:
		var row := _bind_rows[action]
		var lit := action == _lit
		(row.get_node(^"Title") as Label).add_theme_color_override(&"font_color", COLOR_LIT if lit else PauseOverlay.PAPER)
		for gamepad: bool in [false, true]:
			var cell := bind_button(action, gamepad)
			if action == _listen_action and gamepad == _listen_pad:
				continue
			cell.text = Settings.key_name(action, gamepad)
			if lit:
				cell.add_theme_color_override(&"font_color", COLOR_LIT)
			else:
				cell.remove_theme_color_override(&"font_color")


func _refresh_keys() -> void:
	_keys.text = UiFocus.keys_for(&"SET_KEYS", _gamepad)
	if _section == CONTROLS and not _gamepad:
		_keys.text += "   ·   " + UiFocus.keys_for(&"SET_CONTROLS_KEYS", _gamepad)


func _retext() -> void:
	for tab_button: Button in _tabs.get_children():
		tab_button.text = tr(SECTION_TITLES[StringName(String(tab_button.name).trim_prefix("Tab_"))])
	_refresh_all()
	_refresh_keys()


func _mode_names() -> PackedStringArray:
	return PackedStringArray([tr(&"SET_MODE_WINDOW"), tr(&"SET_MODE_FULL"), tr(&"SET_MODE_BORDERLESS")])


func _on_off() -> PackedStringArray:
	return PackedStringArray([tr(&"SET_ON"), tr(&"SET_OFF")])


func _first_focus(page: Control) -> Control:
	for id: String in _controls:
		var each := _controls[id]
		if page.is_ancestor_of(each) and each.focus_mode != Control.FOCUS_NONE and not (each is BaseButton and (each as BaseButton).disabled):
			return each
	return null


# --- the panel --------------------------------------------------------------

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.0, 0.0, 0.02, 0.93)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(centre)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override(&"panel", PauseOverlay.panel_box())
	panel.custom_minimum_size.x = WIDTH
	centre.add_child(panel)
	var margin := UiStyle.margin(22)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 12)
	margin.add_child(column)
	var title := UiStyle.label(tr(&"SET_TITLE"), UiStyle.FONT_TITLE, PauseOverlay.INK_HEAD)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_tabs = HBoxContainer.new()
	_tabs.name = "Tabs"
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.add_theme_constant_override(&"separation", 8)
	column.add_child(_tabs)
	for id in SECTIONS:
		var tab_button := Button.new()
		tab_button.name = "Tab_%s" % id
		tab_button.text = tr(SECTION_TITLES[id])
		tab_button.toggle_mode = true
		tab_button.custom_minimum_size = Vector2(TAB_WIDTH, ROW_HEIGHT)
		style_button(tab_button, UiStyle.FONT_BODY)
		tab_button.pressed.connect(show_section.bind(id))
		_tabs.add_child(tab_button)
	var pages := Control.new()
	pages.name = "Pages"
	pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(pages)
	var tallest := 0.0
	for id in SECTIONS:
		var page: Control = call(StringName("_%s_page" % id))  # _audio_page() ... _help_page()
		_pages[id] = page
		page.name = String(id).capitalize()
		pages.add_child(page)
		tallest = maxf(tallest, page.get_combined_minimum_size().y)
	pages.custom_minimum_size = Vector2(WIDTH - 44.0, tallest)
	_note = UiStyle.label("", UiStyle.FONT_SMALL, COLOR_LIT)
	_note.name = "Note"
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_note)
	var back := Button.new()
	back.name = "Back"
	back.text = tr(&"SET_BACK")
	back.custom_minimum_size = Vector2(260.0, ROW_HEIGHT)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	style_button(back, UiStyle.FONT_BODY)
	back.pressed.connect(close)
	column.add_child(back)
	_controls["Back"] = back
	_keys = UiStyle.label("", UiStyle.FONT_SMALL, PauseOverlay.PAPER_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Plan 26, А8: longer words wrap, never widen the panel past the screen.
	_keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_keys)
	_refresh_all()
	_refresh_keys()


func _page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_theme_constant_override(&"separation", 8)
	return page


## A row: its title on the left, its control on the right; the control kept by `id`.
func _row(page: Control, id: String, title_key: StringName, widget: Control, after: Control = null) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Row_%s" % id
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := UiStyle.label(tr(title_key), UiStyle.FONT_BODY, PauseOverlay.PAPER)
	title.name = "Title"
	title.custom_minimum_size = Vector2(LABEL_WIDTH, ROW_HEIGHT)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	widget.name = id
	widget.custom_minimum_size = Vector2(CONTROL_WIDTH - (90.0 if after != null else 0.0), ROW_HEIGHT)
	widget.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if widget is Control and widget.focus_mode != Control.FOCUS_NONE:
		UiFocus.hover(widget)
	row.add_child(widget)
	if after != null:
		after.custom_minimum_size = Vector2(74.0, ROW_HEIGHT)
		after.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(after)
	page.add_child(row)
	_controls[id] = widget
	return row


func _slider(step: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = step
	slider.focus_mode = Control.FOCUS_ALL
	slider.add_theme_stylebox_override(&"focus", UiStyle.panel_box(PauseOverlay.INK_HEAD, Color(0.0, 0.0, 0.0, 0.0), 2))
	return slider


func _choice() -> Choice:
	var choice := Choice.new()
	style_button(choice, UiStyle.FONT_BODY)
	return choice


func _audio_page() -> VBoxContainer:
	var page := _page()
	for bus in Settings.BUSES:
		var slider := _slider(5.0)
		var value := UiStyle.label("", UiStyle.FONT_BODY, PauseOverlay.PAPER_DIM)
		value.name = "Value"
		_volume_labels[bus] = value
		slider.value_changed.connect(_on_volume.bind(bus))
		_row(page, String(bus), BUS_TITLES[bus], slider, value)
	return page


func _screen_page() -> VBoxContainer:
	var page := _page()
	var mode := _choice()
	mode.picked.connect(func(index: int) -> void: Settings.set_window_mode(index))
	_row(page, "Mode", &"SET_MODE", mode)
	var resolution := _choice()
	resolution.picked.connect(_on_resolution)
	_row(page, "Resolution", &"SET_RESOLUTION", resolution)
	var vsync := _choice()
	vsync.picked.connect(func(index: int) -> void: Settings.set_vsync(index == 0))
	_row(page, "Vsync", &"SET_VSYNC", vsync)
	var cap := _choice()
	cap.picked.connect(func(index: int) -> void: Settings.set_fps_cap(Settings.FPS_CAPS[index]))
	_row(page, "FpsCap", &"SET_FPS", cap)
	return page


func _controls_page() -> VBoxContainer:
	var page := _page()
	page.add_theme_constant_override(&"separation", 3)
	var head := HBoxContainer.new()
	head.name = "Head"
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override(&"separation", 16)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for each: Array in [[&"SET_COL_ACTION", LABEL_WIDTH], [&"SET_COL_KEYS", BIND_WIDTH], [&"SET_COL_PAD", BIND_WIDTH]]:
		var label := UiStyle.label(tr(each[0]), UiStyle.FONT_SMALL, PauseOverlay.PAPER_DIM)
		label.custom_minimum_size.x = each[1]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if each[0] == &"SET_COL_ACTION" else HORIZONTAL_ALIGNMENT_CENTER
		head.add_child(label)
	page.add_child(head)
	for action in BIND_ROWS:
		var row := HBoxContainer.new()
		row.name = "Bind_%s" % action
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override(&"separation", 16)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var title := UiStyle.label(tr(ACTION_TITLES[action]), UiStyle.FONT_BODY, PauseOverlay.PAPER)
		title.name = "Title"
		title.custom_minimum_size = Vector2(LABEL_WIDTH, BIND_ROW_HEIGHT)
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(title)
		for gamepad: bool in [false, true]:
			var cell := Button.new()
			cell.name = "Pad" if gamepad else "Keys"
			cell.custom_minimum_size = Vector2(BIND_WIDTH, BIND_ROW_HEIGHT)
			style_button(cell, UiStyle.FONT_BODY)
			if not can_bind(action, gamepad):
				# The sticks, the mouse's aim, the pause: shown, kept.
				cell.disabled = true
				cell.focus_mode = Control.FOCUS_NONE
			else:
				cell.pressed.connect(listen.bind(action, gamepad))
				UiFocus.hover(cell)
			row.add_child(cell)
		page.add_child(row)
		_bind_rows[action] = row
		if not _controls.has("FirstBind"):
			_controls["FirstBind"] = row.get_node(^"Keys")
	var reset := Button.new()
	reset.name = "ResetControls"
	reset.text = tr(&"SET_RESET_CONTROLS")
	reset.custom_minimum_size = Vector2(360.0, BIND_ROW_HEIGHT)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	style_button(reset, UiStyle.FONT_BODY)
	reset.pressed.connect(_on_reset_controls)
	UiFocus.hover(reset)
	page.add_child(reset)
	_controls["ResetControls"] = reset
	return page


func _access_page() -> VBoxContainer:
	var page := _page()
	var shake := _slider(10.0)
	_shake_label = UiStyle.label("", UiStyle.FONT_BODY, PauseOverlay.PAPER_DIM)
	_shake_label.name = "Value"
	shake.value_changed.connect(_on_shake)
	_row(page, "Shake", &"SET_SHAKE", shake, _shake_label)
	var flicker := _choice()
	flicker.picked.connect(func(index: int) -> void: Settings.set_flicker(index == 0))
	_row(page, "Flicker", &"SET_FLICKER", flicker)
	var glitches := _choice()
	glitches.picked.connect(func(index: int) -> void: Settings.set_glitches(index))
	_row(page, "Glitches", &"SET_GLITCHES", glitches)
	var hit_stop := _choice()
	hit_stop.picked.connect(func(index: int) -> void: Settings.set_hit_stop(index == 0))
	_row(page, "HitStop", &"SET_HIT_STOP", hit_stop)
	# §8яд (task 25, section 10): the enemies' bars - always, after a hit, off.
	var bars := _choice()
	bars.picked.connect(func(index: int) -> void: Settings.set_health_bars(index))
	_row(page, "HealthBars", &"SET_HEALTH_BARS", bars)
	# §8яд.5г (task 25, section 11): the game's cursor - small, medium, large.
	var cursor_size := _choice()
	cursor_size.picked.connect(func(index: int) -> void: Settings.set_cursor_size(index))
	_row(page, "CursorSize", &"SET_CURSOR_SIZE", cursor_size)
	# Plan 26, А9: the first meeting's hints - on, off.
	var hints := _choice()
	hints.picked.connect(func(index: int) -> void: Settings.set_hints(index == 0))
	_row(page, "Hints", &"SET_FIRST_HINTS", hints)
	var again := Button.new()
	again.name = "ShowWarning"
	again.text = tr(&"SET_SHOW_WARNING")
	again.custom_minimum_size = Vector2(520.0, ROW_HEIGHT)
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	style_button(again, UiStyle.FONT_BODY)
	again.pressed.connect(show_warning)
	UiFocus.hover(again)
	page.add_child(again)
	_controls["ShowWarning"] = again
	return page


func _language_page() -> VBoxContainer:
	var page := _page()
	var list := OptionButton.new()
	list.focus_mode = Control.FOCUS_ALL
	style_button(list, UiStyle.FONT_BODY)
	list.item_selected.connect(func(index: int) -> void: Settings.set_locale(Settings.LOCALES[index]))
	_row(page, "Language", &"SET_LANGUAGE", list)
	return page


## Task 62.3: «Как это работает» - HelpView; its first title takes the focus.
func _help_page() -> VBoxContainer:
	var page := _page()
	var view := HelpView.new(HELP_HEIGHT)
	page.add_child(view)
	_controls["Help"] = view.button(0)
	return page


func _on_volume(value: float, bus: StringName) -> void:
	Settings.set_volume(bus, roundi(value))
	_volume_labels[bus].text = "%d %%" % Settings.volume(bus)
	# Task 47.7b (No. 87): the effects' level heard as it moves.
	if bus == AudioBuses.SFX:
		Events.sfx.emit(&"fist_hit", Vector3.INF)


func _on_shake(value: float) -> void:
	Settings.set_shake(roundi(value))
	_shake_label.text = "%d %%" % Settings.shake()


func _on_resolution(index: int) -> void:
	var sizes := Settings.resolutions()
	if index >= 0 and index < sizes.size():
		Settings.set_resolution(sizes[index])


func _on_reset_controls() -> void:
	_stop_listening()
	Settings.reset_controls()
	_lit = &""
	_note.text = ""


## A button of the menus (the main menu, the pause, the warning, these
## settings): a flat dark row, its words cream, a frame of the interface's muted
## ochre when focused (task 47.8: the pause's inks, PauseOverlay) - none of the
## signal colours.
static func style_button(button: Button, font_size: int = UiStyle.FONT_HEADING) -> void:
	var normal := UiStyle.panel_box(Color(0.0, 0.0, 0.0, 0.0), Color(1.0, 1.0, 1.0, 0.05), 0)
	var focus := UiStyle.panel_box(PauseOverlay.INK_HEAD, Color(PauseOverlay.INK_HEAD, 0.16), 2)
	var pressed := UiStyle.panel_box(PauseOverlay.INK_HEAD, Color(PauseOverlay.INK_HEAD, 0.28), 2)
	var off := UiStyle.panel_box(Color(0.0, 0.0, 0.0, 0.0), Color(1.0, 1.0, 1.0, 0.02), 0)
	for box: StyleBoxFlat in [normal, focus, pressed, off]:
		box.content_margin_left = 14.0
		box.content_margin_right = 14.0
	button.add_theme_stylebox_override(&"normal", normal)
	button.add_theme_stylebox_override(&"hover", normal)
	button.add_theme_stylebox_override(&"focus", focus)
	button.add_theme_stylebox_override(&"pressed", pressed)
	button.add_theme_stylebox_override(&"hover_pressed", pressed)
	button.add_theme_stylebox_override(&"disabled", off)
	button.add_theme_font_size_override(&"font_size", font_size)
	button.add_theme_color_override(&"font_color", PauseOverlay.PAPER)
	button.add_theme_color_override(&"font_focus_color", PauseOverlay.PAPER)
	button.add_theme_color_override(&"font_hover_color", PauseOverlay.PAPER)
	button.add_theme_color_override(&"font_pressed_color", PauseOverlay.PAPER)
	button.add_theme_color_override(&"font_disabled_color", PauseOverlay.PAPER_DIM)
	button.focus_mode = Control.FOCUS_ALL


## A choice of a few (a window's mode, on/off): its value between ‹ ›; ←/→ or a
## press step through them.
class Choice extends Button:
	signal picked(index: int)

	var options: PackedStringArray = []
	var index: int = 0

	func _init() -> void:
		pressed.connect(_on_pressed)

	func set_options(texts: PackedStringArray, at: int) -> void:
		options = texts
		index = clampi(at, 0, maxi(texts.size() - 1, 0))
		_show()

	func step(by: int) -> void:
		if options.size() < 2:
			return
		index = posmod(index + by, options.size())
		_show()
		picked.emit(index)

	func value_text() -> String:
		return options[index] if index < options.size() else ""

	func _on_pressed() -> void:
		step(1)

	func _show() -> void:
		text = "‹   %s   ›" % value_text()

	func _gui_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_left"):
			accept_event()
			step(-1)
		elif event.is_action_pressed(&"ui_right"):
			accept_event()
			step(1)
