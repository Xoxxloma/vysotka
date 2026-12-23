## The wave director's entries: a wave's own share, the third waiting for three, the late and the apart
## ones, a wave from the world through the ways in (the waves' order and timing in test_waves).
extends "res://tests/waves_case.gd"

func _members(kind: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in _director.get_enemies():
		if node.get_meta(&"kind") == kind:
			out.append(node)
	return out


func test_a_wave_with_a_share_of_its_own() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var first := _wave(_stub_scene(&"a"), 4)
	first.next_share = 0.5
	var waves: Array[WaveDef] = [first, _wave(_stub_scene(&"b"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(_tuned(&"wave/spawn_telegraph") + DT)
	var a := _members(&"a")
	_kill(a[0])
	_director.advance(DT)
	check_eq(_director.wave_index, 0, "3 of 4 alive: more than its half")
	_kill(a[1])
	_director.advance(DT)
	check_eq(_director.wave_index, 1, "half of it dead: the next comes, though the knob is off")
	Tuning.remove_modifiers(KNOB_SOURCE)
	return true


func test_the_third_waits_for_three_and_no_shooter() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var shooter := _stub_scene(&"shooter")
	var second := WaveDef.new().add(_stub_scene(&"creep"), 5).add(shooter, 1)
	second.next_alive_max = 3
	second.next_without.append(shooter)
	var waves: Array[WaveDef] = [second, _wave(_stub_scene(&"third"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(_tuned(&"wave/spawn_telegraph") + DT)
	var creeps := _members(&"creep")
	for i in 4:
		_kill(creeps[i])
	_director.advance(DT)
	check_eq(_director.wave_alive_count(), 2, "control: a creep and the shooter alive")
	check_eq(_director.wave_index, 0, "2 alive, but one is a shooter: the third waits")
	_kill(_members(&"shooter")[0])
	_director.advance(DT)
	check_eq(_director.wave_index, 1, "the shooter dead: the third comes, one creep of the second still alive")
	return true


## Shooters killed last must not hold the third wave back: with a shooter among the last 3 it waits
## wave/shooter_grace at most.
func test_a_shooter_holds_the_third_no_longer_than_its_grace() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	check_near(Tuning.default_of(&"wave/shooter_grace"), 3.0, "wave/shooter_grace is 3 s")
	var shooter := _stub_scene(&"shooter")
	var second := WaveDef.new().add(_stub_scene(&"creep"), 5).add(shooter, 1)
	second.next_alive_max = 3
	second.next_without.append(shooter)
	var waves: Array[WaveDef] = [second, _wave(_stub_scene(&"third"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(_tuned(&"wave/spawn_telegraph") + DT)
	var creeps := _members(&"creep")
	for i in 3:
		_kill(creeps[i])
	_director.advance(DT)
	check_eq(_director.wave_alive_count(), 3, "control: two creeps and the shooter left")
	for i in roundi(2.9 / DT):
		_director.advance(DT)
	check_eq(_director.wave_index, 0, "the shooter alive: the third waits, 2.9 s")
	_director.advance(0.15)
	check_eq(_director.wave_index, 1, "3 s after the second fell to 3: the third comes anyway")
	check_eq(_director.last_start_reason, WaveDirector.REASON_SHARE, "on the rule of the wave, not cleared")
	return true


func test_a_late_one_comes_after_its_delay() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var wave := WaveDef.new().add(_stub_scene(&"brute"), 1).add(_stub_scene(&"brute"), 1, 0, true, 5.0)
	var waves: Array[WaveDef] = [wave]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.alive_count(), 1, "the first brute at once")
	check_eq(_director.wave_size(), 2, "the wave counts the late one")
	check_eq(_director.wave_alive_count(), 2, "and waits for it")
	_kill_all()
	for i in roundi(4.9 / DT):
		_director.advance(DT)
	check_eq(_director.alive_count(), 0, "nobody before 5 s")
	check(_director.is_running(), "the room is not cleared while one is still to come")
	_director.advance(0.2)
	check_eq(_director.alive_count(), 1, "the second brute 5 s after the first")
	return true


func test_the_apart_ones_come_from_the_points_farthest_apart() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var wave := WaveDef.new().add(_stub_scene(&"creep"), 3).add(_stub_scene(&"shooter"), 2, 0, false, 0.0, true)
	var waves: Array[WaveDef] = [wave]
	_director.start(waves, _arena, _target, _rng(7))
	var points: Array[Vector3] = []
	var target_at := _target.global_position
	for point in _arena.get_enemy_spawns():
		if Vector2(point.x - target_at.x, point.z - target_at.z).length() >= _tuned(&"wave/min_spawn_distance"):
			points.append(point)
	var widest := 0.0
	for a in points:
		for b in points:
			widest = maxf(widest, a.distance_to(b))
	var shooters := _members(&"shooter")
	check_eq(shooters.size(), 2, "two shooters")
	if shooters.size() == 2:
		var between := shooters[0].global_position.distance_to(shooters[1].global_position)
		check(between >= widest - 2.0 * _tuned(&"wave/spawn_spread") - 0.1, "as far apart as the room's spawn points go: %.1f of %.1f m" % [between, widest])
	return true


## Q-10: a member of the wave killed and freed (as a real enemy is) must not be
## looked for in the typed arrays: that printed an engine error every step.
func test_a_freed_member_of_the_wave_is_forgotten_quietly() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var first := _wave(_stub_scene(&"a"), 4)
	first.next_share = 0.5
	var waves: Array[WaveDef] = [first, _wave(_stub_scene(&"b"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(_tuned(&"wave/spawn_telegraph") + DT)
	var a := _members(&"a")
	_kill(a[0])
	a[0].free()
	_director.advance(DT)
	check_eq(_director.wave_alive_count(), 3, "three of the wave alive, the freed one not counted")
	_kill(a[1])
	a[1].free()
	_director.advance(DT)
	check_eq(_director.wave_index, 1, "half of it gone: the next wave")
	return true


## The ways in of the test arena, by the layout order (as Arena.announce_entry counts them).
func _ways() -> Array[EntryPoint]:
	return EntryPoint.all_of(_arena)


func _lit_ways() -> Array[EntryPoint]:
	var out: Array[EntryPoint] = []
	for way in _ways():
		if way.is_lit():
			out.append(way)
	return out


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _from_world(scene: PackedScene, count: int) -> WaveDef:
	var wave := _wave(scene, count)
	wave.from_world = true
	return wave


## Rules §8: a wave of the stream comes in from the world. Its ways
## in light up wave/entry_warning before anyone steps out, none of them nearer to
## the hero than wave/entry_min_distance; every enemy steps out of a way in
## (Enemy.enter_from), none from a mark on the floor; the wave waits for them.
func test_a_wave_from_the_world_comes_through_the_ways_in() -> bool:
	_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
	var ways := _ways()
	check(ways.size() >= 4, "control: the room has its ways in (%d)" % ways.size())
	# The hero 1.5 m in front of one of them.
	if not ways.is_empty():
		_target.global_position = ways[0].as_entry()["at"] + ways[0].inward_3d() * 1.5
	var near := 0
	for way in ways:
		if _flat_distance(way.as_entry()["at"], _target.global_position) < _tuned(&"wave/entry_min_distance"):
			near += 1
	check(near >= 1, "control: a way in is near the hero")
	var waves: Array[WaveDef] = [_from_world(_stub_scene(&"creep", true), 5)]
	_director.start(waves, _arena, _target, _rng(3))
	check_eq(_director.alive_count(), 0, "nobody at once")
	check_eq(_director.wave_size(), 5, "the wave counts the five to come")
	check_eq(_director.wave_alive_count(), 5, "and waits for them")
	var lit := _lit_ways()
	check(not lit.is_empty(), "their ways in light up at once")
	for way in lit:
		check(_flat_distance(way.as_entry()["at"], _target.global_position) >= _tuned(&"wave/entry_min_distance"),
			"a lit way %s m from the hero, no nearer than wave/entry_min_distance" % snappedf(_flat_distance(way.as_entry()["at"], _target.global_position), 0.1))
	for i in roundi((_tuned(&"wave/entry_warning") - 0.05) / DT):
		_director.advance(DT)
	check_eq(_director.alive_count(), 0, "nobody steps out before the warning is over")
	var known := {}
	var most_at_once := 0
	for i in roundi(3.0 / DT):
		_director.advance(DT)
		var fresh := {}
		for enemy in _director.get_enemies():
			var stub := enemy as WaveEnteringStub
			if known.has(enemy) or stub == null or stub.entered_from.is_empty():
				continue
			known[enemy] = true
			var key: Vector3 = stub.entered_from["at"]
			fresh[key] = fresh.get(key, 0) + 1
		for key: Vector3 in fresh:
			most_at_once = maxi(most_at_once, fresh[key])
	check_eq(_director.alive_count(), 5, "all five out within 3 s after it")
	check_eq(most_at_once, 1, "the ones that share a way step out of it one by one")
	var used: Dictionary = {}
	for enemy in _director.get_enemies():
		var stub := enemy as WaveEnteringStub
		check(stub != null and not stub.entered_from.is_empty(), "%s stepped in from a way in" % enemy.name)
		if stub == null or stub.entered_from.is_empty():
			continue
		var at: Vector3 = stub.entered_from["at"]
		used[at] = true
		check(stub.at_step_in.distance_to(at) < 0.01, "and stood at it as it stepped in")
		check(not _is_room_spawn(stub.at_step_in), "not on a mark on the floor")
		check_near(stub.enter_seconds, _tuned(&"wave/spawn_telegraph"), "it walks in for wave/spawn_telegraph")
		check(_flat_distance(at, _target.global_position) >= _tuned(&"wave/entry_min_distance"), "its way is far enough from the hero")
	check(used.size() >= mini(2, ways.size() - near), "more than one way in is used: %d" % used.size())
	check(used.size() < 5, "control: some of the five share a way (%d ways for five)" % used.size())
	check_eq(_director.wave_alive_count(), 5, "the five are the wave")
	return true


## Bodies built in one frame make a long frame: one steps out a tick at most - those whose time came together
## (the first of each way) the next ticks; all out.
func test_one_steps_out_a_tick() -> bool:
	_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
	var waves: Array[WaveDef] = [_from_world(_stub_scene(&"creep", true), 4)]
	_director.start(waves, _arena, _target, _rng(3))
	var most := 0
	var before := 0
	for i in roundi(4.0 / DT):
		_director.advance(DT)
		var now := _director.alive_count()
		most = maxi(most, now - before)
		before = now
	check_eq(_director.alive_count(), 4, "control: all four out within 4 s")
	check_eq(most, WaveDirector.SPAWNS_PER_TICK, "one a tick at most (the first of each way together before)")
	return true


## 2.1: the two shooters of a wave from the world come out of opposite walls.
func test_the_apart_ones_from_the_world_come_from_opposite_walls() -> bool:
	_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
	var walls: Dictionary = {}
	for way in _ways():
		walls[way.wall()] = true
	check(walls.has(&"east") and walls.has(&"west"), "control: the room has ways in on both side walls")
	for seed_value in [1, 2, 3, 4]:
		_director.stop()
		var wave := WaveDef.new().add(_stub_scene(&"creep", true), 3).add(_stub_scene(&"shooter", true), 2, 0, false, 0.0, true)
		wave.from_world = true
		var waves: Array[WaveDef] = [wave]
		_director.start(waves, _arena, _target, _rng(seed_value))
		for i in roundi(3.0 / DT):
			_director.advance(DT)
		var shooter_walls: Array[StringName] = []
		for enemy in _members(&"shooter"):
			var stub := enemy as WaveEnteringStub
			if stub != null and not stub.entered_from.is_empty():
				shooter_walls.append(stub.entered_from["wall"])
		check_eq(shooter_walls.size(), 2, "seed %d: two shooters stepped in" % seed_value)
		if shooter_walls.size() == 2:
			check_eq(WaveDirector.OPPOSITE_WALLS.get(shooter_walls[0], &""), shooter_walls[1],
				"seed %d: from opposite walls (%s, %s)" % [seed_value, shooter_walls[0], shooter_walls[1]])
	return true


## A late one of a wave from the world (the second brute, +5 s): its way lights
## up when its delay is over, it steps out after the warning.
func test_a_late_one_from_the_world_is_announced_at_its_way_in() -> bool:
	_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
	var wave := WaveDef.new().add(_stub_scene(&"brute", true), 1).add(_stub_scene(&"brute", true), 1, 0, true, 5.0)
	wave.from_world = true
	var waves: Array[WaveDef] = [wave]
	var announced: Array[Vector3] = []
	var on_announced := func(at: Vector3, _kind: StringName) -> void: announced.append(at)
	Events.entry_announced.connect(on_announced)
	_director.start(waves, _arena, _target, _rng(5))
	check_eq(announced.size(), 1, "the first brute's way in is announced at once")
	for i in roundi((_tuned(&"wave/entry_warning") + 0.1) / DT):
		_director.advance(DT)
	check_eq(_director.alive_count(), 1, "the first brute out after the warning")
	_kill_all()
	for i in roundi((4.95 - _tuned(&"wave/entry_warning") - 0.1) / DT):
		_director.advance(DT)
	check_eq(announced.size(), 1, "no other way announced before the second is due")
	for i in roundi(0.1 / DT):
		_director.advance(DT)
	check_eq(announced.size(), 2, "at 5 s its way in is announced")
	check_eq(_director.alive_count(), 0, "and nobody is out yet")
	Events.entry_announced.disconnect(on_announced)
	check(_director.is_running(), "the room waits for it")
	for i in roundi((_tuned(&"wave/entry_warning") + 0.1) / DT):
		_director.advance(DT)
	check_eq(_director.alive_count(), 1, "the second brute steps out after the warning")
	var stub := _director.get_enemies()[0] as WaveEnteringStub if _director.alive_count() == 1 else null
	check(stub != null and not stub.entered_from.is_empty(), "out of a way in")
	return true


## A room with no ways in (the grey test room): a wave from the world comes on
## the marks as any other.
func test_a_room_without_ways_in_takes_a_wave_from_the_world_on_its_marks() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	check(_ways().is_empty(), "control: the grey room has no ways in")
	var waves: Array[WaveDef] = [_from_world(_stub_scene(&"creep", true), 3)]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.alive_count(), 3, "all three at once")
	for enemy in _director.get_enemies():
		check(_is_room_spawn(enemy.global_position) or enemy.global_position.distance_to(_arena.get_enemy_spawns()[0]) < 5.0, "%s on or round a mark" % enemy.name)
		check((enemy as WaveEnteringStub).entered_from.is_empty(), "%s did not step in from a way" % enemy.name)
	return true


## A wave not from the world (sets 0 and 1) keeps its marks in a room with ways in.
func test_a_wave_of_the_marks_ignores_the_ways_in() -> bool:
	_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"creep", true), 3)]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.alive_count(), 3, "all three at once")
	check(_lit_ways().is_empty(), "no way in lights up")
	for enemy in _director.get_enemies():
		check((enemy as WaveEnteringStub).entered_from.is_empty(), "%s came on a mark" % enemy.name)
	return true


## The second brute comes 5 s after the first steps out, though the first waits
## its turn at its way behind the creeps.
func test_a_late_one_from_the_world_comes_its_delay_after_the_first_of_its_kind() -> bool:
	var queued_seen := false
	for seed_value in [1, 2, 3, 4, 5]:
		_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
		var brute := _stub_scene(&"brute", true)
		var wave := WaveDef.new().add(_stub_scene(&"creep", true), 6).add(brute, 1).add(brute, 1, 0, true, 5.0)
		wave.from_world = true
		var waves: Array[WaveDef] = [wave]
		_director.start(waves, _arena, _target, _rng(seed_value))
		var out_at: Array[float] = []
		var known := {}
		var clock := 0.0
		for i in roundi(9.0 / DT):
			_director.advance(DT)
			clock += DT
			for enemy in _director.get_enemies():
				if known.has(enemy):
					continue
				known[enemy] = true
				if enemy.get_meta(&"kind") == &"brute":
					out_at.append(clock)
		check_eq(out_at.size(), 2, "seed %d: both brutes came" % seed_value)
		if out_at.size() == 2:
			queued_seen = queued_seen or out_at[0] > _tuned(&"wave/entry_warning") + 0.05
			check_near(out_at[1] - out_at[0], 5.0, "seed %d: the second 5 s after the first stepped out (it at %.2f s)" % [seed_value, out_at[0]], DT * 2.5)
		_director.stop()
	check(queued_seen, "control: in some room the first brute waited its turn at its way")
	return true
