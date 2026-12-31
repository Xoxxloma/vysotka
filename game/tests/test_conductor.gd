## The Conductor himself (docs/tasks/122_orchestra_fight.md): nothing moves him; he ends with his finale, not with a
## sudden death; his lines. His fight - test_orchestra_fight.gd.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const SOURCE := &"test_conductor"

var _stage: STAGE
var _title: String = ""


## Knobs a test needs at a value of its own, each with its reason.
func pinned() -> Dictionary[StringName, float]:
	return {
		&"conductor/intro_sec": 0.2,  # the entrance's length is no rule of the fight's
		&"conductor/final_sec": 0.6,  # nor the finale's
		&"conductor/stages": 1.0,  # his finale is the same after any number of them
	}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.boss_bar_changed.is_connected(_hear_bar):
		Events.boss_bar_changed.disconnect(_hear_bar)
	if _stage != null:
		_stage.close()
		_stage = null
	super()


func _hear_bar(title: String, _share: float, _glass: bool, _marks: PackedFloat32Array) -> void:
	_title = title


func _fight() -> Conductor:
	for key: StringName in pinned():
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, pinned()[key])
	if not Events.boss_bar_changed.is_connected(_hear_bar):
		Events.boss_bar_changed.connect(_hear_bar)
	_stage = STAGE.new(self, Vector3(0.0, 0.0, 5.0))
	_stage.seat()
	return _stage.him


func _until(done: Callable, limit: float) -> bool:
	for _step in ceili(limit * Engine.physics_ticks_per_second):
		if done.call():
			return true
		await physics_frames(1)
	return false


func _hit(body: Enemy, amount: float) -> void:
	body.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, _stage.hero))


## The texts of a moment's set.
func _set_of(moment: StringName) -> Array[String]:
	var out: Array[String] = []
	for key: StringName in LedBoard.numbered(moment):
		out.append(Strings.of(key))
	return out


func test_nothing_moves_him() -> bool:
	var body := _fight()
	await physics_frames(2)
	check(_stage.heard.has(&"conductor_tap"), "he taps for silence")
	var was := body.global_position
	body.apply_knockback(Vector3(20.0, 0.0, 0.0))
	body.strike_push(Vector3(20.0, 0.0, 0.0), _stage.hero)
	body.stun(5.0)
	body.make_elite()
	await physics_frames(5)
	check(Flat.distance(was, body.global_position) < 0.05, "he stands")
	check(not body.is_stunned() and not body.is_elite, "neither stunned nor an elite")
	return true


func test_his_last_blow_begins_the_finale() -> bool:
	var body := _fight()
	await physics_frames(2)
	for kind: StringName in _stage.sections:
		_hit(_stage.sections[kind], _stage.sections[kind].health.max_hp * 2.0)
	_hit(body, body.health.max_hp * 2.0)
	check(await _until(func() -> bool: return body.state == Conductor.State.PLAY, 9.0), "control: he plays alone")
	_stage.heard.clear()
	_hit(body, body.health.max_hp * 2.0)
	check(not body.health.is_dead(), "no sudden death")
	check_eq(body.state, Conductor.State.FINAL, "his finale")
	_hit(body, 100.0)
	check(not body.health.is_dead(), "no blow cuts it")
	var words := _set_of(Conductor.LINES.FALL)
	check(await _until(func() -> bool: return words.has(body.lines.text()), 1.0), "his last words")
	check(_stage.heard.has(&"conductor_false_note") and not _stage.heard.has(&"conductor_applause"), "after the false note, before the claps")
	check(await _until(func() -> bool: return _title == "", 5.0), "his bar goes")
	check(await _until(func() -> bool: return not is_instance_valid(_stage.him), 2.0), "then he is gone")
	check(_stage.heard.has(&"conductor_applause"), "the hall claps")
	return true


func test_he_greets_by_the_line_given_else_by_his_own() -> bool:
	var body := _fight()
	await physics_frames(3)
	check(_set_of(Conductor.LINES.MEET).has(body.lines.text()), "none given: his own «%s»" % body.lines.text())
	_stage.close()
	body = _fight()
	body.greeting = &"CONDUCTOR_MEET_LOST_1"
	await physics_frames(3)
	check_eq(body.lines.text(), Strings.of(&"CONDUCTOR_MEET_LOST_1"), "his line about the last fight")
	return true


func test_a_moment_with_no_line_is_silent_and_a_set_never_repeats() -> bool:
	var body := _fight()
	body.set_physics_process(false)
	body.lines.say(&"NO_SUCH_LINE_%d", 1.0)
	check_eq(body.lines.text(), "", "no line - silent")
	var last := ""
	for _i: int in 10:
		body.lines.say(Conductor.LINES.OUT[2], 1.0)
		check(body.lines.text() != last, "never the same twice running: «%s»" % last)
		last = body.lines.text()
	return true
