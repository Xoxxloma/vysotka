extends TestCase

const SOURCE := &"test_hunt_director"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const StubSpeaker := preload("res://tests/stubs/stub_speaker.gd")
const FILL_TIME := 2.0

var _arena: Arena
var _waves: WaveDirector
var _hunt: HuntDirector
var _player: CharacterBody3D
var _levels: Array[float] = []
var _started: Array[Node3D] = []
var _interrupted: Array[Node3D] = []
var _arrived: Array[int] = []
var _stopped: Array[bool] = []


func _build() -> void:
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"hunt/fill_time", Tuning.Op.SET, FILL_TIME)
	# The hunt lives on arenas: a big floor has no loudspeakers yet.
	Tuning.add_modifier(SOURCE, RunState.BIG_FLOORS_KEY, Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, RunState.LEVELS_KEY, Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = CharacterBody3D.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 6.0
	_player.add_child(health)
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_hunt = HuntDirector.new()
	add_node(_hunt)
	# The tests step the hunt by hand.
	_hunt.set_physics_process(false)
	_hunt.setup(_arena, _waves, StubSpeaker.make_scene(), _stub_scenes())
	_levels.clear()
	_started.clear()
	_interrupted.clear()
	_arrived.clear()
	_stopped.clear()
	Events.hunt_level_changed.connect(_on_level)
	Events.hunt_call_started.connect(_on_started)
	Events.hunt_call_interrupted.connect(_on_interrupted)
	Events.hunt_reinforcements_called.connect(_on_arrived)
	Events.hunt_stopped.connect(_on_stopped)


func _teardown() -> void:
	Events.hunt_level_changed.disconnect(_on_level)
	Events.hunt_call_started.disconnect(_on_started)
	Events.hunt_call_interrupted.disconnect(_on_interrupted)
	Events.hunt_reinforcements_called.disconnect(_on_arrived)
	Events.hunt_stopped.disconnect(_on_stopped)
	Tuning.remove_modifiers(SOURCE)


func _on_level(level: float) -> void:
	_levels.append(level)


func _on_started(speaker: Node3D, _duration: float) -> void:
	_started.append(speaker)


func _on_interrupted(speaker: Node3D) -> void:
	_interrupted.append(speaker)


func _on_arrived(_speaker: Node3D, count: int) -> void:
	_arrived.append(count)


func _on_stopped() -> void:
	_stopped.append(true)


static func _stub_scenes() -> Dictionary[StringName, PackedScene]:
	var stub := StubEnemy.make_scene()
	return {
		RunPlanner.RAIDER: stub, RunPlanner.SHOOTER: stub,
		RunPlanner.HEAVY: stub, RunPlanner.MINIBOSS: stub, RunPlanner.SNITCH: stub,
	}


## Builds floor `index` of run 42 with one stub enemy alive and starts the hunt on it.
func _start_floor(index: int = 0) -> FloorPlan:
	var plan := RunPlanner.plan(42)[index]
	_arena.build(plan.make_layout())
	var wave := WaveDef.new()
	wave.add(StubEnemy.make_scene(), 1)
	var waves: Array[WaveDef] = [wave]
	_waves.start(waves, _arena, _player, plan.rng(FloorPlan.STREAM_SPAWNS))
	_hunt.start_floor(plan)
	return plan


## Steps the hunt until a loudspeaker calls. Returns it, or null after `limit_sec`.
func _fill(limit_sec: float = FILL_TIME * 2.0) -> Node3D:
	var waited := 0.0
	while _hunt.state == HuntDirector.State.RISING and waited < limit_sec:
		_hunt.advance(0.1)
		waited += 0.1
	return _hunt.calling_speaker()


func test_meter_fills_with_time_and_a_loudspeaker_calls() -> bool:
	_build()
	_start_floor()
	check_eq(_hunt.state, HuntDirector.State.RISING, "the hunt starts with the floor")
	check_eq(_hunt.get_speakers().size(), 2, "both loudspeakers of the room are on the walls")
	_hunt.advance(FILL_TIME * 0.5)
	check_near(_hunt.level, 0.5, "half the fill time is half the meter")
	check(_hunt.calling_speaker() == null, "nobody calls before the meter is full")
	_hunt.advance(FILL_TIME * 0.5)
	check_eq(_hunt.state, HuntDirector.State.CALLING, "a full meter starts a call")
	var speaker := _hunt.calling_speaker()
	check(speaker != null and _hunt.get_speakers().has(speaker), "one of the loudspeakers of the room calls")
	if speaker != null:
		check(speaker.call(&"is_calling"), "the loudspeaker was told to count down")
		check_near(speaker.get(&"last_duration"), HuntDirector.TUNING[&"hunt/call_duration"], "for the tuned time")
	check_eq(_started.size(), 1, "hunt_call_started is sent once")
	check_near(_levels.back(), 1.0, "the last level announced is a full meter")
	_hunt.advance(5.0)
	check_eq(_started.size(), 1, "the meter waits while a call is in progress")
	_teardown()
	return true


func test_a_shot_in_the_calling_loudspeaker_stops_the_call() -> bool:
	_build()
	_start_floor()
	var speaker := _fill()
	var before := _waves.alive_count()
	speaker.call(&"shoot")
	check_eq(_hunt.state, HuntDirector.State.RISING, "the meter starts over")
	check_near(_hunt.level, 0.0, "from zero")
	check_eq(_hunt.calls_interrupted, 1, "the stopped call is counted")
	check_eq(_hunt.calls_completed, 0, "and is no completed call")
	check_eq(_interrupted, [speaker] as Array[Node3D], "hunt_call_interrupted names the loudspeaker")
	check_eq(_waves.alive_count(), before, "nobody arrives")
	check(_arrived.is_empty(), "no reinforcements are announced")
	check(_stopped.is_empty(), "the hunt itself goes on")
	check(_fill() != null, "and reaches the next call")
	_teardown()
	return true


func test_a_call_that_runs_out_brings_a_wave_and_the_next_one_is_bigger() -> bool:
	_build()
	# Floor 50 has only raiders at cost 1, so a wave is as many enemies as its budget.
	_start_floor()
	var first_budget := _hunt.next_wave_budget()
	check_eq(first_budget, 2, "the first wave has the base budget")
	var before := _waves.alive_count()
	_fill().call(&"run_out")
	check_eq(_waves.alive_count(), before + first_budget, "the wave joins the fight")
	check_eq(_arrived, [first_budget] as Array[int], "hunt_reinforcements_called says how many")
	check_eq(_hunt.calls_completed, 1, "the call is counted")
	check_eq(_hunt.state, HuntDirector.State.RISING, "the meter starts over")
	check_near(_hunt.level, 0.0, "from zero")
	check_eq(_hunt.next_wave_budget(), first_budget + 1, "the next wave is bigger")
	before = _waves.alive_count()
	_fill().call(&"run_out")
	check_eq(_waves.alive_count(), before + first_budget + 1, "and it is")
	_teardown()
	return true


func test_stop_drops_the_call_without_a_wave() -> bool:
	_build()
	_start_floor()
	var speaker := _fill()
	var before := _waves.alive_count()
	_hunt.stop()
	check_eq(_hunt.state, HuntDirector.State.OFF, "the hunt is off")
	check_eq(speaker.get(&"calls_cancelled"), 1, "the loudspeaker is silenced")
	check_eq(_stopped.size(), 1, "hunt_stopped is sent once")
	check_near(_levels.back(), 0.0, "the meter is announced empty")
	_hunt.stop()
	_hunt.advance(FILL_TIME * 3.0)
	check_eq(_stopped.size(), 1, "a second stop says nothing")
	check_eq(_started.size(), 1, "a stopped hunt does not call")
	check_eq(_waves.alive_count(), before, "nobody arrived")
	_teardown()
	return true


func test_a_call_that_outlives_the_fight_brings_nobody() -> bool:
	_build()
	_start_floor()
	var speaker := _fill()
	_waves.stop()
	speaker.call(&"run_out")
	check_eq(_hunt.state, HuntDirector.State.OFF, "the hunt ends with the fight")
	check(_arrived.is_empty(), "no reinforcements are announced")
	check_eq(_stopped.size(), 1, "hunt_stopped is sent")
	_teardown()
	return true


func test_meter_waits_while_nobody_is_left_to_fight() -> bool:
	_build()
	_start_floor()
	for enemy in _waves.get_enemies():
		(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	_hunt.advance(FILL_TIME * 3.0)
	check_near(_hunt.level, 0.0, "no enemies alive: the meter does not move")
	check(_started.is_empty(), "and nobody calls")
	_teardown()
	return true


func test_no_hunt_on_the_boss_floor() -> bool:
	_build()
	var plan := _start_floor(RunPlanner.floor_count() - 1)
	check(plan.is_boss, "the last floor is the boss floor")
	check_eq(_hunt.state, HuntDirector.State.OFF, "no hunt there")
	check(_hunt.get_speakers().is_empty(), "and no loudspeakers")
	_hunt.advance(FILL_TIME * 3.0)
	check(_levels.is_empty() and _started.is_empty(), "nothing is announced")
	_teardown()
	return true


func test_switched_off_the_hunt_is_silent_and_comes_back() -> bool:
	_build()
	Tuning.add_modifier(SOURCE, &"hunt/enabled", Tuning.Op.SET, 0.0)
	_start_floor()
	_hunt.advance(FILL_TIME * 3.0)
	check(_levels.is_empty() and _started.is_empty(), "switched off from the start: nothing is announced")
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"hunt/fill_time", Tuning.Op.SET, FILL_TIME)
	var speaker := _fill()
	check(speaker != null, "switched on: the hunt runs")
	Tuning.add_modifier(SOURCE, &"hunt/enabled", Tuning.Op.SET, 0.0)
	_hunt.advance(0.1)
	check(_hunt.calling_speaker() == null, "switched off during a call: the call is dropped")
	if speaker != null:
		check_eq(speaker.get(&"calls_cancelled"), 1, "the loudspeaker is silenced")
	check_eq(_stopped.size(), 1, "hunt_stopped is sent once")
	_hunt.advance(1.0)
	check_eq(_stopped.size(), 1, "and not again while it stays off")
	_teardown()
	return true


func test_same_floor_calls_the_same_loudspeakers() -> bool:
	_build()
	var orders: Array[Array] = []
	for attempt in 2:
		_start_floor(2)
		var order: Array[int] = []
		for call_index in 6:
			var speaker := _fill()
			order.append(_hunt.get_speakers().find(speaker))
			if speaker != null:
				speaker.call(&"shoot")
		orders.append(order)
	check_eq(orders[0], orders[1], "one floor seed gives one order of calls")
	check(orders[0].has(0) and orders[0].has(1), "both loudspeakers get to call (%s)" % [orders[0]])
	_teardown()
	return true


func test_loudspeakers_stand_on_the_walls_and_face_the_room() -> bool:
	_build()
	var plan := _start_floor(1)
	var layout := plan.make_layout()
	var speakers := _hunt.get_speakers()
	for i in speakers.size():
		var point := layout.speakers[i]
		var normal := layout.inward_normal(point)
		var at := speakers[i].global_position
		check_near(at.x, point.x, "loudspeaker %d x" % i)
		check_near(at.y, 0.0, "loudspeaker %d stands on the floor" % i)
		check_near(at.z, point.y, "loudspeaker %d z" % i)
		var forward := -speakers[i].global_basis.z
		check_near(forward.x, normal.x, "loudspeaker %d looks into the room (x)" % i)
		check_near(forward.z, normal.y, "loudspeaker %d looks into the room (z)" % i)
	var old := speakers[0]
	_start_floor(2)
	await frames(2)
	check(not is_instance_valid(old), "the next floor removes the old loudspeakers")
	check_eq(_hunt.get_speakers().size(), 2, "and puts up its own")
	_teardown()
	return true


func test_bound_to_a_run_the_hunt_follows_the_fight() -> bool:
	_build()
	var director := RunDirector.new()
	add_node(director)
	director.setup(_arena, _player, _waves, _stub_scenes())
	_hunt.bind(director)
	director.begin(42)
	check_eq(_hunt.state, HuntDirector.State.RISING, "a floor starts the hunt")
	var speaker := _fill()
	check(speaker != null, "the hunt calls during the fight")
	for step in 50:
		if director.state != RunDirector.State.FIGHT:
			break
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	check_eq(director.state, RunDirector.State.CHOOSING, "floor cleared")
	check_eq(_hunt.state, HuntDirector.State.OFF, "a cleared floor ends the hunt")
	if speaker != null:
		check_eq(speaker.get(&"calls_cancelled"), 1, "and silences the call in progress")
	check(director.choose_index(0), "descend")
	check_eq(_hunt.state, HuntDirector.State.RISING, "the next floor starts it again")
	check_near(_hunt.level, 0.0, "from zero")
	_teardown()
	Tuning.remove_modifiers_with_prefix(ImplantDef.SOURCE_PREFIX)
	return true


func test_killing_the_last_enemy_drops_the_call_at_once() -> bool:
	_build()
	_start_floor()
	var speaker := _fill()
	for enemy in _waves.get_enemies():
		(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	_hunt.advance(0.1)
	check(_hunt.calling_speaker() == null, "nobody left to fight: the call is over")
	if speaker != null:
		check_eq(speaker.get(&"calls_cancelled"), 1, "the loudspeaker is silenced")
	check_eq(_stopped.size(), 1, "hunt_stopped is sent, so the HUD and the beeps stop")
	check_near(_hunt.level, 0.0, "the meter is empty")
	check(_arrived.is_empty(), "and nobody comes")
	_teardown()
	return true


func test_stopping_calls_does_not_change_which_loudspeaker_calls_next() -> bool:
	_build()
	var orders: Array[Array] = []
	for stop_them: bool in [true, false]:
		_start_floor(2)
		var order: Array[int] = []
		for call_index in 6:
			var speaker := _fill()
			order.append(_hunt.get_speakers().find(speaker))
			if speaker != null:
				speaker.call(&"shoot" if stop_them else &"run_out")
		orders.append(order)
	check_eq(orders[0], orders[1], "the order of calls is the floor's, whatever the player does")
	_teardown()
	return true


## Builds a big floor of run 42 (by floor index) with one stub enemy alive and starts the hunt on it.
func _start_big_floor(index: int = 0) -> FloorPlan:
	var plan := RunPlanner.plan(42, 1.0, true)[index]
	_arena.build(plan.make_layout())
	var wave := WaveDef.new()
	wave.add(StubEnemy.make_scene(), 1)
	var waves: Array[WaveDef] = [wave]
	_waves.start(waves, _arena, _player, plan.rng(FloorPlan.STREAM_SPAWNS))
	_hunt.start_floor(plan)
	return plan


## A stub enemy standing at the loudspeaker, as a snitch does.
func _caller_at(speaker: Node3D) -> Node3D:
	var caller: Node3D = StubEnemy.new()
	add_node(caller)
	caller.global_position = speaker.global_position - speaker.global_basis.z * 1.0
	return caller


func test_on_a_big_floor_nobody_calls_until_a_snitch_asks() -> bool:
	_build()
	_start_big_floor()
	check_eq(_hunt.get_speakers().size(), 4, "a loudspeaker in every hall")
	_hunt.advance(FILL_TIME * 5.0)
	check_near(_hunt.level, 0.0, "the meter does not fill by itself")
	check(_started.is_empty(), "and nobody calls")
	var speaker := _hunt.get_speakers()[2]
	var caller := _caller_at(speaker)
	Events.hunt_call_requested.emit(caller, speaker)
	check_eq(_hunt.calling_speaker(), speaker, "the loudspeaker the snitch stands at calls")
	check_eq(_started, [speaker] as Array[Node3D], "hunt_call_started names it")
	check(not _hunt.request_call(caller, _hunt.get_speakers()[0]), "a second call cannot start during the first")
	speaker.call(&"run_out")
	check_eq(_arrived.size(), 1, "a call that runs out brings a wave")
	check_eq(_hunt.calls_completed, 1, "and is counted")
	check(_hunt.request_call(caller, speaker), "the snitch can call again afterwards")
	_teardown()
	return true


func test_a_call_lasts_only_while_the_snitch_lives_and_stays() -> bool:
	_build()
	_start_big_floor()
	var speaker := _hunt.get_speakers()[1]
	var caller := _caller_at(speaker)
	check(_hunt.request_call(caller, speaker), "the call starts")
	_hunt.advance(0.1)
	check_eq(_hunt.calling_speaker(), speaker, "it goes on while he stands there")
	caller.global_position += Vector3(HuntDirector.CALLER_REACH + 0.5, 0.0, 0.0)
	_hunt.advance(0.1)
	check(_hunt.calling_speaker() == null, "pushed away from the loudspeaker: the call is dropped")
	check_eq(_interrupted, [speaker] as Array[Node3D], "as an interrupted call")
	check_eq(speaker.get(&"calls_cancelled"), 1, "the loudspeaker is silenced")
	check(_arrived.is_empty(), "nobody comes")

	caller.global_position = speaker.global_position - speaker.global_basis.z * 1.0
	check(_hunt.request_call(caller, speaker), "he comes back and calls again")
	(caller.get_node(^"Health") as Health).apply_hit(HitInfo.make(99.0, HitInfo.KIND_BULLET))
	_hunt.advance(0.1)
	check(_hunt.calling_speaker() == null, "killed: the call is dropped")
	check_eq(_hunt.calls_interrupted, 2, "both drops are counted as stopped calls")
	check(_arrived.is_empty(), "and nobody comes")
	_teardown()
	return true


func test_a_bullet_in_the_loudspeaker_stops_a_snitch_call_too() -> bool:
	_build()
	_start_big_floor()
	var speaker := _hunt.get_speakers()[3]
	var caller := _caller_at(speaker)
	_hunt.request_call(caller, speaker)
	speaker.call(&"shoot")
	check(_hunt.calling_speaker() == null, "the call is over")
	check_eq(_interrupted, [speaker] as Array[Node3D], "hunt_call_interrupted names the loudspeaker")
	check(_arrived.is_empty(), "nobody comes")
	_hunt.advance(0.1)
	check_eq(_interrupted.size(), 1, "the living snitch does not stop it a second time")
	_teardown()
	return true


func test_a_request_is_refused_when_the_hunt_cannot_call() -> bool:
	_build()
	_start_big_floor()
	var speaker := _hunt.get_speakers()[0]
	var caller := _caller_at(speaker)
	var stranger := Node3D.new()
	add_node(stranger)
	check(not _hunt.request_call(caller, stranger), "a node that is no loudspeaker of this floor")
	Tuning.add_modifier(SOURCE, &"hunt/enabled", Tuning.Op.SET, 0.0)
	check(not _hunt.request_call(caller, speaker), "the hunt is switched off")
	Tuning.add_modifier(SOURCE, &"hunt/enabled", Tuning.Op.SET, 1.0)
	_hunt.stop()
	check(not _hunt.request_call(caller, speaker), "the hunt on this floor is over")
	check(_started.is_empty(), "no call was announced")
	_teardown()
	return true


func test_switching_the_hunt_off_is_said_once_even_with_nothing_in_progress() -> bool:
	_build()
	_start_big_floor()
	_hunt.advance(0.1)
	check(_stopped.is_empty(), "a quiet floor says nothing")
	Tuning.add_modifier(SOURCE, &"hunt/enabled", Tuning.Op.SET, 0.0)
	_hunt.advance(0.1)
	check_eq(_stopped.size(), 1, "switched off with a snitch possibly on his way: hunt_stopped is sent")
	_hunt.advance(1.0)
	check_eq(_stopped.size(), 1, "once")
	Tuning.add_modifier(SOURCE, &"hunt/enabled", Tuning.Op.SET, 1.0)
	_hunt.advance(0.1)
	Tuning.add_modifier(SOURCE, &"hunt/enabled", Tuning.Op.SET, 0.0)
	_hunt.advance(0.1)
	check_eq(_stopped.size(), 2, "and again after it was switched on and off")
	_teardown()
	return true
