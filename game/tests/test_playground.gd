## The grey test room (playground.tscn): the drum works there with its widget, its
## caption and the knobs of the run; one creep, one brute and one support come
## back after they die, and a dead player stands up again.
extends TestCase

const PLAYGROUND := preload("res://playground.tscn")
const HUNT_KEY := &"playground/enemies_hunt"
const KEYS: Array[StringName] = [&"drum_fire", &"drum_click", &"drum_spin", &"punch", &"grab", &"dash"]
const SOURCE := &"test_playground"
## The drum test's preset, set by the test itself: the drum as it was before the
## presets (DrumPresets.LEGACY), where F fires it. The code's default is the loop
## (§8в: F does nothing there, the strong strike fires); the test passed only
## after another one had left a preset of its own on the knob (task 25, the lead).
const DRUM_PRESET := DrumPresets.LEGACY

var _fired: Array[Dictionary] = []


## The room with its enemies standing still: a test does not want to be fought.
func _open() -> Node3D:
	_release_keys()
	_fired = []
	var scene: Node3D = PLAYGROUND.instantiate()
	add_node(scene)
	Tuning.set_value(HUNT_KEY, 0.0)
	return scene


func _close() -> void:
	Tuning.set_value(HUNT_KEY, Tuning.default_of(HUNT_KEY))
	Tuning.set_value(&"drum/cooldown", Tuning.default_of(&"drum/cooldown"))
	Tuning.remove_modifiers(SOURCE)
	_release_keys()


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _release_keys() -> void:
	for action in KEYS:
		Input.action_release(action)


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


func _roles(scene: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for enemy: Enemy in scene.call(&"get_enemies"):
		out.append(String(enemy.role))
	return out


func test_the_drum_works_there_with_its_widget_and_its_knobs() -> bool:
	# Before the room: its drum is built by the preset as the room comes.
	Tuning.add_modifier(SOURCE, &"drum/preset", Tuning.Op.SET, float(DRUM_PRESET))
	var scene := _open()
	await physics_frames(3)
	var drum := scene.get(&"drum") as DrumController
	var overlay := scene.get(&"overlay") as RunOverlay
	check(drum != null and overlay != null, "the playground has a drum and the run's overlay")
	if drum == null or overlay == null:
		_close()
		return true
	check(drum.combat_active, "the drum always has somebody to work on")
	check(drum.is_ready(), "it is ready at the start")
	check(not drum.drum.module_ids().is_empty(), "the starting modules are loaded")
	check(scene.get_node_or_null(^"ModuleEffects") is ModuleEffects, "module effects perform what it fires")
	check(scene.get_node_or_null(^"Glitches") is Glitches, "glitches perform what it fires")
	var widget := overlay.hud.drum_widget
	check(widget.visible and not widget.chamber_text(0).is_empty(), "the widget shows this drum")
	check(not widget.is_dimmed(), "and is not dimmed")
	check_near(overlay.hud.psychosis_bar.shown_total(), drum.psychosis_total(), "the psychosis scale shows its psychosis")
	# The knobs of the run are in the F1 panel, and they work.
	for key: StringName in [
		&"drum/cooldown", &"drum/mode", &"psychosis/bonus_max", &"glitch/shock_damage", &"mod/wave_radius",
		&"fists/damage", &"grab/range", &"throw/damage", &"creep/hp", &"brute/hp", &"support/hp",
		&"feel/punch_stop", &"wave/spawn_telegraph", HUNT_KEY,
	]:
		check(Tuning.has_key(key), "the knob %s is in the F1 panel" % key)
	var hud := scene.get(&"hud") as DebugHud
	hud.set_panel_open(true)
	await frames(2)
	check(hud.get_spin_box(&"drum/cooldown") != null, "the panel has a field for drum/cooldown")
	hud.set_panel_open(false)
	Tuning.set_value(&"drum/cooldown", 4.0)
	Events.drum_fired.connect(_on_fired)
	Input.action_press(&"drum_fire")
	await physics_frames(3)
	Input.action_release(&"drum_fire")
	Events.drum_fired.disconnect(_on_fired)
	check_eq(_fired.size(), 1, "F fires the drum")
	check_near(drum.cooldown_total(), 4.0, "with the cooldown set in the panel")
	check(overlay.hud.shot_caption.is_showing(), "and the shot is written on the screen")
	_close()
	return true


func test_each_role_comes_back_after_it_dies() -> bool:
	var scene := _open()
	var player := scene.get(&"player") as Player
	# Past the spawn marks.
	await seconds(1.0)
	check_eq(_roles(scene), PackedStringArray(["creep", "brute", "support"]), "one enemy of each role")
	for enemy: Enemy in scene.call(&"get_enemies"):
		check(enemy.target == null, "%s stands still while the enemies do not hunt" % enemy.role)
	Tuning.set_value(HUNT_KEY, 1.0)
	await physics_frames(2)
	for enemy: Enemy in scene.call(&"get_enemies"):
		check(enemy.target == player, "%s hunts the player at 1" % enemy.role)
	Tuning.set_value(HUNT_KEY, 0.0)
	await physics_frames(2)
	var creep: Enemy = (scene.call(&"get_enemies") as Array)[0]
	var spawn := creep.global_position
	creep.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	check_eq(_roles(scene), PackedStringArray(["brute", "support"]), "the dead creep is gone")
	await seconds(1.5)
	check_eq(_roles(scene).size(), 2, "and waits a while")
	await seconds(1.0)
	check_eq(_roles(scene), PackedStringArray(["creep", "brute", "support"]), "then it comes back")
	var again: Enemy = (scene.call(&"get_enemies") as Array)[0]
	check(again != creep, "a new creep")
	check(Enemy.flat_distance(again.global_position, spawn) < 1.0, "on its spawn point")
	_close()
	return true


func test_a_dead_player_stands_up_at_the_entrance() -> bool:
	var scene := _open()
	var player := scene.get(&"player") as Player
	var arena := scene.get(&"arena") as Arena
	await physics_frames(3)
	player.teleport(arena.get_player_spawn() + Vector3(3.0, 0.0, -2.0))
	var lethal := HitInfo.make(1000.0, HitInfo.KIND_CONTACT)
	lethal.true_damage = true
	player.health.apply_hit(lethal)
	check(player.health.is_dead() and not player.has_control(), "control: the player is dead")
	await seconds(1.0)
	check(player.health.is_dead(), "he lies for a moment")
	await seconds(1.0)
	check(not player.health.is_dead(), "then stands up")
	check_near(player.health.hp, player.health.max_hp, "with full health")
	check(player.has_control(), "and control")
	check(Enemy.flat_distance(player.global_position, arena.get_player_spawn()) < 0.5, "at the entrance")
	_close()
	return true
