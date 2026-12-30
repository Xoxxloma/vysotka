extends TestCase
## The rewards' drum (§8б.1-6): the run starts with the wave alone, the empty chambers skipped, no tax
## (§8яу.1: six chambers, no cursed one); a passive augment's chamber misfires.

const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const COOLDOWN := 6.0
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": COOLDOWN,
	&"drum/cooldown_scale": 1.0,
	&"drum/enabled": 1.0,
	&"drum/misfire_per_strong": 0.0,
	&"psychosis/start_accumulated": 0.0,
	&"psychosis/gain_scale": 1.0,
}


## What the drum sends out.
class Recorder extends RefCounted:
	var fired: Array[ShotResult] = []
	var captions: Array[Array] = []
	var modules: Array[StringName] = []
	var glitches: int = 0

	func _init(controller: DrumController) -> void:
		Events.drum_fired.connect(func(result: ShotResult) -> void: fired.append(result))
		Events.caption_requested.connect(func(text: String, kind: StringName) -> void: captions.append([text, kind, 1.0]))
		Events.caption_requested_for.connect(func(text: String, kind: StringName, seconds: float) -> void: captions.append([text, kind, seconds]))
		controller.module_cast.connect(func(id: StringName) -> void: modules.append(id))


## The knobs a test here moves besides KNOBS.
const MOVED: Array[StringName] = [&"drum/misfire_per_strong", &"psychosis/gain_scale"]

## Their bases before the test (null: not read yet), put back by cleanup() for the next files.
var _bases_was: Dictionary = {}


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
	keys.append_array(MOVED)
	for key in keys:
		_bases_was[key] = Tuning.base(key, 0.0) if Tuning.has_key(key) else null

func _drum(seed_value: int = 1) -> DrumController:
	_remember_bases()
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	var controller := DrumController.new()
	add_node(controller)
	LoopDrum.start(controller, seed_value)
	# The loop's numbers went on as it began: the test's own stand after.
	Tuning.set_value(&"drum/cooldown", COOLDOWN)
	return controller


## A shot as soon as the drum is ready.
func _shot(controller: DrumController) -> Dictionary:
	controller.advance(controller.cooldown_left() + 0.01)
	var before := controller.drum.hammer
	check(controller.fire(), "a shot from chamber %d" % (before + 1))
	return {}


func _after() -> void:
	Tuning.set_value(&"psychosis/gain_scale", 1.0)


func test_the_run_starts_with_the_wave_alone_in_six() -> bool:
	var controller := _drum()
	var recorder := Recorder.new(controller)
	check(controller.rewards(), "the rewards' drum")
	var drum := controller.drum
	check_eq(drum.chamber_count(), 6, "§8яу.1 six chambers")
	check_eq(drum.module_at(0), &"wave", "§8б.2 the wave in chamber 1")
	for chamber in range(1, 6):
		check(drum.is_empty_chamber(chamber), "§8б.2 chamber %d empty" % (chamber + 1))
	check_eq(drum.module_ids(), [&"wave"] as Array[StringName], "one augment")
	check(not controller.is_drawn(), "§8б.5 the next chamber known always")
	# The empty chambers are skipped: every shot is the wave.
	for i in 5:
		_shot(controller)
	check_eq(recorder.modules, [&"wave", &"wave", &"wave", &"wave", &"wave"] as Array[StringName], "§8б.1 the empty ones skipped: the wave each time")
	check_near(controller.cooldown_left(), COOLDOWN, "each a full cooldown")
	_after()
	return true


func test_no_misfire_tax() -> bool:
	# §8б.2: no misfire tax even with the knob up.
	var controller := _drum()
	Tuning.set_value(&"drum/misfire_per_strong", 1.0)
	var recorder := Recorder.new(controller)
	controller.install(1, &"stun")
	for i in 4:
		_shot(controller)
	check_eq(recorder.modules.size(), 4, "§8б.2 no tax: every module went off")
	Tuning.set_value(&"drum/misfire_per_strong", 0.0)
	_after()
	return true


## §8б.9: a passive augment goes into an empty chamber, not over the wave; its misfire (with no firing chamber,
## §8яу.51) - test_drum_loop.
func test_a_passive_augment_goes_into_an_empty_chamber() -> bool:
	var controller := _drum()
	check(controller.can_install(1, &"nozzle"), "a passive one into an empty chamber")
	check(not controller.can_install(0, &"nozzle"), "§8б.9 not over the wave while an empty one is there")
	check(not controller.can_install(6, &"nozzle"), "§8яу.1 no seventh chamber")
	check_eq(controller.install(1, &"nozzle"), ModuleDb.NONE, "nothing pushed out")
	check(controller.drum.is_passive_chamber(1), "chamber 2 passive")
	_after()
	return true


## Rules §8б.15-16: the «Рекуператор» cut - in the loop down to `drum/shot_gap` (§8в.5); the gain of
## psychosis and an unscaled add.
func test_the_cooldown_cut_and_the_gain_of_psychosis() -> bool:
	var controller := _drum()
	_shot(controller)
	check_near(controller.cut_cooldown(0.3), 0.3, "a cut of 0.3")
	check_near(controller.cooldown_left(), COOLDOWN - 0.3, "6 - 0.3 left")
	var gap := Tuning.f(&"drum/shot_gap", 0.0)
	check_near(controller.cut_cooldown(10.0), COOLDOWN - 0.3 - gap, "§8в.5 the loop: no 4 s floor, all cut but the gap between two shots")
	controller.advance(gap)
	check(controller.is_ready(), "ready as the gap is over")
	check_near(controller.cut_cooldown(1.0), 0.0, "nothing to cut when ready")
	Tuning.set_value(&"psychosis/gain_scale", 0.75)
	check_near(controller.add_psychosis(10.0), 7.5, "psychosis/gain_scale 0.75: 10 adds 7.5")
	check_near(controller.add_psychosis(15.0, false), 15.0, "unscaled: 15 as it is")
	_after()
	return true


## Rules §8як.8: the drum on the HUD - the run's chamber in its own round, a place on the circle a place of the drum, by
## what stands in it (§8яу.1: no cursed one).
func test_the_widget_shows_the_run_s_chamber_and_its_places() -> bool:
	var controller := _drum()
	var widget := DrumWidget.new()
	add_node(widget)
	widget.size = Vector2(160.0, 160.0)
	widget.bind(controller)
	await frames(1)
	check_eq(widget.own.module(), &"wave", "§8яяг the wave in its round")
	check_eq(widget.places().size(), controller.drum.slots().size(), "a place each")
	check_eq(widget.place_kind(0), &"empty", "§8б.20 an empty one grey")
	controller.install(1, &"nozzle")
	check_eq(widget.place_kind(0), &"passive", "§8б.20 a passive one: the nut")
	check_eq(widget.own.module(), &"wave", "the round as it was")
	check(GameHud.controls_text(true).contains("E — подобрать") and not GameHud.controls_text(true).contains("подобрать модуль"), "the lead: «E — подобрать» with the rewards")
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
