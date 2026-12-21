## Rules §8яэ.3-5 (task 71, the author 17.12): tier 3's decrees - on tier 3 only
## its own (Decree.TIER3), `t3/decrees` 4 on a path, any ordinary fighting room;
## «Аврал» (twice the enemies, half their health), «Тишина в зале» (a drum's shot
## calls two - task 94, 4 s apart, 3 a room), «Внеплановая проверка» (the third enemy's
## blow on the hero brings an elite; a hazard's blow counts nothing). «Аврал»,
## «Тишина» and «Приём» never on a horde.
extends TestCase

const SOURCE := &"test_decrees_t3_71"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SEEDS := 12

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _spawned: Array[Node3D] = []


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100000.0
		add_child(health)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


# --- the plan --------------------------------------------------------------------

func test_tier_3_takes_its_own_only() -> bool:
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	var open := Decree.open_on(3)
	for id in [Decree.APPOINTMENT, Decree.AUDIT, Decree.SILENCE, Decree.RUSH, Decree.OVERTIME]:
		check(open.has(id), "§8яэ.3 %s open on tier 3" % id)
		check(not Decree.open_on(2).has(id) and not Decree.open_on(1).has(id), "%s never below tier 3" % id)
	for id in open:
		check(Decree.TIER3.has(id), "the lead: tier 3 only its own - not %s" % id)
	check_eq(Decree.per_tier(3), 4, "t3/decrees 4")
	check_eq(Decree.per_tier(2), roundi(Decree.tuned(&"decree/per_tier")), "tiers 1-2 decree/per_tier as before")
	for id in [Decree.RUSH, Decree.SILENCE, Decree.APPOINTMENT]:
		check(not Decree.fits_room(id, TierPlan.HORDE), "%s never on a horde" % id)
		check(Decree.fits_room(id, TierPlan.FIGHT) and Decree.fits_room(id, TierPlan.SKIRMISH), "%s on a fight and a skirmish" % id)
	check(Decree.fits_room(Decree.AUDIT, TierPlan.HORDE), "the audit on a horde too")
	return true


## Every path through tier 3: its own decrees only, each once, never on an elite
## room or a horde it may not take; most rooms with one (at least 3 a path).
func test_tier_3_paths() -> bool:
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	_knob(&"decree/enabled", 1.0)
	var paths := 0
	var bad: Array[String] = []
	var least := 99
	var counts := {}
	for n in SEEDS:
		for path: Dictionary in TierPlan.paths_of(7160 + n, 3):
			paths += 1
			var laid: Array[StringName] = []
			for room: Dictionary in path["rooms"]:
				var id := StringName(room["decree"])
				if id == &"":
					continue
				if not Decree.TIER3.has(id) or laid.has(id) or not Decree.fits_room(id, room["type"]):
					bad.append("seed %d: %s in a %s" % [7160 + n, id, room["type"]])
				laid.append(id)
			least = mini(least, laid.size())
			counts[laid.size()] = int(counts.get(laid.size(), 0)) + 1
	print("NOTE §8яэ.3 tier 3's decrees a path (count: paths): %s of %d" % [counts, paths])
	check(paths >= SEEDS * 3, "control: paths walked: %d" % paths)
	check(bad.is_empty(), "§8яэ.3 the rules on every path: %s" % "; ".join(bad))
	# The ordinary fighting rooms of a path are 2-5 (the chief's room an elite one,
	# the vents' edit), a horde takes the audit only: t3/decrees 4 is a ceiling -
	# one at least, most paths two or more.
	check(least >= 1, "«почти каждая комната»: one at least a path, the fewest %d" % least)
	var two := 0
	for laid: int in counts:
		two += int(counts[laid]) if laid >= 2 else 0
	check(two * 2 >= paths, "most paths two or more: %d of %d" % [two, paths])
	return true


func test_tiers_1_2_never_take_them() -> bool:
	_knob(&"decree/enabled", 1.0)
	for tier in [1, 2]:
		for n in 6:
			for path: Dictionary in TierPlan.paths_of(7170 + n, tier):
				for room: Dictionary in path["rooms"]:
					check(not Decree.TIER3.has(StringName(room["decree"])), "tier %d: no tier 3 decree" % tier)
	return true


# --- the decrees in a room ---------------------------------------------------------

## A director at tier 3's room 1 (its stairs left), a fight on.
func _fight() -> void:
	_knob(&"run/structure", 1.0)
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_arena = Arena.new()
	add_node(_arena)
	var stub := PlayerStub.new()
	add_node(stub)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [LevelTable.CREEP, LevelTable.BRUTE, LevelTable.SUPPORT, LevelTable.SHOOTER, LevelTable.JUMPER, LevelTable.KAMIKAZE,
			Tiers.SHOCK, Tiers.LOADER, Tiers.WELDER, Tiers.INSPECTOR, Tiers.FIXER, Tiers.FUSED]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, _waves, scenes)
	_spawned = []
	_waves.enemy_spawned.connect(func(enemy: Node3D) -> void: _spawned.append(enemy))
	_director.begin(7180)
	await physics_frames(3)
	_director.basement_talk().exit_asked.emit()
	await physics_frames(6)
	check_eq(_director.run.level, 3, "control: tier 3")
	check_eq(_director.state, RunDirector.State.FIGHT, "control: a fight")
	for step in 300:
		if not _waves.get_enemies().is_empty():
			break
		await physics_frames(1)


func _hp_of(enemy: Node3D) -> float:
	return (enemy.get_node(^"Health") as Health).max_hp


func test_rush_twice_the_enemies_half_their_health() -> bool:
	var rush := Decree.make(Decree.RUSH)
	var rows := [[{"role": &"creep", "elite": false}, {"role": &"brute", "elite": true}], [{"role": &"shooter", "elite": false}]]
	var out := rush.compose(rows, 3)
	check_eq((out[0] as Array).size(), 4, "§8яэ.3 a wave twice as large")
	check_eq((out[1] as Array).size(), 2, "each wave")
	check_eq((out[0] as Array).filter(func(e: Dictionary) -> bool: return bool(e["elite"])).size(), 1, "the elite as it was, its copy ordinary")
	rush.free()
	await _fight()
	var before := {}
	for enemy in _waves.get_enemies():
		before[enemy] = _hp_of(enemy)
	check(not before.is_empty(), "control: enemies in the room")
	var decree := _director._decrees_part.start_decree(Decree.RUSH)
	check(decree != null, "control: «Аврал» on")
	for enemy: Node3D in before:
		check_near(_hp_of(enemy), float(before[enemy]) * 0.5, "half its health (decree/rush_hp 0.5)")
	var sent := _waves.spawn_at(StubEnemy.make_scene(&"creep", "c"), _arena.global_position)
	if sent != null:
		var fresh := StubEnemy.make_scene(&"creep", "c").instantiate() as Node3D
		var full := (fresh.get_node(^"Health") as Health).max_hp
		fresh.free()
		check_near(_hp_of(sent), full * 0.5, "one come later halved too, once")
	return true


func test_silence_a_shot_calls_two() -> bool:
	await _fight()
	var decree := _director._decrees_part.start_decree(Decree.SILENCE)
	check(decree != null, "control: «Тишина в зале» on")
	var count := func() -> int: return _waves.alive_count() + _waves.pending_count()
	var at_first: int = count.call()
	Events.drum_fired.emit({})
	await physics_frames(2)
	check_eq(count.call() - at_first, 2, "§8яэ.4 a shot: decree/silence_count 2 called in (task 94)")
	Events.drum_fired.emit({})
	await physics_frames(2)
	check_eq(count.call() - at_first, 2, "never two within decree/silence_gap 4 s")
	decree.tick(4.1)
	Events.drum_fired.emit({})
	decree.tick(4.1)
	Events.drum_fired.emit({})
	decree.tick(4.1)
	Events.drum_fired.emit({})
	await physics_frames(2)
	check_eq(int(decree.counters["calls"]), 3, "decree/silence_max 3 a room")
	check_eq(int(decree.counters["shots"]), 5, "every shot counted")
	return true


func test_audit_the_third_blow_brings_an_elite() -> bool:
	await _fight()
	var decree := _director._decrees_part.start_decree(Decree.AUDIT)
	check(decree != null, "control: «Внеплановая проверка» on")
	var enemy: Node3D = _waves.get_enemies()[0] if not _waves.get_enemies().is_empty() else null
	var hazard := HitInfo.make(5.0, HitInfo.KIND_AREA)
	Events.player_hit.emit(hazard)
	check_eq(int(decree.counters["hits"]), 0, "§8яэ.5 a hazard's blow counts nothing")
	var blow := HitInfo.make(5.0, HitInfo.KIND_MELEE, enemy)
	Events.player_hit.emit(blow)
	Events.player_hit.emit(blow)
	check_eq(int(decree.counters["came"]), 0, "two blows: nobody yet")
	_spawned.clear()
	Events.player_hit.emit(blow)
	check_eq(int(decree.counters["came"]), 1, "the third: the auditor sent")
	var elite := func(e: Node3D) -> bool: return is_instance_valid(e) and e.get(&"is_elite") == true
	for step in 600:
		if _spawned.any(elite):
			break
		await physics_frames(1)
	check(_spawned.any(elite), "an elite came in (its way's warning first)")
	Events.player_hit.emit(blow)
	Events.player_hit.emit(blow)
	Events.player_hit.emit(blow)
	check_eq(int(decree.counters["came"]), 1, "one a room")
	return true


## R-108 (the lead, §8яэ.5): on tier 3 the auditor is one of the tier's elites
## (§8ях.3: the typist, the Nomenklatura man, the shredder) - the room's first of
## them, else the tier's heavy, the Nomenklatura man (§8ях.6); where he may not
## stand (a corridor, under 10 x 8 m of floor - 70.1) the typist. Never the loader.
func test_audit_on_tier_3_sends_the_tiers_elite() -> bool:
	await _fight()
	var decree := _director._decrees_part.start_decree(Decree.AUDIT)
	check(decree != null, "control: «Внеплановая проверка» on")
	if decree == null:
		return true
	var open := _layout(&"t3_open_hall", Vector2(16.0, 12.0))
	var corridor := _layout(&"corridor_t", Vector2(24.0, 14.0))
	var narrow := _layout(&"t3_side_room", Vector2(14.0, 7.0))
	var cases := [
		# rows' roles, the room, the auditor
		[[&"department"], open, &"nomenklatura", "only «Отдел», open floor: the Nomenklatura man"],
		[[&"department"], corridor, &"typist", "only «Отдел», a corridor: the typist"],
		[[&"department"], narrow, &"typist", "only «Отдел», 14 x 7 m: the typist"],
		[[&"department", &"courier", &"copier"], open, &"nomenklatura", "a courier, a copier are no elites: the Nomenklatura man"],
		[[&"courier", &"shredder", &"typist"], open, &"shredder", "the room's first elite: the shredder"],
		[[&"nomenklatura", &"typist"], corridor, &"typist", "the room's Nomenklatura man in a corridor: its next elite"],
		[[&"nomenklatura"], open, &"nomenklatura", "the room's Nomenklatura man on open floor"],
	]
	for case: Array in cases:
		var wave: Array = []
		for role: StringName in case[0]:
			wave.append({"role": role, "elite": false})
		decree.compose([wave], 3)
		decree.layout = case[1]
		var role: StringName = decree.call(&"auditor_role")
		check_eq(role, case[2], "R-108 %s" % case[3])
		check(role != Tiers.LOADER, "R-108 never the loader on tier 3")
	return true


func _layout(id: StringName, size: Vector2) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = id
	layout.size = size
	return layout


## §8яэ.6: «Приём по записи» - the room holds 30 s (77.3) whatever is killed, the waves
## come round and round; at the end the rest go and the room is cleared.
func test_appointment_holds_then_lets_go() -> bool:
	check_near(float(Decree.knobs_of(Decree.APPOINTMENT).get(&"decree/appointment_sec", 0.0)), 30.0, "§8яэ.6 decree/appointment_sec 30 (77.3; was 45)")
	check_near(float(Decree.knobs_of(Decree.APPOINTMENT).get(&"decree/appointment_floor", 0.0)), 5.0, "decree/appointment_floor 5 (77.3; was 3)")
	check(not Decree.fits_room(Decree.APPOINTMENT, TierPlan.HORDE), "never on a horde")
	_knob(&"decree/appointment_sec", 4.0)
	# The table's own waves drain by their ways' stagger for seconds: a floor this
	# high sends the next wave at once, the rule seen in the test's few seconds.
	_knob(&"decree/appointment_floor", 40.0)
	await _fight()
	var decree := _director._decrees_part.start_decree(Decree.APPOINTMENT)
	check(decree != null, "control: «Приём по записи» on")
	decree.set(&"rows", [[{"role": &"creep", "elite": false}, {"role": &"creep", "elite": false}]])
	for round in 3:
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
		await physics_frames(8)
		check_eq(_director.state, RunDirector.State.FIGHT, "round %d: all down, the room still fights" % round)
		check(_waves.alive_count() + _waves.pending_count() > 0, "round %d: the next ones come" % round)
	check(int(decree.counters["sent"]) >= 2, "fewer than the floor: the table's waves sent again: %d" % int(decree.counters["sent"]))
	for step in 200:
		if _director.state != RunDirector.State.FIGHT:
			break
		await physics_frames(2)
	check_eq(_director.state, RunDirector.State.CLEARED, "at its end the room cleared")
	check_eq(_waves.alive_count() + _waves.pending_count(), 0, "the rest gone")
	check(_arena.get_doors().any(func(door: Door) -> bool: return door.is_open()), "the doors open")
	return true


func _clear_the_room() -> void:
	for step in 600:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	failures.append("the room was never cleared")


## §8яэ.3 (S14): «Сверхурочные» - the room cleared as ever (its reward, the doors),
## then E at the board's spot: the doors shut, every wave of the room again, its
## reward paid again as it clears again; once a room.
func test_overtime_all_the_waves_again_for_the_reward_again() -> bool:
	check(Decree.ORDER.has(Decree.OVERTIME) and Decree.TIER3.has(Decree.OVERTIME), "§8яэ.3 «Сверхурочные» in the lists (decree/force 11)")
	check_near(float(Decree.knobs_of(Decree.OVERTIME).get(&"decree/overtime_reach", 0.0)), 2.0, "decree/overtime_reach 2")
	await _fight()
	var decree := _director._decrees_part.start_decree(Decree.OVERTIME)
	check(decree != null, "control: «Сверхурочные» on")
	var waves := _director.room_info().get("waves", 0) as int
	var scrap_start := _director.run.scrap
	await _clear_the_room()
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.CLEARED, "cleared as ever")
	var once := _director.run.scrap - scrap_start
	check(once > 0, "control: the room's scrap paid: %d" % once)
	check(decree.get(&"offered") == true, "the offer made")
	check(_arena.get_doors().any(func(door: Door) -> bool: return door.is_open()), "the doors open: leaving is a no")
	decree.call(&"take")
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.FIGHT, "E: the room fights again")
	check(not _arena.get_doors().any(func(door: Door) -> bool: return door.is_open()), "its doors shut")
	check_eq(_waves.wave_count, waves, "every wave of the room again")
	await _clear_the_room()
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.CLEARED, "cleared again")
	check_eq(_director.run.scrap - scrap_start, once * 2, "its reward again: twice in all")
	decree.call(&"take")
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.CLEARED, "once a room")
	return true
