extends TestCase
## The drum controller against docs/features/drum-brawl/design.md, sections 3 and 5, in
## the game's drum (the loop of §8в with the rewards' drum of §8б: the wave in chamber 1,
## five empty ones skipped; §8яу.1: no black chamber). Time is moved with advance(), so
## nothing here depends on frames except the tests of the keys and of the pause.

const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")
## Section 3.3: the cooldown these tests set (the loop's own scale 1: the seconds as set).
const COOLDOWN := 10.0
## The knobs these tests lean on, set after the run's start (its numbers laid first).
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": COOLDOWN,
	&"drum/cooldown_scale": 1.0,
	&"drum/enabled": 1.0,
	&"psychosis/start_accumulated": 0.0,
}


## KNOBS pinned: put back after each test (drum/cooldown is no default of theirs).
## Вариант без вертушки (§8в п.48, `drum/wheel` 0): курок идёт по каморам, пассивная осекается (§8в.8),
## Q тянет камору (§8яу.12) - под вертушкой этого нет (п.49-52).
func pinned() -> Dictionary:
	return KNOBS.merged({&"drum/wheel": 0.0})


## Collects what the controller sends out.
class Recorder extends RefCounted:
	var fired: Array[ShotResult] = []
	## [text, kind] of every caption.
	var captions: Array[Array] = []
	var denied: int = 0
	var ready: int = 0
	var spun: int = 0
	var changed: int = 0
	## (total, base, accumulated) of every Events.psychosis_changed.
	var psychosis: Array[Vector3] = []
	var modules: Array[StringName] = []

	func _init(controller: DrumController) -> void:
		Events.drum_fired.connect(_on_fired)
		Events.caption_requested.connect(_on_caption)
		Events.drum_denied.connect(_on_denied)
		Events.drum_ready.connect(_on_ready)
		Events.drum_spun.connect(_on_spun)
		Events.drum_changed.connect(_on_changed)
		Events.psychosis_changed.connect(_on_psychosis)
		controller.module_cast.connect(_on_module)

	func _on_fired(result: ShotResult) -> void:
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


func _reset_knobs() -> void:
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])


## A controller in the tree, not started yet.
func _controller() -> DrumController:
	_reset_knobs()
	var controller := DrumController.new()
	add_node(controller)
	return controller


## A started run of the game's drum with live enemies in the room.
func _fight(seed_value: int = 1) -> DrumController:
	var controller := _controller()
	LoopDrum.start(controller, seed_value)
	_reset_knobs()
	check(LoopDrum.is_game_drum(controller), "control: the game's drum")
	return controller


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


func test_setup_starts_a_run() -> bool:
	var controller := _controller()
	var recorder := Recorder.new(controller)
	check(not controller.fire(), "nothing fires before the run starts")
	check_eq(recorder.denied, 0, "and nothing is denied")
	LoopDrum.start(controller, 1)
	controller.combat_active = false
	check_eq(controller.drum.module_ids(), [&"wave"] as Array[StringName], "§8б.2 the starting drum: the wave")
	check(controller.is_ready(), "the drum is ready at the start")
	check_near(controller.cooldown_left(), 0.0, "no cooldown at the start")
	check(not controller.can_act(), "no enemies until the director says so: the drum cannot act yet")
	check(recorder.changed >= 1, "the widget is told to redraw")
	return true


func test_cooldown_after_a_module_shot() -> bool:
	var controller := _fight()
	var recorder := Recorder.new(controller)
	check(controller.fire(), "the shot goes off")
	check_eq(recorder.fired.size(), 1, "one Events.drum_fired")
	check_eq(recorder.fired[0].outcome, &"module", "a module fired")
	check_eq(recorder.fired[0].module, &"wave", "the wave from chamber 1")
	check_eq(recorder.fired[0].chamber, 0, "chamber 1")
	check_eq(recorder.modules, [&"wave"] as Array[StringName], "module_cast(wave) for ModuleEffects")
	check_eq(recorder.captions, [["Импульс Гарина", &"module"]], "the caption is the module's name")
	_check_cooldown(controller, recorder, COOLDOWN, "module")
	return true


func test_nothing_works_without_enemies() -> bool:
	var controller := _controller()
	LoopDrum.start(controller, 1)
	controller.combat_active = false
	var recorder := Recorder.new(controller)
	check(not controller.fire(), "F does nothing in an empty room")
	check(not controller.dry_click(), "Q does nothing in an empty room")
	check_eq(recorder.fired.size(), 0, "nothing fired")
	check_eq(recorder.spun, 0, "nothing spun")
	check_eq(controller.drum.hammer, 0, "the hammer did not move")
	check(controller.is_ready(), "no cooldown was spent")
	var changed := recorder.changed
	controller.combat_active = true
	check_eq(recorder.changed, changed + 1, "the widget is told when enemies appear")
	check(controller.fire(), "with enemies F works")
	return true


func test_timers_stand_without_enemies() -> bool:
	var controller := _fight()
	var recorder := Recorder.new(controller)
	controller.fire()
	controller.combat_active = false
	controller.advance(100.0)
	check_near(controller.cooldown_left(), COOLDOWN, "the cooldown stands in an empty room")
	check_eq(recorder.ready, 0, "the drum did not become ready")
	controller.combat_active = true
	controller.advance(4.0)
	check_near(controller.cooldown_left(), COOLDOWN - 4.0, "with enemies the cooldown runs")
	return true


func test_keys_are_not_read_when_input_is_off() -> bool:
	var controller := _fight()
	var recorder := Recorder.new(controller)
	controller.input_enabled = false
	Input.action_press(&"drum_fire")
	await physics_frames(3)
	Input.action_release(&"drum_fire")
	check_eq(recorder.fired.size(), 0, "F is not read")
	check_eq(recorder.denied, 0, "and not denied")
	check(controller.fire(), "a direct call still works")
	await physics_frames(2)
	return true


func test_node_stands_while_the_tree_is_paused() -> bool:
	var controller := _fight()
	controller.fire()
	tree.paused = true
	await physics_frames(12)
	var paused_left := controller.cooldown_left()
	tree.paused = false
	check_near(paused_left, COOLDOWN, "the cooldown stands on pause")
	await physics_frames(12)
	check(controller.cooldown_left() < COOLDOWN - 0.1, "and runs again after it: %s" % controller.cooldown_left())
	check(controller.cooldown_left() > COOLDOWN - 0.5, "by frames, not by leaps: %s" % controller.cooldown_left())
	return true


func test_drum_switched_off() -> bool:
	# Section 3.8: nothing works, psychosis is 0.
	var controller := _controller()
	Tuning.set_value(&"drum/enabled", 0.0)
	LoopDrum.start(controller, 1)
	var recorder := Recorder.new(controller)
	check(not controller.is_enabled(), "the drum is off")
	check(not controller.fire(), "F does not work")
	check(not controller.dry_click(), "Q does not work")
	check_eq(recorder.fired.size(), 0, "nothing fired")
	check_eq(recorder.denied, 0, "not even a denied sound")
	check_eq(recorder.captions.size(), 0, "no caption")
	check_near(controller.psychosis_total(), 0.0, "psychosis is 0")
	check_near(controller.add_psychosis(10.0), 0.0, "nothing accumulates")
	check_near(controller.psychosis_total(), 0.0, "psychosis is still 0")
	return true


func test_switching_the_drum_off_and_on_in_a_run() -> bool:
	var controller := _fight()
	controller.add_psychosis(40.0)
	var was := controller.psychosis_total()
	check(was > 0.0, "control: psychosis in the run")
	var recorder := Recorder.new(controller)
	Tuning.set_value(&"drum/enabled", 0.0)
	check_near(controller.psychosis_total(), 0.0, "psychosis reads 0")
	check_eq(recorder.psychosis.size(), 1, "the interface is told")
	if recorder.psychosis.size() == 1:
		check(recorder.psychosis[0].is_equal_approx(Vector3.ZERO), "psychosis 0, base 0, accumulated 0")
	check(recorder.changed >= 1, "the widget is told to redraw")
	check(not controller.fire(), "F does not work")
	Tuning.set_value(&"drum/enabled", 1.0)
	check_near(controller.psychosis_total(), was, "switched back on: psychosis is back")
	check(controller.fire(), "F works again")
	return true


func test_keys_drive_the_drum() -> bool:
	var controller := _fight()
	var recorder := Recorder.new(controller)
	Input.action_press(&"drum_fire")
	await physics_frames(3)
	Input.action_release(&"drum_fire")
	check_eq(recorder.fired.size(), 1, "F fired once")
	check_eq(recorder.fired[0].outcome, &"module", "the wave")
	controller.advance(COOLDOWN + 0.1)
	Input.action_press(&"drum_click")
	await physics_frames(3)
	Input.action_release(&"drum_click")
	check_eq(recorder.fired.size(), 2, "§8яу.12 Q fired once: a loaded chamber at random")
	check_eq(recorder.spun, 1, "the drum spun for it")
	await physics_frames(2)
	return true


func test_captions_say_why_a_shot_misfired() -> bool:
	# Rules, section 10.5.
	check_eq(DrumController.shot_caption(Contracts.shot({"outcome": &"misfire", "module": &"", "chamber": 1})),
		"ОСЕЧКА · пусто", "an empty chamber")
	check_eq(DrumController.shot_caption(Contracts.shot({"outcome": &"module", "module": &"chain", "chamber": 2})),
		"Разрядник", "a module that went off is named")
	return true
