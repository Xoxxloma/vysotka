extends TestCase
## The install screen against docs/features/drum-brawl/design.md, sections
## 8.11-8.13. The director is a stand-in with the contract the screen uses:
## install_offered(module_id), install(chamber) -> bool, scrap(), leave(),
## is_install_used().

## UI sizes the layout must hold at (1600 x 900 base, stretch canvas_items + expand).
const UI_SIZES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(2133, 900), Vector2i(1600, 1200)]
const LIMIT_LINE := "Установка на ярусе: 0/1. Поставишь — остальные модули этого яруса уйдут в лом"
const KNOBS: Dictionary[StringName, float] = {
	&"drum/mode": 0.0,
	&"drum/peek": 0.0,
	&"drum/enabled": 1.0,
	&"drum/start_modules": 3.0,
	&"drum/misfire_per_strong": 0.1,
	&"psychosis/start_accumulated": 0.0,
}

var _director: DirectorStub
var _controller: DrumController
var _screen: InstallScreen


## What the run director is to the install screen.
class DirectorStub:
	extends Node

	signal install_offered(module_id: StringName)

	## Every call the screen made: [method, argument].
	var calls: Array[Array] = []
	var controller: DrumController
	var offered: StringName = &""
	var used: bool = false
	## False: install() refuses, as the real director does outside its install state.
	var accepts: bool = true

	func offer(module_id: StringName) -> void:
		offered = module_id
		install_offered.emit(module_id)

	func install(chamber: int) -> bool:
		calls.append([&"install", chamber])
		if not accepts:
			return false
		controller.install(chamber, offered)
		used = true
		return true

	func scrap() -> bool:
		calls.append([&"scrap", -1])
		return true

	func leave() -> bool:
		calls.append([&"leave", -1])
		return true

	func is_install_used() -> bool:
		return used


## A director that counts the elites ahead (RunDirector.elites_ahead()).
class DirectorWithElites:
	extends DirectorStub

	var elites: int = 0

	func elites_ahead() -> int:
		return elites



## Rules §8яа (task 22): about the old model of psychosis (the base on the screen).
func pinned() -> Dictionary:
	return OLD_PSYCHOSIS

func _stage(parent: Node = null) -> void:
	# The drum as it was before the presets (rules §3а: drum/preset -1): these are its tests.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	_controller = DrumController.new()
	add_node(_controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	_controller.setup(rng)
	_director = DirectorStub.new()
	_director.controller = _controller
	add_node(_director)
	_screen = InstallScreen.new()
	if parent == null:
		add_node(_screen)
	else:
		parent.add_child(_screen)
	_screen.bind(_director)
	_screen.bind_drum(_controller)


func _finish() -> void:
	tree.paused = false
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await frames(2)
	var release := InputEventKey.new()
	release.physical_keycode = code
	release.keycode = code
	release.pressed = false
	Input.parse_input_event(release)
	await frames(1)


func _action(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames(2)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	await frames(1)


func test_closed_until_a_module_is_offered() -> bool:
	_stage()
	check(not _screen.is_open(), "closed while nothing is offered")
	check_eq(_screen.offered(), &"", "no module on offer")
	_director.offer(&"heartburst")
	check(_screen.is_open(), "an offered module opens the screen")
	check_eq(_screen.offered(), &"heartburst", "for that module")
	check_eq(_screen.process_mode, Node.PROCESS_MODE_ALWAYS, "the screen works on pause")
	_finish()
	return true


func test_shows_the_module() -> bool:
	_stage()
	_director.offer(&"heartburst")
	var text := _screen.get_text()
	check(text.contains("Синтез Корчатова"), "the name")
	check(text.contains("безумный"), "the category")
	check(text.contains(ModuleDb.get_def(&"heartburst").text), "the effect")
	check(text.contains("сильный: +10 % осечки"), "strong, with what it costs")
	check(text.contains("кустарный"), "handmade")
	check(text.contains("база психоза: +8"), "the psychosis base it brings")
	check(text.contains(LIMIT_LINE), "the limit of the level, word for word")
	check(text.contains("В ЛОМ") and text.contains("ОСТАВИТЬ"), "the two ways out")
	_screen.leave()
	_director.offer(&"casing")
	text = _screen.get_text()
	check(text.contains("Панцирь") and text.contains("телесный"), "another module, another name and category")
	check(not text.contains("сильный") and not text.contains("кустарный"), "a plain module has neither mark")
	check(text.contains("база психоза: +3"), "and brings a base of 3")
	check(not text.contains("Синтез Корчатова"), "nothing is left of the previous offer")
	_finish()
	return true


func test_elites_ahead_under_the_limit_line() -> bool:
	_stage()
	_director.offer(&"rage")
	check(not _screen.get_text().contains("Элит впереди"), "a director that does not count elites: no line")
	_screen.leave()
	var counting := DirectorWithElites.new()
	counting.controller = _controller
	counting.elites = 2
	add_node(counting)
	_screen.bind(counting)
	counting.offer(&"rage")
	var text := _screen.get_text()
	check(text.contains("Элит впереди на ярусе: 2"), "the elites the level still has: %s" % text)
	check(text.find("Элит впереди") > text.find("Установка на ярусе"), "under the limit line")
	_screen.leave()
	counting.elites = 0
	counting.offer(&"casing")
	check(_screen.get_text().contains("Элит впереди на ярусе: 0"), "none left is said too")
	_screen.leave()
	_finish()
	return true


func test_strong_line_follows_the_tax_knob() -> bool:
	_stage()
	Tuning.set_value(&"drum/misfire_per_strong", 0.25)
	_director.offer(&"rage")
	check(_screen.get_text().contains("сильный: +25 % осечки"), "the tax is read from the knob")
	_finish()
	return true


func test_chambers_say_empty_or_replace_and_the_new_base() -> bool:
	_stage()
	# Starters: wave in chamber 1, chain in 3, stim in 5; the base is 9.
	_director.offer(&"heartburst")
	var first := _screen.chamber_button(0).text
	check(first.contains("1") and first.contains("заменить «Импульс Гарина»"), "chamber 1 is taken by the wave: %s" % first)
	check(first.contains("база психоза станет 14"), "9 - 3 + 8 = 14 with the wave replaced: %s" % first)
	var second := _screen.chamber_button(1).text
	check(second.contains("2") and second.contains("пусто"), "chamber 2 is empty: %s" % second)
	check(second.contains("база психоза станет 17"), "9 + 8 = 17 in an empty chamber: %s" % second)
	check(_screen.chamber_button(2).text.contains("заменить «Разрядник»"), "chamber 3 holds the chain")
	check(_screen.chamber_button(4).text.contains("заменить «Стимулятор»"), "chamber 5 holds the stim")
	for chamber in 6:
		check(not _screen.chamber_button(chamber).disabled, "chamber %d can be chosen" % (chamber + 1))
		check_near(_screen.base_after(chamber), 14.0 if chamber % 2 == 0 else 17.0, "base after chamber %d" % (chamber + 1))
	_screen.leave()
	_director.offer(&"rage")
	check(_screen.chamber_button(0).text.contains("база психоза станет 9"), "normal for normal: the base stays 9")
	check(_screen.chamber_button(1).text.contains("база психоза станет 12"), "a normal module in an empty chamber: 12")
	_finish()
	return true


func test_a_click_on_a_chamber_installs() -> bool:
	_stage()
	_director.offer(&"heartburst")
	_screen.chamber_button(1).pressed.emit()
	check_eq(_director.calls, [[&"install", 1]] as Array[Array], "the director is asked to install into chamber 2")
	check(not _screen.is_open(), "the screen closes")
	check_eq(_controller.drum.module_at(1), &"heartburst", "the module is in the drum")
	_director.offer(&"rage")
	check(_screen.get_text().contains("Установка на ярусе: 1/1"), "the limit line counts the install")
	_finish()
	return true


func test_scrap_and_leave_buttons() -> bool:
	_stage()
	_director.offer(&"heartburst")
	_screen.get_scrap_button().pressed.emit()
	check_eq(_director.calls, [[&"scrap", -1]] as Array[Array], "В ЛОМ asks the director to scrap")
	check(not _screen.is_open(), "and closes the screen")
	_director.offer(&"rage")
	_screen.get_leave_button().pressed.emit()
	check_eq(_director.calls[1], [&"leave", -1], "ОСТАВИТЬ asks the director to leave it")
	check(not _screen.is_open(), "and closes the screen")
	check_eq(_controller.drum.module_ids().size(), 3, "the drum is as it was")
	_finish()
	return true


func test_number_keys_choose_a_chamber() -> bool:
	_stage()
	var keys: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]
	var modules: Array[StringName] = [&"heartburst", &"rage", &"rewind", &"arson", &"uppercut", &"casing"]
	for index in keys.size():
		_director.offer(modules[index])
		await _key(keys[index])
		check_eq(_director.calls[index], [&"install", index], "key %d installs into chamber %d" % [index + 1, index + 1])
		check(not _screen.is_open(), "key %d closes the screen" % (index + 1))
	check_eq(_controller.drum.module_ids(), modules, "six keys filled six chambers")
	_director.offer(&"ram")
	await _key(KEY_KP_3)
	check_eq(_controller.drum.module_at(2), &"ram", "the number pad works too")
	_finish()
	return true


func test_x_scraps_and_esc_leaves() -> bool:
	_stage()
	var pause := PauseOverlay.new()
	add_node(pause)
	_director.offer(&"heartburst")
	await _key(KEY_X)
	check_eq(_director.calls, [[&"scrap", -1]] as Array[Array], "X sends the module to scrap")
	check(not _screen.is_open(), "and closes the screen")
	_director.offer(&"rage")
	await _action(&"pause")
	check_eq(_director.calls[1], [&"leave", -1], "Esc leaves the module")
	check(not _screen.is_open(), "and closes the screen")
	check(not pause.is_paused(), "the pause menu did not take that Esc")
	await _action(&"pause")
	check(pause.is_paused(), "with the screen closed Esc is the pause menu's again")
	pause.set_paused(false)
	_finish()
	return true


func test_keys_do_nothing_while_closed() -> bool:
	_stage()
	await _key(KEY_1)
	await _key(KEY_X)
	check_eq(_director.calls.size(), 0, "no offer, no calls")
	check(not _screen.choose(0), "choose() without an offer is refused")
	_screen.scrap()
	_screen.leave()
	check_eq(_director.calls.size(), 0, "scrap() and leave() without an offer do nothing")
	_finish()
	return true


func test_a_module_already_in_the_drum_goes_nowhere() -> bool:
	_stage()
	_director.offer(&"wave")
	for chamber in 6:
		check(_screen.chamber_button(chamber).disabled, "chamber %d is not available" % (chamber + 1))
		check(not _screen.can_choose(chamber), "chamber %d cannot be chosen" % (chamber + 1))
	check(_screen.chamber_button(1).text.contains("уже стоит"), "the button says why: %s" % _screen.chamber_button(1).text)
	await _key(KEY_2)
	check_eq(_director.calls.size(), 0, "a key of an unavailable chamber does nothing")
	check(_screen.is_open(), "the screen stays open")
	check(not _screen.get_scrap_button().disabled and not _screen.get_leave_button().disabled, "scrap and leave are still there")
	await _key(KEY_X)
	check_eq(_director.calls, [[&"scrap", -1]] as Array[Array], "the module can be scrapped")
	_finish()
	return true


func test_stays_open_when_the_director_refuses() -> bool:
	_stage()
	_director.accepts = false
	_director.offer(&"heartburst")
	check(not _screen.choose(1), "the director refused the install")
	check(_screen.is_open(), "the screen stays open")
	check_eq(_controller.drum.module_at(1), &"", "nothing was installed")
	_director.accepts = true
	check(_screen.choose(1), "the next try goes through")
	check(not _screen.is_open(), "and closes the screen")
	_finish()
	return true


func test_works_while_the_tree_is_paused() -> bool:
	_stage()
	tree.paused = true
	_director.offer(&"heartburst")
	check(_screen.is_open(), "the screen opens on pause")
	await _key(KEY_2)
	tree.paused = false
	check_eq(_director.calls, [[&"install", 1]] as Array[Array], "and takes a key on pause")
	_finish()
	return true


func test_gamepad_focus_and_confirm() -> bool:
	_stage()
	_director.offer(&"heartburst")
	await frames(2)
	var viewport := _screen.get_viewport()
	# The starting drum: wave in 1, chain in 3, stim in 5. A hasty confirm must
	# throw nothing out: the focus starts on the first empty chamber.
	check(viewport.gui_get_focus_owner() == _screen.chamber_button(1), "chamber 2, the first empty one, has the focus")
	for chamber in 6:
		check_eq(_screen.chamber_button(chamber).focus_mode, Control.FOCUS_ALL, "chamber %d takes the focus" % (chamber + 1))
	check_eq(_screen.get_scrap_button().focus_mode, Control.FOCUS_ALL, "В ЛОМ takes the focus")
	check_eq(_screen.get_leave_button().focus_mode, Control.FOCUS_ALL, "ОСТАВИТЬ takes the focus")
	await _action(&"ui_right")
	check(viewport.gui_get_focus_owner() == _screen.chamber_button(2), "right moves the focus to chamber 3")
	await _action(&"ui_down")
	check(viewport.gui_get_focus_owner() == _screen.chamber_button(5), "down moves it to chamber 6")
	await _action(&"ui_left")
	check(viewport.gui_get_focus_owner() == _screen.chamber_button(4), "left to chamber 5")
	await _action(&"ui_accept")
	check_eq(_director.calls, [[&"install", 4]] as Array[Array], "confirm installs into the focused chamber")
	check(not _screen.is_open(), "and closes the screen")
	# Nothing can be installed: the focus starts on the way out.
	_director.offer(&"wave")
	await frames(2)
	check(viewport.gui_get_focus_owner() == _screen.get_leave_button(), "no chamber to take: the focus is on ОСТАВИТЬ")
	_screen.leave()
	_finish()
	return true


func test_a_full_drum_starts_the_focus_on_the_first_chamber() -> bool:
	_stage()
	# The empty chambers of the starting drum.
	var fill: Dictionary[int, StringName] = {1: &"rage", 3: &"arson", 5: &"ram"}
	for chamber: int in fill:
		_controller.install(chamber, fill[chamber])
	_director.offer(&"heartburst")
	await frames(2)
	check(_screen.get_viewport().gui_get_focus_owner() == _screen.chamber_button(0), "no empty chamber: the first one")
	_screen.leave()
	_finish()
	return true


func test_space_installs_nothing() -> bool:
	_stage()
	_director.offer(&"heartburst")
	await frames(2)
	# Space is the dash and also Godot's ui_accept: pressed by reflex it must not
	# put the module into the focused chamber.
	await _key(KEY_SPACE)
	check_eq(_director.calls.size(), 0, "Space does nothing")
	check(_screen.is_open(), "the screen stays open")
	await _key(KEY_ENTER)
	check_eq(_director.calls, [[&"install", 1]] as Array[Array], "Enter confirms the focused chamber")
	_finish()
	return true


func test_layout_holds_at_every_size() -> bool:
	for ui_size in UI_SIZES:
		var viewport := SubViewport.new()
		viewport.size = ui_size
		add_node(viewport)
		_stage(viewport)
		_director.offer(&"heartburst")
		await frames(3)  # containers sort a frame later
		var screen := Rect2(Vector2.ZERO, Vector2(ui_size))
		for node in _screen.find_children("*", "Control", true, false):
			var control := node as Control
			if control.is_visible_in_tree() and not screen.grow(0.5).encloses(control.get_global_rect()):
				failures.append("install screen off-screen at %s: %s %s" % [ui_size, control.name, control.get_global_rect()])
		var panel := _screen.get_panel().get_global_rect()
		check_near(panel.get_center().x, ui_size.x * 0.5, "the panel is centred at %s" % ui_size, 1.0)
		check(panel.size.y < ui_size.y - 40.0, "the panel fits the height at %s: %s" % [ui_size, panel.size])
		for chamber in 6:
			var button := _screen.chamber_button(chamber).get_global_rect()
			check(panel.grow(0.5).encloses(button), "chamber %d is inside the panel at %s" % [chamber + 1, ui_size])
			for other in range(chamber + 1, 6):
				check(not button.intersects(_screen.chamber_button(other).get_global_rect()),
					"chambers %d and %d do not overlap at %s" % [chamber + 1, other + 1, ui_size])
		_screen.leave()
	_finish()
	return true


func test_run_overlay_owns_the_screen() -> bool:
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	var overlay := RunOverlay.new()
	add_node(overlay)
	check(overlay.install_screen != null, "the overlay has an install screen")
	check(not overlay.install_screen.is_open(), "closed at first")
	check(overlay.install_screen.get_index() > overlay.hud.get_index(), "drawn over the HUD")
	check(overlay.install_screen.get_index() < overlay.end_screen.get_index(), "and under the end screen")
	var controller := DrumController.new()
	add_node(controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	controller.setup(rng)
	var director := RunDirector.new()
	add_node(director)
	overlay.bind(director)
	overlay.bind_drum(controller)
	director.install_offered.emit(&"rage")
	check(overlay.install_screen.is_open(), "the director's offer opens it")
	check(overlay.install_screen.get_text().contains("Ярость"), "for the offered module")
	check(overlay.install_screen.chamber_button(0).text.contains("Импульс Гарина"), "with the drum of the run")
	overlay.install_screen.close()
	_finish()
	return true


# --- the real scene ---------------------------------------------------------------

const MAIN_SCENE := preload("res://main.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const LOOT_SOURCE := &"test_install_screen"

var _resolved: Array[Array] = []


func _on_resolved(module_id: StringName, action: StringName, chamber: int) -> void:
	_resolved.append([module_id, action, chamber])


## The main scene with a module of a dead elite brute lying in the room.
func _scene_with_a_module(run_seed: int) -> Node:
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	Tuning.remove_modifiers(LOOT_SOURCE)
	Tuning.add_modifier(LOOT_SOURCE, &"loot/module_chance", Tuning.Op.SET, 1.0)
	var main_script: GDScript = load("res://main.gd")
	main_script.set(&"pending_seed", run_seed)
	_old_levels()
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await physics_frames(3)
	var elite: Node3D = StubEnemy.new()
	elite.set(&"role", &"brute")
	elite.call(&"make_elite")
	add_node(elite)
	elite.global_position = Vector3(1.0, 0.0, 2.0)
	Events.enemy_died.emit(elite, HitInfo.make(999.0, HitInfo.KIND_MELEE))
	_resolved = []
	Events.module_resolved.connect(_on_resolved)
	return scene


func _finish_scene() -> void:
	if Events.module_resolved.is_connected(_on_resolved):
		Events.module_resolved.disconnect(_on_resolved)
	Tuning.remove_modifiers(LOOT_SOURCE)
	_finish()


func test_pickup_in_the_real_scene_opens_the_screen_and_a_key_installs() -> bool:
	# The drum as it was before the presets (drum/preset -1): a test of it.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	var scene: Node = await _scene_with_a_module(5151)
	var director: RunDirector = scene.get(&"director")
	var drum: DrumController = scene.get(&"drum")
	var overlay: RunOverlay = scene.get(&"overlay")
	var screen := overlay.install_screen
	var pickups := director.get_pickups()
	check_eq(pickups.size(), 1, "the elite dropped a module")
	if pickups.is_empty():
		_finish_scene()
		return true
	var pickup := pickups[0]
	var id := pickup.module_id
	check(not screen.is_open(), "the screen is closed while the module lies")
	check(not overlay.hud.drum_widget.is_install_used(), "no install mark yet")
	pickup.picked.emit(pickup)
	check(tree.paused, "the game stands still")
	check(screen.is_open(), "the install screen is open")
	check_eq(screen.offered(), id, "for the module that was picked up")
	check(screen.get_text().contains(ModuleDb.get_def(id).title), "with its name")
	check(screen.get_text().contains(LIMIT_LINE), "and the limit of the level")
	# Rules 8 (elites): 3 on a level, in rooms 2, 5 and 3; none in room 1.
	check(screen.get_text().contains("Элит впереди на ярусе: 3"), "and the elites still ahead: %s" % screen.get_text())
	check(screen.chamber_button(0).text.contains("Импульс Гарина"), "chamber 1 holds the wave")
	# Chamber 2 is empty in the starting drum.
	await _key(KEY_2)
	check(not screen.is_open(), "key 2 closes the screen")
	check(not tree.paused, "the game goes on")
	check_eq(drum.drum.module_at(1), id, "the module is in chamber 2")
	check_eq(_resolved, [[id, &"install", 1]] as Array[Array], "the director announced the install")
	check(overlay.hud.drum_widget.is_install_used(), "the drum widget shows the install of the level as spent")
	check_eq(overlay.hud.drum_widget.chamber_text(1), DrumWidget.ICONS[id], "and the new module in chamber 2")
	_finish_scene()
	return true


func test_scrap_and_leave_in_the_real_scene() -> bool:
	var scene: Node = await _scene_with_a_module(5152)
	var director: RunDirector = scene.get(&"director")
	var overlay: RunOverlay = scene.get(&"overlay")
	var screen := overlay.install_screen
	var pickups := director.get_pickups()
	check_eq(pickups.size(), 1, "the elite dropped a module")
	if pickups.is_empty():
		_finish_scene()
		return true
	var pickup := pickups[0]
	var id := pickup.module_id
	pickup.picked.emit(pickup)
	check(screen.is_open(), "the screen is open")
	await _action(&"pause")
	check(not screen.is_open(), "Esc closes it")
	check(not tree.paused, "the game goes on, not into the pause menu")
	check_eq(director.get_pickups().size(), 1, "the module still lies in the room")
	check_eq(_resolved.size(), 0, "nothing was decided")
	pickup.picked.emit(pickup)
	check(screen.is_open(), "picked up again: the screen is back")
	await _key(KEY_X)
	check(not screen.is_open(), "X closes it")
	check_eq(_resolved, [[id, &"scrap", -1]] as Array[Array], "the module went to scrap")
	check_eq(director.run.scrap, 1, "one scrap")
	check(not overlay.hud.drum_widget.is_install_used(), "the install of the level is still free")
	_finish_scene()
	return true


func test_screen_closes_when_the_offer_ends_without_it() -> bool:
	var scene: Node = await _scene_with_a_module(5153)
	var director: RunDirector = scene.get(&"director")
	var overlay: RunOverlay = scene.get(&"overlay")
	var pickups := director.get_pickups()
	if pickups.is_empty():
		check(false, "the elite dropped a module")
		_finish_scene()
		return true
	pickups[0].picked.emit(pickups[0])
	check(overlay.install_screen.is_open(), "the screen is open")
	# Somebody answers the director directly (the soak bot does).
	check(director.scrap(), "the director takes the answer")
	check(not overlay.install_screen.is_open(), "the screen closes with the offer")
	_finish_scene()
	return true


func cleanup() -> void:
	Tuning.remove_modifiers(OLD_LEVELS)
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
	Tuning.set_value(&"drum/preset", 1.0)

## These tests are of the two levels of rules §8: `run/structure` 0 (task 6 made
## the tier the default), for this test only (cleanup takes it off).
const OLD_LEVELS := &"old_levels"


func _old_levels() -> void:
	Tuning.add_modifier(OLD_LEVELS, &"run/structure", Tuning.Op.SET, 0.0)
