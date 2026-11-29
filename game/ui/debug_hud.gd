## Debug overlay (F1): every value registered in `Tuning` is editable live,
## plus a status line with fps and player hp.
##
## For the playtest host (rules, sections 9 and 12.6): the session line on top
## (label · session · time since the session began, RunOverlay.session_text()),
## the label of the player (it goes into the run log and is kept between
## launches), four session buttons that set the drum knobs and start a new run,
## "Сохранить" (the changed values go to tuning.cfg, the session knobs never) and
## "Сбросить" (defaults except the session, the file removed, a new run).
## The fps / hp line shows only with the panel open: the player sees nothing.
class_name DebugHud
extends CanvasLayer

const PANEL_WIDTH := 330.0
const SPIN_WIDTH := 100.0
const LABEL_PLACEHOLDER := "метка игрока"
const SAVE_TEXT := "Сохранить"
const RESET_TEXT := "Сбросить"
const NOTE_SAVED := "сохранено: %s"
const NOTE_NOT_SAVED := "не сохранено: %s"
const NOTE_NO_FILE := "файл настроек не задан"
const NOTE_RESET := "значения по умолчанию, файл настроек удалён, новый забег"
## The session buttons, in the order of the rules: preset of RunOverlay -> caption.
const SESSION_BUTTONS: Dictionary[StringName, String] = {
	RunOverlay.SESSION_NO_DRUM: "Без барабана",
	RunOverlay.SESSION_ROULETTE: "Рулетка",
	RunOverlay.SESSION_REVOLVER: "Наган",
	RunOverlay.SESSION_REVOLVER_PEEK: "Наган + подсматривание",
}

## Whether the panel is open. Static, so it survives a scene reload: a restart in
## the middle of a tuning session must not close the panel.
static var panel_open: bool = false

var _panel: PanelContainer
var _rows: VBoxContainer
var _status: Label
var _spin_boxes: Dictionary[StringName, SpinBox] = {}
var _rebuild_queued: bool = false
## Keys registered while the panel was closed: the rows are built when it opens.
## A new enemy brings a dozen keys with it, and building their rows in the
## middle of a fight costs a visible hitch.
var _rows_stale: bool = false
var _player_health: Health
var _label_field: LineEdit
var _note: Label
var _session_buttons: Dictionary[StringName, Button] = {}
var _session_line: Label
## The tree was paused by the label field taking the keyboard.
var _paused_for_label: bool = false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	Tuning.registered.connect(_on_tuning_registered)
	Tuning.value_changed.connect(_on_tuning_value_changed)
	_rows_stale = true
	if panel_open:
		_rebuild_rows()


func _exit_tree() -> void:
	# A session button reloads the scene while the label is being typed.
	if _paused_for_label:
		_paused_for_label = false
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle"):
		toggle()


func _process(_delta: float) -> void:
	if not panel_open:
		return
	_status.text = "FPS %d   HP %s" % [Engine.get_frames_per_second(), _health_text()]
	_session_line.text = RunOverlay.session_text()
	# Give the keyboard back to the game as soon as the pointer leaves the panel.
	if not is_pointer_over():
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and _panel.is_ancestor_of(focused):
			focused.release_focus()


func toggle() -> void:
	set_panel_open(not panel_open)


func set_panel_open(open: bool) -> void:
	panel_open = open
	if open and _rows_stale:
		_rebuild_rows()
	_panel.visible = open
	# Nothing of the host's is on the player's screen while the panel is closed.
	_status.visible = open
	if open:
		_session_line.text = RunOverlay.session_text()


func is_panel_visible() -> bool:
	return _panel.visible


## True while the mouse is over the open panel.
func is_pointer_over() -> bool:
	if not _panel.visible:
		return false
	return _panel.get_global_rect().has_point(_panel.get_global_mouse_position())


## The label of the player for the run log.
func set_player_label(text: String) -> void:
	RunLog.set_player_label(text)
	if _label_field != null and _label_field.text.strip_edges() != RunLog.player_label:
		_label_field.text = RunLog.player_label


func get_label_field() -> LineEdit:
	return _label_field


## True while the game stands still because the label is being typed.
func is_paused_for_label() -> bool:
	return _paused_for_label


## The game reads its keys from Input, which a focused text field does not
## stop: typing «Вася» would walk (В is the physical D) and fire the drum (а is
## F). So the game stands still while the field has the keyboard.
func _on_label_focus_entered() -> void:
	if not get_tree().paused:
		get_tree().paused = true
		_paused_for_label = true


func _on_label_focus_exited() -> void:
	if _paused_for_label:
		_paused_for_label = false
		get_tree().paused = false


func _on_label_submitted(_text: String) -> void:
	_label_field.release_focus()


## The button of a session preset (RunOverlay.SESSION_*).
func get_session_button(preset: StringName) -> Button:
	return _session_buttons.get(preset)


## Sets the drum knobs of `preset` and starts a new run: RunOverlay does both.
func start_session(preset: StringName) -> void:
	get_tree().call_group(RunOverlay.GROUP, &"apply_session", preset)


## Writes the values that differ from their defaults to the settings file. The
## session knobs are left out: a session is chosen by its button, not by the file.
func save_settings() -> Error:
	if Tuning.config_path.is_empty():
		_note.text = NOTE_NO_FILE
		return ERR_UNCONFIGURED
	var error := Tuning.save_config("", RunOverlay.SESSION_KEYS)
	if error == OK:
		_note.text = NOTE_SAVED % Tuning.config_path
	else:
		_note.text = NOTE_NOT_SAVED % error_string(error)
	return error


## Every value back to its default except the session knobs; the settings file
## is removed and a new run of the same session begins (a run must not mix two
## sets of numbers).
func reset_settings() -> void:
	Tuning.reset_config("", RunOverlay.SESSION_KEYS)
	_note.text = NOTE_RESET
	get_tree().call_group(RunOverlay.GROUP, &"start_new_run")


## The session line on top of the panel.
func session_line_text() -> String:
	return _session_line.text


## What the panel last said about saving.
func note_text() -> String:
	return _note.text


func get_spin_box(key: StringName) -> SpinBox:
	if _rows_stale:
		_rebuild_rows()
	return _spin_boxes.get(key)


## Values that differ from their defaults, as `key = value` lines (for playtest notes).
func changed_values_text() -> String:
	var lines := PackedStringArray()
	for key in Tuning.keys():
		var value := Tuning.base(key, 0.0)
		if not is_equal_approx(value, Tuning.default_of(key)):
			lines.append("%s = %s (default %s)" % [key, snappedf(value, 0.001), Tuning.default_of(key)])
	if lines.is_empty():
		return "all values are at their defaults"
	return "\n".join(lines)


func _build_ui() -> void:
	_status = Label.new()
	_status.name = "Status"
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_status.offset_left = -12.0
	_status.offset_right = -12.0
	_status.offset_top = 8.0
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.visible = panel_open
	add_child(_status)

	# Closed on the first launch so it does not cover the arena; after that it
	# keeps the state it had before the scene was reloaded.
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.visible = panel_open
	_panel.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_panel.offset_left = 8.0
	_panel.offset_top = 8.0
	_panel.offset_bottom = -8.0
	_panel.offset_right = 8.0 + PANEL_WIDTH
	_panel.self_modulate = Color(1.0, 1.0, 1.0, 0.9)
	add_child(_panel)

	var column := VBoxContainer.new()
	_panel.add_child(column)

	var title := Label.new()
	title.text = "TUNING  ·  F1 скрыть"
	column.add_child(title)

	_session_line = Label.new()
	_session_line.name = "Session"
	_session_line.text = RunOverlay.session_text()
	_session_line.add_theme_color_override(&"font_color", UiStyle.COLOR_ACCENT)
	column.add_child(_session_line)

	_label_field = LineEdit.new()
	_label_field.name = "PlayerLabel"
	_label_field.placeholder_text = LABEL_PLACEHOLDER
	_label_field.text = RunLog.player_label
	_label_field.text_changed.connect(set_player_label)
	_label_field.text_submitted.connect(_on_label_submitted)
	_label_field.focus_entered.connect(_on_label_focus_entered)
	_label_field.focus_exited.connect(_on_label_focus_exited)
	column.add_child(_label_field)

	var sessions := GridContainer.new()
	sessions.name = "Sessions"
	sessions.columns = 2
	column.add_child(sessions)
	for preset: StringName in SESSION_BUTTONS:
		var session := _plain_button(SESSION_BUTTONS[preset])
		session.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		session.pressed.connect(start_session.bind(preset))
		sessions.add_child(session)
		_session_buttons[preset] = session

	var buttons := HBoxContainer.new()
	buttons.name = "Settings"
	column.add_child(buttons)
	var save := _plain_button(SAVE_TEXT)
	save.name = "Save"
	save.pressed.connect(save_settings)
	buttons.add_child(save)
	var reset := _plain_button(RESET_TEXT)
	reset.name = "Reset"
	reset.pressed.connect(reset_settings)
	buttons.add_child(reset)
	var copy := _plain_button("Скопировать")
	copy.tooltip_text = "Изменённые значения — в буфер обмена"
	copy.pressed.connect(_copy_changed_values)
	buttons.add_child(copy)
	_note = Label.new()
	_note.name = "Note"
	_note.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_note.modulate = Color(1.0, 1.0, 1.0, 0.7)
	column.add_child(_note)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)


## A button that never takes the keyboard from the game.
func _plain_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	return button


func _rebuild_rows() -> void:
	_rebuild_queued = false
	_rows_stale = false
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_spin_boxes.clear()
	var group := ""
	for key in Tuning.keys():
		var key_text := String(key)
		var key_group := key_text.get_slice("/", 0)
		if key_group != group:
			group = key_group
			var header := Label.new()
			header.text = group.to_upper()
			header.modulate = UiStyle.COLOR_ACCENT
			_rows.add_child(header)
		_rows.add_child(_make_row(key, key_text.trim_prefix(group + "/")))


func _make_row(key: StringName, label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	row.add_child(label)

	var spin := SpinBox.new()
	spin.min_value = 0.0
	spin.max_value = 1000.0
	spin.allow_greater = true
	spin.allow_lesser = true
	spin.step = 0.01
	spin.custom_arrow_step = _arrow_step(Tuning.default_of(key))
	spin.custom_minimum_size.x = SPIN_WIDTH
	# The HUD edits base values; modifiers apply on top of them.
	spin.set_value_no_signal(Tuning.base(key, 0.0))
	spin.value_changed.connect(func(value: float) -> void: Tuning.set_value(key, value))
	row.add_child(spin)
	_spin_boxes[key] = spin
	return row


static func _arrow_step(default_value: float) -> float:
	var magnitude := absf(default_value)
	if magnitude < 1.0:
		return 0.01
	if magnitude < 10.0:
		return 0.1
	return 1.0


func _on_tuning_registered(_key: StringName) -> void:
	if not panel_open:
		_rows_stale = true
		return
	# Many keys register in the same frame at startup: rebuild once.
	if not _rebuild_queued:
		_rebuild_queued = true
		_rebuild_rows.call_deferred()


func _on_tuning_value_changed(key: StringName, _value: float) -> void:
	var spin: SpinBox = _spin_boxes.get(key)
	if spin != null:
		spin.set_value_no_signal(Tuning.base(key, 0.0))


func _health_text() -> String:
	if not is_instance_valid(_player_health):
		_player_health = null
		var player := get_tree().get_first_node_in_group(&"player")
		if player != null:
			_player_health = player.get_node_or_null(^"Health") as Health
	if _player_health == null:
		return "-"
	return "%s/%s" % [snappedf(_player_health.hp, 0.1), snappedf(_player_health.max_hp, 0.1)]


func _copy_changed_values() -> void:
	var text := changed_values_text()
	print("--- tuning ---\n", text)
	DisplayServer.clipboard_set(text)
