extends TestCase
## The Conductor, tier 4's boss (docs/tasks/115_conductor_fight.md): his entrance, his bar by phases, his finale in
## place of a sudden death; on the floor his blows warn, strike in their place and are walked away from, his forte is
## caught by a punch.

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const SCENE := preload("res://enemies/conductor.tscn")
const SOURCE := &"test_conductor"
## A step's limit in the tests (s): past it the fight stands still.
const LIMIT := 20.0

var _room: FIGHT
var _titles: Array[String] = []
## The tags of the blows the hero took.
var _taken: Array[StringName] = []


## Knobs a test needs at a value of its own, each with its reason.
func pinned() -> Dictionary[StringName, float]:
	return {
		&"conductor/intro_sec": 0.2,  # the entrance's length is no rule of the fight's
		&"conductor/final_sec": 0.6,  # nor the finale's
	}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.boss_bar_changed.is_connected(_hear_bar):
		Events.boss_bar_changed.disconnect(_hear_bar)
	if _room != null:
		_room.close()
		_room = null
	super()


func _hear_bar(title: String, _share: float, _glass: bool, _marks: PackedFloat32Array) -> void:
	_titles.append(title)


## The hero at `hero`, the Conductor on his podium in the room's far part.
func _fight(hero: Vector3 = Vector3(0.0, 0.0, 5.0)) -> Conductor:
	for key: StringName in pinned():
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, pinned()[key])
	_titles.clear()
	_taken.clear()
	Events.boss_bar_changed.connect(_hear_bar)
	_room = FIGHT.new(self, hero, Vector2(24.0, 18.0))
	var body := _room.enemy(SCENE, Vector3(0.0, 0.0, -5.0)) as Conductor
	_room.hero.health.damaged.connect(func(hit: HitInfo) -> void: _taken.append(hit.tag))
	return body


## Till the duel's `blow` is warned of; false when it never was.
func _warned(body: Conductor, blow: StringName) -> bool:
	return await _until(func() -> bool: return body.duel.blow == blow and body.duel.step == Conductor.DUEL.Step.WARN, 60.0)


## The hero goes along `way` as fast as he runs, `sec` long.
func _run(way: Vector3, sec: float) -> void:
	var step := way.normalized() * Tuning.f(&"player/speed", Player.TUNING_DEFAULTS[&"player/speed"]) / Engine.physics_ticks_per_second
	for _tick in ceili(sec * Engine.physics_ticks_per_second):
		_room.hero.global_position += step
		await physics_frames(1)


## Till `done` says so; false past `limit` seconds.
func _until(done: Callable, limit: float = LIMIT) -> bool:
	for _step in ceili(limit * Engine.physics_ticks_per_second):
		if done.call():
			return true
		await physics_frames(1)
	return false


func _punch(body: Conductor, amount: float) -> void:
	body.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, _room.hero))


func test_his_bar_names_his_phase() -> bool:
	var body := _fight()
	await physics_frames(2)
	check_eq(str(_titles.back()), "%s · %s" % [Strings.of(&"CONDUCTOR_BAR"), Strings.of(&"CONDUCTOR_PHASE_1")], "his name, his phase")
	check(await _until(func() -> bool: return body.state != Conductor.State.WAIT and body.state != Conductor.State.INTRO), "his entrance ends")
	check(_room.heard.has(&"conductor_tap"), "he taps for silence")
	return true


func test_his_last_blow_begins_the_finale() -> bool:
	var body := _fight()
	await physics_frames(2)
	_punch(body, body.health.max_hp * 2.0)
	check(not body.health.is_dead(), "no sudden death")
	check_eq(body.state, Conductor.State.FINAL, "his finale")
	_punch(body, 100.0)
	check(not body.health.is_dead(), "no blow cuts it")
	check(await _until(func() -> bool: return _titles.back() == ""), "his bar goes")
	await physics_frames(ceili(Tuning.f(&"conductor/vanish_sec", Conductor.TUNING[&"conductor/vanish_sec"]) * Engine.physics_ticks_per_second) + 3)
	check(not is_instance_valid(body), "then he is gone")
	check(_room.heard.has(&"conductor_last_baton") and _room.heard.has(&"conductor_false_note"), "the last baton, the false note")
	check(_room.heard.find(&"conductor_applause") > _room.heard.find(&"conductor_false_note"), "the hall claps after")
	return true


func test_nothing_moves_him() -> bool:
	var body := _fight()
	await physics_frames(2)
	var was := body.global_position
	body.apply_knockback(Vector3(20.0, 0.0, 0.0))
	body.strike_push(Vector3(20.0, 0.0, 0.0), _room.hero)
	body.stun(5.0)
	body.make_elite()
	await physics_frames(5)
	check(Flat.distance(was, body.global_position) < 0.05, "he stands")
	check(not body.is_stunned() and not body.is_elite, "neither stunned nor an elite")
	return true


# --- on the floor -----------------------------------------------------------------------

## A hero who stands still takes each of the floor's blows, each after its warning; a cadence strikes him once.
func test_each_blow_of_the_floor_strikes_who_stands_in_it() -> bool:
	var body := _fight()
	var warns: Dictionary[StringName, StringName] = {
		Conductor.DUEL.LUNGE: &"conductor/lunge_warn", Conductor.DUEL.CADENCE: &"conductor/cadence_warn",
		Conductor.DUEL.FORTE: &"conductor/forte_warn",
	}
	for blow: StringName in warns:
		check(await _warned(body, blow), "%s warned of" % blow)
		_taken.clear()
		await physics_frames(floori(body.tune(warns[blow]) * Engine.physics_ticks_per_second) - 3)
		check(_taken.is_empty(), "%s: no hurt before its warning ends" % blow)
		await _until(func() -> bool: return body.duel.step == Conductor.DUEL.Step.REST or body.duel.is_over())
		check_eq(_taken, [blow] as Array[StringName], "%s: struck once" % blow)
	return true


func test_a_step_aside_is_out_of_the_lunge() -> bool:
	var body := _fight()
	check(await _warned(body, Conductor.DUEL.LUNGE), "warned")
	_taken.clear()
	var way := body.facing.rotated(Vector3.UP, PI * 0.5)
	await _run(way, 0.3)
	await _until(func() -> bool: return body.duel.step == Conductor.DUEL.Step.REST)
	check(_taken.is_empty(), "past him: %s" % [_taken])
	return true


## The hero runs out of the forte's circle in its warning, from right beside him.
func test_the_forte_is_run_from() -> bool:
	var body := _fight()
	check(await _warned(body, Conductor.DUEL.FORTE), "warned")
	_taken.clear()
	await _run(_room.hero.global_position - body.global_position, body.tune(&"conductor/forte_warn") * 0.7)
	await _until(func() -> bool: return body.duel.is_over() or body.duel.step == Conductor.DUEL.Step.REST)
	check(_taken.is_empty(), "out of it: %s" % [_taken])
	return true


## Out from under the cadence's first wedge and back in where it has already struck: he may stay close.
func test_the_cadence_is_stepped_round() -> bool:
	var body := _fight()
	check(await _warned(body, Conductor.DUEL.CADENCE), "warned")
	_taken.clear()
	var centre := Flat.of(body.global_position)
	var out := (Flat.of(_room.hero.global_position) - centre).normalized()
	var near := body.tune(&"conductor/cadence_m")
	_room.hero.global_position = centre + out * (near + 0.4)
	await physics_frames(ceili((body.tune(&"conductor/cadence_warn") + 0.05) * Engine.physics_ticks_per_second))
	_room.hero.global_position = centre + out * 1.5
	await _until(func() -> bool: return body.duel.step == Conductor.DUEL.Step.REST)
	check(_taken.is_empty(), "beside him, untouched: %s" % [_taken])
	return true


# --- the forte caught --------------------------------------------------------------------

func test_a_punch_catches_the_forte() -> bool:
	var body := _fight()
	check(await _warned(body, Conductor.DUEL.FORTE), "warned")
	_taken.clear()
	await physics_frames(20)
	body.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_DRUM, _room.hero))
	check_eq(body.state, Conductor.State.DUEL, "the drum hurts, it catches nothing")
	_punch(body, 10.0)
	check_eq(body.state, Conductor.State.OPEN, "a punch: he is open")
	await physics_frames(floori(body.tune(&"conductor/window_sec") * Engine.physics_ticks_per_second) - 5)
	check_eq(body.state, Conductor.State.OPEN, "the whole window")
	check(_taken.is_empty(), "and no blow of his: %s" % [_taken])
	check(await _until(func() -> bool: return body.state != Conductor.State.OPEN and body.state != Conductor.State.RISE), "he goes on")
	return true


func test_a_late_punch_catches_nothing() -> bool:
	var body := _fight()
	check(await _warned(body, Conductor.DUEL.FORTE), "warned")
	_taken.clear()
	await physics_frames(ceili(body.tune(&"conductor/forte_catch") * Engine.physics_ticks_per_second) + 3)
	_punch(body, 10.0)
	check_eq(body.state, Conductor.State.DUEL, "all its batons burn: too late")
	await _until(func() -> bool: return not _taken.is_empty(), 2.0)
	check_eq(_taken, [Conductor.DUEL.FORTE] as Array[StringName], "it strikes")
	return true
