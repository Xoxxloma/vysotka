## The install screen: opens when the player picks a module up (the director's
## install_offered) and the game stands still. It shows the module, the six
## module chambers as buttons, the limit of the level, and "to scrap" / "leave".
## Every choice is a call of the director: install(chamber), scrap(), leave().
##
## Works on pause. Mouse, keys (1-6 a chamber, X scrap, Esc leave) and a gamepad
## (focus and confirm). The keys are read in _input, ahead of the pause menu.
## The director is any node with that contract, so the screen does not depend
## on the class of the run director.
## Rules: docs/features/drum-brawl/design.md, sections 8.11-8.13.
class_name InstallScreen
extends Control

const PANEL_WIDTH := 900.0
const CHAMBER_SIZE := Vector2(270.0, 96.0)
const TITLE := &"INSTALL_TITLE"
const STRONG_TEXT := &"INSTALL_STRONG"
const HANDMADE_TEXT := &"INSTALL_HANDMADE"
const GAIN_TEXT := &"INSTALL_GAIN"
## Rules §8яа.8а (task 22): «психоз за выстрел: +%d».
const SHOT_PSY_TEXT := &"INSTALL_SHOT_PSY"
const EMPTY_TEXT := &"INSTALL_EMPTY"
const REPLACE_TEXT := &"INSTALL_REPLACE"
const BASE_AFTER_TEXT := &"INSTALL_BASE_AFTER"
const TAKEN_TEXT := &"INSTALL_TAKEN"
## The line of the rules (section 8.11), with the installs made on the level.
const LIMIT_TEXT := &"INSTALL_LIMIT"
## Under the limit: how many elites (who may drop a module) the level still has.
const ELITES_TEXT := &"INSTALL_ELITES"
const SCRAP_TEXT := &"INSTALL_SCRAP"
const LEAVE_TEXT := &"INSTALL_LEAVE"
const KEYS_TEXT := &"INSTALL_KEYS"
## Physical keys of the chambers, in order.
const CHAMBER_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]
const CHAMBER_PAD_KEYS: Array[Key] = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6]
const SCRAP_KEY := KEY_X
const LEAVE_ACTION := &"pause"

var _director: Node
var _controller: DrumController
var _module: StringName = &""

var _panel: PanelContainer
var _name: Label
var _category: Label
var _effect: Label
var _traits: Label
## Rules §8ц.8: the house's guard's grey line.
var _guard: Label
var _limit: Label
var _elites: Label
var _chambers: Array[Button] = []
var _scrap: Button
var _leave: Button


## Rules §8э.3: the keys' line.
var _keys_label: Label


func _ready() -> void:
	Settings.device_changed.connect(func(_gamepad: bool) -> void: _redraw_keys())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# Rules §8э.1-2 (task 21): B leaves it too, the pad's X scraps it.
	if event.is_action_pressed(LEAVE_ACTION) or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
		return
	if event.is_action_pressed(&"ui_scrap"):
		get_viewport().set_input_as_handled()
		scrap()
		return
	var key := event as InputEventKey
	if key == null:
		return
	var code := key.physical_keycode
	if code == KEY_SPACE:
		# Space is the dash, pressed by reflex in a fight, and Godot's ui_accept:
		# it must not install into the focused chamber. Enter and the pad confirm.
		get_viewport().set_input_as_handled()
		return
	if not key.pressed or key.echo:
		return
	var chamber := CHAMBER_KEYS.find(code)
	if chamber < 0:
		chamber = CHAMBER_PAD_KEYS.find(code)
	if chamber >= 0:
		get_viewport().set_input_as_handled()
		choose(chamber)
	elif code == SCRAP_KEY:
		get_viewport().set_input_as_handled()
		scrap()


## The node that offers modules and takes the answer: signal
## install_offered(module_id), methods install(chamber) -> bool, scrap(),
## leave() and is_install_used() -> bool. With state_changed and
## offered_module() the screen also closes when the offer ends without it
## (a restart, somebody else answering the director).
func bind(director: Node) -> void:
	_director = director
	if director == null:
		return
	if director.has_signal(&"install_offered"):
		director.connect(&"install_offered", open)
	if director.has_signal(&"state_changed") and director.has_method(&"offered_module"):
		director.connect(&"state_changed", _on_director_state_changed)


## The drum the module goes into.
func bind_drum(controller: DrumController) -> void:
	_controller = controller


## Shows the screen for `module_id`.
func open(module_id: StringName) -> void:
	var def := ModuleDb.get_def(module_id)
	if def == null:
		push_error("InstallScreen: no module `%s`" % module_id)
		return
	_module = module_id
	var color := ModuleDb.color_of(module_id)
	_name.text = def.title
	_name.add_theme_color_override(&"font_color", color)
	_panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(color))
	_category.text = ModuleDb.category_title(def.category)
	_effect.text = def.text
	_traits.text = traits_text(def)
	_redraw_keys()
	# Rules §8ц.8 (task 21): the house's guard against this module - a grey line.
	var guard := guard_line(module_id)
	_guard.visible = not guard.is_empty()
	_guard.text = guard
	_limit.text = Strings.of(LIMIT_TEXT) % (1 if _install_used() else 0)
	var ahead := elites_ahead()
	_elites.visible = ahead >= 0
	_elites.text = Strings.of(ELITES_TEXT) % maxi(ahead, 0)
	visible = true
	for chamber in _chambers.size():
		var button := _chambers[chamber]
		button.text = chamber_text(chamber)
		button.disabled = not can_choose(chamber)
	_default_focus().grab_focus()


func close() -> void:
	visible = false
	_module = &""


func is_open() -> bool:
	return visible


## The module on offer; empty when the screen is closed.
func offered() -> StringName:
	return _module


## True when the offered module may go into `chamber` (0..5).
func can_choose(chamber: int) -> bool:
	return visible and is_instance_valid(_controller) and _controller.can_install(chamber, _module)


## Installs the offered module into `chamber` (0..5). False when the drum or the
## director does not take it: the screen stays open.
func choose(chamber: int) -> bool:
	if not can_choose(chamber) or not _ask(&"install", [chamber]):
		return false
	close()
	return true


## Sends the offered module to scrap.
func scrap() -> void:
	if not visible:
		return
	_ask(&"scrap", [])
	close()


## Closes the screen; the module stays on the floor.
func leave() -> void:
	if not visible:
		return
	_ask(&"leave", [])
	close()


## What the button of `chamber` says: empty or whose place is taken, and the
## psychosis base the drum would have with the module there.
func chamber_text(chamber: int) -> String:
	if not is_instance_valid(_controller):
		return Strings.of(EMPTY_TEXT) % (chamber + 1)
	var current := _controller.drum.module_at(chamber)
	if not _controller.can_install(chamber, _module):
		var held := ModuleDb.get_def(current)
		return Strings.of(TAKEN_TEXT) % [chamber + 1, held.title if held != null else tr(&"CHAMBER_EMPTY")]
	var head := Strings.of(EMPTY_TEXT) % (chamber + 1)
	var held_def := ModuleDb.get_def(current)
	if held_def != null:
		head = Strings.of(REPLACE_TEXT) % [chamber + 1, held_def.title]
	# §8яа.8а: no base with the floor - no line of it.
	if PsychosisLoop.tuned(&"psychosis/floor_mode") >= 0.5:
		return head
	return "%s\n%s" % [head, Strings.of(BASE_AFTER_TEXT) % roundi(base_after(chamber))]


## The psychosis base of the drum with the offered module in `chamber`.
func base_after(chamber: int) -> float:
	if not is_instance_valid(_controller):
		return 0.0
	var ids: Array[StringName] = []
	for index in Drum.MODULE_CHAMBERS:
		var id := _module if index == chamber else _controller.drum.module_at(index)
		if id != ModuleDb.NONE:
			ids.append(id)
	return Psychosis.base(ids)


## "strong: +10 % misfire", "handmade" and the base the module brings, in one line.
static func traits_text(def: ModuleDef) -> String:
	var parts := PackedStringArray()
	if def.strong:
		var tax := Tuning.f(&"drum/misfire_per_strong", Drum.DEFAULTS[&"drum/misfire_per_strong"])
		parts.append(Strings.of(STRONG_TEXT) % roundi(tax * 100.0))
	if def.handmade:
		parts.append(Strings.of(HANDMADE_TEXT))
	# Rules §8яа.8а (task 22) with §8яу.7 (task 50): with the floor no base and a
	# plain shot no psychosis - only one overclocked always («Синтез») says its own.
	if PsychosisLoop.tuned(&"psychosis/floor_mode") >= 0.5:
		if ModuleDb.always_overclocked(def.id):
			parts.append(Strings.of(SHOT_PSY_TEXT) % roundi(PsychosisLoop.tuned(&"psychosis/overclock_shot")))
		return "  ·  ".join(parts)
	var ids: Array[StringName] = [def.id]
	parts.append(Strings.of(GAIN_TEXT) % roundi(Psychosis.base(ids)))
	return "  ·  ".join(parts)


func get_panel() -> PanelContainer:
	return _panel


## The button of `chamber` (0..5).
func chamber_button(chamber: int) -> Button:
	return _chambers[chamber]


func get_scrap_button() -> Button:
	return _scrap


func get_leave_button() -> Button:
	return _leave


## §8ц.8: the grey line of the house's guard when this run guards against
## `module_id` (HOUSE_GUARD_CARD_<MODULE>, its share); "" none.
func guard_line(module_id: StringName) -> String:
	if _director == null or not _director.has_method(&"house_guard"):
		return ""
	if StringName(_director.call(&"house_guard")) != module_id:
		return ""
	return Strings.of(StringName("HOUSE_GUARD_CARD_" + String(module_id).to_upper())) % roundi(HouseMemory.tuned(&"house/guard_share") * 100.0)


## Rules §8э.3 (task 21): the keys' line by the device of the last input.
func keys_line() -> String:
	return UiFocus.keys(KEYS_TEXT)


func _redraw_keys() -> void:
	if _keys_label != null:
		_keys_label.text = keys_line()


## All the text on the screen, for tests; a hidden line is not on the screen.
func get_text() -> String:
	var parts := PackedStringArray()
	for node in find_children("*", "Label", true, false):
		if (node as Label).visible:
			parts.append((node as Label).text)
	for node in find_children("*", "Button", true, false):
		parts.append((node as Button).text)
	return "\n".join(parts)


## Where the focus starts: the first empty chamber the module can go into, so a
## hasty confirm throws nothing out; else the first chamber it can go into;
## else ОСТАВИТЬ.
func _default_focus() -> Button:
	var first: Button = null
	for chamber in _chambers.size():
		if not can_choose(chamber):
			continue
		if _controller.drum.module_at(chamber) == ModuleDb.NONE:
			return _chambers[chamber]
		if first == null:
			first = _chambers[chamber]
	return first if first != null else _leave


func _on_director_state_changed(_state: Variant) -> void:
	if not visible or not is_instance_valid(_director):
		return
	var still: Variant = _director.call(&"offered_module")
	if still is StringName and (still as StringName) == &"":
		close()


## How many elites the level still has ahead, as the director counts them
## (elites_ahead()); -1 when the director does not say, and the line is hidden.
func elites_ahead() -> int:
	if not is_instance_valid(_director) or not _director.has_method(&"elites_ahead"):
		return -1
	var ahead: Variant = _director.call(&"elites_ahead")
	return ahead if ahead is int else -1


func _install_used() -> bool:
	if not is_instance_valid(_director) or not _director.has_method(&"is_install_used"):
		return false
	var used: Variant = _director.call(&"is_install_used")
	return used is bool and used


## Calls the director. True unless it answered false.
func _ask(method: StringName, arguments: Array) -> bool:
	if not is_instance_valid(_director) or not _director.has_method(method):
		push_error("InstallScreen: the director has no %s()" % method)
		return false
	var answer: Variant = _director.callv(method, arguments)
	return answer is not bool or answer


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = UiStyle.COLOR_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Clicks beside the panel go nowhere: the game is on pause.
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.custom_minimum_size.x = PANEL_WIDTH
	centre.add_child(_panel)
	var margin := UiStyle.margin(28)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	margin.add_child(column)

	var title := UiStyle.label(Strings.of(TITLE), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_name = UiStyle.label("", UiStyle.FONT_TITLE)
	_name.name = "ModuleName"
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_name)
	_category = UiStyle.label("", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	_category.name = "Category"
	_category.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_category)
	_effect = UiStyle.label("", UiStyle.FONT_BODY)
	_effect.name = "Effect"
	_effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_effect)
	_traits = UiStyle.label("", UiStyle.FONT_BODY, UiStyle.COLOR_ACCENT)
	_traits.name = "Traits"
	_traits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_traits)
	_guard = UiStyle.label("", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	_guard.name = "HouseGuard"
	_guard.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_guard.visible = false
	column.add_child(_guard)

	var grid := GridContainer.new()
	grid.name = "Chambers"
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(grid)
	for chamber in Drum.MODULE_CHAMBERS:
		var button := _button("", CHAMBER_SIZE)
		button.name = "Chamber%d" % (chamber + 1)
		button.pressed.connect(choose.bind(chamber))
		grid.add_child(button)
		_chambers.append(button)

	_limit = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT)
	_limit.name = "Limit"
	_limit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_limit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_limit)
	_elites = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT)
	_elites.name = "ElitesAhead"
	_elites.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_elites.visible = false
	column.add_child(_elites)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override(&"separation", 24)
	column.add_child(actions)
	_scrap = _button(Strings.of(SCRAP_TEXT), Vector2(220.0, 52.0))
	_scrap.name = "Scrap"
	_scrap.pressed.connect(scrap)
	actions.add_child(_scrap)
	_leave = _button(Strings.of(LEAVE_TEXT), Vector2(220.0, 52.0))
	_leave.name = "Leave"
	_leave.pressed.connect(leave)
	actions.add_child(_leave)

	var keys := UiStyle.label(keys_line(), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	keys.name = "Keys"
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(keys)
	_keys_label = keys


func _button(text: String, minimum: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = minimum
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override(&"font_size", UiStyle.FONT_SMALL)
	return button
