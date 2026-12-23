## Task 6 (rules §8а), the tier in a run: the run is the tier from its first room to the boss.
## Each room's type, path and place in room_info and Events.tier_room_started;
## the waves of the type; at a fork the ways of the building with their hints,
## the way taken setting the path (Events.path_chosen) the next rooms come from;
## no place twice; a rest heals tier/rest_heal; the boss (its stand-in while
## there is none) won by clearing, the real one by Events.boss_fell.
extends TestCase

const SOURCE := &"test_tier_run"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const C := &"creep"
const B := &"brute"
const S := &"support"
const T := &"shooter"
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const SeededBoss := preload("res://tests/stubs/stub_seeded_boss.gd")
const TIER_WAVE := preload("res://run/tier_wave.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: HeroStub
var _rooms: Array[RoomInfo] = []
var _tier_rooms: Array[RoomInfo] = []
var _paths: Array[StringName] = []
var _doors: Array = []
var _ended: Array[RunSummary] = []
var _healed: Array[float] = []


## Rules §8а: the tier's rooms, rewards and hints with no rewards of §8б (`run/rewards` 0), on the
## game's drum.
func pinned() -> Dictionary:
	return {&"run/rewards": 0.0}


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	for signal_name: StringName in [&"tier_room_started", &"path_chosen", &"player_healed"]:
		for connection: Dictionary in Events.get_signal_connection_list(signal_name):
			if connection["callable"].get_object() == self:
				Events.disconnect(signal_name, connection["callable"])
	tree.paused = false


func _build(boss: PackedScene = null) -> void:
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	# No screen before the climb (§8а.14а): the run starts in room 1.
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = HeroStub.new()
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		C: StubEnemy.make_scene(C, "Крип"),
		B: StubEnemy.make_scene(B, "Громила"),
		S: StubEnemy.make_scene(S, "Поддержка"),
		T: StubEnemy.make_scene(T, "Стрелок"),
		RunDirector.BOSS: boss if boss != null else StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая"),
	}
	_director.setup(_arena, _player, _waves, scenes)
	_rooms = []
	_tier_rooms = []
	_paths = []
	_doors = []
	_ended = []
	_healed = []
	_director.room_started.connect(func(info: RoomInfo) -> void: _rooms.append(info))
	_director.doors_opened.connect(func(kinds: Array[StringName]) -> void: _doors.append(kinds))
	_director.run_ended.connect(func(summary: RunSummary) -> void: _ended.append(summary))
	if not Events.tier_room_started.is_connected(_on_tier_room):
		Events.tier_room_started.connect(_on_tier_room)
	if not Events.path_chosen.is_connected(_on_path):
		Events.path_chosen.connect(_on_path)
	if not Events.player_healed.is_connected(_on_healed):
		Events.player_healed.connect(_on_healed)


func _on_tier_room(info: RoomInfo) -> void:
	_tier_rooms.append(info)


func _on_path(path: StringName) -> void:
	_paths.append(path)


func _on_healed(amount: float) -> void:
	_healed.append(amount)


func _kill_wave() -> int:
	var killed := 0
	for enemy in _waves.get_enemies():
		var health := enemy.get_node(^"Health") as Health
		if health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE)):
			killed += 1
	return killed


## Kills every enemy as it comes till the room is no longer fought (the waves of
## the tier come in by the ways in, announced first): 30 s of game time at most.
func _clear_room() -> void:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return
		_kill_wave()
		await physics_frames(2)
	failures.append("room %d was never cleared" % _director.run.room)


func _take_door(kind: StringName) -> bool:
	for door in _arena.get_doors():
		if door.is_open() and door.kind == kind:
			door.entered.emit(kind)
			await RunSteps.room_built(_director)
			return true
	failures.append("no open door of kind `%s`" % kind)
	return false


## The roles of the waves of the room in progress, as [{role: count}] per wave.
func _wave_counts() -> Array:
	var out: Array = []
	for wave: Array in _director.services.rooms.room_waves:
		var counts := {}
		for enemy: Dictionary in wave:
			var key := "%s%s" % [enemy["role"], "*" if enemy.get("elite", false) else ""]
			counts[key] = int(counts.get(key, 0)) + 1
		out.append(counts)
	return out


func test_the_tier_runs_from_its_first_room_to_the_boss() -> bool:
	_build()
	# §8а.15 the tier won ends the run: its one tier, no roof (§8с.1, §8ф.1).
	Tuning.add_modifier(SOURCE, &"run/tiers", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/roof", Tuning.Op.SET, 0.0)
	_director.begin(4242)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	var plan := _director.plan()
	check(plan != null, "§8а the run is a tier")
	if plan == null:
		return true
	var used := {}
	var path := _director.run.path
	for room in range(1, plan.size() + 1):
		check_eq(_director.run.room, room, "control: room %d" % room)
		var info := _director.room_info()
		check_eq(info.type, plan.type_of(room), "room %d: its type in room_info" % room)
		check_eq(info.tier_rooms, plan.size(), "and the rooms of the tier")
		check(not _tier_rooms.is_empty() and _tier_rooms[-1].tier_room == room, "Events.tier_room_started for room %d" % room)
		var type: StringName = info.type
		if Tiers.FIGHTING.has(type):
			var key := TierPlan.room_key(info.template, info.mirrored)
			check(not used.has(key), "§8а.8 room %d is no room seen before: %s" % [room, key])
			used[key] = true
			# Rules §8ж.1 (task 14): the elite room's third wave in the second half only - in either half with
			# «Полная элитка» (`tier/elite_full` 1); «Засада вместо стычки» (`tier/ambush` 1): the skirmish one wave.
			var ambush := TIER_WAVE.tuned(&"tier/ambush") >= 0.5
			var elite_third: bool = plan.rooms[room - 1]["second_half"] or TIER_WAVE.tuned(&"tier/elite_full") >= 0.5
			var waves := {Tiers.SKIRMISH: 1 if ambush else 2, Tiers.FIGHT: 3, Tiers.HORDE: 4, Tiers.ELITE: 3 if elite_third else 2}
			check_eq(info.waves, waves[type], "§8ж.1 room %d, %s: its waves" % [room, type])
			# §8ям.6-7: «Капремонт» and «Уплотнение» take rooms of their own; the rest the pool of their place.
			if info.decree == &"":
				check(TierPlan.pool(info.place_path).has(info.template), "room %d from the pool of its place %s" % [room, info.place_path])
			check_eq(info.path, _director.run.path, "R-36 the room counts by the path chosen, wherever its place came from")
		if type == Tiers.REST or type == Tiers.REST_BOSS:
			check_eq(_director.state, RunDirector.State.CLEARED, "a rest: nobody there, the door open")
		if type == Tiers.BOSS:
			await _clear_room()
			break
		await _clear_room()
		var kinds: Array = _doors[-1]
		if plan.rooms[room - 1]["fork_after"]:
			check(kinds.size() >= 2 and kinds.all(func(k: StringName) -> bool: return Tiers.PATHS.has(k)), "§8а.5 a fork after room %d: the ways of the building %s" % [room, kinds])
			for door in _arena.get_doors():
				if door.is_open():
					check_eq(door.get_label(), TierPlan.hint_of(door.kind), "§8а.5 the hint over the %s" % door.kind)
			path = kinds[room % kinds.size()]
			await _take_door(path)
			check(not _paths.is_empty() and _paths[-1] == path, "Events.path_chosen %s" % path)
			check_eq(_director.run.path, path, "the path taken")
		else:
			check_eq(kinds, [Door.KIND_NEXT] as Array[StringName], "no fork after room %d: one way on" % room)
			await _take_door(Door.KIND_NEXT)
	check(not _ended.is_empty() and _ended[-1].victory, "§8а.15 the boss's room cleared: the tier is won")
	check_eq(_director.state, RunDirector.State.VICTORY, "«ЯРУС ПРОЙДЕН»")
	return true


func test_a_rest_heals_tier_rest_heal_and_the_path_its_creeps() -> bool:
	_build()
	# Task 79.8: tier/rest_heal 0 by default (was 25) - the doctor's «Отдых» on it, here 20.
	check_near(TierPlan.TUNING[&"tier/rest_heal"], 0.0, "79.8 the rest heals nothing of its own")
	Tuning.add_modifier(SOURCE, &"tier/rest_heal", Tuning.Op.SET, 20.0)
	_director.begin(4242)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	var plan := _director.plan()
	_player.health.hp = 10.0
	for room in range(1, plan.size()):
		if plan.type_of(room) == Tiers.REST:
			break
		await _clear_room()
		var kinds: Array = _doors[-1]
		await _take_door(kinds[0])
	check_eq(_director.room_type(), Tiers.REST, "control: the middle rest")
	check(_healed.size() > 0 and is_equal_approx(_healed[-1], 20.0), "§8а.2 the rest heals tier/rest_heal (79.8: the meta's 20): %s" % [_healed])
	return true


func test_the_creeps_of_a_wave_go_with_the_path() -> bool:
	_build()
	_director.begin(4242)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	_director.run.path = Tiers.STAIRS
	_director.start_room()
	await physics_frames(3)
	var type := _director.room_type()
	var stairs: Array = _wave_counts()
	_director.run.path = Tiers.VENT
	_director.start_room()
	await physics_frames(3)
	var vent: Array = _wave_counts()
	check(int(stairs[0].get("creep", 0)) > int(vent[0].get("creep", 0)), "§8а.6 more creeps on the stairs than in the vents (%s): %s / %s" % [type, stairs, vent])
	return true


func test_the_boss_falling_wins_the_tier() -> bool:
	_build()
	# §8а.15 the tier won ends the run: its one tier, no roof (§8с.1, §8ф.1).
	Tuning.add_modifier(SOURCE, &"run/tiers", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/roof", Tuning.Op.SET, 0.0)
	_director.begin(4242)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	_director.run.room = _director.plan().size()
	_director.start_room()
	await physics_frames(3)
	check_eq(_director.room_type(), Tiers.BOSS, "control: the boss's room")
	check_eq(_director.state, RunDirector.State.FIGHT, "control: fought")
	Events.boss_fell.emit(null)
	check_eq(_director.state, RunDirector.State.VICTORY, "§8а.15 Events.boss_fell: «ЯРУС ПРОЙДЕН»")
	return true


## The author's level of the boss alone (`run/start_at_boss` 1): the run starts
## in her arena with her, no screen before the climb even when it is on; her fall
## wins; a new run starts at her again.
func test_a_run_can_start_at_the_boss() -> bool:
	_build()
	# §8а.15 the tier won ends the run: its one tier, no roof (§8с.1, §8ф.1).
	Tuning.add_modifier(SOURCE, &"run/tiers", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/roof", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 1.0)
	# Rules §8л.4: the screen before the climb is `meta/perks` 0's.
	Tuning.add_modifier(SOURCE, &"meta/perks", Tuning.Op.SET, 0.0)
	# Rules §8з: a run with the basement buys there - the screen before the climb is a run's without it.
	Tuning.add_modifier(SOURCE, &"run/basement", Tuning.Op.SET, 0.0)
	Tuning.set_value(&"run/start_at_boss", 1.0)
	for attempt in 2:
		_rooms.clear()
		_director.begin(4242 + attempt)
		await physics_frames(3)
		await RunSteps.out_of_basement(_director)
		check_eq(_director.state, RunDirector.State.FIGHT, "run %d: her fight at once, no screen before the climb" % attempt)
		check(not tree.paused, "not paused")
		check_eq(_director.room_type(), Tiers.BOSS, "her room")
		check_eq(_rooms.size(), 1, "the run's first room is hers")
		if not _rooms.is_empty():
			check_eq(String(_rooms[0].template), String(RoomTemplates.TIER_BOSS), "her arena")
		var bosses := _waves.get_enemies().filter(func(enemy: Node3D) -> bool: return enemy.get(&"role") == RunDirector.BOSS)
		check_eq(bosses.size(), 1, "she is there")
		Events.boss_fell.emit(null)
		check_eq(_director.state, RunDirector.State.VICTORY, "her fall wins, as in the tier")
	Tuning.set_value(&"run/start_at_boss", 0.0)
	_director.begin(4250)
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.PREPARE, "control: at 0 the tier as before")
	return true


## Rules §8а.6: in the vents the creeps come out of ambush - their waves are
## ambushes (WaveDef.ambush), and an ambush takes the ways in far enough from
## the hero nearest first; on the other paths a random order.
func test_in_the_vents_the_creeps_come_from_the_ways_nearest_the_hero() -> bool:
	_build()
	# §8а.6 is the vents' own ambush (every way in, the nearest first); room 1 here is a skirmish, which
	# «Засада вместо стычки» (§8ж.1) makes an ambush of `tier/ambush_doors` ways - its own rule (R-111).
	Tuning.add_modifier(SOURCE, &"tier/ambush", Tuning.Op.SET, 0.0)
	_director.begin(4242)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	_director.run.path = Tiers.FLATS
	_director.start_room()
	await physics_frames(2)
	var flats: Array[WaveDef] = _wave_defs()
	check(not flats.is_empty() and flats.all(func(wave: WaveDef) -> bool: return not wave.ambush), "on the flats no ambush")
	_director.run.path = Tiers.VENT
	_director.run.tier_used.clear()
	# The shaft-box (game-developer2): its ways in on the boxes inside the room.
	for template in TierPlan.pool(Tiers.VENT):
		_director.run.tier_used[TierPlan.room_key(template, true)] = true
		if template != &"vent_box":
			_director.run.tier_used[TierPlan.room_key(template, false)] = true
	_director.start_room()
	await physics_frames(2)
	var vents: Array[WaveDef] = _wave_defs()
	check(not vents.is_empty() and vents.all(func(wave: WaveDef) -> bool: return wave.ambush), "§8а.6 in the vents every wave an ambush")
	var hero := _player.global_position
	var far_enough := Tuning.f(&"wave/entry_min_distance", 4.0)
	# The ways in as the vents' wave is sent (an ambush's order lives while its wave comes).
	var until := 300
	while _waves.wave_index < 0 and until > 0:
		await physics_frames(1)
		until -= 1
	check(_waves.wave_index >= 0, "control: the vents' first wave sent")
	var ways: Array[Dictionary] = _waves.ways_in()
	check(ways.size() >= 3, "control: the shaft-box has ways in: %d" % ways.size())
	var last := -1.0
	for way in ways:
		var at: Vector3 = way["at"]
		var distance := Vector2(at.x - hero.x, at.z - hero.z).length()
		check(distance >= far_enough - 0.001, "never nearer than wave/entry_min_distance")
		check(distance >= last - 0.001, "§8а.6 an ambush takes the nearest first: %.2f after %.2f" % [distance, last])
		last = distance
	return true


## The boss chooses her personalities by the run's seed (Boss.seed_with,
## game-developer2): the director gives her one from the run, the same for the
## same seed.
func test_the_boss_is_seeded_by_the_run() -> bool:
	var seeds: Array[int] = []
	var boss_scene: PackedScene = SeededBoss.make_boss_scene()
	for attempt in 2:
		_build(boss_scene)
		var seeded: Array[int] = []
		_director.begin(4242)
		await physics_frames(3)
		await RunSteps.out_of_basement(_director)
		_director.run.room = _director.plan().size()
		_director.start_room()
		await physics_frames(2)
		for enemy in _waves.get_enemies():
			if enemy is SeededBoss:
				seeded.append((enemy as SeededBoss).seeded)
		check_eq(seeded.size(), 1, "control: the boss came and was seeded")
		if not seeded.is_empty():
			seeds.append(seeded[0])
	check(seeds.size() == 2 and seeds[0] == seeds[1] and seeds[0] != 0, "the same seed, the same boss: %s" % [seeds])
	return true


## The director's contract (rules §8, docs/ARCHITECTURE.md): its states, signals and calls.
func test_states_and_signals_are_named_as_the_architecture_says() -> bool:
	for state_name: String in ["FIGHT", "CLEARED", "DEAD", "VICTORY"]:
		check(RunDirector.State.has(state_name), "state %s exists" % state_name)
	var director := RunDirector.new()
	for signal_name: StringName in [&"room_started", &"doors_opened", &"run_ended", &"state_changed"]:
		check(director.has_signal(signal_name), "signal %s exists" % signal_name)
	# Named in code: a renamed call breaks the compile, not this check.
	for method: Callable in [director.begin, director.request_restart, director.bind_drum]:
		check(method.is_valid(), "method %s exists" % method.get_method())
	director.free()
	return true


## A restart: the same run again keeps its seed; a new run asks for a seed of the scene's choice.
func test_restart_is_asked_with_the_same_seed_or_a_fresh_one() -> bool:
	_build()
	var asked: Array[int] = []
	_director.restart_requested.connect(func(run_seed: int) -> void: asked.append(run_seed))
	_director.begin(555)
	await RunSteps.out_of_basement(_director)
	_director.request_restart(false)
	_director.request_restart(true)
	check_eq(asked, [555, 0] as Array[int], "the same run again keeps its seed; a new run asks for a seed of the scene's choice")
	return true


## The run by its seed: the same seed the same first room and spawn points, whatever the global
## generator; other seeds change them.
func test_same_seed_gives_the_same_spawns() -> bool:
	seed(1)
	var first := await _record(1234)
	seed(2)
	check_eq(await _record(1234), first, "the same seed gives the same room and spawn points")
	var different := false
	for other: int in [1235, 1236, 1237]:
		different = different or await _record(other) != first
	check(different, "other seeds change them")
	return true


## The first room of a run of `run_seed`: its layout and its enemies' places; the stage freed after.
func _record(run_seed: int) -> String:
	_build()
	_director.begin(run_seed)
	await physics_frames(2)
	await RunSteps.out_of_basement(_director)
	var parts := PackedStringArray([String(_arena.layout.id)])
	for enemy in _waves.get_enemies():
		parts.append("%.2f,%.2f" % [enemy.global_position.x, enemy.global_position.z])
	_waves.stop()
	for node: Node in [_director, _waves, _arena, _player]:
		node.queue_free()
	await physics_frames(2)
	return "|".join(parts)


## The room's waves as the wave director holds them (WaveDirector.wave_def, wave_count).
func _wave_defs() -> Array[WaveDef]:
	var out: Array[WaveDef] = []
	for index in _waves.wave_count:
		out.append(_waves.wave_def(index))
	return out
