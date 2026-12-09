extends TestCase
## The drum built into the game: the HUD pieces in RunOverlay / GameHud and the
## real main scene (docs/features/drum-brawl/design.md, sections 3.2 and 10).

const MAIN_SCENE := preload("res://main.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const DAMAGE_KEY := &"player/damage_scale"
## UI sizes the layout must hold at (1600 x 900 base, stretch canvas_items + expand).
const UI_SIZES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(2133, 900), Vector2i(1600, 1200)]
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0,
	&"drum/mode": 0.0,
	&"drum/peek": 0.0,
	&"drum/enabled": 1.0,
	&"drum/start_modules": 3.0,
	&"drum/misfire_per_strong": 0.1,
	&"psychosis/start_accumulated": 0.0,
}

var _fired: Array[Dictionary] = []
var _denied: int = 0


## Rules §8д.21 (task 13): the bonus of psychosis is 0 by default with the loop;
## these tests are about the bonus (0.5, the old presets) - pinned.
func pinned() -> Dictionary:
	# §8яа (task 22): about the old model of psychosis (the base of the modules).
	# Task 32 (T1): its numbers are of a hero of 100 (the code's 120 now).
	return {&"psychosis/bonus_max": 0.5}.merged(OLD_PSYCHOSIS).merged(OLD_HERO)


func _reset_knobs() -> void:
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])


func _listen() -> void:
	_fired = []
	_denied = 0
	Events.drum_fired.connect(_on_fired)
	Events.drum_denied.connect(_on_denied)


func _finish() -> void:
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
		Events.drum_denied.disconnect(_on_denied)
	_reset_knobs()


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


func _on_denied() -> void:
	_denied += 1


func _main(run_seed: int) -> Node:
	# The drum as it was before the presets (drum/preset -1): these are its tests.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	_reset_knobs()
	var main_script: GDScript = load("res://main.gd")
	main_script.set(&"pending_seed", run_seed)
	_old_levels()
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	return scene


func _press(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(3)
	Input.action_release(action)
	await physics_frames(1)


func _started_controller() -> DrumController:
	# The drum as it was before the presets (rules §3а: drum/preset -1): these are its tests.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	var controller := DrumController.new()
	add_node(controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	controller.setup(rng)
	controller.combat_active = true
	return controller


## Every visible control must be inside the screen; returns what is not.
func _off_screen(root: Node, screen: Rect2) -> PackedStringArray:
	var bad := PackedStringArray()
	for node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if control.is_visible_in_tree() and not screen.grow(0.5).encloses(control.get_global_rect()):
			bad.append("%s %s" % [root.get_path_to(control), control.get_global_rect()])
	return bad


func test_hud_shows_the_drum_only_when_it_is_bound() -> bool:
	_legacy_set()
	_reset_knobs()
	var overlay := RunOverlay.new()
	add_node(overlay)
	var hud := overlay.hud
	check(hud.drum_widget != null and hud.psychosis_bar != null, "the HUD has the drum and the psychosis scale")
	check(hud.shot_caption != null and hud.blind_overlay != null, "the caption and the dark")
	check(not hud.drum_widget.visible, "no drum is drawn before a controller is bound")
	check(not hud.psychosis_bar.visible, "nor the scale")
	var controller := _started_controller()
	overlay.bind_drum(controller)
	check(hud.drum_widget.visible, "bound: the drum is shown")
	check(hud.psychosis_bar.visible, "and the scale")
	check_eq(hud.drum_widget.chamber_text(0), "УВ", "with the starting modules")
	check_near(hud.psychosis_bar.shown_total(), 9.0, "and the starting psychosis")
	hud.set_install_used(true)
	check(hud.drum_widget.is_install_used(), "the install mark reaches the widget")
	_finish()
	return true


func test_hud_layout_with_the_drum_at_every_size() -> bool:
	_legacy_set()
	_reset_knobs()
	var controller := _started_controller()
	for ui_size in UI_SIZES:
		var viewport := SubViewport.new()
		viewport.size = ui_size
		add_node(viewport)
		var overlay := RunOverlay.new()
		viewport.add_child(overlay)
		overlay.bind_drum(controller)
		var hud := overlay.hud
		var screen := Rect2(Vector2.ZERO, Vector2(ui_size))
		hud.set_health(100.0, 100.0)
		hud.set_dash_charges(1, 1)
		hud.set_casing(2)
		hud.set_room(1, 3, 6)
		hud.set_wave(0, 2)
		hud.set_install_used(true)
		hud.set_controls_hint_visible(true)
		Events.caption_requested.emit("Разрядник", &"module")
		Events.blind_requested.emit(1.0)
		await frames(3)  # containers sort a frame later
		for line in _off_screen(hud, screen):
			failures.append("HUD off-screen at %s: %s" % [ui_size, line])
		# Rules §8як.8 (task 27, hud_B4): one panel bottom left - the drum in the
		# dial's middle, the psychosis arc over the same square, the plate under it.
		var drum := hud.drum_widget.get_global_rect()
		var bar := hud.psychosis_bar.get_global_rect()
		var dial := (hud.get_node(^"Resources/Dial") as Control).get_global_rect()
		var plate := (hud.get_node(^"Resources/Plate") as Control).get_global_rect()
		var resources := (hud.get_node(^"Resources") as Control).get_global_rect()
		var hint := (hud.get_node(^"ControlsHint") as Control).get_global_rect()
		var room_line := (hud.get_node(^"RoomLine") as Control).get_global_rect()
		check(dial.position.x < 60.0 and plate.end.y > ui_size.y - 60.0, "§8як.8 the panel hugs the bottom-left corner at %s" % ui_size)
		check(drum.get_center().distance_to(dial.get_center()) < 1.0, "§8як.8 the drum in the dial's middle at %s" % ui_size)
		check(bar.position.distance_to(dial.position) < 1.0 and bar.size.distance_to(dial.size) < 1.0, "§8як.8 the psychosis arc over the dial's square at %s" % ui_size)
		check(plate.position.y >= dial.end.y - 12.0 and plate.position.y < dial.end.y, "§8як.8 the plate over the dial's foot (the mock-up's 11 px) at %s" % ui_size)
		check(drum.size.x >= 160.0 and drum.size.y >= 160.0, "the drum keeps its size at %s: %s" % [ui_size, drum.size])
		check(dial.size.x >= 240.0, "the dial big enough at %s: %s" % [ui_size, dial.size])
		for other: Rect2 in [hint, room_line]:
			check(not resources.intersects(other), "the panel covers nothing at %s: %s" % [ui_size, other])
			check(not drum.intersects(other), "the drum covers nothing at %s: %s" % [ui_size, other])
		# The dark covers the whole screen and the caption is drawn over it.
		check(hud.blind_overlay.visible, "the dark is on at %s" % ui_size)
		check(hud.blind_overlay.get_global_rect().grow(0.5).encloses(screen), "and covers the screen at %s" % ui_size)
		check(hud.shot_caption.is_showing(), "the caption is shown at %s" % ui_size)
		check(hud.shot_caption.get_index() > hud.blind_overlay.get_index(), "over the dark at %s" % ui_size)
		check(hud.blind_overlay.get_index() > hud.get_node(^"Resources").get_index(), "the dark is over the health bar at %s" % ui_size)
		check(hud.blind_overlay.get_index() > hud.get_node(^"Drum").get_index(), "and over the drum at %s" % ui_size)
		check_near(hud.shot_caption.get_label().get_global_rect().get_center().x, ui_size.x * 0.5,
			"the caption is centred at %s" % ui_size, 1.0)
		hud.blind_overlay.advance(2.0)
		hud.shot_caption.advance(2.0)
	_finish()
	return true


func test_hud_never_blocks_the_mouse_with_the_drum() -> bool:
	_legacy_set()
	_reset_knobs()
	var overlay := RunOverlay.new()
	add_node(overlay)
	overlay.bind_drum(_started_controller())
	overlay.hud.set_casing(2)
	Events.blind_requested.emit(1.0)
	Events.caption_requested.emit("СБОЙ", &"glitch")
	for node in overlay.hud.find_children("*", "Control", true, false):
		check_eq((node as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores the mouse" % node.name)
	_finish()
	return true


func test_casing_marks_follow_the_player() -> bool:
	_legacy_set()
	_reset_knobs()
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var overlay := RunOverlay.new()
	add_node(overlay)
	overlay.bind_player(player)
	var marks := overlay.hud.get_node(^"Resources").find_child("Casing", true, false) as Control
	check(marks != null, "the casing marks stand in the health block")
	check_eq(overlay.hud.get_casing(), 0, "no marks without the casing")
	player.set_casing(2)
	check_eq(overlay.hud.get_casing(), 2, "two charges, two marks")
	check_eq(marks.get_child_count(), 2, "drawn as two marks")
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	check_eq(overlay.hud.get_casing(), 1, "an absorbed hit takes one away")
	check_eq(overlay.hud.get_health_text(), "100 / 100", "and no health")
	# An absorbed hit gives the i-frames of a hit (rules §4): the next one comes after them.
	await seconds(0.65)
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	check_eq(overlay.hud.get_casing(), 0, "the last charge is spent")
	await frames(2)
	check_eq(marks.get_child_count(), 0, "no marks left")
	var bar := overlay.hud.get_health_bar().get_global_rect()
	check(marks.get_global_rect().position.x >= bar.end.x, "the marks stand to the right of the health bar")
	_finish()
	return true


func test_main_scene_has_a_working_drum() -> bool:
	# The drum as it was before the presets (drum/preset -1): a test of it.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	_legacy_set()
	var scene := _main(4242)
	await physics_frames(3)
	var drum: DrumController = scene.get(&"drum")
	var effects: ModuleEffects = scene.get(&"effects")
	var glitches: Glitches = scene.get(&"glitches")
	var overlay: RunOverlay = scene.get(&"overlay")
	var waves: WaveDirector = scene.get(&"waves")
	check(drum != null and effects != null and glitches != null, "main has the drum, the effects and the glitches")
	var starters: Array[StringName] = [&"wave", &"chain", &"stim"]
	check_eq(drum.drum.module_ids(), starters, "the run starts with the starting drum")
	check_near(drum.psychosis_total(), 9.0, "and psychosis 9")
	check(drum.is_ready(), "the drum is ready")
	check(not drum.drum.glitch_loaded, "the black chamber is empty")
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.045, "the psychosis bonus is on the player's damage")
	check(overlay.hud.drum_widget.visible, "the drum is on the HUD")
	check_eq(overlay.hud.drum_widget.chamber_text(0), "УВ", "with the wave in chamber 1")
	check_eq(overlay.hud.drum_widget.misfire_text(), "осечка 57 % · сбой 0 %", "and the chances of the next shot")
	check(overlay.hud.psychosis_bar.visible, "the psychosis scale is on the HUD")
	check_eq(overlay.hud.psychosis_bar.get_bonus_label().text, "урон и защита +4.5 %", "with the bonus")
	check_eq(waves.alive_count(), 3, "three enemies in the room")
	check(drum.combat_active, "so the drum is live, spawn marks or not")
	check(not overlay.hud.drum_widget.is_dimmed(), "and the widget is lit")
	scene.queue_free()
	await frames(2)
	check(not Tuning.has_modifiers(DAMAGE_KEY), "leaving the scene takes the psychosis bonus off")
	_finish()
	return true


func test_f_fires_with_enemies_and_not_without() -> bool:
	_legacy_set()
	var scene := _main(4243)
	await physics_frames(3)
	var drum: DrumController = scene.get(&"drum")
	var waves: WaveDirector = scene.get(&"waves")
	var overlay: RunOverlay = scene.get(&"overlay")
	_listen()
	check(waves.alive_count() > 0, "enemies are in the room")
	await _press(&"drum_fire")
	check_eq(_fired.size(), 1, "F with live enemies: the drum fires")
	check(not drum.is_ready(), "and goes on cooldown")
	check(overlay.hud.shot_caption.is_showing(), "the caption is on screen")
	check(overlay.hud.drum_widget.ring_fill() < 0.1, "the cooldown ring starts over")
	await _press(&"drum_fire")
	check_eq(_fired.size(), 1, "F during the cooldown: nothing")
	check_eq(_denied, 1, "but a denied signal")

	# The room is emptied: no enemies, the fight state stays.
	waves.stop()
	await physics_frames(2)
	check_eq(waves.alive_count(), 0, "no enemies left")
	check(not drum.combat_active, "the drum is switched off")
	check(overlay.hud.drum_widget.is_dimmed(), "and the widget is dimmed")
	var left := drum.cooldown_left()
	await physics_frames(30)
	check_near(drum.cooldown_left(), left, "the cooldown stands without enemies")
	drum.advance(60.0)
	check_near(drum.cooldown_left(), left, "however long it takes")
	_fired.clear()
	await _press(&"drum_fire")
	check_eq(_fired.size(), 0, "F without enemies: the drum does not fire")
	_finish()
	return true


func test_f_is_not_read_from_a_dead_or_stunned_player() -> bool:
	_legacy_set()
	var scene := _main(4244)
	await physics_frames(3)
	var drum: DrumController = scene.get(&"drum")
	var player: Player = scene.get(&"player")
	_listen()
	check(drum.input_enabled, "the keys are read in a fight")
	player.stun(0.5)
	await _press(&"drum_fire")
	check_eq(_fired.size(), 0, "a stunned player does not fire")
	check_eq(_denied, 0, "and the key is not even heard")
	await physics_frames(40)
	check(drum.input_enabled, "the keys come back with control")
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(500.0, HitInfo.KIND_AREA))
	await physics_frames(2)
	check(not drum.input_enabled, "a dead player's keys are not read")
	await _press(&"drum_fire")
	check_eq(_fired.size(), 0, "a dead player does not fire")
	_finish()
	return true


func test_a_glitch_in_the_main_scene_darkens_the_screen() -> bool:
	_legacy_set()
	var scene := _main(4245)
	Tuning.set_value(&"drum/mode", 1.0)
	await physics_frames(3)
	var drum: DrumController = scene.get(&"drum")
	var overlay: RunOverlay = scene.get(&"overlay")
	var player: Player = scene.get(&"player")
	drum.advance(40.0)
	check(drum.drum.glitch_loaded, "a glitch is loaded after 40 s of fight")
	check(overlay.hud.drum_widget.is_black_pulsing(), "the black chamber pulses")
	drum.drum.hammer = 6
	check(drum.fire(), "the black chamber fires")
	check(overlay.hud.blind_overlay.visible, "psychosis 9: the screen goes dark")
	check_eq(overlay.hud.shot_caption.shown_text(), "СБОЙ · слепота", "the caption says it is a glitch and what it does")
	check_near(overlay.hud.psychosis_bar.shown_total(), 21.0, "the scale shows +12")
	check_near(player.health.hp, 100.0, "blindness does not hurt")
	_finish()
	return true


var _wave_hits: Array[float] = []


func _on_wave_hit(_enemy: Node3D, hit: HitInfo) -> void:
	if hit.tag == &"wave":
		_wave_hits.append(hit.amount)


func test_a_module_in_the_main_scene_hits_the_enemies() -> bool:
	_legacy_set()
	var scene := _main(4246)
	Tuning.set_value(&"drum/mode", 1.0)
	var waves: WaveDirector = scene.get(&"waves")
	var drum: DrumController = scene.get(&"drum")
	var player: Player = scene.get(&"player")
	# Past the spawn marks (0.7 s).
	await physics_frames(50)
	var enemies := waves.get_enemies()
	check(enemies.size() > 0, "enemies are in the room")
	if enemies.is_empty():
		_finish()
		return true
	var victim := enemies[0] as Enemy
	check(victim.is_active(), "past its spawn mark")
	# Stand 3 m from one of them and fire chamber 1: the wave.
	player.teleport(victim.global_position + Vector3(3.0, 0.0, 0.0))
	var before := victim.health.hp
	_wave_hits = []
	Events.enemy_hit.connect(_on_wave_hit)
	check(drum.fire(), "the revolver fires the wave")
	Events.enemy_hit.disconnect(_on_wave_hit)
	check(not _wave_hits.is_empty(), "the wave hit the creep")
	if not _wave_hits.is_empty():
		check_near(_wave_hits[0], 30.0 * 1.045, "for 30 with the bonus of psychosis 9", 0.01)
	# The numbers of the author: the starting drum lays a creep down.
	check_near(before, 30.0, "a creep at full health")
	check(victim.health.is_dead(), "one wave kills it")
	_finish()
	return true


func test_controls_hint_follows_the_drum() -> bool:
	_legacy_set()
	_reset_knobs()
	var overlay := RunOverlay.new()
	add_node(overlay)
	var hud := overlay.hud
	var text := hud.get_controls_text()
	for key: String in ["WASD", "ЛКМ", "ПКМ", "пробел", "Esc"]:
		check(text.contains(key), "without a drum the hint names `%s`" % key)
	for key: String in ["F —", "E —", "Q —", "R —"]:
		check(not text.contains(key), "without a drum the hint has no `%s`" % key)
	var controller := _started_controller()
	overlay.bind_drum(controller)
	text = hud.get_controls_text()
	for key: String in ["ЛКМ", "ПКМ", "пробел", "F —", "E —", "Esc"]:
		check(text.contains(key), "roulette: the hint names `%s`" % key)
	check(not text.contains("Q —") and not text.contains("R —"), "roulette: Q and R are not offered")
	Tuning.set_value(&"drum/mode", 1.0)
	text = hud.get_controls_text()
	check(text.contains("Q —") and text.contains("R —"), "the revolver: Q and R are in the hint")
	check(text.contains("F —") and text.contains("E —"), "with F and E")
	check_eq(text.split("\n").size(), 2, "two lines")
	Tuning.set_value(&"drum/enabled", 0.0)
	text = hud.get_controls_text()
	for key: String in ["F —", "E —", "Q —", "R —"]:
		check(not text.contains(key), "the drum switched off: no `%s`" % key)
	check(text.contains("ПКМ") and text.contains("Esc"), "the fight keys stay")
	_finish()
	return true


func test_install_mark_comes_from_the_director() -> bool:
	_legacy_set()
	_reset_knobs()
	var overlay := RunOverlay.new()
	add_node(overlay)
	var director := RunDirector.new()
	add_node(director)
	overlay.bind(director)
	overlay.bind_drum(_started_controller())
	var widget := overlay.hud.drum_widget
	check(not widget.is_install_used(), "no mark at the start")
	director.run = RunState.start(1)
	director.run.install_used = true
	Events.module_resolved.emit(&"rage", &"install", 1)
	check(widget.is_install_used(), "an install on the level puts the mark on the drum")
	check(widget.get_install_mark().visible, "and it is drawn")
	# The second level: the install is free again.
	director.run.install_used = false
	director.room_started.emit({"level": 2, "room": 1, "rooms": 6, "fight": true, "kind": &"fight", "waves": 2})
	check(not widget.is_install_used(), "a new level takes the mark off")
	check_eq(overlay.hud.get_room_text(), "Ярус 2 · комната 1/6", "and the room line follows the director")
	_finish()
	return true


func test_room_line_of_a_rest_room() -> bool:
	_legacy_set()
	_reset_knobs()
	var overlay := RunOverlay.new()
	add_node(overlay)
	var director := RunDirector.new()
	add_node(director)
	overlay.bind(director)
	director.room_started.emit({"level": 1, "room": 3, "rooms": 6, "fight": true, "kind": &"fight", "waves": 2})
	Events.wave_started.emit(1, 2)
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 3/6 · волна 2/2", "a fight: level, room and wave")
	director.room_started.emit({"level": 1, "room": 4, "rooms": 6, "fight": false, "kind": &"rest", "waves": 0})
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/6 · отдых", "a rest room says so instead of a wave")
	director.room_started.emit({"level": 1, "room": 5, "rooms": 6, "fight": true, "kind": &"fight", "waves": 2})
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 5/6", "the next fight is a fight again")
	_finish()
	return true


## The wave set is 3 by default since task 4; the tests here were written for
## set 1 (the default of D-038) and pin it for themselves. A test that sets
## another set adds its own SET later: the last SET wins.
const LEGACY_SET := &"legacy_waves_set"


func _legacy_set() -> void:
	Tuning.add_modifier(LEGACY_SET, &"level/waves_set", Tuning.Op.SET, 1.0)


func cleanup() -> void:
	Tuning.remove_modifiers(OLD_LEVELS)
	Tuning.remove_modifiers(LEGACY_SET)
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
	Tuning.set_value(&"drum/preset", 1.0)

## These tests are of the two levels of rules §8: `run/structure` 0 (task 6 made
## the tier the default), for this test only (cleanup takes it off).
const OLD_LEVELS := &"old_levels"


func _old_levels() -> void:
	Tuning.add_modifier(OLD_LEVELS, &"run/structure", Tuning.Op.SET, 0.0)
