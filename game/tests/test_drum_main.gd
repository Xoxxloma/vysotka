extends TestCase
## The drum built into the game: the HUD pieces in RunOverlay / GameHud and the
## real main scene (docs/features/drum-brawl/design.md, sections 3.2 and 10), the
## game's drum (the loop with the rewards' drum: the wave in chamber 1).

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const DAMAGE_KEY := &"player/damage_scale"
## UI sizes the layout must hold at (1600 x 900 base, stretch canvas_items + expand).
const UI_SIZES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(2133, 900), Vector2i(1600, 1200)]
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0,
	&"drum/enabled": 1.0,
	&"psychosis/start_accumulated": 0.0,
}

var _fired: Array[ShotResult] = []
var _denied: int = 0


## The casing's numbers are of a hero of 100 health, not the default.
## KNOBS pinned too: put back after each test (drum/cooldown is no default of theirs).
func pinned() -> Dictionary:
	return OLD_HERO.merged(KNOBS)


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


func _on_fired(result: ShotResult) -> void:
	_fired.append(result)


func _on_denied() -> void:
	_denied += 1


func _main(run_seed: int) -> Node:
	_reset_knobs()
	var main_script: GDScript = load("res://main.gd")
	main_script.set(&"pending_seed", run_seed)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	return scene


## The tier's first room of `scene`: its first wave in (the tier's waves come after the
## room's start, not with it), the drum live - true when it came in `frames_max` frames.
func _first_wave(scene: Node, frames_max: int = 600) -> bool:
	await RunSteps.out_of_basement(scene.get(&"director") as RunDirector)
	var waves: WaveDirector = scene.get(&"waves")
	for i in frames_max:
		if waves.alive_count() > 0:
			return true
		await physics_frames(1)
	return false


func _press(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(3)
	Input.action_release(action)
	await physics_frames(1)


func _started_controller() -> DrumController:
	var controller := DrumController.new()
	add_node(controller)
	LoopDrum.start(controller, 1)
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
	_reset_knobs()
	var overlay := RunOverlay.new()
	add_node(overlay)
	var hud := overlay.hud
	check(hud.drum_widget != null and hud.psychosis_bar != null, "the HUD has the drum and the psychosis scale")
	check(hud.shot_caption != null, "the caption (§8яу.1: no blindness's dark)")
	check(not hud.drum_widget.visible, "no drum is drawn before a controller is bound")
	check(not hud.psychosis_bar.visible, "nor the scale")
	var controller := _started_controller()
	overlay.bind_drum(controller)
	check(hud.drum_widget.visible, "bound: the drum is shown")
	check(hud.psychosis_bar.visible, "and the scale")
	check_eq(hud.drum_widget.own.module(), &"wave", "§8як.8 the run's chamber, the wave, in its round")
	check_near(hud.psychosis_bar.shown_total(), controller.psychosis_total(), "and the starting psychosis")
	_finish()
	return true


func test_hud_layout_with_the_drum_at_every_size() -> bool:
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
		hud.set_controls_hint_visible(true)
		Events.caption_requested.emit("Разрядник", &"module")
		await frames(3)  # containers sort a frame later
		for line in _off_screen(hud, screen):
			failures.append("HUD off-screen at %s: %s" % [ui_size, line])
		# Rules §8як.8: one panel bottom left - the drum in the
		# dial's middle, the psychosis arc over the same square, the plate under it.
		var drum := hud.drum_widget.get_global_rect()
		var bar := hud.psychosis_bar.get_global_rect()
		var dial := (hud.get_node(^"Drum/DialDrum") as Control).get_global_rect()
		var case := (hud.get_node(^"Case") as Control).get_global_rect()
		var plate := (hud.get_node(^"Case/Plate") as Control).get_global_rect()
		var chamber := hud.drum_widget.own.get_global_rect()
		var resources := (hud.get_node(^"Resources") as Control).get_global_rect()
		var hint := (hud.get_node(^"ControlsHint") as Control).get_global_rect()
		var room_line := (hud.get_node(^"RoomLine") as Control).get_global_rect()
		check(dial.position.x < 60.0 and plate.end.y > ui_size.y - 60.0, "§8як.8 the panel hugs the bottom-left corner at %s" % ui_size)
		check(drum.get_center().distance_to(dial.get_center()) < 1.0, "§8як.8 the drum in the dial's middle at %s" % ui_size)
		check(bar.position.distance_to(dial.position) < 1.0 and bar.size.distance_to(dial.size) < 1.0, "§8як.8 the psychosis arc over the dial's square at %s" % ui_size)
		check(plate.position.y >= dial.end.y - 12.0 and plate.position.y < dial.end.y, "§8як.8 the plate over the dial's foot (the mock-up's 11 px) at %s" % ui_size)
		check(drum.size.x >= 160.0 and drum.size.y >= 160.0, "the drum keeps its size at %s: %s" % [ui_size, drum.size])
		check(dial.size.x >= 240.0, "the dial big enough at %s: %s" % [ui_size, dial.size])
		for part: Rect2 in [dial, plate, chamber]:
			check(case.grow(0.5).encloses(part), "§8як.8 all in one case at %s: %s in %s" % [ui_size, part, case])
		check(not chamber.intersects(plate) and not chamber.intersects(drum), "§8як.8 the run's chamber apart from the drum and the numbers at %s" % ui_size)
		for other: Rect2 in [hint, room_line]:
			check(not resources.intersects(other), "the panel covers nothing at %s: %s" % [ui_size, other])
			check(not drum.intersects(other), "the drum covers nothing at %s: %s" % [ui_size, other])
		# The caption is drawn over the HUD.
		check(hud.shot_caption.is_showing(), "the caption is shown at %s" % ui_size)
		check(hud.shot_caption.get_index() > hud.get_node(^"Resources").get_index(), "over the health bar at %s" % ui_size)
		check_near((hud.shot_caption.get_node(^"Line") as Label).get_global_rect().get_center().x, ui_size.x * 0.5,
			"the caption is centred at %s" % ui_size, 1.0)
		hud.shot_caption.advance(2.0)
	_finish()
	return true


func test_hud_never_blocks_the_mouse_with_the_drum() -> bool:
	_reset_knobs()
	var overlay := RunOverlay.new()
	add_node(overlay)
	overlay.bind_drum(_started_controller())
	overlay.hud.set_casing(2)
	Events.caption_requested.emit("СБОЙ", &"glitch")
	for node in overlay.hud.find_children("*", "Control", true, false):
		check_eq((node as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores the mouse" % node.name)
	_finish()
	return true


func test_casing_marks_follow_the_player() -> bool:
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
	var scene := _main(4242)
	await physics_frames(3)
	check(await _first_wave(scene), "control: the first wave came")
	var drum: DrumController = scene.get(&"drum")
	var effects: ModuleEffects = scene.get(&"effects")
	var overlay: RunOverlay = scene.get(&"overlay")
	var waves: WaveDirector = scene.get(&"waves")
	check(drum != null and effects != null, "main has the drum and the effects")
	check(scene.get(&"glitches") == null, "§8яу.1 and no glitches")
	check(LoopDrum.is_game_drum(drum), "control: the game's drum")
	check_eq(drum.drum.module_ids(), [&"wave"] as Array[StringName], "§8б.2 the run starts with the wave in the drum")
	check(drum.is_ready(), "the drum is ready")
	check(overlay.hud.drum_widget.visible, "the drum is on the HUD")
	check_eq(overlay.hud.drum_widget.own.module(), &"wave", "§8як.8 with the wave in its round")
	check(overlay.hud.psychosis_bar.visible, "the psychosis scale is on the HUD")
	check(waves.alive_count() > 0, "enemies in the room")
	check(drum.combat_active, "so the drum is live, spawn marks or not")
	check(not overlay.hud.drum_widget.is_dimmed(), "and the widget is lit")
	_finish()
	return true


func test_f_fires_with_enemies_and_not_without() -> bool:
	var scene := _main(4243)
	await physics_frames(3)
	check(await _first_wave(scene), "control: the first wave came")
	var drum: DrumController = scene.get(&"drum")
	var waves: WaveDirector = scene.get(&"waves")
	var overlay: RunOverlay = scene.get(&"overlay")
	_listen()
	check(waves.alive_count() > 0, "enemies are in the room")
	await _press(&"drum_fire")
	check_eq(_fired.size(), 1, "F with live enemies: the drum fires")
	check(not drum.is_ready(), "and goes on cooldown")
	check(overlay.hud.shot_caption.is_showing(), "the caption is on screen")
	check(overlay.hud.drum_widget.own.shot_fill(0) < 0.1, "§8як.8 the shot's cartridge is empty")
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
	var scene := _main(4244)
	await physics_frames(3)
	check(await _first_wave(scene), "control: the first wave came")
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


var _wave_hits: Array[float] = []


func _on_wave_hit(_enemy: Node3D, hit: HitInfo) -> void:
	if hit.tag == &"wave":
		_wave_hits.append(hit.amount)


func test_a_module_in_the_main_scene_hits_the_enemies() -> bool:
	var scene := _main(4246)
	var waves: WaveDirector = scene.get(&"waves")
	var drum: DrumController = scene.get(&"drum")
	var player: Player = scene.get(&"player")
	check(await _first_wave(scene), "control: the first wave came")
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
	check(drum.fire(), "F fires the wave")
	Events.enemy_hit.disconnect(_on_wave_hit)
	check(not _wave_hits.is_empty(), "the wave hit the creep")
	if not _wave_hits.is_empty():
		check_near(_wave_hits[0], 23.0, "catalog «Импульс Гарина» ур. 1: 23 (§8в.12: no bonus of psychosis in the loop)", 0.01)
	check_near(before - victim.health.hp, 23.0 if not _wave_hits.is_empty() else 0.0, "the creep took it", 0.01)
	_finish()
	return true


func test_controls_hint_follows_the_drum() -> bool:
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
		check(text.contains(key), "the loop: the hint names `%s`" % key)
	check(not text.contains("R —"), "§8в.6 the loop: no R")
	check(not text.contains("Q —"), "§8яу.52 the wheel: Q says nothing")
	check_eq(text.split("\n").size(), 2, "two lines")
	Tuning.set_value(&"drum/enabled", 0.0)
	text = hud.get_controls_text()
	for key: String in ["F —", "E —", "Q —", "R —"]:
		check(not text.contains(key), "the drum switched off: no `%s`" % key)
	check(text.contains("ПКМ") and text.contains("Esc"), "the fight keys stay")
	_finish()
	return true


func test_room_line_of_a_rest_room() -> bool:
	_reset_knobs()
	var overlay := RunOverlay.new()
	add_node(overlay)
	var director := RunDirector.new()
	add_node(director)
	overlay.bind_director(director)
	director.room_started.emit(Contracts.room({"level": 1, "room": 3, "rooms": 6, "fight": true, "kind": &"fight", "waves": 2}))
	Events.wave_started.emit(1, 2)
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 3/6 · волна 2/2", "a fight: level, room and wave")
	director.room_started.emit(Contracts.room({"level": 1, "room": 4, "rooms": 6, "fight": false, "kind": &"rest", "waves": 0}))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/6 · отдых", "a rest room says so instead of a wave")
	director.room_started.emit(Contracts.room({"level": 1, "room": 5, "rooms": 6, "fight": true, "kind": &"fight", "waves": 2}))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 5/6", "the next fight is a fight again")
	_finish()
	return true
