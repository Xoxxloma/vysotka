extends TestCase
## The drum of the rewards (task 8, rules §8б.1-6): with `run/rewards` 1 and the
## preset 3 (step 3) or 4 (4А) the run starts with the wave alone, the empty
## chambers skipped, no tax (§8яу.1: six chambers, no cursed one); a passive
## augment's chamber misfires; step 3's Q spins and fires (§8яу.12); a spin of
## 4А lands on any loaded chamber alike. Time is moved with advance().

const STEP_3 := 3.0
const REVOLVER := 4.0
const COOLDOWN := 6.0
const KNOBS: Dictionary[StringName, float] = {
	&"run/rewards": 1.0,
	&"drum/cooldown": COOLDOWN,
	&"drum/spin_cooldown": 1.5,
	&"drum/enabled": 1.0,
	&"drum/empty_mode": 0.0,
	&"drum/misfire_per_strong": 0.0,
	&"psychosis/start_accumulated": 0.0,
	&"psychosis/gain_scale": 1.0,
}


## What the drum sends out.
class Recorder extends RefCounted:
	var fired: Array[Dictionary] = []
	var captions: Array[Array] = []
	var modules: Array[StringName] = []
	var glitches: int = 0

	func _init(controller: DrumController) -> void:
		Events.drum_fired.connect(func(result: Dictionary) -> void: fired.append(result))
		Events.caption_requested.connect(func(text: String, kind: StringName) -> void: captions.append([text, kind, 1.0]))
		Events.caption_requested_for.connect(func(text: String, kind: StringName, seconds: float) -> void: captions.append([text, kind, seconds]))
		controller.module_cast.connect(func(id: StringName) -> void: modules.append(id))



## The knobs a test here moves besides KNOBS (the preset's own: DrumPresets.NUMBERS).
const MOVED: Array[StringName] = [&"drum/preset", &"drum/misfire_per_strong", &"psychosis/gain_scale"]

## Their bases before the test (null: not read yet), put back by cleanup() - the
## next files found the drum's 6 s, the cursed one's 3 and no modules from elites.
var _bases_was: Dictionary = {}


## Rules §8яа (task 22): about the old model of psychosis (the base on the screen).
func pinned() -> Dictionary:
	return OLD_PSYCHOSIS


func cleanup() -> void:
	for key: StringName in _bases_was:
		var was: Variant = _bases_was[key]
		if was != null:
			Tuning.set_value(key, float(was))
		elif Tuning.has_key(key):
			Tuning.set_value(key, Tuning.default_of(key))
		else:
			(Tuning.get(&"_pending") as Dictionary).erase(key)
	_bases_was.clear()
	super()


## The bases of what the test will move, once a test (before its first _drum()).
func _remember_bases() -> void:
	if not _bases_was.is_empty():
		return
	var keys: Array[StringName] = []
	keys.append_array(KNOBS.keys())
	keys.append_array(DrumPresets.NUMBERS.keys())
	keys.append_array(MOVED)
	for key in keys:
		_bases_was[key] = Tuning.base(key, 0.0) if Tuning.has_key(key) else null

func _drum(preset: float, rewards: float = 1.0, seed_value: int = 1) -> DrumController:
	_remember_bases()
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	Tuning.set_value(&"drum/preset", preset)
	Tuning.set_value(&"run/rewards", rewards)
	var controller := DrumController.new()
	add_node(controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	controller.setup(rng)
	# The preset's numbers (Q-15) went on as it began: the test's own stand after.
	Tuning.set_value(&"drum/cooldown", COOLDOWN)
	controller.combat_active = true
	return controller


## A shot as soon as the drum is ready.
func _shot(controller: DrumController) -> Dictionary:
	controller.advance(controller.cooldown_left() + 0.01)
	var before := controller.drum.hammer
	check(controller.fire(), "a shot from chamber %d" % (before + 1))
	return {}


func _after() -> void:
	Tuning.set_value(&"run/rewards", 1.0)
	Tuning.set_value(&"drum/preset", 1.0)
	Tuning.set_value(&"psychosis/gain_scale", 1.0)


func test_the_run_starts_with_the_wave_alone_in_six() -> bool:
	for preset: float in [STEP_3, REVOLVER]:
		var controller := _drum(preset)
		var recorder := Recorder.new(controller)
		check(controller.rewards(), "preset %d: the rewards' drum" % preset)
		var drum := controller.drum
		check_eq(drum.chamber_count(), 6, "§8яу.1 six chambers")
		check_eq(drum.module_at(0), &"wave", "§8б.2 the wave in chamber 1")
		for chamber in range(1, 6):
			check(drum.is_empty_chamber(chamber), "§8б.2 chamber %d empty" % (chamber + 1))
		check_eq(drum.module_ids(), [&"wave"] as Array[StringName], "one augment")
		# The empty chambers are skipped: every shot is the wave.
		for i in 5:
			_shot(controller)
		check_eq(recorder.modules, [&"wave", &"wave", &"wave", &"wave", &"wave"] as Array[StringName], "§8б.1 the empty ones skipped: the wave each time")
		check_near(controller.cooldown_left(), COOLDOWN, "each a full cooldown")
	_after()
	return true


func test_no_tax_and_the_old_drum_with_rewards_off_or_another_preset() -> bool:
	# §8б.2: no misfire tax even with the knob up.
	var controller := _drum(STEP_3)
	Tuning.set_value(&"drum/misfire_per_strong", 1.0)
	var recorder := Recorder.new(controller)
	controller.install(1, &"stun")
	for i in 4:
		_shot(controller)
	check_eq(recorder.modules.size(), 4, "§8б.2 no tax: every module went off")
	Tuning.set_value(&"drum/misfire_per_strong", 0.0)
	# `run/rewards` 0: the drum of §3а as it was.
	var old := _drum(STEP_3, 0.0)
	check(not old.rewards(), "rewards 0: not the rewards' drum")
	check_eq(old.drum.module_ids(), [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing"] as Array[StringName], "rewards 0: the six of step 3")
	# Other presets take no rewards (§8б: the next chamber is not seen there).
	for preset: float in [1.0, 2.0, 5.0, 6.0]:
		var other := _drum(preset)
		check(not other.rewards(), "preset %d: not the rewards' drum" % preset)
	_after()
	return true


func test_a_passive_augment_misfires_with_its_name_and_a_full_cooldown() -> bool:
	var controller := _drum(STEP_3)
	var recorder := Recorder.new(controller)
	check(controller.can_install(1, &"kinetic"), "a passive one into an empty chamber")
	check(not controller.can_install(0, &"kinetic"), "§8б.9 not over the wave while an empty one is there")
	check(not controller.can_install(6, &"kinetic"), "§8яу.1 no seventh chamber")
	check_eq(controller.install(1, &"kinetic"), ModuleDb.NONE, "nothing pushed out")
	check(controller.drum.is_passive_chamber(1), "chamber 2 passive")
	_shot(controller)
	_shot(controller)
	var last := recorder.fired.back() as Dictionary
	check_eq(last.get("outcome"), Drum.OUT_MISFIRE, "§8б.1 a shot of the passive one is a misfire")
	check_eq(last.get("misfire_reason"), Drum.REASON_PASSIVE, "its reason: passive")
	check_eq(last.get("module"), &"kinetic", "with its id")
	check_eq(recorder.captions.back()[0], "ОСЕЧКА · «Кинетик»", "§8б.1 «ОСЕЧКА · «Имя»»")
	check_eq(recorder.modules, [&"wave"] as Array[StringName], "only the wave went off")
	check_near(controller.cooldown_left(), COOLDOWN, "§8б.1 a full cooldown")
	check_eq(controller.drum.hammer, 0, "the drum turned on, back to the wave")
	check_near(Psychosis.base(controller.drum.module_ids()), 6.0, "§8б.6 the passive one in the base as an ordinary module: 3")
	_after()
	return true


## Rules §8яу.12-14 (task 50): step 3's rewards' drum - Q spins and fires a loaded
## chamber drawn at random (no step without a shot), the charge spent; 4А's Q the
## dry click as it was.
func test_q_of_step_3_spins_and_fires() -> bool:
	var controller := _drum(STEP_3)
	var recorder := Recorder.new(controller)
	var locks: Array[float] = []
	controller.skip_locked.connect(func(seconds: float) -> void: locks.append(seconds))
	check(controller.dry_click(), "§8яу.12 one chamber: Q fires it")
	check_eq(recorder.modules, [&"wave"] as Array[StringName], "the wave")
	check_near(controller.cooldown_left(), COOLDOWN, "§8яу.12 the charge spent")
	check_eq(locks, [0.35] as Array[float], "the hero held 0.35 s")
	controller.install(1, &"kinetic")
	controller.install(2, &"chain")
	var drawn := {}
	for i in 60:
		controller.advance(controller.cooldown_left() + 0.01)
		controller.dry_click()
		drawn[int((recorder.fired.back() as Dictionary)["chamber"])] = true
	check_eq(drawn.keys().size(), 3, "§8яу.12 the three loaded ones drawn: %s" % [drawn])
	check(not recorder.fired.any(func(result: Dictionary) -> bool: return result["outcome"] == Drum.OUT_STEP), "§8яу.14 no step without a shot")
	# 4А: Q is the dry click, a full cooldown whatever is under the hammer (§8б.4).
	var revolver := _drum(REVOLVER)
	revolver.install(1, &"kinetic")
	revolver.fire()
	revolver.advance(COOLDOWN + 0.1)
	check(revolver.dry_click(), "4А: the dry click over the passive one")
	check_near(revolver.cooldown_left(), COOLDOWN, "§8б.4 4А: a full cooldown, as it was")
	_after()
	return true


func test_a_spin_of_4a_lands_on_the_loaded_chambers_alike() -> bool:
	var controller := _drum(REVOLVER)
	controller.install(3, &"kinetic")
	controller.install(5, &"chain")
	var drum := controller.drum
	check_eq(drum.loaded_chambers(), [0, 3, 5] as Array[int], "loaded: the wave, kinetic, chain")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var landed := {}
	var spins := 3000
	for i in spins:
		drum.spin(rng)
		landed[drum.hammer] = int(landed.get(drum.hammer, 0)) + 1
	var loaded := drum.loaded_chambers()
	for chamber: int in landed:
		check(loaded.has(chamber), "§8б.5 never on an empty chamber: %d" % (chamber + 1))
	for chamber in loaded:
		var share := float(landed.get(chamber, 0)) / spins
		check(absf(share - 1.0 / loaded.size()) < 0.04, "§8б.5 (the lead) chamber %d alike: %.2f" % [chamber + 1, share])
	# §8б.5 (the critic's review): the next chamber lit always, after R too (§3.13 off).
	controller.advance(COOLDOWN)
	check(controller.spin(), "R")
	check(controller.hammer_visible(), "§8б.5 4А: still lit after R")
	var step := _drum(STEP_3)
	check(not step.spin(), "step 3: no R")
	check(step.hammer_visible(), "§8б.5 step 3: always lit")
	_after()
	return true


## Game-developer's hooks (rules §8б.15-16): the «Рекуператор» cut, no earlier
## than 4 s after the shot; the gain of psychosis and an unscaled add.
func test_the_cooldown_cut_and_the_gain_of_psychosis() -> bool:
	var controller := _drum(STEP_3)
	_shot(controller)
	check_near(controller.cut_cooldown(0.3, 4.0), 0.3, "a cut of 0.3")
	check_near(controller.cooldown_left(), COOLDOWN - 0.3, "6 - 0.3 left")
	check_near(controller.cut_cooldown(10.0, 4.0), COOLDOWN - 0.3 - 4.0, "no further than 4 s after the shot")
	check_near(controller.cooldown_left(), 4.0, "ready 4 s after the shot")
	controller.advance(3.5)
	check_near(controller.cut_cooldown(1.0, 4.0), 0.0, "3.5 s gone, ready at 4 s already: nothing more")
	check(not controller.is_ready(), "not ready at 3.5 s")
	controller.advance(0.51)
	check(controller.is_ready(), "ready at 4 s")
	check_near(controller.cut_cooldown(1.0, 4.0), 0.0, "nothing to cut when ready")
	Tuning.set_value(&"psychosis/gain_scale", 0.75)
	check_near(controller.add_psychosis(10.0), 7.5, "psychosis/gain_scale 0.75: 10 adds 7.5")
	check_near(controller.add_psychosis(15.0, false), 15.0, "unscaled: 15 as it is")
	_after()
	return true


## Rules §8б.20: the widget of the rewards' drum - frames by kind, letters of the
## short name, «дальше: …» in the middle (§8яу.1: no cursed chamber).
func test_the_widget_shows_the_kinds_and_what_comes_next() -> bool:
	var controller := _drum(STEP_3)
	var widget := DrumWidget.new()
	add_node(widget)
	widget.size = Vector2(160.0, 182.0)
	widget.bind(controller)
	await frames(1)
	check(widget.is_framed(), "the rewards' drum is framed")
	check_eq(widget.frame_of(0), CardFrame.ACTIVE, "§8б.20 the wave: an active frame")
	check_eq(widget.frame_of(1), &"empty", "§8б.20 an empty one grey")
	check_eq(widget.chamber_text(0), "ИМП", "the short name's letters")
	check_eq(widget.misfire_text(), "дальше:\n«Импульс»", "§8б.20 «дальше: «Имя»»")
	check_eq(widget.highlighted_chamber(), 0, "the next one ringed")
	controller.install(1, &"kinetic")
	widget.refresh()
	check_eq(widget.frame_of(1), CardFrame.PASSIVE, "§8б.20 a passive one: the nut")
	_shot(controller)
	check_eq(widget.highlighted_chamber(), 1, "next: the passive one")
	check_eq(widget.misfire_text(), "дальше:\nосечка", "§8б.20 «дальше: осечка»")
	controller.install(2, &"chain")
	# The longest short name inside the chambers' ring (the lead, fc37dc9).
	controller.drum.hammer = 2
	widget.refresh()
	check_eq(widget.misfire_text(), "дальше:\n«Разрядник»", "control: the chain next")
	check(widget.middle_clearance() >= 3.0, "§8б.20 (the lead) «Разрядник» 3 px off any chamber: %.1f px" % widget.middle_clearance())
	check(widget.middle_center().distance_to(widget.circle_center()) < 0.5, "the lines centred on the drum: %s, %s" % [widget.middle_center(), widget.circle_center()])
	check(widget.middle_font_size() >= 9, "and readable: size %d" % widget.middle_font_size())
	for text_case: int in [0, 1]:
		controller.drum.hammer = 0 if text_case == 0 else 1
		widget.refresh()
		check(widget.middle_clearance() >= 3.0, "§8б.20 «%s» 3 px off any chamber: %.1f px" % [widget.misfire_text().replace("\n", " "), widget.middle_clearance()])
	check(GameHud.controls_text(true, false, false, true).contains("E — подобрать") and not GameHud.controls_text(true, false, false, true).contains("подобрать модуль"), "the lead: «E — подобрать» with the rewards")
	check(GameHud.controls_text(true, false, false, false).contains("E — подобрать модуль"), "the old drum: as it was")
	# The drum of §3а keeps its numbers.
	var old := _drum(STEP_3, 0.0)
	widget.bind(old)
	check(not widget.is_framed(), "rewards 0: the old widget")
	check(widget.misfire_text().begins_with("осечка"), "rewards 0: the chances as they were")
	_after()
	return true


## Rules §8б.11: «Заслон» has its mark by the health while it is armed.
func test_the_hud_marks_the_screen() -> bool:
	var hud := GameHud.new()
	add_node(hud)
	await frames(1)
	check(not hud.is_screen_shown(), "not armed: no mark")
	Events.screen_changed.emit(true)
	check(hud.is_screen_shown(), "§8б.11 armed: «ЗАСЛОН» by the health")
	Events.screen_changed.emit(false)
	check(not hud.is_screen_shown(), "spent: gone")
	return true
