## The gamepad on the screens (rules 8.11 and 9): A confirms the focused button of
## the install screen, Start leaves it; in a fight A is the dash and presses no
## button the player cannot see. The real main scene, the real input map.
extends TestCase

const SOURCE := &"test_gamepad_ui"
const MAIN_SCENE := preload("res://main.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")

var _dashes: int = 0
var _restarts: int = 0


func _on_dashed() -> void:
	_dashes += 1


func _on_restart(_run_seed: int) -> void:
	_restarts += 1


## A pad button pressed and let go, a frame each.
func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		event.pressure = 1.0 if pressed else 0.0
		Input.parse_input_event(event)
		await frames(1)


## An elite dies next to the player and drops a module (the chance is set to 1).
func _drop(director: RunDirector, player: Node3D) -> ModulePickup:
	var enemy: Node3D = StubEnemy.new()
	enemy.set(&"role", &"brute")
	enemy.call(&"make_elite")
	enemy.position = player.global_position + Vector3(1.0, 0.0, 0.0)
	add_node(enemy)
	Events.enemy_died.emit(enemy, HitInfo.make(999.0, HitInfo.KIND_MELEE))
	enemy.queue_free()
	var pickups := director.get_pickups()
	return pickups[pickups.size() - 1] if not pickups.is_empty() else null


func _focused_chamber(screen: InstallScreen) -> int:
	var focused := screen.get_viewport().gui_get_focus_owner()
	for chamber in 6:
		if screen.chamber_button(chamber) == focused:
			return chamber
	return -1


func test_a_confirms_the_install_screen_and_in_a_fight_is_only_the_dash() -> bool:
	# The drum as it was before the presets (drum/preset -1): a test of it.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"loot/module_chance", Tuning.Op.SET, 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 5150)
	_old_levels()
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await physics_frames(3)
	var director: RunDirector = scene.get(&"director")
	var player: Player = scene.get(&"player")
	var drum: DrumController = scene.get(&"drum")
	var overlay: RunOverlay = scene.get(&"overlay")
	var screen := overlay.install_screen
	_dashes = 0
	_restarts = 0
	Events.player_dashed.connect(_on_dashed)
	director.restart_requested.disconnect(scene.restart)
	director.restart_requested.connect(_on_restart)

	var pickup := _drop(director, player)
	check(pickup != null, "control: the elite dropped a module")
	if pickup == null:
		_end(director)
		return true
	var id := pickup.module_id
	pickup.picked.emit(pickup)
	await frames(2)
	check(screen.is_open() and tree.paused, "control: the install screen is open, the game stands")
	check(_focused_chamber(screen) >= 0, "a chamber has the focus")
	await _pad(JOY_BUTTON_START)
	check(not screen.is_open() and not tree.paused, "Start leaves the screen")
	check_eq(screen.get_viewport().gui_get_focus_owner(), null, "and nothing keeps the focus")

	# In the fight A is the dash: no hidden chamber takes it, no screen opens, no run starts.
	var modules := drum.drum.module_ids()
	await _pad(JOY_BUTTON_A)
	await physics_frames(3)
	check_eq(_dashes, 1, "A in the fight dashes")
	check_eq(drum.drum.module_ids(), modules, "and installs nothing")
	check_eq(director.get_pickups().size(), 1, "the module still lies on the floor")
	check(not screen.is_open() and not tree.paused, "no screen opened")
	check_eq(_restarts, 0, "and no new run was asked for")

	pickup.picked.emit(pickup)
	await frames(2)
	var chosen := _focused_chamber(screen)
	check(screen.is_open() and chosen >= 0, "control: open again, chamber %d has the focus" % (chosen + 1))
	await _pad(JOY_BUTTON_A)
	check(not screen.is_open() and not tree.paused, "A confirms the focused chamber and closes the screen")
	if chosen >= 0:
		check_eq(drum.drum.module_at(chosen), id, "the module went into chamber %d" % (chosen + 1))
	check_eq(screen.get_viewport().gui_get_focus_owner(), null, "after the screen nothing keeps the focus")
	var after := drum.drum.module_ids()
	# The dash has one charge that comes back in 0.6 s.
	await seconds(0.7)
	await _pad(JOY_BUTTON_A)
	await physics_frames(3)
	check_eq(_dashes, 2, "A in the fight dashes again")
	check_eq(drum.drum.module_ids(), after, "and touches the drum no more")
	_end(director)
	return true


func test_the_pause_menu_on_the_gamepad() -> bool:
	var overlay := PauseOverlay.new()
	overlay.quits_game = false
	add_node(overlay)
	var new_runs := [0]
	var quits := [0]
	overlay.new_run_requested.connect(func() -> void: new_runs[0] += 1)
	overlay.quit_confirmed.connect(func() -> void: quits[0] += 1)
	await _pad(JOY_BUTTON_START)
	check(overlay.is_paused(), "Start pauses")
	await _pad(JOY_BUTTON_A)
	check(overlay.is_paused(), "A in the menu does not close it")
	check_eq(new_runs[0], 0, "and throws no run away (Enter on the keyboard does that)")
	await _pad(JOY_BUTTON_B)
	check(not overlay.is_paused() and not tree.paused, "B goes back to the game")
	overlay.set_paused(true)
	overlay.ask_quit()
	await _pad(JOY_BUTTON_B)
	check(overlay.is_paused() and not overlay.is_asking_to_quit(), "B takes the question back to the menu")
	overlay.ask_quit()
	await _pad(JOY_BUTTON_A)
	check_eq(quits[0], 1, "A answers the question: leave")
	overlay.set_paused(false)
	return true


func _end(director: RunDirector) -> void:
	Events.player_dashed.disconnect(_on_dashed)
	if director.restart_requested.is_connected(_on_restart):
		director.restart_requested.disconnect(_on_restart)
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)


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
