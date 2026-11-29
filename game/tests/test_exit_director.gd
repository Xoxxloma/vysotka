extends TestCase

const SOURCE := &"test_exit_director"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const StubExit := preload("res://tests/stubs/stub_exit.gd")

## Door line of the test level: z = -2, the cabin behind it (z -4..-2), the hall in front.
const AT_DOORS := Vector3(0.0, 0.0, -1.0)
const IN_CABIN := Vector3(0.0, 0.0, -3.0)
const FAR_AWAY := Vector3(-3.0, 0.0, 3.0)
const ON_SLAB := Vector3(5.0, 0.0, 3.0)

var _arena: Arena
var _waves: WaveDirector
var _exits: ExitDirector
var _player: CharacterBody3D
var _player_health: Health
var _taken: Array[StringName] = []


static func _level() -> LevelDef:
	var level := LevelDef.new()
	level.id = &"test_exit"
	level.rows = PackedStringArray([
		"###LL###",
		"1.......",
		"....e...",
		"..S...X.",
	])
	level.place("1", "Холл", RoomHall.LIFT)
	return level


func _build(cargo: Array[StringName] = [], lift_wait: float = -1.0, at_doors: bool = true) -> void:
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"exit/lift_wait", Tuning.Op.SET, 2.0)
	Tuning.add_modifier(SOURCE, &"exit/lift_open_time", Tuning.Op.SET, 3.0)
	Tuning.add_modifier(SOURCE, &"exit/door_close", Tuning.Op.SET, 1.0)
	_taken.clear()
	_arena = Arena.new()
	add_node(_arena)
	_arena.build(LevelBuilder.build(_level()))
	_player = CharacterBody3D.new()
	_player_health = Health.new()
	_player_health.name = "Health"
	_player_health.max_hp = 6.0
	_player.add_child(_player_health)
	add_node(_player)
	_player.global_position = FAR_AWAY
	_waves = WaveDirector.new()
	add_node(_waves)
	# The directors are stepped by hand.
	_waves.set_physics_process(false)
	_waves.keep_open = true
	_waves.start([], _arena, _player, RandomNumberGenerator.new())
	_exits = ExitDirector.new()
	add_node(_exits)
	_exits.set_physics_process(false)
	var stub := StubEnemy.make_scene()
	var scenes: Dictionary[StringName, PackedScene] = {RunPlanner.RAIDER: stub, RunPlanner.MINIBOSS: stub}
	_exits.setup(_arena, _waves, _player, StubExit.make_scene(), StubExit.make_scene(), scenes)
	_exits.exit_taken.connect(func(kind: StringName) -> void: _taken.append(kind))
	var plan := FloorPlan.new()
	plan.number = 49
	plan.level_id = &"test_exit"
	plan.lift_wait = lift_wait
	plan.lift_cargo = cargo
	plan.lift_call_at_doors = at_doors
	_exits.start_floor(plan)


func _teardown() -> void:
	Tuning.remove_modifiers(SOURCE)


func _step(duration: float) -> void:
	var left := duration
	while left > 0.0001:
		_exits.advance(minf(left, 0.1))
		left -= 0.1


func _kill(enemy: Node3D) -> void:
	(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))


func test_exits_stand_where_the_level_puts_them() -> bool:
	_build()
	check(_exits.has_lift(), "the floor has a lift")
	check_eq(_exits.lift_state, ExitDirector.LiftState.IDLE, "the lift waits to be called")
	var lift := _exits.get_lift()
	check_near(lift.global_position.x, 0.0, "lift x")
	check_near(lift.global_position.z, -2.0, "the lift stands on the door line")
	var out := -lift.global_transform.basis.z
	check_near(out.z, 1.0, "the lift looks out of its cabin into the hall", 0.01)
	check_eq(_exits.get_slabs().size(), 1, "one weak slab")
	check_near(_exits.get_slabs()[0].global_position.x, 5.0, "slab x")
	_teardown()
	return true


func test_lift_is_called_by_coming_to_the_doors() -> bool:
	_build()
	var called: Array[float] = []
	var on_called := func(_lift: Node3D, wait: float) -> void: called.append(wait)
	Events.exit_lift_called.connect(on_called)
	_step(1.0)
	check_eq(_exits.lift_state, ExitDirector.LiftState.IDLE, "nobody at the doors: no call")
	_player.global_position = AT_DOORS
	_step(0.1)
	check_eq(_exits.lift_state, ExitDirector.LiftState.WAITING, "the lift is on its way")
	check_eq(called, [2.0] as Array[float], "exit_lift_called carries the wait")
	check_eq(_exits.get_lift().get(&"waits_started"), 1, "the lift shows the wait")
	# The count goes on with the player gone.
	_player.global_position = FAR_AWAY
	_step(1.0)
	check_near(_exits.wait_left(), 1.0, "half of the wait is left", 0.11)
	_step(1.1)
	check_eq(_exits.lift_state, ExitDirector.LiftState.OPEN, "the doors open after the wait")
	check_eq(_exits.get_lift().get(&"times_opened"), 1, "open() was called once")
	check_eq(called.size(), 1, "one call")
	Events.exit_lift_called.disconnect(on_called)
	_teardown()
	return true


func test_walking_into_the_lift_hall_calls_the_lift() -> bool:
	_build([], -1.0, false)
	# The whole map below the cabin row is the hall of the test level.
	_step(0.1)
	check_eq(_exits.lift_state, ExitDirector.LiftState.WAITING, "the player stands in the hall: the lift is coming")
	_teardown()
	_build([], -1.0, true)
	_step(0.5)
	check_eq(_exits.lift_state, ExitDirector.LiftState.IDLE, "a floor that asks for it is called at the doors only")
	_teardown()
	return true


func test_lift_leaves_without_the_player_and_can_be_called_again() -> bool:
	_build()
	var left: Array[Node3D] = []
	var on_left := func(lift: Node3D) -> void: left.append(lift)
	Events.exit_lift_left.connect(on_left)
	_player.global_position = AT_DOORS
	_step(0.1)
	_player.global_position = FAR_AWAY
	_step(2.1)
	check_eq(_exits.lift_state, ExitDirector.LiftState.OPEN, "open")
	_step(3.1)
	check_eq(_exits.lift_state, ExitDirector.LiftState.IDLE, "the lift left after its open time")
	check_eq(_exits.get_lift().get(&"times_closed"), 1, "the doors are shut again")
	check_eq(left.size(), 1, "exit_lift_left was sent")
	check(_taken.is_empty(), "nobody left the floor")
	_player.global_position = AT_DOORS
	_step(0.1)
	check_eq(_exits.lift_state, ExitDirector.LiftState.WAITING, "a second call starts a second wait")
	Events.exit_lift_left.disconnect(on_left)
	_teardown()
	return true


func test_doors_close_behind_the_player_and_end_the_floor() -> bool:
	_build()
	var events: Array[StringName] = []
	var on_taken := func(kind: StringName) -> void: events.append(kind)
	Events.exit_taken.connect(on_taken)
	_player.global_position = AT_DOORS
	_step(2.2)
	_player.global_position = IN_CABIN
	_step(0.1)
	check_eq(_exits.lift_state, ExitDirector.LiftState.CLOSING, "the doors start to close")
	_step(0.5)
	check(_taken.is_empty(), "not yet")
	# Stepping out stops the doors, the open time does not run while he is inside.
	_player.global_position = AT_DOORS
	_step(0.1)
	check_eq(_exits.lift_state, ExitDirector.LiftState.OPEN, "the player stepped out: open again")
	_player.global_position = IN_CABIN
	_step(0.1)
	_step(0.8)
	check(_taken.is_empty(), "the close count started over")
	_step(0.3)
	check_eq(_taken, [ExitSpot.LIFT] as Array[StringName], "the floor is left by lift")
	check_eq(events, [ExitSpot.LIFT] as Array[StringName], "Events.exit_taken was sent")
	_step(5.0)
	check_eq(_taken.size(), 1, "the exit is taken once")
	Events.exit_taken.disconnect(on_taken)
	_teardown()
	return true


func test_player_waiting_in_the_cabin_keeps_the_lift() -> bool:
	_build()
	_player.global_position = AT_DOORS
	_step(2.2)
	var guard := _waves.reinforce_at(_wave(1), [Vector3(0.0, 0.0, -0.5)])
	_player.global_position = IN_CABIN
	_step(6.0)
	check_eq(_exits.lift_state, ExitDirector.LiftState.OPEN, "the lift does not leave with the player inside")
	check(_exits.blocked(), "an enemy on the threshold holds the doors")
	check(_taken.is_empty(), "the floor is not over")
	_kill(guard[0])
	_step(0.1)
	check(not _exits.blocked(), "the threshold is clear")
	_step(1.1)
	check_eq(_taken, [ExitSpot.LIFT] as Array[StringName], "the doors closed after the last one fell")
	_teardown()
	return true


func test_enemy_far_from_the_doors_does_not_hold_them() -> bool:
	_build()
	_waves.reinforce_at(_wave(1), [Vector3(-5.0, 0.0, 2.0)])
	_player.global_position = AT_DOORS
	_step(2.2)
	_player.global_position = IN_CABIN
	_step(1.2)
	check_eq(_taken, [ExitSpot.LIFT] as Array[StringName], "you may leave with enemies alive")
	_teardown()
	return true


func test_cargo_of_the_level_steps_out_when_the_doors_open() -> bool:
	_build([RunPlanner.MINIBOSS, RunPlanner.RAIDER] as Array[StringName], 4.0)
	var cargo_events: Array[int] = []
	var on_cargo := func(count: int) -> void: cargo_events.append(count)
	Events.exit_cargo_changed.connect(on_cargo)
	check_eq(_exits.cargo_count(), 2, "two ride in the lift")
	_player.global_position = AT_DOORS
	_step(0.1)
	check_near(_exits.wait_left(), 4.0, "the level sets its own wait", 0.11)
	check_eq(cargo_events, [2] as Array[int], "the call tells who is coming")
	check_eq(_waves.alive_count(), 0, "nobody yet")
	_step(4.0)
	check_eq(_waves.alive_count(), 2, "both stepped out")
	check_eq(_exits.cargo_count(), 0, "the cabin is empty")
	check_eq(cargo_events, [2, 0] as Array[int], "and says so")
	for enemy in _waves.get_enemies():
		check(enemy.global_position.z < -2.0 and enemy.global_position.z > -4.0, "they stand in the cabin")
	# The lift does not leave with them inside, and the player cannot ride with them.
	_step(4.0)
	check_eq(_exits.lift_state, ExitDirector.LiftState.OPEN, "the lift stays while somebody is in the cabin")
	_player.global_position = IN_CABIN
	_step(2.0)
	check(_taken.is_empty(), "the lift does not go while they hold the doors")
	Events.exit_cargo_changed.disconnect(on_cargo)
	_teardown()
	return true


func test_the_house_brings_the_lift() -> bool:
	_build()
	var opened: Array[int] = []
	var on_opened := func(_lift: Node3D, count: int) -> void: opened.append(count)
	Events.exit_lift_opened.connect(on_opened)
	var ids: Array[StringName] = [RunPlanner.RAIDER, RunPlanner.RAIDER]
	check_eq(_exits.bring_lift(ids), 2, "two came")
	check_eq(_exits.lift_state, ExitDirector.LiftState.OPEN, "the doors are open without a call")
	check_eq(_waves.alive_count(), 2, "they are on the floor")
	check_eq(opened, [2] as Array[int], "exit_lift_opened tells how many")
	# A second call while the doors are open: they come out at once.
	check_eq(_exits.bring_lift([RunPlanner.RAIDER] as Array[StringName]), 1, "one more")
	check_eq(_waves.alive_count(), 3, "three now")
	check_eq(_exits.get_lift().get(&"times_opened"), 1, "the doors were opened once")
	Events.exit_lift_opened.disconnect(on_opened)
	_teardown()
	return true


func test_the_house_cuts_the_wait_short() -> bool:
	_build()
	_player.global_position = AT_DOORS
	_step(0.5)
	check_eq(_exits.lift_state, ExitDirector.LiftState.WAITING, "waiting")
	_exits.bring_lift([RunPlanner.RAIDER] as Array[StringName])
	check_eq(_exits.lift_state, ExitDirector.LiftState.OPEN, "the lift is here at once")
	check_eq(_waves.alive_count(), 1, "with a passenger")
	_teardown()
	return true


func test_player_in_the_doorway_is_not_shut_in() -> bool:
	_build()
	_player.global_position = AT_DOORS
	_step(2.2)
	# Past the door line, not yet deep enough to ride: the open time runs out on him.
	_player.global_position = Vector3(0.0, 0.0, -2.4)
	_step(5.0)
	check_eq(_exits.lift_state, ExitDirector.LiftState.OPEN, "the doors do not shut on the player")
	check_eq(_exits.get_lift().get(&"times_closed"), 0, "close() was not called")
	# The open time stood still while he was in the doorway; it runs again once he is out.
	_player.global_position = FAR_AWAY
	_step(2.0)
	check_eq(_exits.lift_state, ExitDirector.LiftState.OPEN, "the lift gives him the rest of its time")
	_step(1.2)
	check_eq(_exits.lift_state, ExitDirector.LiftState.IDLE, "and leaves")
	_teardown()
	return true


func test_player_shut_in_the_cabin_calls_the_lift_from_inside() -> bool:
	_build()
	_player.global_position = IN_CABIN
	_step(0.1)
	check_eq(_exits.lift_state, ExitDirector.LiftState.WAITING, "the lift answers a player behind its doors")
	_step(2.1)
	check_eq(_exits.lift_state, ExitDirector.LiftState.CLOSING, "the doors opened and are closing behind him")
	_step(1.1)
	check_eq(_taken, [ExitSpot.LIFT] as Array[StringName], "he rides away")
	_teardown()
	return true


func test_reinforcements_step_out_in_front_when_the_player_is_in_the_cabin() -> bool:
	_build()
	_player.global_position = AT_DOORS
	_step(2.2)
	_player.global_position = IN_CABIN
	_exits.bring_lift([RunPlanner.RAIDER] as Array[StringName])
	var enemy := _waves.get_enemies()[0]
	check(enemy.global_position.z > -2.0, "nobody appears inside the player")
	_teardown()
	return true


func test_hole_takes_the_player_only_when_the_slab_is_broken() -> bool:
	_build()
	var broken: Array[Node3D] = []
	var on_broken := func(slab: Node3D) -> void: broken.append(slab)
	Events.exit_slab_broken.connect(on_broken)
	_player.global_position = ON_SLAB
	_step(0.5)
	check(_taken.is_empty(), "a whole slab holds")
	_player.global_position = FAR_AWAY
	_exits.get_slabs()[0].set(&"slab_broken", true)
	_step(0.3)
	check_eq(broken.size(), 1, "exit_slab_broken is sent once")
	check(_taken.is_empty(), "a hole nobody stepped into is not an exit")
	_player.global_position = ON_SLAB
	_step(0.1)
	check_eq(_taken, [ExitSpot.HOLE] as Array[StringName], "the player fell through")
	Events.exit_slab_broken.disconnect(on_broken)
	_teardown()
	return true


func test_nothing_happens_once_the_player_is_dead() -> bool:
	_build()
	_player_health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	_player.global_position = AT_DOORS
	_step(1.0)
	check_eq(_exits.lift_state, ExitDirector.LiftState.IDLE, "a dead player calls no lift")
	check_eq(_exits.bring_lift([RunPlanner.RAIDER] as Array[StringName]), 0, "and the house sends nobody")
	_teardown()
	return true


func test_next_floor_replaces_the_exits() -> bool:
	_build()
	var old_lift := _exits.get_lift()
	_player.global_position = AT_DOORS
	_step(0.1)
	var plan := FloorPlan.new()
	plan.level_id = &"test_exit"
	_exits.start_floor(plan)
	check(_exits.get_lift() != old_lift, "a new lift")
	check(old_lift.is_queued_for_deletion(), "the old one is freed")
	check_eq(_exits.lift_state, ExitDirector.LiftState.IDLE, "and waits to be called")
	check_eq(_exits.get_slabs().size(), 1, "one slab, not two")
	_teardown()
	return true


func _wave(count: int) -> WaveDef:
	return WaveDef.new().add(StubEnemy.make_scene(), count)
