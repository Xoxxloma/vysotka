## The drum presets of the autonomous run 1 (rules §3а), slice (а): the model of
## a drum of 3 or 7 chambers, steps 1 and 2 (wave, lunge, stun in order; Q a step
## with no cooldown and a hold of the hero), a preset change starts a new run,
## the F1 buttons, and the three modules with the numbers of the presets.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const DT := 1.0 / 60.0

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _fired: Array[Dictionary] = []
var _locks: Array[float] = []


func cleanup() -> void:
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
	Tuning.remove_modifiers(&"test_drum_presets")
	super.cleanup()
	Tuning.set_value(&"drum/preset", 1.0)
	Tuning.set_value(&"drum/enabled", 1.0)


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


## The hero at the origin aiming at -Z, a drum of `preset` started and in a fight,
## its effects. No psychosis bonus on damage below step 3.
func _stage(preset: int, with_effects: bool = true) -> void:
	# The knobs of §3а at their defaults, whatever a test before left.
	for key: StringName in [&"drum/cooldown", &"drum/spin_cooldown", &"drum/skip_lock", &"drum/cursed_always", &"drum/empty_mode", &"drum/misfire_per_strong", &"drum/mode", &"drum/peek"]:
		Tuning.set_value(key, DrumController.TUNING[key] if DrumController.TUNING.has(key) else Drum.DEFAULTS[key])
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(preset))
	# Q-15: the run's preset puts its numbers on the knobs as if it were chosen now.
	DrumController.numbers_of = -99
	# The numbers of the modules as the rules write them: no psychosis bonus on damage.
	Tuning.add_modifier(&"test_drum_presets", &"psychosis/bonus_max", Tuning.Op.SET, 0.0)
	# The drums of §3а as they are: not the rewards' drum of task 8 (§8б, the lead).
	Tuning.add_modifier(&"test_drum_presets", &"run/rewards", Tuning.Op.SET, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_controller = DrumController.new()
	add_node(_controller)
	if with_effects:
		_effects = ModuleEffects.new()
		add_node(_effects)
		_effects.setup(_controller, _player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	_fired = []
	_locks = []
	_controller.skip_locked.connect(func(seconds: float) -> void: _locks.append(seconds))
	if not Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.connect(_on_fired)


func _ready_now() -> void:
	if not _controller.is_ready():
		_controller.advance(_controller.cooldown_left() + 0.001)


func _enemy(scene: PackedScene, at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	wall.add_child(shape)
	add_node(wall)
	wall.global_position = at
	return wall


# --- the model ------------------------------------------------------------------


func test_the_table_of_presets() -> bool:
	check_eq(DrumPresets.chambers(DrumPresets.STEP_1), [&"wave", &"lunge", &"stun"] as Array[StringName], "step 1: wave, lunge, stun")
	check_eq(DrumPresets.chambers(DrumPresets.STEP_2), DrumPresets.chambers(DrumPresets.STEP_1), "step 2 the same")
	check_eq(DrumPresets.chambers(DrumPresets.STEP_3).size(), 7, "step 3: seven")
	check_eq(DrumPresets.chambers(DrumPresets.STEP_3)[6], DrumPresets.CURSED, "the seventh cursed")
	check_eq(DrumPresets.chambers(DrumPresets.CONCEPT), [&"wave", &"lunge", DrumPresets.EMPTY, &"stun", DrumPresets.EMPTY, &"heartburst", DrumPresets.CURSED] as Array[StringName], "the concept")
	check(DrumPresets.chambers(DrumPresets.NONE).is_empty() and DrumPresets.chambers(DrumPresets.LEGACY).is_empty(), "none and the old drum lay no chambers")
	check_eq([DrumPresets.q_mode(1), DrumPresets.q_mode(2), DrumPresets.q_mode(3), DrumPresets.q_mode(4), DrumPresets.q_mode(5), DrumPresets.q_mode(6)],
		[DrumPresets.Q_NONE, DrumPresets.Q_STEP, DrumPresets.Q_STEP, DrumPresets.Q_DRY_CLICK, DrumPresets.Q_NONE, DrumPresets.Q_NONE], "what Q does in each")
	for preset in range(0, 7):
		check_eq(DrumPresets.can_spin(preset), preset == DrumPresets.REVOLVER, "R only in 4А: %d" % preset)
		check_eq(DrumPresets.highlights(preset), preset >= 1 and preset <= 4, "the next chamber lit in 1-4А: %d" % preset)
		check_eq(DrumPresets.is_random(preset), preset == 5 or preset == 6, "at random in 4Б and the concept: %d" % preset)
		check_eq(DrumPresets.has_cursed(preset), preset >= 3, "the cursed chamber from step 3: %d" % preset)
	check_eq(DrumPresets.of(9.0), DrumPresets.STEP_1, "an unknown preset is step 1")
	return true


func test_a_drum_of_three_fires_in_order_and_q_steps() -> bool:
	var drum := Drum.new()
	drum.setup_chambers(DrumPresets.chambers(DrumPresets.STEP_1))
	var rng := RandomNumberGenerator.new()
	check_eq(drum.chamber_count(), 3, "three chambers")
	check_eq(drum.black_chamber(), -1, "no cursed one")
	var seen: Array[StringName] = []
	for i in 4:
		var shot := drum.fire_chamber(false, rng, 0.0, false)
		check_eq(shot["outcome"], Drum.OUT_MODULE, "no misfire without the tax")
		seen.append(shot["module"])
	check_eq(seen, [&"wave", &"lunge", &"stun", &"wave"] as Array[StringName], "in order, round and round")
	var step := drum.step(false)
	check_eq([step["outcome"], step["module"]], [Drum.OUT_STEP, &"lunge"], "Q steps over the lunge")
	check_eq(drum.fire_chamber(false, rng, 0.0, false)["module"], &"stun", "the next shot is the stun")
	return true


func test_a_drum_of_seven_the_cursed_and_the_empty() -> bool:
	var drum := Drum.new()
	drum.setup_chambers(DrumPresets.chambers(DrumPresets.CONCEPT))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	check_eq([drum.chamber_count(), drum.black_chamber()], [7, 6], "seven, the seventh cursed")
	drum.hammer = 2
	var empty := drum.fire_chamber(false, rng, 0.0, false)
	check_eq([empty["outcome"], empty["misfire_reason"]], [Drum.OUT_MISFIRE, Drum.REASON_EMPTY], "an empty chamber misfires: empty")
	drum.hammer = 2
	check_eq(drum.fire_chamber(false, rng, 0.0, true)["module"], &"stun", "empty chambers skipped: the next loaded one fires")
	check_eq(drum.hammer, 5, "and the hammer jumps over the empty one after it")
	drum.hammer = 6
	check_eq(drum.fire_chamber(false, rng, 0.0, false)["misfire_reason"], Drum.REASON_BLACK_EMPTY, "the cursed one with no glitch misfires")
	drum.load_glitch()
	drum.hammer = 6
	check_eq(drum.fire_chamber(false, rng, 0.0, false)["outcome"], Drum.OUT_GLITCH, "with one it glitches")
	check_eq(drum.strong_count(), 2, "the stun and the heartburst are strong")
	var counts := {}
	for i in 700:
		var shot := drum.fire_chamber(true, rng, 0.0, true)
		counts[shot["chamber"]] = int(counts.get(shot["chamber"], 0)) + 1
	check(not counts.has(2) and not counts.has(4), "at random, empty skipped: never an empty chamber")
	check_eq(counts.size(), 5, "the five others come")
	return true


# --- the controller -------------------------------------------------------------


func test_step_1_is_the_default_three_chambers_in_order_6_s_no_q_no_r() -> bool:
	# Rules §8д.21 (task 13): the loop is the code's default now; step 1 by its knob.
	Tuning.set_value(&"drum/preset", 1.0)
	_stage(1, false)
	check_near(Tuning.default_of(&"drum/preset"), 7.0, "§8д.21 the preset by default is the loop (7)")
	check_near(Tuning.default_of(&"drum/cooldown"), 10.0, "Q-15: the knob's default as it was")
	check_near(Tuning.default_of(&"drum/spin_cooldown"), 3.0, "Q-15: as it was")
	check_near(Tuning.base(&"drum/cooldown", 0.0), 6.0, "§3а.1 the preset put 6 s on it")
	check_near(Tuning.base(&"drum/spin_cooldown", 0.0), 1.5, "§3а.4 and 1.5 s")
	check_near(Tuning.base(&"loot/module_chance", 0.6), 0.0, "§3а and no loot")
	check_near(Tuning.default_of(&"drum/skip_lock"), 0.35, "§3а.3 0.35 s")
	check_near(Tuning.default_of(&"drum/cursed_always"), 1.0, "§3а.6 always")
	check_near(Tuning.default_of(&"drum/empty_mode"), 0.0, "§3а.7 a misfire")
	check_near(RunDirector.TUNING[&"loot/module_chance"], 0.6, "Q-15: the loot knob's default as it was")
	check_eq(_controller.drum.chamber_count(), 3, "three chambers")
	check(_controller.hammer_visible(), "the next chamber lit")
	check(not _controller.psychosis_shown(), "§3а.9 no psychosis at step 1")
	var seen: Array[StringName] = []
	for i in 4:
		_ready_now()
		check(_controller.fire(), "fires")
		seen.append(_fired.back()["module"])
	check_eq(seen, [&"wave", &"lunge", &"stun", &"wave"] as Array[StringName], "§3а.2 in order")
	check_near(_controller.cooldown_left(), 6.0, "§3а.1 6 s after a shot")
	_ready_now()
	var hammer := _controller.drum.hammer
	check(not _controller.dry_click(), "step 1: Q does nothing")
	check(not _controller.spin(), "nor R")
	check_eq(_controller.drum.hammer, hammer, "the drum did not turn")
	return true


func test_step_2_q_steps_only_with_the_drum_ready_and_holds_the_hero() -> bool:
	_stage(2)
	_ready_now()
	_controller.fire()
	check(not _controller.dry_click(), "§3а.3 in the cooldown Q does nothing")
	check_eq(_controller.drum.hammer, 1, "the drum did not turn")
	_ready_now()
	check(_controller.dry_click(), "ready: Q steps")
	check_eq(_controller.drum.hammer, 2, "one chamber on")
	check(_controller.is_ready(), "§3а.3 no cooldown spent")
	check_eq(_locks, [0.35] as Array[float], "the hero is held drum/skip_lock")
	check(_player.is_stunned(), "busy with the drum: no walk, no blow")
	await seconds(0.4)
	check(not _player.is_stunned(), "free again after 0.35 s")
	check_eq(_fired.back()["outcome"], Drum.OUT_STEP, "the drum says it stepped")
	_controller.fire()
	check_eq(_fired.back()["module"], &"stun", "Q stepped over the lunge")
	return true


func test_the_hold_of_q_makes_no_stun_sound() -> bool:
	var audio := AudioDirector.new()
	add_node(audio)
	_stage(2)
	await physics_frames(1)
	_ready_now()
	var stuns := audio.play_count(&"stun")
	_controller.dry_click()
	check_eq(audio.play_count(&"stun"), stuns, "Q's hold is not a stun to hear")
	check_eq(audio.play_count(&"drum_skip"), 1, "Q clicks")
	await physics_frames(2)
	_player.stun(0.5)
	check_eq(audio.play_count(&"stun"), stuns + 1, "control: a real stun still sounds")
	return true


func test_preset_0_has_no_drum_and_minus_1_is_the_old_one() -> bool:
	_stage(0, false)
	check(not _controller.is_enabled(), "preset 0: no drum")
	check(not _controller.fire(), "F does nothing")
	_stage(-1, false)
	Tuning.set_value(&"drum/mode", 1.0)
	check(_controller.is_legacy(), "-1: the old drum")
	check_eq(_controller.drum.chamber_count(), 7, "of seven chambers")
	check_eq(_controller.drum.module_ids(), [&"wave", &"chain", &"stim"] as Array[StringName], "its starting modules")
	check(_controller.dry_click(), "its revolver's Q is the dry click")
	check(not _controller.is_ready(), "with the cooldown spent")
	Tuning.set_value(&"drum/mode", 0.0)
	return true


# --- a new run, the F1 buttons --------------------------------------------------

var _restarts: Array[int] = []


func _overlay_with_director() -> RunOverlay:
	var overlay := RunOverlay.new()
	add_node(overlay)
	var director := RunDirector.new()
	add_node(director)
	overlay.bind(director)
	_restarts = []
	director.restart_requested.connect(func(run_seed: int) -> void: _restarts.append(run_seed))
	return overlay


func test_a_preset_change_starts_a_new_run_once() -> bool:
	Tuning.set_value(&"drum/preset", 1.0)
	add_node(DrumController.new())
	var overlay := _overlay_with_director()
	Tuning.set_value(&"drum/preset", 2.0)
	check_eq(_restarts.size(), 1, "§3а a preset set anywhere starts a new run")
	check_eq(RunOverlay.pending_session_caption, "СЕССИЯ: ШАГ 2", "and the new run says which")
	overlay.apply_preset(3)
	check_eq(_restarts.size(), 2, "a preset button: one new run, not two")
	check_near(Tuning.base(&"drum/preset", 0.0), 3.0, "the preset set")
	overlay.apply_session(RunOverlay.SESSION_REVOLVER)
	check_near(Tuning.base(&"drum/preset", 0.0), -1.0, "an old session is the drum as it was")
	check_eq(_restarts.size(), 3, "one new run")
	check_eq(RunOverlay.session_name(), "Наган", "named as before")
	RunOverlay.pending_session_caption = ""
	return true


func test_the_f1_panel_has_a_button_per_preset() -> bool:
	add_node(DrumController.new())
	_overlay_with_director()
	var hud := DebugHud.new()
	add_node(hud)
	for preset in range(0, 7):
		var button := hud.get_preset_button(preset)
		check(button != null and button.text == DrumPresets.title(preset), "a button «%s»" % DrumPresets.title(preset))
	hud.get_preset_button(DrumPresets.CONCEPT).pressed.emit()
	check_near(Tuning.base(&"drum/preset", 0.0), 6.0, "pressed: the concept")
	check_eq(_restarts.size(), 1, "and a new run")
	check(hud.get_session_button(RunOverlay.SESSION_ROULETTE) != null, "the old sessions are still there")
	RunOverlay.pending_session_caption = ""
	return true


# --- the modules of the presets ---------------------------------------------------


func test_the_wave_of_the_steps() -> bool:
	_stage(1)
	var near := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -4.5))
	var far := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -5.5))
	var brute := _enemy(BRUTE_SCENE, Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	_effects.cast(&"wave")
	check_near(near.health.max_hp - near.health.hp, 25.0, "radius 5, 25 damage")
	check_near(far.health.hp, far.health.max_hp, "5.5 m away: untouched")
	check_near(brute.health.max_hp - brute.health.hp, 25.0, "the brute too")
	check_near(brute.knockback_velocity().length(), 7.0, "and thrown at 7 m/s whatever its weight", 0.05)
	check_near(near.knockback_velocity().length(), 14.0, "a creep at 14 m/s", 0.05)
	return true


func test_the_stun_cone() -> bool:
	_stage(1)
	var ahead := _enemy(CREEP_SCENE, Vector3(1.0, 0.0, -5.0))
	var aside := _enemy(CREEP_SCENE, Vector3(5.0, 0.0, -1.0))
	var beyond := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -7.5))
	var brute := _enemy(BRUTE_SCENE, Vector3(-1.5, 0.0, -4.0))
	await physics_frames(2)
	brute.state = Brute.State.CHARGE_WINDUP
	_effects.cast(&"stun")
	check(ahead.is_stunned(), "in the cone of 90° and 7 m: stunned")
	check_near(ahead.health.max_hp - ahead.health.hp, 10.0, "10 damage")
	check(not aside.is_stunned() and not beyond.is_stunned(), "outside the cone or past 7 m: not")
	check(brute.is_stunned() and not brute.is_charging(), "the brute too, its charge dropped")
	await seconds(1.9)
	check(ahead.is_stunned(), "still at 1.9 s")
	await seconds(0.2)
	check(not ahead.is_stunned(), "2 s")
	return true


func test_the_lunge_flies_to_a_shooter_with_a_clear_line_and_strikes_on_arrival() -> bool:
	_stage(1)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -4.0))
	var shooter := _enemy(SHOOTER_SCENE, Vector3(1.0, 0.0, -12.0))
	var hidden := _enemy(SHOOTER_SCENE, Vector3(-6.0, 0.0, -3.0))
	_wall(Vector3(-3.0, 1.5, -1.5), Vector3(0.4, 3.0, 4.0))
	var by := _enemy(CREEP_SCENE, Vector3(1.6, 0.0, -10.5))
	await physics_frames(2)
	check(_effects.lunge_target_from(_player.global_position, AHEAD) == shooter, "a shooter in 16 m with a clear line, before the nearer creep and the shooter behind a wall")
	_effects.cast(&"lunge")
	check(_effects.is_lunging() and _player.is_launching(), "the hero flies")
	check(_player.health.invulnerable, "untouchable in the air")
	for i in 60:
		await physics_frames(1)
		if not _effects.is_lunging():
			break
	check(not _effects.is_lunging(), "lands")
	check(Enemy.flat_distance(_player.global_position, shooter.global_position) < 1.6, "by the shooter")
	check_near(shooter.health.max_hp - shooter.health.hp, 55.0, "R-32: 55 to any target")
	check_near(by.health.max_hp - by.health.hp, 15.0, "15 to one within 2 m of the arrival")
	check_near(creep.health.hp, creep.health.max_hp, "the creep it flew past: nothing")
	check_near(hidden.health.hp, hidden.health.max_hp, "nor the one behind the wall")
	return true


func test_the_lunge_takes_a_creep_in_the_cone_and_flies_blind_otherwise() -> bool:
	_stage(1)
	var creep := _enemy(CREEP_SCENE, Vector3(1.5, 0.0, -6.0))
	var behind := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 6.0))
	await physics_frames(2)
	check(_effects.lunge_target_from(_player.global_position, AHEAD) == creep, "no shooter: the nearest in the cone of 60° along the aim")
	creep.queue_free()
	await physics_frames(1)
	check(_effects.lunge_target_from(_player.global_position, AHEAD) == null, "the one behind is not in the cone: nobody")
	var from := _player.global_position
	_effects.cast(&"lunge")
	for i in 60:
		await physics_frames(1)
		if not _effects.is_lunging():
			break
	check_near(Enemy.flat_distance(_player.global_position, from), 6.0, "a blind flight of 6 m along the aim", 0.3)
	check_near(behind.health.hp, behind.health.max_hp, "no blow")
	return true


func test_the_blind_lunge_stops_short_of_a_wall() -> bool:
	_stage(1)
	_wall(Vector3(0.0, 1.5, -4.0), Vector3(4.0, 3.0, 0.4))
	await physics_frames(2)
	var from := _player.global_position
	_effects.cast(&"lunge")
	for i in 60:
		await physics_frames(1)
		if not _effects.is_lunging():
			break
	var moved := Enemy.flat_distance(_player.global_position, from)
	check(moved < 3.8 and moved > 2.5, "it stops before the wall: %.2f m" % moved)
	return true


# --- the widget -------------------------------------------------------------------


func test_the_widget_shows_three_chambers_with_the_hammer_at_the_top() -> bool:
	_stage(1, false)
	var widget := DrumWidget.new()
	widget.size = Vector2(300.0, 340.0)
	widget.bind(_controller)
	add_node(widget)
	await frames(1)
	check_eq(widget.chamber_count(), 3, "three chambers")
	for chamber in 7:
		check_eq(widget.chamber_node(chamber).visible, chamber < 3, "chamber %d shown: %s" % [chamber, chamber < 3])
	for i in 4:
		_ready_now()
		_controller.fire()
		# The circle turns a chamber in 0.12 s (rules §3а, slice б).
		await seconds(0.15)
		var top := -1
		var least := INF
		for chamber in 3:
			var y := widget.chamber_node(chamber).get_global_rect().get_center().y
			if y < least:
				least = y
				top = chamber
		check_eq(top, _controller.drum.hammer, "after a shot the chamber under the hammer is at the top")
	check_eq(widget.highlighted_chamber(), _controller.drum.hammer, "and lit")
	return true


func test_the_psychosis_bar_is_hidden_at_steps_1_and_2() -> bool:
	_stage(2, false)
	var bar := PsychosisBar.new()
	bar.bind(_controller)
	add_node(bar)
	await frames(1)
	bar.refresh()
	check(not bar.visible, "§3а.9 no scale")
	return true


# --- slice (в): steps 3, 4А, 4Б, the cursed chamber, the modules of step 3 --------


func test_step_3_seven_in_order_the_cursed_always_glitches() -> bool:
	_stage(DrumPresets.STEP_3, false)
	check_eq(_controller.drum.chamber_count(), 7, "seven chambers")
	check(_controller.psychosis_shown(), "§3а.9 psychosis with the cursed chamber")
	check(_controller.drum.glitch_loaded, "§3а.6 the cursed chamber is loaded from the start")
	var seen: Array[StringName] = []
	for i in 7:
		_ready_now()
		_controller.fire()
		var shot: Dictionary = _fired.back()
		seen.append(&"cursed" if shot["outcome"] == Drum.OUT_GLITCH else shot["module"])
	check_eq(seen, [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", &"cursed"] as Array[StringName], "§3а in order, the seventh cursed")
	check_near(_controller.cooldown_left(), 6.0, "§3а.1 6 s after the cursed shot too")
	check_near(_controller.psychosis_accumulated(), 12.0, "§3а.6 +12 psychosis")
	check(_controller.drum.glitch_loaded, "§3а.6 and it is loaded again at once: always a glitch")
	for i in 7:
		_ready_now()
		_controller.fire()
	check_eq(_fired.back()["outcome"], Drum.OUT_GLITCH, "the second time round too")
	check_near(_controller.psychosis_accumulated(), 24.0, "+12 again")
	Tuning.set_value(&"drum/cursed_always", 0.0)
	var rng := RandomNumberGenerator.new()
	_controller.setup(rng)
	check(not _controller.drum.glitch_loaded, "cursed_always 0: a glitch only after its recharge")
	check(_controller.recharge_left() > 0.0, "which runs")
	Tuning.set_value(&"drum/cursed_always", 1.0)
	return true


func test_4a_is_the_revolver_q_spends_the_cooldown_r_spins() -> bool:
	_stage(DrumPresets.REVOLVER, false)
	_ready_now()
	check(_controller.dry_click(), "§3а.4 Q: the dry click")
	check_eq(_fired.back()["outcome"], Drum.OUT_SKIP, "the chamber skipped")
	check_eq(_controller.drum.hammer, 1, "the drum turned")
	check_near(_controller.cooldown_left(), 6.0, "§3а.4 a full cooldown spent")
	_ready_now()
	check(_controller.spin(), "§3а.4 R spins")
	check(not _controller.hammer_visible(), "the next chamber is not lit after R")
	check_near(_controller.cooldown_left(), 1.5, "F, Q and R off 1.5 s")
	check(not _controller.fire(), "F off")
	_ready_now()
	_controller.fire()
	check(_controller.hammer_visible(), "lit again after the next F")
	return true


func test_4b_any_of_seven_at_random_no_q_no_r_no_light_no_misfire() -> bool:
	_stage(DrumPresets.RANDOM, false)
	check(not _controller.hammer_visible(), "§3а.5 nothing lit")
	var counts := {}
	for i in 140:
		_ready_now()
		_controller.fire()
		var shot: Dictionary = _fired.back()
		var what: StringName = &"cursed" if shot["outcome"] == Drum.OUT_GLITCH else (shot["module"] if shot["outcome"] == Drum.OUT_MODULE else &"misfire")
		counts[what] = int(counts.get(what, 0)) + 1
	for id in DrumPresets.STEP_3_UP:
		check(int(counts.get(id, 0)) >= 8, "%s about one in seven: %d" % [id, counts.get(id, 0)])
	check(not counts.has(&"misfire"), "§3а.8 no misfires: %s" % [counts])
	_ready_now()
	var hammer := _controller.drum.hammer
	check(not _controller.dry_click() and not _controller.spin(), "Q and R do nothing")
	check_eq(_controller.drum.hammer, hammer, "the drum stands")
	return true


func test_the_chain_of_step_3() -> bool:
	_stage(DrumPresets.STEP_3)
	var enemies: Array[Enemy] = []
	# A line: the first 7.5 m off, then 5.5 m apart; the seventh too far.
	for i in 7:
		enemies.append(_enemy(CREEP_SCENE, Vector3(0.0, 0.0, -7.5 - 5.5 * i)))
	await physics_frames(2)
	_effects.cast(&"chain")
	var struck := 0
	for enemy in enemies:
		if enemy.health.hp < enemy.health.max_hp:
			struck += 1
			check_near(enemy.health.max_hp - enemy.health.hp, 25.0, "25 each")
			check(enemy.is_stunned(), "stunned")
	check_eq(struck, 5, "five targets: the first within 8 m, jumps within 6 m")
	await seconds(0.9)
	check(enemies[0].is_stunned(), "stunned 1 s: still at 0.9 s")
	await seconds(0.2)
	check(not enemies[0].is_stunned(), "free after 1 s")
	return true


## Rules §8яб.4 (task 23): the presets' arson is a canister thrown to the aim
## (5 m ahead: the override's), its pool 4 m across there; the fire's numbers
## of §3а - 4 every 0.25 s for 4 s, 8 a second for 3 s off it.
func test_the_arson_of_step_3_a_canister_s_pool_and_its_afterburn() -> bool:
	_stage(DrumPresets.STEP_3)
	var near := _enemy(CREEP_SCENE, Vector3(1.2, 0.0, -5.5))
	var past := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -7.6))
	var walker := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	_effects.cast(&"arson")
	check_near(near.health.hp, near.health.max_hp, "§8яб.4 the canister in the air: nothing yet")
	await seconds(0.55)
	check_near(near.health.max_hp - near.health.hp, 4.0, "§8яб.4 its pool at the aim, 4 m across: 1.3 m off its middle, burnt 4")
	check_near(past.health.hp, past.health.max_hp, "2.6 m off its middle: out of it")
	# The walker steps out of the pool: it burns on, 8 a second for 3 s.
	walker.global_position = Vector3(6.0, 0.0, -4.0)
	await seconds(1.0)
	check_near(walker.health.max_hp - walker.health.hp, 4.0 + 8.0, "off the fire: 8 a second", 2.1)
	await seconds(2.5)
	check_near(walker.health.max_hp - walker.health.hp, 4.0 + 24.0, "for 3 s: 24 in all after the 4", 2.1)
	check(not _effects.is_afterburning(walker), "and it is over")
	check(_effects.is_afterburning(near), "control: the one still in the fire keeps its afterburn ready")
	await seconds(0.5)
	check_near(near.health.max_hp - near.health.hp, 4.0 * 16.0, "the one that stayed: 4 every 0.25 s for 4 s", 4.1)
	return true


func test_the_casing_of_step_3_takes_three_hits() -> bool:
	_stage(DrumPresets.STEP_3)
	_effects.cast(&"casing")
	check_eq(_player.get_casing(), 3, "three hits")
	return true


func test_the_old_arson_does_not_burn_on() -> bool:
	_stage(DrumPresets.LEGACY)
	var walker := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -3.0))
	await physics_frames(2)
	_effects.cast(&"arson")
	walker.global_position = Vector3(6.0, 0.0, -3.0)
	await seconds(1.0)
	check_eq(_effects.afterburn_count(), 0, "§4's arson: no afterburn")
	check_near(walker.health.max_hp - walker.health.hp, 3.0, "only the tick it stood in")
	return true


# --- slice (г): the whole concept, the empty chambers -----------------------------


func _shots(count: int) -> Dictionary:
	var counts := {}
	for i in count:
		_ready_now()
		_controller.fire()
		var shot: Dictionary = _fired.back()
		var what: StringName
		match shot["outcome"]:
			Drum.OUT_MODULE:
				what = shot["module"]
			Drum.OUT_GLITCH:
				what = &"cursed"
			_:
				what = StringName("misfire_" + String(shot.get("misfire_reason", "?")))
		counts[what] = int(counts.get(what, 0)) + 1
	return counts


func test_the_concept_at_random_with_the_tax_and_empty_chambers_that_misfire() -> bool:
	Tuning.set_value(&"drum/empty_mode", 0.0)
	_stage(DrumPresets.CONCEPT)
	check_eq(_controller.drum.chamber_count(), 7, "seven chambers")
	check(not _controller.hammer_visible(), "§3а.5 nothing lit")
	check(_controller.psychosis_shown(), "§3а.9 psychosis")
	check_near(_controller.drum.misfire_tax(Tuning.f(&"drum/misfire_per_strong", 0.1)), 0.2, "§3а.8 two strong (the stun, the heartburst): a tax of 20 %")
	_ready_now()
	var hammer := _controller.drum.hammer
	check(not _controller.dry_click() and not _controller.spin(), "Q and R do nothing")
	check_eq(_controller.drum.hammer, hammer, "the drum stands")
	var counts := _shots(350)
	check(int(counts.get(&"misfire_empty", 0)) >= 70, "§3а.7 empty_mode 0: two empty chambers of seven misfire, about 100 of 350: %s" % [counts])
	check(int(counts.get(&"misfire_tax", 0)) >= 25, "§3а.8 the tax misfires a loaded one about 1 in 5: %s" % [counts])
	for id in [&"wave", &"lunge", &"stun", &"heartburst"]:
		check(int(counts.get(id, 0)) >= 20, "%s fires: %d" % [id, counts.get(id, 0)])
	return true


func test_the_concept_s_cursed_chamber_glitches_only_after_its_recharge() -> bool:
	_stage(DrumPresets.CONCEPT)
	check(not _controller.drum.glitch_loaded, "§3а.6 the concept: the cursed chamber starts empty (§5.5)")
	check(_controller.recharge_left() > 0.0, "its recharge runs")
	_controller.drum.hammer = 6
	var counts := {}
	for i in 30:
		_ready_now()
		_controller.fire()
		if _fired.back()["chamber"] == 6:
			counts[_fired.back()["outcome"]] = int(counts.get(_fired.back()["outcome"], 0)) + 1
	check(not counts.has(Drum.OUT_GLITCH) or _controller.recharge_total() <= 30.0 * 6.0, "control")
	_controller.advance(_controller.recharge_left() + 0.01)
	check(_controller.drum.glitch_loaded, "after the recharge the glitch is in")
	return true


func test_empty_mode_1_skips_the_empty_chambers() -> bool:
	Tuning.set_value(&"drum/empty_mode", 1.0)
	_stage(DrumPresets.CONCEPT)
	Tuning.set_value(&"drum/empty_mode", 1.0)
	var counts := _shots(200)
	check(not counts.has(&"misfire_empty"), "§3а.7 empty_mode 1: an empty chamber never fires: %s" % [counts])
	check(int(counts.get(&"wave", 0)) >= 20, "the loaded ones come oftener: %s" % [counts])
	Tuning.set_value(&"drum/empty_mode", 0.0)
	return true


## Rules §8яб.2 (task 23): the presets' heartburst is «Синтез»'s core - thrown
## to the aim, 1.5 s of its pull, then 60 within 5 m of it; its +10 at the shot.
func test_the_heartburst_of_the_concept() -> bool:
	_stage(DrumPresets.CONCEPT)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	var before := _controller.psychosis_accumulated()
	_effects.cast(&"heartburst")
	check_near(_controller.psychosis_accumulated() - before, 10.0, "and +10 psychosis")
	check_near(creep.health.hp, creep.health.max_hp, "§8яб.2 the core first")
	await seconds(2.1)
	check_near(creep.health.max_hp - creep.health.hp, 60.0, "§8яб.2 its blast: 60 within 5 m of where it fell")
	return true


## The critic's run of presets 3-5: an enemy burning on that is killed and freed
## stopped every afterburn (a freed instance taken into a typed variable broke
## the function each frame). Now its entry goes, the others burn on.
func test_one_freed_while_burning_on_stops_no_other_afterburn() -> bool:
	_stage(DrumPresets.STEP_3)
	var first := _enemy(CREEP_SCENE, Vector3(-0.5, 0.0, -5.0))
	var second := _enemy(CREEP_SCENE, Vector3(0.5, 0.0, -5.0))
	await physics_frames(2)
	_effects.cast(&"arson")
	# §8яб.4: its pool at the aim, 5 m ahead, as the canister lands.
	await seconds(0.55)
	first.global_position = Vector3(-6.0, 0.0, -5.0)
	second.global_position = Vector3(6.0, 0.0, -5.0)
	await seconds(0.5)
	check(_effects.is_afterburning(first) and _effects.is_afterburning(second), "control: both burn on")
	first.free()
	var before := second.health.hp
	await seconds(1.0)
	check_eq(_effects.afterburn_count(), 1, "the freed one's entry went")
	check_near(before - second.health.hp, 8.0, "the other burns on: 8 a second", 2.1)
	return true


## The lunge's target freed in the air: the arrival strikes nothing and breaks nothing.
func test_a_lunge_whose_target_is_freed_in_the_air_lands_quietly() -> bool:
	_stage(1)
	var shooter := _enemy(SHOOTER_SCENE, Vector3(0.0, 0.0, -12.0))
	var by := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -11.0))
	await physics_frames(2)
	_effects.cast(&"lunge")
	await physics_frames(2)
	shooter.free()
	for i in 60:
		await physics_frames(1)
		if not _effects.is_lunging():
			break
	check(not _effects.is_lunging(), "it lands")
	check_near(by.health.max_hp - by.health.hp, 15.0, "the splash still lands on the one by the arrival")
	return true


## Q-15: a preset puts its numbers on the knobs as its first run begins; a run
## of the same preset leaves the host's edits; -1 puts the old defaults back.
func test_a_preset_puts_its_numbers_on_the_knobs_once() -> bool:
	_stage(DrumPresets.STEP_2, false)
	check_near(Tuning.base(&"drum/cooldown", 0.0), 6.0, "step 2 begins: 6 s")
	Tuning.set_value(&"drum/cooldown", 4.0)
	_controller.setup(RandomNumberGenerator.new())
	check_near(Tuning.base(&"drum/cooldown", 0.0), 4.0, "the next run of step 2 keeps the host's 4 s")
	Tuning.set_value(&"drum/preset", -1.0)
	_controller.setup(RandomNumberGenerator.new())
	check_near(Tuning.base(&"drum/cooldown", 0.0), 10.0, "the drum as it was: 10 s again")
	check_near(Tuning.base(&"drum/spin_cooldown", 0.0), 3.0, "3 s")
	check_near(Tuning.base(&"loot/module_chance", 0.0), 0.6, "and its loot")
	Tuning.set_value(&"drum/preset", 0.0)
	_controller.setup(RandomNumberGenerator.new())
	check_near(Tuning.base(&"loot/module_chance", 0.6), 0.0, "no drum: no loot either")
	Tuning.set_value(&"drum/preset", 1.0)
	return true
