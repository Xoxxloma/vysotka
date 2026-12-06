extends TestCase
## The drum controller against docs/features/drum-brawl/design.md, sections 3, 5.5 and 6.
## Time is moved with advance(), so nothing here depends on frames except the
## tests of the keys and of the pause.

const ROULETTE := 0.0
const REVOLVER := 1.0
const BLACK := 6
## Section 3.3 and 3.11.
## The drum as it was (Q-15: the knobs' defaults; the presets put 6 and 1.5).
const COOLDOWN := 10.0
const SPIN_LOCK := 3.0
const DAMAGE_KEY := &"player/damage_scale"
const DAMAGE_TAKEN_KEY := &"player/damage_taken_scale"
## The knobs these tests lean on, at the starting values of the rules.
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0,
	&"drum/spin_cooldown": 3.0,
	&"drum/mode": 0.0,
	&"drum/peek": 0.0,
	&"drum/enabled": 1.0,
	&"drum/start_modules": 3.0,
	&"drum/misfire_per_strong": 0.1,
	&"psychosis/start_accumulated": 0.0,
}


## Collects what the controller sends out.
class Recorder extends RefCounted:
	var fired: Array[Dictionary] = []
	## [text, kind] of every caption.
	var captions: Array[Array] = []
	var denied: int = 0
	var ready: int = 0
	var spun: int = 0
	var changed: int = 0
	## (total, base, accumulated) of every Events.psychosis_changed.
	var psychosis: Array[Vector3] = []
	var modules: Array[StringName] = []
	var tiers: Array[int] = []

	func _init(controller: DrumController) -> void:
		Events.drum_fired.connect(_on_fired)
		Events.caption_requested.connect(_on_caption)
		Events.drum_denied.connect(_on_denied)
		Events.drum_ready.connect(_on_ready)
		Events.drum_spun.connect(_on_spun)
		Events.drum_changed.connect(_on_changed)
		Events.psychosis_changed.connect(_on_psychosis)
		controller.module_cast.connect(_on_module)
		controller.glitch_cast.connect(_on_glitch)

	func _on_fired(result: Dictionary) -> void:
		fired.append(result)

	func _on_caption(text: String, kind: StringName) -> void:
		captions.append([text, kind])

	func _on_denied() -> void:
		denied += 1

	func _on_ready() -> void:
		ready += 1

	func _on_spun() -> void:
		spun += 1

	func _on_changed() -> void:
		changed += 1

	func _on_psychosis(total: float, base: float, accumulated: float) -> void:
		psychosis.append(Vector3(total, base, accumulated))

	func _on_module(id: StringName) -> void:
		modules.append(id)

	func _on_glitch(tier: int) -> void:
		tiers.append(tier)


## Rules §8д.21 (task 13): the bonus of psychosis is 0 by default with the loop;
## these tests are about the bonus (0.5, the old presets) - pinned.
func pinned() -> Dictionary:
	# §8яа (task 22): about the old model of psychosis - its base, its rest.
	return {&"psychosis/bonus_max": 0.5}.merged(OLD_PSYCHOSIS)


func _reset_knobs() -> void:
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## A controller in the tree, not started yet.
func _controller(mode: float = ROULETTE, peek: bool = false) -> DrumController:
	# The drum as it was before the presets (rules §3а: drum/preset -1): these are its tests.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	_reset_knobs()
	Tuning.set_value(&"drum/mode", mode)
	Tuning.set_value(&"drum/peek", 1.0 if peek else 0.0)
	var controller := DrumController.new()
	add_node(controller)
	return controller


## A started run with live enemies in the room.
func _fight(mode: float = ROULETTE, peek: bool = false, seed_value: int = 1) -> DrumController:
	var controller := _controller(mode, peek)
	controller.setup(_rng(seed_value))
	controller.combat_active = true
	return controller


## Enough fight time for the black chamber to load and the cooldown to end.
func _wait_for_glitch(controller: DrumController) -> void:
	controller.advance(40.0)


## The cooldown rule after one drum action: `seconds` of fight, not less.
func _check_cooldown(controller: DrumController, recorder: Recorder, seconds: float, label: String) -> void:
	check(not controller.is_ready(), "%s: the drum is not ready" % label)
	check_near(controller.cooldown_left(), seconds, "%s: cooldown left" % label)
	check_near(controller.cooldown_total(), seconds, "%s: cooldown length" % label)
	var fired := recorder.fired.size()
	var denied := recorder.denied
	var ready := recorder.ready
	check(not controller.fire(), "%s: F during the cooldown does nothing" % label)
	check_eq(recorder.fired.size(), fired, "%s: no shot during the cooldown" % label)
	check_eq(recorder.denied, denied + 1, "%s: F during the cooldown is denied" % label)
	controller.advance(seconds - 0.1)
	check(not controller.is_ready(), "%s: still not ready 0.1 s before the end" % label)
	check_eq(recorder.ready, ready, "%s: no ready signal before the end" % label)
	controller.advance(0.2)
	check(controller.is_ready(), "%s: ready after %s s" % [label, seconds])
	check_eq(recorder.ready, ready + 1, "%s: one ready signal" % label)
	check_near(controller.cooldown_left(), 0.0, "%s: nothing left" % label)
	controller.advance(5.0)
	check_eq(recorder.ready, ready + 1, "%s: the ready signal is not repeated" % label)


func test_knobs_are_registered_with_the_rules_numbers() -> bool:
	_controller()
	for key: StringName in [
		&"drum/cooldown", &"drum/spin_cooldown", &"drum/mode", &"drum/peek", &"drum/enabled",
		&"drum/start_modules", &"drum/misfire_per_strong",
	]:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), KNOBS[key], "`%s` default" % key)
	check(Tuning.has_key(&"psychosis/per_glitch"), "the psychosis knobs are registered too")
	_reset_knobs()
	return true


func test_setup_starts_a_run() -> bool:
	var controller := _controller()
	var recorder := Recorder.new(controller)
	check(not controller.fire(), "nothing fires before the run starts")
	check_eq(recorder.denied, 0, "and nothing is denied")
	controller.setup(_rng(1))
	var starters: Array[StringName] = [&"wave", &"chain", &"stim"]
	check_eq(controller.drum.module_ids(), starters, "the starting drum")
	check(not controller.drum.glitch_loaded, "the run starts with an empty black chamber")
	check_near(controller.psychosis_total(), 9.0, "psychosis starts at the base of 9")
	check_near(controller.psychosis_base(), 9.0, "base 9")
	check_near(controller.psychosis_accumulated(), 0.0, "nothing accumulated")
	check_near(controller.psychosis_bonus(), 0.045, "bonus 4.5 %")
	check(controller.is_ready(), "the drum is ready at the start")
	check_near(controller.cooldown_left(), 0.0, "no cooldown at the start")
	check(not controller.combat_active, "no enemies until the director says so")
	check(not controller.can_act(), "so the drum cannot act yet")
	check_eq(recorder.psychosis.size(), 1, "psychosis is reported once")
	if recorder.psychosis.size() == 1:
		check(recorder.psychosis[0].is_equal_approx(Vector3(9.0, 9.0, 0.0)), "as total 9, base 9, accumulated 0")
	check(recorder.changed >= 1, "the widget is told to redraw")
	_reset_knobs()
	return true


func test_start_modules_knob() -> bool:
	var controller := _controller()
	Tuning.set_value(&"drum/start_modules", 5.0)
	controller.setup(_rng(1))
	check_eq(controller.drum.module_ids().size(), 5, "five starting modules")
	check_near(controller.psychosis_total(), 20.0, "their base is 20")
	Tuning.set_value(&"drum/start_modules", 1.0)
	controller.setup(_rng(1))
	var wave: Array[StringName] = [&"wave"]
	check_eq(controller.drum.module_ids(), wave, "one starting module is the wave")
	_reset_knobs()
	return true


func test_cooldown_after_a_module_shot() -> bool:
	var controller := _fight(REVOLVER)
	var recorder := Recorder.new(controller)
	check(controller.fire(), "the shot goes off")
	check_eq(recorder.fired.size(), 1, "one Events.drum_fired")
	check_eq(recorder.fired[0]["outcome"], &"module", "a module fired")
	check_eq(recorder.fired[0]["module"], &"wave", "the wave from chamber 1")
	check_eq(recorder.fired[0]["chamber"], 0, "chamber 1")
	check(not recorder.fired[0].has("tier"), "no tier on a module shot")
	var wave: Array[StringName] = [&"wave"]
	check_eq(recorder.modules, wave, "module_cast(wave) for ModuleEffects")
	check_eq(recorder.tiers.size(), 0, "no glitch_cast")
	check_eq(recorder.captions, [["Импульс Гарина", &"module"]], "the caption is the module's name")
	_check_cooldown(controller, recorder, COOLDOWN, "module")
	_reset_knobs()
	return true


func test_cooldown_after_a_misfire() -> bool:
	var controller := _fight(REVOLVER)
	var recorder := Recorder.new(controller)
	controller.drum.hammer = 1
	check(controller.fire(), "a shot from an empty chamber is still a shot")
	check_eq(recorder.fired[0]["outcome"], &"misfire", "a misfire")
	check_eq(recorder.captions, [["ОСЕЧКА · пусто", &"misfire"]], "the caption says the chamber was empty")
	check_eq(recorder.modules.size(), 0, "no module_cast on a misfire")
	check_eq(recorder.tiers.size(), 0, "no glitch_cast on a misfire")
	_check_cooldown(controller, recorder, COOLDOWN, "misfire")
	_reset_knobs()
	return true


func test_cooldown_after_a_glitch() -> bool:
	var controller := _fight(REVOLVER)
	_wait_for_glitch(controller)
	check(controller.drum.glitch_loaded, "the glitch is in the black chamber")
	var recorder := Recorder.new(controller)
	controller.drum.hammer = BLACK
	check(controller.fire(), "the black chamber fires")
	check_eq(recorder.fired[0]["outcome"], &"glitch", "a glitch")
	check_eq(recorder.fired[0]["chamber"], BLACK, "from the black chamber")
	check_eq(recorder.fired[0]["tier"], 0, "tier 0 at psychosis 9")
	check_eq(recorder.captions, [["СБОЙ · слепота", &"glitch"]], "the caption says what the glitch of psychosis 9 does")
	var tiers: Array[int] = [0]
	check_eq(recorder.tiers, tiers, "glitch_cast(0) for Glitches")
	check_eq(recorder.modules.size(), 0, "no module_cast on a glitch")
	check(not controller.drum.glitch_loaded, "the glitch is spent")
	_check_cooldown(controller, recorder, COOLDOWN, "glitch")
	_reset_knobs()
	return true


func test_cooldown_after_a_dry_click() -> bool:
	var controller := _fight(REVOLVER)
	var recorder := Recorder.new(controller)
	check(controller.dry_click(), "the dry click works on a ready revolver")
	check_eq(recorder.fired.size(), 1, "one Events.drum_fired")
	check_eq(recorder.fired[0]["outcome"], &"skip", "a skip")
	check_eq(recorder.fired[0]["module"], &"wave", "the wave was under the hammer")
	check_eq(recorder.fired[0]["chamber"], 0, "chamber 1 was skipped")
	check_eq(recorder.captions, [["ПРОПУСК", &"skip"]], "the caption")
	check_eq(recorder.modules.size(), 0, "a skipped module does nothing")
	check_eq(controller.drum.hammer, 1, "the drum turned by one")
	_check_cooldown(controller, recorder, COOLDOWN, "dry click")
	_reset_knobs()
	return true


func test_roulette_shot_and_its_cooldown() -> bool:
	var controller := _fight(ROULETTE, false, 5)
	var recorder := Recorder.new(controller)
	check(controller.fire(), "the roulette shot goes off")
	check_eq(recorder.fired.size(), 1, "one Events.drum_fired")
	var outcome: StringName = recorder.fired[0]["outcome"]
	check(outcome == &"module" or outcome == &"misfire", "a module or a misfire (no glitch yet): %s" % outcome)
	check_eq(recorder.captions.size(), 1, "one caption")
	check_eq(recorder.modules.size(), 1 if outcome == &"module" else 0, "module_cast only when a module fired")
	_check_cooldown(controller, recorder, COOLDOWN, "roulette")
	_reset_knobs()
	return true


func test_click_and_spin_do_not_work_in_roulette() -> bool:
	var controller := _fight(ROULETTE)
	var recorder := Recorder.new(controller)
	check(not controller.dry_click(), "Q does nothing in roulette")
	check(not controller.spin(), "R does nothing in roulette")
	check_eq(recorder.denied, 2, "both presses are denied")
	check_eq(recorder.fired.size(), 0, "nothing fired")
	check_eq(recorder.spun, 0, "nothing spun")
	check_eq(recorder.captions.size(), 0, "no caption")
	check(controller.is_ready(), "the drum is still ready: no cooldown was spent")
	check_eq(controller.drum.hammer, 0, "the hammer did not move")
	check(controller.fire(), "F works")
	_reset_knobs()
	return true


func test_click_and_spin_need_a_ready_drum() -> bool:
	var controller := _fight(REVOLVER)
	var recorder := Recorder.new(controller)
	controller.fire()
	check(not controller.dry_click(), "no dry click during the cooldown")
	check(not controller.spin(), "no spin during the cooldown")
	check_eq(recorder.denied, 2, "both are denied")
	check_eq(controller.drum.hammer, 1, "the hammer stayed where the shot left it")
	check_near(controller.cooldown_left(), COOLDOWN, "the cooldown was not touched")
	controller.advance(COOLDOWN + 0.1)
	check(controller.dry_click(), "the dry click works when the drum is ready")
	check(not controller.spin(), "and its cooldown blocks the spin")
	controller.advance(COOLDOWN + 0.1)
	check(controller.spin(), "the spin works when the drum is ready")
	check_eq(recorder.spun, 1, "one Events.drum_spun")
	_reset_knobs()
	return true


func test_spin_locks_the_drum_for_3_seconds() -> bool:
	var controller := _fight(REVOLVER, true, 3)
	var recorder := Recorder.new(controller)
	check(controller.hammer_visible(), "peeking shows the hammer")
	check(controller.forecast()["exact"], "and the number tells the truth about the chamber")
	check(controller.spin(), "the spin goes off")
	check_eq(recorder.spun, 1, "Events.drum_spun")
	check_eq(recorder.fired.size(), 0, "a spin is not a shot")
	check_eq(recorder.captions.size(), 0, "and has no caption")
	check_eq(controller.last_spin["chamber"], 0, "the spin left chamber 1")
	check_eq(controller.last_spin["module"], &"wave", "with the wave in it")
	check(not controller.hammer_visible(), "the highlight goes off after the spin")
	check(not controller.forecast()["exact"], "the number is the share over the drum again")
	check_near(controller.cooldown_left(), SPIN_LOCK, "locked for 3 s")
	check_near(controller.cooldown_total(), SPIN_LOCK, "the ring runs over 3 s")
	check(not controller.fire(), "F is locked")
	check(not controller.dry_click(), "Q is locked")
	check(not controller.spin(), "R is locked")
	check_eq(recorder.denied, 3, "three denied presses")
	controller.advance(SPIN_LOCK - 0.1)
	check(not controller.is_ready(), "still locked at 2.9 s")
	controller.advance(0.2)
	check(controller.is_ready(), "ready after 3 s")
	check_eq(recorder.ready, 1, "Events.drum_ready")
	check(not controller.hammer_visible(), "the highlight stays off until the next F or Q")
	var landed := controller.drum.hammer
	check(controller.fire(), "the shot after the spin")
	check_eq(recorder.fired[0]["chamber"], landed, "comes from where the hammer landed")
	check(controller.hammer_visible(), "and brings the highlight back")
	check_near(controller.cooldown_total(), COOLDOWN, "the shot starts the full cooldown")
	_reset_knobs()
	return true


func test_dry_click_brings_the_highlight_back() -> bool:
	var controller := _fight(REVOLVER, true, 4)
	controller.spin()
	controller.advance(SPIN_LOCK + 0.1)
	check(not controller.hammer_visible(), "hidden after the spin")
	check(controller.dry_click(), "the dry click")
	check(controller.hammer_visible(), "brings the highlight back")
	_reset_knobs()
	return true


func test_nothing_works_without_enemies() -> bool:
	var controller := _controller(REVOLVER)
	controller.setup(_rng(1))
	var recorder := Recorder.new(controller)
	check(not controller.fire(), "F does nothing in an empty room")
	check(not controller.dry_click(), "Q does nothing in an empty room")
	check(not controller.spin(), "R does nothing in an empty room")
	check_eq(recorder.fired.size(), 0, "nothing fired")
	check_eq(recorder.spun, 0, "nothing spun")
	check_eq(controller.drum.hammer, 0, "the hammer did not move")
	check(controller.is_ready(), "no cooldown was spent")
	var changed := recorder.changed
	controller.combat_active = true
	check_eq(recorder.changed, changed + 1, "the widget is told when enemies appear")
	check(controller.fire(), "with enemies F works")
	_reset_knobs()
	return true


func test_timers_stand_without_enemies() -> bool:
	var controller := _fight(REVOLVER)
	var recorder := Recorder.new(controller)
	controller.fire()
	var recharge := controller.recharge_left()
	controller.combat_active = false
	controller.advance(100.0)
	check_near(controller.cooldown_left(), COOLDOWN, "the cooldown stands in an empty room")
	check_near(controller.recharge_left(), recharge, "the black chamber recharge stands too")
	check(not controller.drum.glitch_loaded, "no glitch appeared")
	check_eq(recorder.ready, 0, "the drum did not become ready")
	controller.combat_active = true
	controller.advance(4.0)
	check_near(controller.cooldown_left(), COOLDOWN - 4.0, "with enemies the cooldown runs")
	check_near(controller.recharge_left(), recharge - 4.0, "and the recharge")
	_reset_knobs()
	return true


func test_black_chamber_recharge_from_the_start_of_the_run() -> bool:
	# Section 5.5: 30 s at 0, 8 s at 100, linear; psychosis 9 at the start: 28.02 s.
	var controller := _fight(REVOLVER)
	var recorder := Recorder.new(controller)
	check_near(controller.recharge_total(), 28.02, "28.02 s at the starting psychosis of 9")
	# Psychosis grows right away: the running recharge keeps its time.
	controller.add_psychosis(91.0)
	check_near(controller.psychosis_total(), 100.0, "psychosis is 100 now")
	controller.advance(27.9)
	check(not controller.drum.glitch_loaded, "no glitch at 27.9 s")
	var changed := recorder.changed
	controller.advance(0.2)
	check(controller.drum.glitch_loaded, "the glitch appears at 28.02 s")
	check_eq(recorder.changed, changed + 1, "the widget is told")
	check_near(controller.recharge_left(), 0.0, "nothing left to recharge")
	controller.advance(200.0)
	check(controller.drum.glitch_loaded, "the glitch waits")
	check_near(controller.recharge_left(), 0.0, "and no second one is on its way")
	_reset_knobs()
	return true


func test_recharge_after_a_glitch_goes_by_psychosis_then() -> bool:
	var controller := _fight(REVOLVER)
	_wait_for_glitch(controller)
	controller.add_psychosis(29.0)
	check_near(controller.psychosis_total(), 38.0, "psychosis 38 before the glitch")
	controller.drum.hammer = BLACK
	controller.fire()
	# The glitch added 12: the recharge starts at 50, the middle of the scale.
	check_near(controller.psychosis_total(), 50.0, "psychosis 50 after the glitch")
	check_near(controller.recharge_total(), 19.0, "19 s at psychosis 50")
	check_near(controller.recharge_left(), 19.0, "the recharge has just started")
	controller.relieve_rest()
	check_near(controller.psychosis_total(), 25.0, "psychosis fell to 25")
	controller.advance(18.9)
	check(not controller.drum.glitch_loaded, "no glitch at 18.9 s")
	controller.advance(0.2)
	check(controller.drum.glitch_loaded, "the glitch is back at 19 s, whatever psychosis did meanwhile")
	_reset_knobs()
	return true


func test_recharge_is_8_seconds_at_full_psychosis() -> bool:
	var controller := _fight(REVOLVER)
	_wait_for_glitch(controller)
	controller.add_psychosis(91.0)
	controller.drum.hammer = BLACK
	controller.fire()
	check_near(controller.psychosis_total(), 100.0, "psychosis 100")
	check_near(controller.recharge_total(), 8.0, "8 s at 100")
	controller.advance(7.9)
	check(not controller.drum.glitch_loaded, "no glitch at 7.9 s")
	controller.advance(0.2)
	check(controller.drum.glitch_loaded, "the glitch is back at 8 s")
	_reset_knobs()
	return true


func test_dry_click_keeps_the_glitch_and_the_recharge() -> bool:
	var controller := _fight(REVOLVER)
	_wait_for_glitch(controller)
	controller.drum.hammer = BLACK
	var recorder := Recorder.new(controller)
	check(controller.dry_click(), "the black chamber is skipped")
	check_eq(recorder.fired[0]["content"], &"glitch", "the glitch was under the hammer")
	check(controller.drum.glitch_loaded, "the glitch stays")
	check_near(controller.recharge_left(), 0.0, "no new recharge")
	check_near(controller.psychosis_total(), 9.0, "a skipped glitch adds no psychosis")
	check_eq(recorder.tiers.size(), 0, "and casts nothing")
	_reset_knobs()
	return true


func test_tier_is_taken_before_the_glitch_adds_psychosis() -> bool:
	# Start at 9 + 25 = 34. Glitches come at 34, 46, 58, 70: tiers 0, 1, 1, 2.
	var controller := _controller(REVOLVER)
	Tuning.set_value(&"psychosis/start_accumulated", 25.0)
	controller.setup(_rng(1))
	controller.combat_active = true
	var recorder := Recorder.new(controller)
	check_near(controller.psychosis_total(), 34.0, "the session starts at 34")
	var before: Array[float] = [34.0, 46.0, 58.0, 70.0]
	var expected: Array[int] = [0, 1, 1, 2]
	for i in expected.size():
		_wait_for_glitch(controller)
		check_near(controller.psychosis_total(), before[i], "glitch %d comes at psychosis %s" % [i + 1, before[i]])
		controller.drum.hammer = BLACK
		check(controller.fire(), "glitch %d fires" % (i + 1))
		check_eq(recorder.fired[i]["outcome"], &"glitch", "shot %d is a glitch" % (i + 1))
		check_eq(recorder.fired[i]["tier"], expected[i], "glitch %d: the tier in Events.drum_fired" % (i + 1))
		check_near(controller.psychosis_total(), before[i] + 12.0, "glitch %d adds 12 afterwards" % (i + 1))
	check_eq(recorder.tiers, expected, "glitch_cast carried the same tiers")
	_reset_knobs()
	return true


func test_psychosis_modifiers_on_both_keys() -> bool:
	var controller := _controller()
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.0, "plain damage before the run")
	check_near(Tuning.f(DAMAGE_TAKEN_KEY, 1.0), 1.0, "plain incoming damage before the run")
	controller.setup(_rng(1))
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.045, "damage x1.045 at psychosis 9")
	check_near(Tuning.f(DAMAGE_TAKEN_KEY, 1.0), 1.0 / 1.045, "incoming damage / 1.045")
	controller.add_psychosis(91.0)
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.5, "+50 % damage at 100")
	check_near(Tuning.f(DAMAGE_TAKEN_KEY, 1.0), 1.0 / 1.5, "-33 % incoming damage at 100")
	controller.relieve_rest()
	check_near(controller.psychosis_total(), 75.0, "a rest takes 25")
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.375, "damage x1.375 at 75")
	check_near(Tuning.f(DAMAGE_TAKEN_KEY, 1.0), 1.0 / 1.375, "incoming / 1.375 at 75")
	controller.install(1, &"heartburst")
	check_near(controller.psychosis_total(), 83.0, "a handmade module adds 8 to the base")
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.415, "damage follows the install")
	check_near(PlayerDamage.scale(), 1.415, "and it is what the player's hits are scaled by")
	_reset_knobs()
	return true


func test_glitch_changes_the_modifiers() -> bool:
	var controller := _fight(REVOLVER)
	_wait_for_glitch(controller)
	controller.drum.hammer = BLACK
	controller.fire()
	check_near(controller.psychosis_total(), 21.0, "9 + 12 after the glitch")
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.105, "damage x1.105 at 21")
	check_near(Tuning.f(DAMAGE_TAKEN_KEY, 1.0), 1.0 / 1.105, "incoming / 1.105 at 21")
	_reset_knobs()
	return true


func test_modifiers_go_with_the_controller() -> bool:
	var controller := _controller()
	controller.setup(_rng(1))
	controller.add_psychosis(91.0)
	check(Tuning.has_modifiers(DAMAGE_KEY), "a modifier on the damage key")
	check(Tuning.has_modifiers(DAMAGE_TAKEN_KEY), "a modifier on the incoming damage key")
	controller.free()
	check(not Tuning.has_modifiers(DAMAGE_KEY), "gone from the damage key with the controller")
	check(not Tuning.has_modifiers(DAMAGE_TAKEN_KEY), "gone from the incoming damage key")
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.0, "plain damage again")
	check_near(Tuning.f(DAMAGE_TAKEN_KEY, 1.0), 1.0, "plain incoming damage again")
	_reset_knobs()
	return true


func test_psychosis_changes_are_reported() -> bool:
	var controller := _fight()
	var recorder := Recorder.new(controller)
	check_near(controller.add_psychosis(10.0), 10.0, "a mad module adds 10")
	check_eq(recorder.psychosis.size(), 1, "one report")
	check(recorder.psychosis[0].is_equal_approx(Vector3(19.0, 9.0, 10.0)), "total 19, base 9, accumulated 10")
	check_near(controller.relieve_rest(), 10.0, "a rest takes the 10 there are")
	check_eq(recorder.psychosis.size(), 2, "a second report")
	check(recorder.psychosis[1].is_equal_approx(Vector3(9.0, 9.0, 0.0)), "back to the base")
	check_near(controller.relieve_rest(), 0.0, "nothing left to take")
	check_eq(recorder.psychosis.size(), 2, "no report without a change")
	check_near(controller.add_psychosis(500.0), 91.0, "accumulated stops at 100 - 9")
	check_near(controller.psychosis_total(), 100.0, "psychosis 100")
	_reset_knobs()
	return true


func test_install_refits_psychosis() -> bool:
	var controller := _fight()
	controller.add_psychosis(500.0)
	var recorder := Recorder.new(controller)
	check(controller.can_install(1, &"heartburst"), "an empty chamber takes the module")
	check(not controller.can_install(BLACK, &"heartburst"), "the black chamber does not")
	check(not controller.can_install(1, &"wave"), "a module already in the drum is refused")
	check_eq(controller.install(1, &"heartburst"), &"", "an empty chamber gives nothing back")
	check_near(controller.psychosis_base(), 17.0, "the base is 17 at once")
	check_near(controller.psychosis_accumulated(), 83.0, "accumulated is cut to 100 - 17")
	check_near(controller.psychosis_total(), 100.0, "psychosis stays 100")
	check(recorder.changed >= 1, "the widget is told about the install")
	check_eq(recorder.psychosis.size(), 1, "the new base is reported")
	check_eq(controller.install(0, &"rage"), &"wave", "a taken chamber gives back the old module")
	check_near(controller.psychosis_base(), 17.0, "normal for normal: the base is the same")
	_reset_knobs()
	return true


func test_drum_switched_off() -> bool:
	# Section 3.8: nothing works, psychosis is 0.
	var controller := _controller(REVOLVER)
	Tuning.set_value(&"drum/enabled", 0.0)
	controller.setup(_rng(1))
	controller.combat_active = true
	var recorder := Recorder.new(controller)
	check(not controller.is_enabled(), "the drum is off")
	check(not controller.fire(), "F does not work")
	check(not controller.dry_click(), "Q does not work")
	check(not controller.spin(), "R does not work")
	check_eq(recorder.fired.size(), 0, "nothing fired")
	check_eq(recorder.denied, 0, "not even a denied sound")
	check_eq(recorder.captions.size(), 0, "no caption")
	check_near(controller.psychosis_total(), 0.0, "psychosis is 0")
	check_near(controller.psychosis_base(), 0.0, "base 0")
	check_near(controller.psychosis_accumulated(), 0.0, "accumulated 0")
	check_near(controller.psychosis_bonus(), 0.0, "no bonus")
	check_near(controller.add_psychosis(10.0), 0.0, "nothing accumulates")
	check_near(controller.psychosis_total(), 0.0, "psychosis is still 0")
	check(not Tuning.has_modifiers(DAMAGE_KEY), "no modifier on the damage key")
	check(not Tuning.has_modifiers(DAMAGE_TAKEN_KEY), "no modifier on the incoming damage key")
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.0, "plain damage")
	var recharge := controller.recharge_left()
	controller.advance(100.0)
	check_near(controller.recharge_left(), recharge, "the black chamber does not recharge")
	check(not controller.drum.glitch_loaded, "no glitch appears")
	_reset_knobs()
	return true


func test_switching_the_drum_off_and_on_in_a_run() -> bool:
	var controller := _fight()
	controller.add_psychosis(91.0)
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.5, "+50 % with the drum on")
	var recorder := Recorder.new(controller)
	Tuning.set_value(&"drum/enabled", 0.0)
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.0, "the modifier is taken off the damage key")
	check_near(Tuning.f(DAMAGE_TAKEN_KEY, 1.0), 1.0, "and off the incoming damage key")
	check(not Tuning.has_modifiers(DAMAGE_KEY), "no modifier left")
	check_near(controller.psychosis_total(), 0.0, "psychosis reads 0")
	check_eq(recorder.psychosis.size(), 1, "the interface is told")
	if recorder.psychosis.size() == 1:
		check(recorder.psychosis[0].is_equal_approx(Vector3.ZERO), "psychosis 0, base 0, accumulated 0")
	check(recorder.changed >= 1, "the widget is told to redraw")
	check(not controller.fire(), "F does not work")
	Tuning.set_value(&"drum/enabled", 1.0)
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.5, "switched back on: the bonus is back")
	check_near(controller.psychosis_total(), 100.0, "and psychosis with it")
	check(controller.fire(), "F works again")
	_reset_knobs()
	return true


func test_captions_name_the_module_that_fired() -> bool:
	var controller := _controller(REVOLVER)
	Tuning.set_value(&"drum/start_modules", 5.0)
	controller.setup(_rng(1))
	controller.combat_active = true
	var recorder := Recorder.new(controller)
	# Chambers 1..5 hold wave, casing, chain, ram, stim; none of them is strong.
	var names: Array[String] = ["Импульс Гарина", "Панцирь", "Разрядник", "Таран", "Стимулятор"]
	var ids: Array[StringName] = [&"wave", &"casing", &"chain", &"ram", &"stim"]
	for i in names.size():
		check(controller.fire(), "shot %d" % (i + 1))
		controller.advance(COOLDOWN + 0.1)
		check_eq(recorder.captions[i], [names[i], &"module"], "caption of shot %d" % (i + 1))
	check_eq(recorder.modules, ids, "module_cast went out for each of them, in order")
	check(controller.fire(), "the empty sixth chamber")
	check_eq(recorder.captions[5], ["ОСЕЧКА · пусто", &"misfire"], "is a misfire of an empty chamber")
	_reset_knobs()
	return true


func test_misfire_tax_knob_reaches_the_drum() -> bool:
	var controller := _fight(REVOLVER)
	controller.install(1, &"uppercut")
	Tuning.set_value(&"drum/misfire_per_strong", 1.0)
	var recorder := Recorder.new(controller)
	check(controller.fire(), "the shot")
	check_eq(recorder.fired[0]["outcome"], &"misfire", "one strong module at 100 % per strong: a misfire")
	check_eq(recorder.fired[0]["module"], &"wave", "of the wave")
	check_eq(recorder.modules.size(), 0, "the module was not cast")
	check_near(controller.forecast()["chance"], 1.0, "and the widget number says 100 %")
	_reset_knobs()
	return true


func test_forecast_follows_mode_and_peek() -> bool:
	var controller := _fight(ROULETTE)
	check(not controller.forecast()["exact"], "roulette: only the share")
	check_near(controller.forecast()["chance"], 4.0 / 7.0, "3 empty + the black one of 7")
	Tuning.set_value(&"drum/mode", REVOLVER)
	check(not controller.forecast()["exact"], "revolver without peeking: still the share")
	check(not controller.hammer_visible(), "and no hammer")
	Tuning.set_value(&"drum/peek", 1.0)
	check(controller.forecast()["exact"], "revolver with peeking: the truth")
	check_near(controller.forecast()["chance"], 0.0, "the wave under the hammer never misfires")
	check(controller.hammer_visible(), "the hammer is shown")
	_reset_knobs()
	return true


func test_keys_drive_the_drum() -> bool:
	var controller := _fight(REVOLVER)
	var recorder := Recorder.new(controller)
	Input.action_press(&"drum_fire")
	await physics_frames(3)
	Input.action_release(&"drum_fire")
	check_eq(recorder.fired.size(), 1, "F fired once")
	check_eq(recorder.fired[0]["outcome"], &"module", "the wave")
	controller.advance(COOLDOWN + 0.1)
	Input.action_press(&"drum_click")
	await physics_frames(3)
	Input.action_release(&"drum_click")
	check_eq(recorder.fired.size(), 2, "Q clicked once")
	check_eq(recorder.fired[1]["outcome"], &"skip", "a skip")
	controller.advance(COOLDOWN + 0.1)
	Input.action_press(&"drum_spin")
	await physics_frames(3)
	Input.action_release(&"drum_spin")
	check_eq(recorder.spun, 1, "R spun once")
	await physics_frames(2)
	_reset_knobs()
	return true


func test_keys_are_not_read_when_input_is_off() -> bool:
	var controller := _fight(REVOLVER)
	var recorder := Recorder.new(controller)
	controller.input_enabled = false
	Input.action_press(&"drum_fire")
	await physics_frames(3)
	Input.action_release(&"drum_fire")
	check_eq(recorder.fired.size(), 0, "F is not read")
	check_eq(recorder.denied, 0, "and not denied")
	check(controller.fire(), "a direct call still works")
	await physics_frames(2)
	_reset_knobs()
	return true


func test_node_stands_while_the_tree_is_paused() -> bool:
	var controller := _fight(REVOLVER)
	controller.fire()
	tree.paused = true
	await physics_frames(12)
	var paused_left := controller.cooldown_left()
	tree.paused = false
	check_near(paused_left, COOLDOWN, "the cooldown stands on pause")
	await physics_frames(12)
	check(controller.cooldown_left() < COOLDOWN - 0.1, "and runs again after it: %s" % controller.cooldown_left())
	check(controller.cooldown_left() > COOLDOWN - 0.5, "by frames, not by leaps: %s" % controller.cooldown_left())
	_reset_knobs()
	return true


func test_captions_say_why_a_shot_misfired_and_what_a_glitch_does() -> bool:
	# Rules, section 10.5.
	check_eq(DrumController.shot_caption({"outcome": &"misfire", "module": &"", "chamber": 1}),
		"ОСЕЧКА · пусто", "an empty chamber")
	check_eq(DrumController.shot_caption({"outcome": &"misfire", "module": &"", "chamber": BLACK}),
		"ОСЕЧКА · пусто", "the black chamber with no glitch is empty too")
	check_eq(DrumController.shot_caption({"outcome": &"misfire", "module": &"rage", "chamber": 3}),
		"ОСЕЧКА · Ярость", "the tax names the module that misfired")
	var names: Array[String] = ["СБОЙ · слепота", "СБОЙ · ток", "СБОЙ · ток + ярость"]
	for tier in 3:
		check_eq(DrumController.shot_caption({"outcome": &"glitch", "module": &"", "chamber": BLACK, "tier": tier}),
			names[tier], "a glitch of tier %d" % tier)
	check_eq(DrumController.shot_caption({"outcome": &"module", "module": &"chain", "chamber": 2}),
		"Разрядник", "a module that went off is named")
	# A real misfire by the tax: 100 % for one strong module.
	var controller := _fight(REVOLVER)
	Tuning.set_value(&"drum/misfire_per_strong", 1.0)
	controller.install(1, &"uppercut")
	var recorder := Recorder.new(controller)
	controller.drum.hammer = 1
	check(controller.fire(), "the uppercut is fired")
	check_eq(recorder.captions, [["ОСЕЧКА · Апперкот", &"misfire"]], "and misfires by the tax")
	# A real glitch at psychosis 9 + 61 = 70: shock and enraged enemies.
	controller.advance(COOLDOWN + 0.1)
	controller.add_psychosis(61.0)
	_wait_for_glitch(controller)
	controller.drum.hammer = BLACK
	check(controller.fire(), "the black chamber fires")
	check_eq(recorder.captions[1], ["СБОЙ · ток + ярость", &"glitch"], "the glitch of psychosis 70")
	_reset_knobs()
	return true


func cleanup() -> void:
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
	Tuning.set_value(&"drum/preset", 1.0)
