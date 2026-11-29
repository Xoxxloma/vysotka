## Debug overlay (F1): every value registered in `Tuning` is editable live,
## plus a status line with fps, player hp and ammo.
class_name DebugHud
extends CanvasLayer

const PANEL_WIDTH := 330.0
const SPIN_WIDTH := 100.0
const HINT_CLOSED := "F1 — настройка   R — рестарт"

## Whether the panel is open. Static, so it survives a scene reload: a restart in
## the middle of a tuning session must not close the panel.
static var panel_open: bool = false

var _panel: PanelContainer
var _hint: Label
var _rows: VBoxContainer
var _status: Label
var _spin_boxes: Dictionary[StringName, SpinBox] = {}
var _rebuild_queued: bool = false
## Keys registered while the panel was closed: the rows are built when it opens.
## A new enemy brings a few dozen keys with it, and building their rows in the
## middle of a fight costs a visible hitch.
var _rows_stale: bool = false
var _ammo_text: String = "-"
var _player_health: Health


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	Tuning.registered.connect(_on_tuning_registered)
	Tuning.value_changed.connect(_on_tuning_value_changed)
	Events.ammo_changed.connect(_on_ammo_changed)
	_rows_stale = true
	if panel_open:
		_rebuild_rows()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle"):
		toggle()


func _process(_delta: float) -> void:
	_status.text = "FPS %d   HP %s   AMMO %s" % [
		Engine.get_frames_per_second(), _health_text(), _ammo_text,
	]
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
	_hint.visible = not open


func is_panel_visible() -> bool:
	return _panel.visible


## True while the mouse is over the open panel: clicks there must not attack.
func is_pointer_over() -> bool:
	if not _panel.visible:
		return false
	return _panel.get_global_rect().has_point(_panel.get_global_mouse_position())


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
	add_child(_status)

	_hint = Label.new()
	_hint.name = "Hint"
	_hint.text = HINT_CLOSED
	_hint.position = Vector2(12.0, 8.0)
	_hint.modulate = Color(1.0, 1.0, 1.0, 0.6)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)

	# Closed on the first launch so it does not cover the arena; after that it
	# keeps the state it had before the scene was reloaded.
	_hint.visible = not panel_open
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
	title.text = "TUNING  ·  F1 скрыть  ·  R рестарт"
	column.add_child(title)

	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	var reset := Button.new()
	reset.text = "Сбросить всё"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(Tuning.reset_all)
	buttons.add_child(reset)
	var copy := Button.new()
	copy.text = "Скопировать изменённые"
	copy.focus_mode = Control.FOCUS_NONE
	copy.pressed.connect(_copy_changed_values)
	buttons.add_child(copy)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)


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
			header.modulate = Color(0.1, 0.9, 1.0)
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
	# The HUD edits base values; implant modifiers apply on top of them.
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


func _on_ammo_changed(current: int, maximum: int) -> void:
	_ammo_text = "%d/%d" % [current, maximum]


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
