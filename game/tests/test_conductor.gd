extends TestCase
## The Conductor, tier 4's boss (docs/tasks/115_conductor_fight.md): his entrance, his bar by phases, his finale in
## place of a sudden death.

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const SCENE := preload("res://enemies/conductor.tscn")
const SOURCE := &"test_conductor"
## A step's limit in the tests (s): past it the fight stands still.
const LIMIT := 20.0

var _room: FIGHT
var _titles: Array[String] = []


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
	Events.boss_bar_changed.connect(_hear_bar)
	_room = FIGHT.new(self, hero, Vector2(24.0, 18.0))
	var body := _room.enemy(SCENE, Vector3(0.0, 0.0, -5.0)) as Conductor
	return body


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
	check(_titles.back() == "%s · %s" % [Strings.of(&"CONDUCTOR_BAR"), Strings.of(&"CONDUCTOR_PHASE_1")], "named: %s" % [_titles.back()])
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
