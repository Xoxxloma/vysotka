extends TestCase

## A run of levels on the real directors, with stub enemies, exits and cases.

const SOURCE := &"test_run_levels"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const StubExit := preload("res://tests/stubs/stub_exit.gd")

var _arena: Arena
var _director: RunDirector
var _waves: WaveDirector
var _exits: ExitDirector
var _hunt: HuntDirector
var _player: CharacterBody3D
var _player_health: Health


func _build() -> void:
	Tuning.add_modifier(SOURCE, RunState.LEVELS_KEY, Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"exit/lift_wait", Tuning.Op.SET, 0.4)
	Tuning.add_modifier(SOURCE, &"exit/door_close", Tuning.Op.SET, 0.2)
	_arena = Arena.new()
	add_node(_arena)
	_player = CharacterBody3D.new()
	_player_health = Health.new()
	_player_health.name = "Health"
	_player_health.max_hp = 6.0
	_player.add_child(_player_health)
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	_exits = ExitDirector.new()
	add_node(_exits)
	_hunt = HuntDirector.new()
	add_node(_hunt)

	var stub := StubEnemy.make_scene()
	var scenes: Dictionary[StringName, PackedScene] = {
		RunPlanner.RAIDER: stub, RunPlanner.SHOOTER: stub,
		RunPlanner.HEAVY: stub, RunPlanner.MINIBOSS: stub, RunPlanner.SNITCH: stub,
	}
	_director.setup(_arena, _player, _waves, scenes)
	_exits.setup(_arena, _waves, _player, StubExit.make_scene(), StubExit.make_scene(), scenes)
	_exits.bind(_director)
	_director.bind_exits(_exits, StubExit.make_scene())
	_hunt.setup(_arena, _waves, preload("res://tests/stubs/stub_speaker.gd").make_scene(), scenes)
	_hunt.bind(_director)
	_hunt.bind_exits(_exits)


func _teardown() -> void:
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers_with_prefix(ImplantDef.SOURCE_PREFIX)
	Tuning.remove_modifiers_with_prefix(RunDirector.LEVEL_SOURCE)


func _kill(enemy: Node3D) -> void:
	(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))


func _kill_all() -> int:
	var killed := 0
	for enemy in _waves.get_enemies():
		_kill(enemy)
		killed += 1
	return killed


## Stands the player at a point given relative to the lift doors: `out` metres
## out of the cabin (negative: inside it).
func _stand_at_lift(out: float) -> void:
	var spot: ExitSpot = null
	for candidate in _arena.layout.exits:
		if candidate.kind == ExitSpot.LIFT:
			spot = candidate
	var point := spot.position + spot.facing * out
	_player.global_position = Vector3(point.x, 0.0, point.y)


## Calls the lift, waits for it and rides away. Enemies near the doors are killed first.
func _leave_by_lift() -> void:
	_kill_all()
	_stand_at_lift(1.0)
	await physics_frames(3)
	await seconds(0.5)
	# Whoever rode in the lift stands on the threshold.
	await physics_frames(3)
	_kill_all()
	_stand_at_lift(-1.0)
	await seconds(0.4)


func test_run_of_levels_starts_on_the_first_level() -> bool:
	_build()
	_director.begin(42)
	var plan := _director.run.current()
	check(_director.run.is_levels, "the run is made of levels")
	check_eq(_director.run.floors.size(), LevelDb.IDS.size(), "one floor per level")
	check_eq(plan.level_id, LevelDb.IDS[0], "the first level")
	check_eq(_director.state, RunDirector.State.FIGHT, "the fight is on")
	check_eq(_arena.layout.id, LevelDb.IDS[0], "the arena is built from the level")
	check_eq(_waves.alive_count(), plan.enemy_count() - plan.lift_cargo.size(), "everybody of the level stands on the floor")
	check(_waves.keep_open, "the floor stays open when it is empty")
	check(_exits.has_lift(), "the lift is there")
	var spawn := _arena.get_player_spawn()
	check_near(_player.global_position.distance_to(spawn), 0.0, "the player stands at the start", 0.01)
	var awake := 0
	for enemy in _waves.get_enemies():
		if not enemy.call(&"is_dormant"):
			awake += 1
	check_eq(awake, 0, "everybody sleeps at the start")
	_teardown()
	return true


func test_killing_everybody_does_not_end_the_floor() -> bool:
	_build()
	_director.begin(42)
	var offers: Array[int] = []
	_director.offer_ready.connect(func(offer: Array[ImplantDef]) -> void: offers.append(offer.size()))
	var kills := _kill_all()
	await seconds(1.5)
	check_eq(_director.state, RunDirector.State.FIGHT, "the floor goes on with nobody alive")
	check_eq(_director.run.floor_index, 0, "the same floor")
	check_eq(_director.run.kills, kills, "the kills are counted")
	check(_waves.is_running(), "the waves stay open")
	check(offers.is_empty(), "nothing is offered for clearing a level")
	_teardown()
	return true


func test_lift_ends_the_floor_and_heals() -> bool:
	_build()
	_director.begin(42)
	_player_health.apply_hit(HitInfo.make(3.0, HitInfo.KIND_MELEE))
	# The freight lift of the finale takes its own time; the test does not wait for it.
	for plan in _director.run.floors:
		plan.lift_wait = -1.0
	var started: Array[int] = []
	_director.floor_started.connect(func(plan: FloorPlan) -> void: started.append(plan.number))
	var ended: Array[Dictionary] = []
	_director.run_ended.connect(func(summary: Dictionary) -> void: ended.append(summary))
	var floors := _director.run.floors.size()
	for step in floors:
		check_eq(_director.state, RunDirector.State.FIGHT, "floor %d is fought" % step)
		await _leave_by_lift()
	check_eq(_director.state, RunDirector.State.VICTORY, "the lift of the last level wins the run")
	check_eq(started.size(), floors - 1, "every level after the first was started by an exit")
	check_eq(ended.size(), 1, "run_ended once")
	check_eq(ended[0]["victory"], true, "a victory")
	check_eq(ended[0]["levels"], true, "of a run of levels")
	check_near(_player_health.hp, minf(3.0 + float(floors), 6.0), "one health for every lift ride")
	_teardown()
	return true


func test_carrier_drops_a_case_and_the_case_opens_the_choice() -> bool:
	_build()
	_director.begin(42)
	var plan := _director.run.current()
	var dropped: Array[Node3D] = []
	var on_dropped := func(case: Node3D) -> void: dropped.append(case)
	Events.implant_case_dropped.connect(on_dropped)
	var offers: Array[int] = []
	_director.offer_ready.connect(func(offer: Array[ImplantDef]) -> void: offers.append(offer.size()))

	# The carrier is the first enemy of the first carrier hall.
	var hall := plan.carriers[0]
	var rect := _arena.layout.halls[hall].rect
	var carrier: Node3D = null
	for enemy in _waves.get_enemies():
		if rect.has_point(Vector2(enemy.global_position.x, enemy.global_position.z)):
			carrier = enemy
			break
	check(carrier != null, "somebody stands in the carrier's room")
	var post := _arena.layout.halls[hall].enemy_spawns[plan.carrier_slots[0]]
	carrier = null
	for enemy in _waves.get_enemies():
		if Vector2(enemy.global_position.x, enemy.global_position.z).distance_to(post) < 0.01:
			carrier = enemy
	check(carrier != null, "the carrier stands at his post of the room")
	var at := carrier.global_position
	_kill(carrier)
	await physics_frames(2)
	check_eq(dropped.size(), 1, "the carrier left a case")
	check_near(dropped[0].global_position.distance_to(at), 0.0, "where he fell", 0.01)
	check_eq(_director.state, RunDirector.State.FIGHT, "the fight goes on until the case is taken")
	check(not tree.paused, "nothing is paused yet")

	dropped[0].call(&"take")
	check_eq(_director.state, RunDirector.State.CHOOSING, "the case opens the choice")
	check(tree.paused, "the game stands still")
	check_eq(offers, [3] as Array[int], "three implants on offer")
	check(not _director.offer_note().is_empty(), "the choice tells who the part is taken from")
	var alive := _waves.alive_count()
	check(_director.choose_index(1), "one is taken")
	check(not tree.paused, "the game runs again")
	check_eq(_director.state, RunDirector.State.FIGHT, "the fight goes on")
	check_eq(_director.run.floor_index, 0, "on the same floor")
	check_eq(_director.run.owned.size(), 1, "the implant is owned")
	check_eq(_waves.alive_count(), alive, "nobody was removed")
	check_eq(_director.offer_note(), "", "the note is gone with the choice")
	check(_exits.has_lift() and _waves.is_running(), "the exits and the waves are still at work")
	Events.implant_case_dropped.disconnect(on_dropped)
	_teardown()
	return true


func test_ordinary_enemy_drops_nothing() -> bool:
	_build()
	_director.begin(42)
	var plan := _director.run.current()
	var dropped: Array[Node3D] = []
	var on_dropped := func(case: Node3D) -> void: dropped.append(case)
	Events.implant_case_dropped.connect(on_dropped)
	var carrier_rects: Array[Rect2] = []
	for hall in plan.carriers:
		carrier_rects.append(_arena.layout.halls[hall].rect)
	for enemy in _waves.get_enemies():
		var inside := false
		for rect in carrier_rects:
			if rect.has_point(Vector2(enemy.global_position.x, enemy.global_position.z)):
				inside = true
		if not inside:
			_kill(enemy)
	await physics_frames(2)
	check(dropped.is_empty(), "only a carrier leaves a case")
	Events.implant_case_dropped.disconnect(on_dropped)
	_teardown()
	return true


func test_case_left_behind_is_lost_with_the_floor() -> bool:
	check(not LevelDb.IDS.is_empty(), "the game has levels")
	if LevelDb.IDS.size() < 2:
		return true
	_build()
	_director.begin(42)
	var dropped: Array[Node3D] = []
	var on_dropped := func(case: Node3D) -> void: dropped.append(case)
	Events.implant_case_dropped.connect(on_dropped)
	_kill_all()
	await physics_frames(2)
	check(not dropped.is_empty(), "a case lies on the floor")
	await _leave_by_lift()
	check_eq(_director.run.floor_index, 1, "the next floor")
	check_eq(_director.state, RunDirector.State.FIGHT, "is fought at once, with no choice in between")
	await physics_frames(2)
	check(not is_instance_valid(dropped[0]) or dropped[0].is_queued_for_deletion(), "the case stayed above")
	check(_director.run.owned.is_empty(), "and its implant is lost")
	Events.implant_case_dropped.disconnect(on_dropped)
	_teardown()
	return true


func test_death_in_a_level_ends_the_run() -> bool:
	_build()
	_director.begin(42)
	var hit := HitInfo.make(99.0, HitInfo.KIND_MELEE)
	_player_health.apply_hit(hit)
	# The player scene reports its own death; the test player is a bare body.
	Events.player_died.emit(hit)
	check_eq(_director.state, RunDirector.State.DEAD, "dead")
	_stand_at_lift(1.0)
	await seconds(0.8)
	check_eq(_exits.lift_state, ExitDirector.LiftState.IDLE, "no lift for the dead")
	_teardown()
	return true


func test_call_of_the_house_arrives_by_lift() -> bool:
	_build()
	_director.begin(42)
	# The first level has no snitch; the lift rule is the same for any call.
	var came := _exits.bring_lift([RunPlanner.RAIDER, RunPlanner.RAIDER] as Array[StringName])
	check_eq(came, 2, "two stepped out of the lift")
	check_eq(_exits.lift_state, ExitDirector.LiftState.OPEN, "the doors are open")
	_teardown()
	return true


func test_planned_run_is_untouched_by_the_exit_code() -> bool:
	_build()
	Tuning.add_modifier(SOURCE, RunState.LEVELS_KEY, Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_director.begin(42)
	check(not _director.run.is_levels, "a planned run")
	check(not _waves.keep_open, "its floors are cleared")
	check(not _exits.has_exits(), "and have no exits")
	_kill_all()
	for step in 40:
		if _director.state != RunDirector.State.FIGHT:
			break
		_kill_all()
		await physics_frames(2)
	check_eq(_director.state, RunDirector.State.CHOOSING, "clearing the floor opens the choice")
	check(not tree.paused, "without a pause: nothing moves between floors anyway")
	check(_director.choose_index(0), "an implant is taken")
	check_eq(_director.run.floor_index, 1, "and the run descends")
	_teardown()
	return true


func test_the_house_answers_one_call_on_a_level() -> bool:
	if LevelDb.IDS.size() < 2:
		check(true, "no level with a snitch yet")
		return true
	_build()
	Tuning.add_modifier(SOURCE, &"hunt/call_duration", Tuning.Op.SET, 0.0)
	_director.begin(42, 49)
	var plan := _director.run.current()
	check(plan.snitch_hall() >= 0, "floor 49 has a snitch")
	var speakers := _hunt.get_speakers()
	check(speakers.size() >= 2, "and loudspeakers")
	var before := _waves.alive_count()
	# Anybody may stand for the snitch: the hunt asks only that the caller lives.
	var caller := _waves.get_enemies()[0]
	check(_hunt.request_call(caller, speakers[0]), "the first call is taken")
	speakers[0].call(&"run_out")
	check_eq(_waves.alive_count(), before + plan.call_crew.size(), "the crew of the level came")
	check_eq(_exits.lift_state, ExitDirector.LiftState.OPEN, "by lift")
	check_eq(_hunt.state, HuntDirector.State.OFF, "the hunt on the floor is over")
	check(not _hunt.request_call(caller, speakers[1]), "a second call is refused")
	_teardown()
	return true
