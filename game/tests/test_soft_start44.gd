## Rules §8ят (task 44.4, step 1; the author of his run: «на первом уровне мне
## было вначале очень тяжело»): the soft start of tier 1. Its first
## tier/soft_rooms (3 here; TestCase pins 0) fighting rooms in every run - by the
## fighting rooms of the path as it stands - are skirmishes and fights only, of
## creeps and shooters (the brute's, the jumper's and the kamikaze's places
## creeps, the wave's count as it was; the healer as it is), with no decree and a
## fall of tier/soft_fall 10. 0: the rule off; tier 2 has none. The record: soft
## 1 on the room, the run's hp_fight4 (the health entering the fourth).
## On SEEDS runs: every way through the tier (TierPlan.paths_of, its forks' edits
## and decrees), the director's own waves (_tier_waves) on a path a seed, and a
## run of real rooms through the director and the run log.
extends TestCase

const SOFT := preload("res://run/soft_start.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SEEDS := 50
const MILD: Array[StringName] = [TierPlan.SKIRMISH, TierPlan.FIGHT]
const SOURCE := &"test_soft_start44"
const LOG_DIR := "user://test_soft_start44"

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _log: RunLog


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func pinned() -> Dictionary:
	return {&"tier/soft_rooms": 3.0, &"decree/enabled": 1.0}


func cleanup() -> void:
	if is_instance_valid(_log):
		_log.free()
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	SOFT.clear()
	if DirAccess.dir_exists_absolute(LOG_DIR):
		for file in DirAccess.get_files_at(LOG_DIR):
			DirAccess.remove_absolute(LOG_DIR.path_join(file))
		DirAccess.remove_absolute(LOG_DIR)


func _count(rows: Array, roles: Array[StringName]) -> int:
	var n := 0
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if roles.has(enemy["role"]) and not enemy.get("elite", false):
				n += 1
	return n


func _size(rows: Array) -> int:
	var n := 0
	for wave: Array in rows:
		n += wave.size()
	return n


## The fighting rooms of one run's tier 1 on the director's own planning: at each
## fork the path `pick` names by the fork's number; [{ordinal, type, rows, as_before}]
## - as_before the room's waves with the knob at 0 (the same room, the same draws).
func _tier_rooms(seed: int, pick: int) -> Array:
	var out := []
	var director := RunDirector.new()
	director.run = RunState.start(seed)
	director.run.level = 1
	director.run.tier = TierPlan.build(seed, 1)
	director.call(&"_draw_tier_paths", 1)
	var forks := 0
	for room in range(1, director.run.tier.size() + 1):
		director.run.room = room
		var slot: Dictionary = director.run.tier.rooms[room - 1]
		var type: StringName = slot["type"]
		if type == TierPlan.BOSS:
			break
		if TierPlan.FIGHTING.has(type):
			var second := bool(slot["second_half"])
			var rows: Array = director.call(&"_tier_waves", type, second, director.run.rng(RunDirector.STREAM_TIER), {})
			var knob := Tuning.f(&"tier/soft_rooms", 0.0)
			Tuning.set_value(&"tier/soft_rooms", 0.0)
			var before: Array = director.call(&"_tier_waves", type, second, director.run.rng(RunDirector.STREAM_TIER), {})
			Tuning.set_value(&"tier/soft_rooms", knob)
			out.append({"ordinal": director.call(&"_fighting_ordinal"), "type": type, "rows": rows, "as_before": before})
		if slot["fork_after"]:
			forks += 1
			var path: StringName = TierPlan.PATHS[(pick + forks) % TierPlan.PATHS.size()]
			var edits := director.run.tier.plan_fork(room, TierPlan.PATHS, director.run.rng(RunDirector.STREAM_TIER + 6), 2)
			director.run.tier.apply_edit(edits[path])
			director.run.path = path
	director.free()
	return out


func test_every_way_s_first_three_fighting_rooms_are_soft() -> bool:
	var ways := 0
	var late_hard := 0
	var late_decrees := 0
	var wrong: Array[String] = []
	for seed in range(1, SEEDS + 1):
		for way: Dictionary in TierPlan.paths_of(seed):
			ways += 1
			var fighting := 0
			for room: Dictionary in way["rooms"]:
				if not TierPlan.FIGHTING.has(room["type"]):
					continue
				fighting += 1
				if fighting > 3:
					late_hard += 1 if not MILD.has(room["type"]) else 0
					late_decrees += 1 if room["decree"] != &"" else 0
				elif not MILD.has(room["type"]) or room["decree"] != &"":
					wrong.append("seed %d %s, fighting room %d: %s, decree «%s»" % [seed, way["doors"], fighting, room["type"], room["decree"]])
	check(wrong.is_empty(), "§8ят.2 the first three fighting rooms of every way: a skirmish or a fight, no decree (%d ways): %s" % [ways, wrong.slice(0, 5)])
	check(late_hard > 0 and late_decrees > 0, "control: elites, hordes and decrees from the fourth on (%d, %d)" % [late_hard, late_decrees])
	return true


func test_a_soft_room_s_waves_creeps_and_shooters() -> bool:
	var soft_rooms := 0
	var healers := 0
	var late_brutes := 0
	var wrong: Array[String] = []
	for seed in range(1, SEEDS + 1):
		for room: Dictionary in _tier_rooms(seed, seed):
			var rows: Array = room["rows"]
			var tag := "seed %d room %d (%s)" % [seed, room["ordinal"], room["type"]]
			if int(room["ordinal"]) > 3:
				late_brutes += _count(rows, [LevelTable.BRUTE] as Array[StringName])
				continue
			soft_rooms += 1
			healers += _count(rows, [LevelTable.SUPPORT] as Array[StringName])
			if not MILD.has(room["type"]):
				wrong.append("%s: its type" % tag)
			if _count(rows, SOFT.HARD) > 0:
				wrong.append("%s: %d brutes, jumpers or kamikazes" % [tag, _count(rows, SOFT.HARD)])
			if _size(rows) != _size(room["as_before"]) or rows.size() != (room["as_before"] as Array).size():
				wrong.append("%s: %d enemies in %d waves, %d in %d with the knob at 0" % [tag, _size(rows), rows.size(), _size(room["as_before"]), (room["as_before"] as Array).size()])
	check_eq(soft_rooms, SEEDS * 3, "control: three soft rooms a run")
	check(wrong.is_empty(), "§8ят.2 a soft room: creeps and shooters, the count as it was: %s" % [wrong.slice(0, 5)])
	check(healers > 0, "§8ят.2 the healer as it is (roles/healer_from 3): %d in the third rooms" % healers)
	check(late_brutes > 0, "control: the brute from the fourth fighting room on (%d)" % late_brutes)
	return true


func test_zero_is_the_rule_off_and_tier_2_has_none() -> bool:
	Tuning.set_value(&"tier/soft_rooms", 0.0)
	var early_hard := 0
	var early_brutes := 0
	for seed in range(1, SEEDS + 1):
		for way: Dictionary in TierPlan.paths_of(seed):
			var fighting := 0
			for room: Dictionary in way["rooms"]:
				if TierPlan.FIGHTING.has(room["type"]):
					fighting += 1
					if fighting <= 3 and (not MILD.has(room["type"]) or room["decree"] != &""):
						early_hard += 1
		for room: Dictionary in _tier_rooms(seed, seed):
			if int(room["ordinal"]) <= 3:
				early_brutes += _count(room["rows"], SOFT.HARD)
	check(early_hard > 0 and early_brutes > 0, "§8ят.1 tier/soft_rooms 0: elites and decrees (%d), brutes, jumpers (%d) in the first three as before" % [early_hard, early_brutes])
	var run := RunState.start(1)
	for ordinal in [1, 2, 3]:
		SOFT.enter(run, ordinal, 50.0)
		check_near(Tuning.f(SOFT.FALL, Player.TUNING_DEFAULTS[SOFT.FALL]), 25.0, "the fall in fighting room %d with 0: hero/fall_damage" % ordinal)
	# Tier 2: the same plan whatever the knob, and no room of it soft.
	Tuning.set_value(&"tier/soft_rooms", 3.0)
	run.level = 2
	for seed in range(1, SEEDS + 1):
		var with := TierPlan.build(seed, 2)
		Tuning.set_value(&"tier/soft_rooms", 0.0)
		var without := TierPlan.build(seed, 2)
		Tuning.set_value(&"tier/soft_rooms", 3.0)
		check_eq(with.rooms, without.rooms, "§8ят.1 tier 2's plan of seed %d as it was" % seed)
		for index in with.size():
			check(not SOFT.covers_index(with, index), "tier 2's room %d of seed %d is no soft one" % [index + 1, seed])
	check(not SOFT.enter(run, 1, 50.0), "tier 2's first fighting room: no soft one")
	check_near(Tuning.f(SOFT.FALL, Player.TUNING_DEFAULTS[SOFT.FALL]), 25.0, "and its fall hero/fall_damage")
	return true


func _build() -> void:
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = PlayerStub.new()
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		LevelTable.CREEP: StubEnemy.make_scene(LevelTable.CREEP, "Крип"),
		LevelTable.BRUTE: StubEnemy.make_scene(LevelTable.BRUTE, "Громила"),
		LevelTable.SUPPORT: StubEnemy.make_scene(LevelTable.SUPPORT, "Поддержка"),
		LevelTable.SHOOTER: StubEnemy.make_scene(LevelTable.SHOOTER, "Стрелок"),
		LevelTable.JUMPER: StubEnemy.make_scene(LevelTable.JUMPER, "Прыгун"),
		LevelTable.KAMIKAZE: StubEnemy.make_scene(LevelTable.KAMIKAZE, "Камикадзе"),
		RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая"),
	}
	_director.setup(_arena, _player, _waves, scenes)
	_log = RunLog.new()
	_log.directory = LOG_DIR
	add_node(_log)
	_log.setup(_director, null, _player, _waves)


func _clear_room() -> void:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	failures.append("room %d was never cleared" % _director.run.room)


func _next_door() -> void:
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			await physics_frames(3)
			return
	failures.append("no open door after room %d" % _director.run.room)


func test_a_run_s_soft_rooms_their_fall_and_record() -> bool:
	_build()
	_director.begin(253900)
	await physics_frames(3)
	var fighting := 0
	var soft_seen := 0
	var rooms_info: Array[Dictionary] = []
	while fighting < 5 and _director.run.room <= _director.run.tier.size():
		var info := _director.room_info()
		rooms_info.append(info)
		var type: StringName = info.get("type", &"")
		var fall := Tuning.f(SOFT.FALL, Player.TUNING_DEFAULTS[SOFT.FALL])
		if TierPlan.FIGHTING.has(type):
			fighting += 1
			var soft := fighting <= 3
			soft_seen += 1 if soft else 0
			check_eq(int(info.get("soft", -1)), 1 if soft else 0, "§8ят.6 fighting room %d (%s): soft in room_info" % [fighting, type])
			check_near(fall, 10.0 if soft else 25.0, "§8ят.2 fighting room %d: the fall" % fighting)
			if soft:
				check_eq(_count(_director.get(&"_room_waves"), SOFT.HARD), 0, "fighting room %d: no brute, jumper or kamikaze in its waves" % fighting)
			if fighting == 3:
				_player.health.hp = 63.0
			await _clear_room()
		else:
			check_eq(int(info.get("soft", 0)), 0, "room %d (%s): no soft one" % [info.get("room"), type])
			check_near(fall, 25.0, "room %d (%s): the fall as it was" % [info.get("room"), type])
		await _next_door()
	check_eq(soft_seen, 3, "control: three soft rooms met")
	check_near(float(_director.summary().get("hp_fight4", -1.0)), 63.0, "§8ят.6 the run's hp_fight4: the health entering the fourth")
	var record := _log.snapshot()
	var soft_flags: Array = (record["rooms"] as Array).filter(func(room: Dictionary) -> bool: return room.get("kind") == "fight").map(func(room: Dictionary) -> int: return int(room.get("soft", -1)))
	check_eq(soft_flags.slice(0, 5), [1, 1, 1, 0, 0], "§8ят.6 the log's rooms: soft 1 on the first three fighting ones")
	_log.call(&"_finish", RunLog.OUTCOME_QUIT)
	check_near(float((_log.snapshot()["result"] as Dictionary).get("hp_fight4", -1.0)), 63.0, "§8ят.6 the log's result: hp_fight4")
	# A new run: the soft room's fall gone till the next soft room.
	SOFT.clear()
	check_near(Tuning.f(SOFT.FALL, Player.TUNING_DEFAULTS[SOFT.FALL]), 25.0, "the fall off with the run")
	return true
