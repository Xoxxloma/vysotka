## The feel of a shot (rules §3а «Ощущение выстрела», §8яу.12): the forearm drum and the HUD circle
## turn at F and spin at Q; a shot stops the frame and shakes the camera, a misfire does neither;
## a discharge flashes and warps the screen; shot and dry misfire each sound their own.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")
## Six loaded chambers: every F turns the drum by one.
const SIX: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing"]

var _player: Player
var _controller: DrumController


## Вариант без вертушки (§8в п.48, `drum/wheel` 0): курок идёт по каморам, пассивная осекается (§8в.8),
## Q тянет камору (§8яу.12) - под вертушкой этого нет (п.49-52).
func pinned() -> Dictionary:
	return {&"drum/wheel": 0.0}


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(&"test_drum_feel")
	for key: StringName in DrumArm.TUNING:
		Tuning.set_value(key, DrumArm.TUNING[key])


func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_controller = DrumController.new()
	add_node(_controller)
	LoopDrum.start(_controller, 11, SIX)


func _ready_now() -> void:
	if not _controller.is_ready():
		_controller.advance(_controller.cooldown_left() + 0.001)


func _widget() -> DrumWidget:
	var widget := DrumWidget.new()
	widget.size = Vector2(300.0, 340.0)
	widget.bind(_controller)
	add_node(widget)
	return widget


func _top(widget: DrumWidget) -> int:
	var top := -1
	var least := INF
	for chamber in widget.chamber_count():
		var y := widget.chamber_node(chamber).get_global_rect().get_center().y
		if y < least:
			least = y
			top = chamber
	return top


func test_a_turn_takes_0_12_s_and_a_spin_two_turns_in_0_5_s() -> bool:
	var turner := DrumTurn.new()
	turner.reset(0)
	turner.follow(1, 3)
	turner.advance(0.06)
	check_near(turner.turn, 0.5, "half a chamber in 0.06 s")
	turner.advance(0.07)
	check_near(turner.turn, 1.0, "one chamber in 0.12 s")
	check(not turner.is_turning(), "and it stands")
	turner.follow(1, 3)
	check(not turner.is_turning(), "the same chamber at the top: no turn")
	turner.follow(0, 3)
	turner.advance(0.12)
	check_near(turner.turn, 3.0, "always forward: from chamber 1 to chamber 0 of 3 is two chambers on, in the 0.12 s asked")
	turner.reset(4)
	turner.follow(2, 7, DrumTurn.SPIN_SEC, DrumTurn.SPIN_TURNS)
	turner.advance(0.25)
	check_near(turner.turn, 4.0 + (14.0 + 5.0) * 0.5, "a spin: halfway at 0.25 s")
	turner.advance(0.3)
	check_near(turner.turn, 4.0 + 19.0, "two whole turns and on to chamber 2 in 0.5 s")
	return true


func test_the_circle_turns_the_hammer_chamber_to_the_top_in_0_12_s() -> bool:
	_stage()
	var widget := _widget()
	await frames(1)
	for press in [&"fire", &"fire", &"fire"]:
		_ready_now()
		_controller.fire()
		await frames(1)
		check(widget.is_turning(), "%s: the circle turns, not jumps" % press)
		await seconds(0.15)
		check(not widget.is_turning(), "%s: done in 0.12 s" % press)
		check_eq(_top(widget), _controller.drum.hammer, "%s: the chamber under the hammer at the top" % press)
	return true


## §8яу.12: Q's spin - a whole turn and on to the chamber that fired, then a
## click on to the hammer's chamber; all of it within 0.35 s.
func test_q_s_spin_turns_the_circle_a_whole_turn_and_back_to_the_hammer() -> bool:
	_stage()
	var widget := _widget()
	await frames(1)
	var before := widget.turned()
	_ready_now()
	check(_controller.dry_click(), "§8яу.12 Q spins the loop's drum")
	await frames(1)
	check(widget.is_turning(), "the circle turns")
	await seconds(0.4)
	check(not widget.is_turning(), "§8яу.12 (64.3) done within 0.35 s")
	check(widget.turned() - before >= _controller.drum.chamber_count(), "a whole turn at least: %.1f chambers" % (widget.turned() - before))
	check_eq(_top(widget), _controller.drum.hammer, "and the hammer's chamber at the top")
	return true


func test_the_drum_on_the_forearm_turns_with_the_shots() -> bool:
	_stage()
	var arm := DrumArm.attach(_player, _controller)
	await frames(40)
	var on_model := not _player.find_children("*", "Skeleton3D", true, false).is_empty()
	if on_model:
		check_eq(arm.bone_name(), DrumArm.BONE, "on the left forearm of the hero's model")
	else:
		check(arm.get_parent() == _player, "a hero with no model wears it at his side")
	check(arm.visible, "seen with a drum")
	check_eq(arm.chamber_count(), 6, "a chamber for each of the drum's")
	var barrel := arm.get_node(^"Barrel") as Node3D
	var angle := barrel.rotation.y
	_ready_now()
	_controller.fire()
	await frames(1)
	check(arm.is_turning(), "turns at F")
	await seconds(0.15)
	check(not arm.is_turning(), "a chamber in 0.12 s")
	check_near(angle_difference(angle, barrel.rotation.y), -TAU / 6.0, "a sixth of a turn", 0.01)
	# The switch acts at once.
	Tuning.set_value(&"drum/enabled", 0.0)
	Events.drum_changed.emit()
	check(not arm.visible, "no drum, no drum on the arm")
	Tuning.set_value(&"drum/enabled", 1.0)
	return true


func test_a_shot_stops_the_frame_and_shakes_a_misfire_does_not() -> bool:
	var feel := FeelDirector.new()
	add_node(feel)
	var stops: Array[float] = []
	var shakes: Array[float] = []
	var on_stop := func(seconds_asked: float) -> void: stops.append(seconds_asked)
	var on_shake := func(trauma: float) -> void: shakes.append(trauma)
	Events.hit_stop_requested.connect(on_stop)
	Events.camera_shake_requested.connect(on_shake)
	var stopped_before := feel.hit_stop_left()
	Events.drum_fired.emit(Contracts.shot({"outcome": Drum.OUT_MODULE, "module": &"wave", "chamber": 0}))
	check_near(feel.hit_stop_left(), 0.06, "a shot: a stop of 0.06 s", 0.001)
	check(not shakes.is_empty() or feel.get(&"_trauma") != null, "and a shake")
	feel.call(&"_end_hit_stop")
	Events.drum_fired.emit(Contracts.shot({"outcome": Drum.OUT_MISFIRE, "module": &"", "chamber": 1, "misfire_reason": Drum.REASON_EMPTY}))
	check_near(feel.hit_stop_left(), 0.0, "a misfire: no stop")
	check_near(stopped_before, 0.0, "control: no stop before")
	Events.hit_stop_requested.disconnect(on_stop)
	Events.camera_shake_requested.disconnect(on_shake)
	return true


## §3а «Ощущение выстрела», §8яу.1: a screen's discharge.
func test_a_discharge_flashes_static_and_warps_the_screen() -> bool:
	var flash := CursedFlash.new()
	add_node(flash)
	Events.drum_fired.emit(Contracts.shot({"outcome": Drum.OUT_MODULE, "module": &"wave", "chamber": 0}))
	check(not flash.is_flashing(), "a module: nothing")
	tree.call_group(preload("res://drum/screen_discharge.gd").SCREEN_FLASH, &"flash")
	check(flash.is_flashing(), "a discharge: the flash")
	check_near(flash.edge_strength(), 1.0, "the edges' static at full")
	check_near(flash.warp_strength(), 1.0, "the warp at full")
	flash.advance(0.26)
	check_near(flash.edge_strength(), 0.0, "the edges gone after 0.25 s")
	check(flash.warp_strength() > 0.0, "the warp still on")
	flash.advance(0.05)
	check(not flash.is_flashing(), "gone after 0.3 s")
	check(CursedFlash.COLOR_EDGE == Palette.GLITCH, "task 57: the static's white, the glitch's")
	return true


func test_the_shot_and_the_dry_misfire_sound_their_own() -> bool:
	var names: Array[StringName] = [&"drum_module", &"drum_misfire"]
	var rendered: Array = []
	for sound in names:
		var samples := SfxSynth.render(sound)
		check(not samples.is_empty(), "`%s` is made" % sound)
		rendered.append(samples)
	for a in names.size():
		for b in range(a + 1, names.size()):
			check(rendered[a] != rendered[b], "`%s` is not `%s`" % [names[a], names[b]])
	check(SfxSynth.duration_of(rendered[1]) <= 0.08, "the dry misfire is short: %.3f s" % SfxSynth.duration_of(rendered[1]))
	check(SfxSynth.duration_of(rendered[1]) < SfxSynth.duration_of(rendered[0]) * 0.5, "far shorter than the shot: no ring")
	var audio := AudioDirector.new()
	add_node(audio)
	await frames(1)
	Events.drum_fired.emit(Contracts.shot({"outcome": Drum.OUT_MODULE, "module": &"wave", "chamber": 1}))
	Events.drum_fired.emit(Contracts.shot({"outcome": Drum.OUT_MISFIRE, "module": &"", "chamber": 2}))
	for sound in names:
		check_eq(audio.play_count(sound), 1, "`%s` played once" % sound)
	return true


## The forearm drum's knobs (F1 «Главное» -> Барабан): drum/arm_scale its size, drum/arm_glow
## its chambers lit teal while the drum is ready and dark through its recharge.
## At their defaults it is unchanged.
func test_the_drum_on_the_forearm_grows_and_lights_by_its_knobs() -> bool:
	_stage()
	var arm := DrumArm.attach(_player, _controller)
	await frames(3)
	var barrel := arm.get_node(^"Barrel") as Node3D
	var chamber := barrel.get_node(NodePath("Chamber0")) as MeshInstance3D
	_ready_now()
	await frames(2)
	check_near(Tuning.f(&"drum/arm_scale", -1.0), 1.0, "its size: 1 by default")
	check_near(Tuning.f(&"drum/arm_glow", -1.0), 0.0, "its light: 0 by default")
	check(barrel.scale.is_equal_approx(Vector3.ONE), "as it was")
	check(not arm.is_lit(), "ready, unlit at 0")
	var dark := chamber.material_override as StandardMaterial3D
	check(dark != null and not dark.emission_enabled and dark.albedo_color.is_equal_approx(DrumArm.COLOR_CHAMBER), "its chambers dark, as they were")
	Tuning.set_value(&"drum/arm_scale", 1.8)
	Tuning.set_value(&"drum/arm_glow", 1.0)
	await frames(2)
	check(barrel.scale.is_equal_approx(Vector3.ONE * 1.8), "1.8 times as big: %s" % barrel.scale)
	check(arm.is_lit(), "lit while the drum is ready")
	var lit := chamber.material_override as StandardMaterial3D
	check(lit != null and lit.emission_enabled and lit.emission_energy_multiplier >= DrumArm.LIT_ENERGY - 0.01, "its chambers glow")
	check(lit != null and lit.emission.is_equal_approx(Palette.HERO) and lit.albedo_color.is_equal_approx(Palette.HERO), "in his teal")
	_controller.fire()
	await frames(2)
	check(not _controller.is_ready(), "control: the drum recharges")
	check(not arm.is_lit() and chamber.material_override == dark, "dark through its recharge")
	_ready_now()
	await frames(2)
	check(arm.is_lit() and chamber.material_override == lit, "lit again when it is ready")
	Tuning.set_value(&"drum/arm_glow", 0.5)
	await frames(1)
	check_near(lit.emission_energy_multiplier, DrumArm.LIT_ENERGY * 0.5, "half the knob, half the light", 0.01)
	Tuning.set_value(&"drum/arm_scale", 1.0)
	Tuning.set_value(&"drum/arm_glow", 0.0)
	await frames(2)
	check(barrel.scale.is_equal_approx(Vector3.ONE) and not arm.is_lit() and chamber.material_override == dark, "back at the defaults: as it was")
	return true
