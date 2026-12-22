## The tier's install screen (§8а.11, §8а.12): a picked or bought module goes into any chamber or to scrap
## (+reward/module_scrap); the boss's three lines once she was met. Opens on module_choice_offered, answers
## install_carried / scrap_carried. Keys 1-N a chamber, X scrap; Esc does nothing - the choice is made.
class_name ModuleChoiceScreen
extends InstallScreen

const CHOICE_TITLE := &"MODULE_CHOICE_TITLE"
## §8а.11: any chamber, in place of what is there, or scrap.
const CHOICE_LIMIT_TEXT := &"MODULE_CHOICE_LIMIT"
## §8а.12: the three personalities of the boss, word for word.
const BOSS_TEXT := &"MODULE_CHOICE_BOSS"
const SCRAP_ALL_TEXT := &"MODULE_CHOICE_SCRAP"
const CHOICE_KEYS_TEXT := &"MODULE_CHOICE_KEYS"
const MODULE_SIZE := Vector2(200.0, 56.0)

var _carried: Array[StringName] = []
var _selected: int = 0
var _modules: HBoxContainer
var _boss: Label
var _keys: Label


func _ready() -> void:
	super._ready()
	name = "ModuleChoiceScreen"
	_dress()


## §8э.3: its keys' line by the device.
func keys_line() -> String:
	return UiFocus.with_count(UiFocus.keys(CHOICE_KEYS_TEXT), chamber_count())


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# Rules §8э.2: the carried modules as tabs - LB/RB, Tab/Shift+Tab.
	var back := event.is_action_pressed(&"ui_tab_left")
	if back or event.is_action_pressed(&"ui_tab_right"):
		get_viewport().set_input_as_handled()
		select(posmod(_selected + (-1 if back else 1), maxi(_carried.size(), 1)))
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.physical_keycode == KEY_7 or key.physical_keycode == KEY_KP_7:
			get_viewport().set_input_as_handled()
			choose(6)
			return
		match key.physical_keycode:
			KEY_TAB, KEY_RIGHT:
				get_viewport().set_input_as_handled()
				select((_selected + 1) % maxi(_carried.size(), 1))
				return
			KEY_LEFT:
				get_viewport().set_input_as_handled()
				select(posmod(_selected - 1, maxi(_carried.size(), 1)))
				return
	super._input(event)


## The director: module_choice_offered opens the choice; install_carried and scrap_carried answer it.
func bind(director: RunDirector) -> void:
	_director = director
	if director == null:
		return
	director.module_choice_offered.connect(open_choice)
	# Answered past the screen (a bot, a restart): it closes too.
	director.state_changed.connect(_on_choice_state_changed)


func _on_choice_state_changed(_state: Variant) -> void:
	if visible and is_instance_valid(_director) and _director.state != RunDirector.State.INSTALL:
		close()


## Shows the choice among `ids`, the first one chosen.
func open_choice(ids: Array[StringName]) -> void:
	_carried = ids.duplicate()
	if _carried.is_empty():
		return
	for child in _modules.get_children():
		child.queue_free()
	for index in _carried.size():
		var def := ModuleDb.get_def(_carried[index])
		var button := _button(def.title if def != null else String(_carried[index]), MODULE_SIZE)
		button.name = "Module%d" % (index + 1)
		button.toggle_mode = true
		button.pressed.connect(select.bind(index))
		_modules.add_child(button)
	# One module a screen (§8а.11): no row to choose from.
	_modules.visible = _carried.size() > 1
	select(0)


## Chooses the carried module `index` and shows it with the chambers.
func select(index: int) -> void:
	if _carried.is_empty():
		return
	_selected = clampi(index, 0, _carried.size() - 1)
	_fit_chambers()
	open(_carried[_selected])
	# Rules §8а.12: her lines once the player has met her.
	_boss.visible = MetaStore.boss_met()
	_redraw_keys()
	_limit.text = Strings.of(CHOICE_LIMIT_TEXT) % roundi(TierRewards.tuned(&"reward/module_scrap"))
	_elites.visible = false
	for child_index in _modules.get_child_count():
		var button := _modules.get_child(child_index) as Button
		if button != null:
			button.button_pressed = child_index == _selected


## The carried modules on offer.
func carried() -> Array[StringName]:
	return _carried.duplicate()


## The module chosen now.
func selected() -> StringName:
	return _carried[_selected] if not _carried.is_empty() else &""


## Puts the chosen module into `chamber`.
func choose(chamber: int) -> bool:
	if not can_choose(chamber) or not _has_director() or not _director.install_carried(selected(), chamber):
		return false
	_close_choice()
	return true


## Puts none in: all to scrap.
func scrap() -> void:
	if not visible:
		return
	if _has_director():
		_director.scrap_carried()
	_close_choice()


## Esc: the choice is to be made, the screen stays; §8у.13 «Стартовый выбор»: Esc keeps «Импульс Гарина».
func leave() -> void:
	if is_instance_valid(_director) and _director.is_start_pick():
		scrap()


## As many chamber buttons as the drum has (a preset's: 3 or 7), the rest hidden.
func _fit_chambers() -> void:
	var count := _controller.drum.chamber_count() if is_instance_valid(_controller) else Drum.MODULE_CHAMBERS
	while _chambers.size() < count:
		var button := _button("", CHAMBER_SIZE)
		button.name = "Chamber%d" % (_chambers.size() + 1)
		button.pressed.connect(choose.bind(_chambers.size()))
		_chambers[0].get_parent().add_child(button)
		_chambers.append(button)
	for index in _chambers.size():
		_chambers[index].visible = index < count


## The chambers shown.
func chamber_count() -> int:
	var count := 0
	for button in _chambers:
		if button.visible:
			count += 1
	return count


## True when the chosen module may go into `chamber` (a shown one).
func can_choose(chamber: int) -> bool:
	return chamber >= 0 and chamber < _chambers.size() and _chambers[chamber].visible and super.can_choose(chamber)


func _close_choice() -> void:
	_carried.clear()
	close()


## The install screen's look made over for the choice: its title, the row of
## modules, the lines about the boss, its buttons.
func _dress() -> void:
	var column := _panel.get_child(0).get_child(0) as VBoxContainer
	var title := column.get_child(0) as Label
	title.text = Strings.of(CHOICE_TITLE)
	_modules = HBoxContainer.new()
	_modules.name = "Modules"
	_modules.alignment = BoxContainer.ALIGNMENT_CENTER
	_modules.add_theme_constant_override(&"separation", 12)
	column.add_child(_modules)
	column.move_child(_modules, 1)
	_boss = UiStyle.label(TierPlan.boss_text(Strings.of(BOSS_TEXT)), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT)
	_boss.name = "Boss"
	_boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_boss)
	column.move_child(_boss, column.get_child_count() - 3)
	_scrap.text = Strings.of(SCRAP_ALL_TEXT)
	_scrap.custom_minimum_size.x = 340.0
	_leave.visible = false
	_keys = column.get_child(column.get_child_count() - 1) as Label
	_keys.text = UiFocus.with_count(UiFocus.keys(CHOICE_KEYS_TEXT), Drum.MODULE_CHAMBERS)
