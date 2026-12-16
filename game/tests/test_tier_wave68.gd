## Task 68.2 (the author: «комната на 10 секунд кажется шуткой»; agreed: the
## fighting rooms grow towards the boss, the skirmish an ambush): the tier's
## wave (run/tier_wave.gd). The ramp `tier/ramp_from` 1 -> `tier/ramp_to` 1.2
## by the fighting room's number of the tier's N (in place of tier 2's
## t2/late_density step); the ambush - a skirmish one wave, its count as it
## was, a shooter and a brute more in creeps' places; the full elite - its third
## wave in the first half too. TestCase pins them off: the knobs are set here.
extends TestCase

const SOURCE := &"test_tier_wave68"
const TIER_WAVE := preload("res://run/tier_wave.gd")
const SEEDS := 40
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _on() -> void:
	_knob(&"tier/ramp_from", 1.0)
	_knob(&"tier/ramp_to", 1.2)
	_knob(&"tier/ambush", 1.0)
	_knob(&"tier/ambush_shooters", 1.0)
	_knob(&"tier/ambush_heavies", 1.0)
	_knob(&"tier/elite_full", 1.0)


func _count(rows: Array, role: StringName) -> int:
	var out := 0
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if enemy["role"] == role and not enemy.get("elite", false):
				out += 1
	return out


func _size(rows: Array) -> int:
	var out := 0
	for wave: Array in rows:
		out += wave.size()
	return out


func _director(run_seed: int, tier: int) -> RunDirector:
	var director := RunDirector.new()
	director.run = RunState.start(run_seed)
	director.run.level = tier
	director.run.tier = TierPlan.build(run_seed, tier)
	director.run.path = TierPlan.FLATS
	return director


func test_the_knobs() -> bool:
	TIER_WAVE.register()
	for key: StringName in TIER_WAVE.TUNING:
		check(Tuning.has_key(key), "`%s` registered" % key)
		check_near(Tuning.default_of(key), TIER_WAVE.TUNING[key], "%s: its default in F1 its system's" % key)
	check_near(TIER_WAVE.TUNING[&"tier/ramp_from"], 1.0, "68.2 the ramp from 1")
	check_near(TIER_WAVE.TUNING[&"tier/ramp_to"], 1.2, "68.2 the ramp to 1.2")
	check_near(TIER_WAVE.TUNING[&"tier/ambush_doors"], 2.0, "R-105 the ambush out of two ways in")
	return true


## The ramp: the first fighting room 1, the last 1.2, never less than the one before.
func test_the_ramp_grows_to_the_boss() -> bool:
	_on()
	for tier in [1, 2]:
		for run_seed in range(1, SEEDS + 1):
			var plan := TierPlan.build(run_seed, tier)
			var total := plan.rooms.filter(func(room: Dictionary) -> bool: return TierPlan.FIGHTING.has(room["type"])).size()
			var before := 0.0
			for ordinal in range(1, total + 1):
				var factor := TIER_WAVE.density(plan, ordinal, 1.2)
				check(factor >= before - 0.0001, "tier %d seed %d room %d: %.3f not below %.3f" % [tier, run_seed, ordinal, factor, before])
				before = factor
			check_near(TIER_WAVE.density(plan, 1, 1.2), 1.0, "tier %d seed %d: the first 1 (tier 2's step not added)" % [tier, run_seed])
			check_near(TIER_WAVE.density(plan, total, 1.2), 1.2, "tier %d seed %d: the last 1.2" % [tier, run_seed])
	return true


## Off (both ends 1): tier 2's late step as it was.
func test_off_the_late_step_as_it_was() -> bool:
	_knob(&"tier/ramp_from", 1.0)
	_knob(&"tier/ramp_to", 1.0)
	var plan := TierPlan.build(3, 2)
	check(not TIER_WAVE.ramp_on(), "off")
	check_near(TIER_WAVE.density(plan, 5, 1.2), 1.2, "the late step")
	check_near(TIER_WAVE.density(plan, 1, 1.0), 1.0, "before it")
	return true


## The ambush: one wave, the count as it was; a shooter more; a brute more -
## tier 1's by roles/brute_share (2), tier 2's one (its workers by the mix).
func test_the_ambush_is_one_wave_with_a_heavy() -> bool:
	_on()
	for path: StringName in [TierPlan.STAIRS, TierPlan.VENT, TierPlan.FLATS]:
		for tier in [1, 2]:
			var plain := TierPlan.waves_of(TierPlan.SKIRMISH, false, true, path, LevelTable.CREEP, [], tier)
			var shooters := _count(plain, LevelTable.SHOOTER)
			var size := _size(plain)
			var rows := TIER_WAVE.ambush(plain, tier)
			check_eq(rows.size(), 1, "%s tier %d: one wave" % [path, tier])
			check_eq(_size(rows), size, "%s tier %d: the count as it was (%d)" % [path, tier, size])
			check_eq(_count(rows, LevelTable.SHOOTER), shooters + 1, "%s tier %d: a shooter more" % [path, tier])
			var brutes := roundi(Tuning.f(&"roles/brute_share", BruteShare.TUNING[&"roles/brute_share"])) if tier == 1 else 1
			check_eq(_count(rows, LevelTable.BRUTE), brutes, "%s tier %d: the brutes" % [path, tier])
	return true


## The director: a skirmish one wave with the knob on, two off; an elite three
## in the first half with tier/elite_full on, two off.
func test_the_director_s_skirmish_and_elite() -> bool:
	var seen := {}
	for state: float in [0.0, 1.0]:
		_knob(&"tier/ambush", state)
		_knob(&"tier/elite_full", state)
		for run_seed in range(1, SEEDS + 1):
			var director := _director(run_seed, 1)
			for room in range(1, director.run.tier.size() + 1):
				var type := director.run.tier.type_of(room)
				var second: bool = director.run.tier.rooms[room - 1]["second_half"]
				if not (type == TierPlan.SKIRMISH or (type == TierPlan.ELITE and not second)):
					continue
				director.run.room = room
				var rows: Array = director.call(&"_tier_waves", type, second, director.run.rng(RunDirector.STREAM_TIER), {})
				var wanted := (1 if state > 0.5 else 2) if type == TierPlan.SKIRMISH else (3 if state > 0.5 else 2)
				check_eq(rows.size(), wanted, "seed %d room %d %s (%s): waves" % [run_seed, room, type, "on" if state > 0.5 else "off"])
				seen[type] = int(seen.get(type, 0)) + 1
			director.free()
	check(int(seen.get(TierPlan.SKIRMISH, 0)) > SEEDS and int(seen.get(TierPlan.ELITE, 0)) > 0, "control: rooms seen %s" % seen)
	return true


## The director: with the ramp a fight late in the tier has more enemies than
## with it off; the first fighting room as it was.
func test_the_director_s_late_fight_larger() -> bool:
	var sums := {}
	for to: float in [1.0, 1.2]:
		_knob(&"tier/ramp_from", 1.0)
		_knob(&"tier/ramp_to", to)
		var first := 0
		var late := 0
		for run_seed in range(1, SEEDS + 1):
			var director := _director(run_seed, 1)
			var ordinal := 0
			var total := director.run.tier.rooms.filter(func(room: Dictionary) -> bool: return TierPlan.FIGHTING.has(room["type"])).size()
			for room in range(1, director.run.tier.size() + 1):
				var type := director.run.tier.type_of(room)
				if not TierPlan.FIGHTING.has(type):
					continue
				ordinal += 1
				director.run.room = room
				var second: bool = director.run.tier.rooms[room - 1]["second_half"]
				var size := _size(director.call(&"_tier_waves", type, second, director.run.rng(RunDirector.STREAM_TIER), {}))
				if ordinal == 1:
					first += size
				elif ordinal == total:
					late += size
			director.free()
		sums[to] = [first, late]
	check_eq(sums[1.2][0], sums[1.0][0], "68.2 the first fighting room as it was")
	var ratio := float(sums[1.2][1]) / maxf(float(sums[1.0][1]), 1.0)
	check(ratio > 1.12 and ratio < 1.28, "68.2 the last fighting room ×%.3f (1.2)" % ratio)
	return true


## R-105 (the lead, 16 December; QA saw 4/4/4/3 out of all four): the ambush comes
## out of the `tier/ambush_doors` 2 ways in nearest the hero only - of those far
## enough (wave/entry_min_distance), in turn between them; 1 - the nearest alone;
## 0 - all of them, the nearest first, as before. A flats room with 4+ ways in,
## the 15 of a skirmish sent at once.
func test_the_ambush_comes_out_of_the_nearest_ways_only() -> bool:
	var arena: Arena = null
	for template: StringName in TierPlan.pool(TierPlan.FLATS):
		var candidate := Arena.new()
		candidate.layout = RoomTemplates.make(template, false)
		add_node(candidate)
		await physics_frames(1)
		if candidate.entry_points().size() >= 4:
			arena = candidate
			break
		candidate.queue_free()
	check(arena != null, "control: a flats room with 4+ ways in")
	if arena == null:
		return true
	var hero := Node3D.new()
	add_node(hero)
	hero.global_position = arena.get_player_spawn()
	var waves := WaveDirector.new()
	add_node(waves)
	var far_enough := Tuning.f(&"wave/entry_min_distance", 4.0)
	var by_distance: Array = []
	var all := arena.entry_points()
	for index in all.size():
		var at: Vector3 = all[index]["at"]
		var distance := Vector2(at.x - hero.global_position.x, at.z - hero.global_position.z).length()
		if distance >= far_enough:
			by_distance.append([distance, index])
	by_distance.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	check(by_distance.size() >= 3, "control: %d ways in far enough" % by_distance.size())
	var scene := StubEnemy.make_scene(LevelTable.CREEP, "Крип")
	for doors in [2, 1, 0]:
		_knob(&"tier/ambush_doors", float(doors))
		var wave := WaveDef.new().add(scene, 15, 0, false)
		wave.from_world = true
		wave.ambush = true
		wave.ambush_ways = TIER_WAVE.ambush_ways()
		var rng := RandomNumberGenerator.new()
		rng.seed = 68 + doors
		waves.start([wave] as Array[WaveDef], arena, hero, rng)
		var per_way: Dictionary = {}
		for pending: Dictionary in waves.get(&"_pending"):
			if pending.has("way"):
				var index: int = pending["way"]["index"]
				per_way[index] = int(per_way.get(index, 0)) + 1
		var wanted: Array = by_distance.slice(0, doors if doors > 0 else by_distance.size()).map(func(row: Array) -> int: return int(row[1]))
		var used: Array = per_way.keys()
		used.sort()
		wanted.sort()
		check_eq(used, wanted, "R-105 doors %d: out of the ways in %s (nearest first %s), by way %s" % [doors, wanted, by_distance, per_way])
		var sent := 0
		for index: int in per_way:
			sent += int(per_way[index])
		check_eq(sent, 15, "doors %d: all 15 at once" % doors)
		if doors == 2 and per_way.size() == 2:
			check(absi(int(per_way.values()[0]) - int(per_way.values()[1])) <= 1, "R-105 in turn between the two: %s" % per_way)
		waves.stop()
	return true
