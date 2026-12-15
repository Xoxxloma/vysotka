## Rules §8ял.6 (the author after task 30: «врагов бы ещё чуть больше в конце,
## на мой вкус, но и так неплохо»): the fighting rooms of tier 2 after the
## tier's first rest (the middle one - room 0's stairs are none of the plan) -
## each wave ×`t2/late_density` 1.2, the more in creeps' places (the workers by
## the mix); the rooms before that rest, tier 1 and the vents' tables before it
## as they were; t2/red_max as it was.
extends TestCase

const SOURCE := &"test_late_density31"
const SEEDS := 60


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _director(run_seed: int, tier: int) -> RunDirector:
	var director := RunDirector.new()
	director.run = RunState.start(run_seed)
	director.run.level = tier
	director.run.tier = TierPlan.build(run_seed, tier)
	director.call(&"_draw_tier_paths", tier)
	return director


func test_the_knob() -> bool:
	# Registered by the director's _ready in a run; alone (no director in the
	# tree, dev2's find: red alone or after test_drop_point, test_tier_ui) by
	# Tiers itself.
	Tiers.register()
	check(Tuning.has_key(&"t2/late_density"), "`t2/late_density` registered")
	check_near(Tiers.TUNING[&"t2/late_density"], 1.2, "§8ял.6 its default 1.2 (its system's knobs)")
	check_near(Tuning.default_of(&"t2/late_density"), 1.2, "§8ял.6 its default 1.2 (F1)")
	return true


## A wave of each type: ×1.2 by its whole count (rounded), its shooters, brutes
## and elite as they were - the more are creeps.
func test_every_wave_a_fifth_larger_the_more_creeps() -> bool:
	for type: StringName in [TierPlan.SKIRMISH, TierPlan.FIGHT, TierPlan.HORDE, TierPlan.ELITE]:
		var plain := TierPlan.waves_of(type, true, true, TierPlan.FLATS, LevelTable.SHOOTER, [], 2)
		var late := TierPlan.waves_of(type, true, true, TierPlan.FLATS, LevelTable.SHOOTER, [], 2, 1.2)
		check_eq(late.size(), plain.size(), "%s: as many waves" % type)
		for index in plain.size():
			var was: Array = plain[index]
			var now: Array = late[index]
			check_eq(now.size(), roundi(was.size() * 1.2), "§8ял.6 %s wave %d: %d -> ×1.2" % [type, index + 1, was.size()])
			var others := func(wave: Array) -> int:
				return wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] != LevelTable.CREEP or enemy.get("elite", false)).size()
			check_eq(others.call(now), others.call(was), "%s wave %d: the others as they were" % [type, index + 1])
	return true


## The director: 1 before the tier's first rest (the stairs no such rest), the
## knob after it; tier 1 none.
func test_after_the_first_rest_only() -> bool:
	var seen_before := 0
	var seen_after := 0
	for run_seed in range(1, SEEDS + 1):
		var director := _director(run_seed, 2)
		var rested := false
		for room in range(1, director.run.tier.size() + 1):
			director.run.room = room
			var density := float(director.call(&"_late_density"))
			if TierPlan.FIGHTING.has(director.run.tier.type_of(room)):
				if rested:
					seen_after += 1
					check_near(density, 1.2, "seed %d room %d after the rest: 1.2" % [run_seed, room])
				else:
					seen_before += 1
					check_near(density, 1.0, "seed %d room %d before the rest: 1" % [run_seed, room])
			rested = rested or director.run.tier.type_of(room) == TierPlan.REST
		director.free()
	check(seen_before > SEEDS and seen_after > SEEDS, "control: rooms on both sides (%d, %d)" % [seen_before, seen_after])
	var first := _director(7, 1)
	for room in range(1, first.run.tier.size() + 1):
		first.run.room = room
		check_near(float(first.call(&"_late_density")), 1.0, "tier 1 room %d: none" % room)
	first.free()
	return true


## The director's own waves of tier 2 (the mix): a late room's enemies ~1.2
## times its count at 1, never past the red cap; the early rooms the same.
func test_the_director_s_late_rooms_larger() -> bool:
	var counts := {}
	for density: float in [1.0, 1.2]:
		_knob(&"t2/late_density", density)
		var early := 0
		var late := 0
		for run_seed in range(1, SEEDS + 1):
			var director := _director(run_seed, 2)
			var rested := false
			for room in range(1, director.run.tier.size() + 1):
				var type := director.run.tier.type_of(room)
				if TierPlan.FIGHTING.has(type) and director.run.path != TierPlan.VENT:
					director.run.room = room
					var second: bool = director.run.tier.rooms[room - 1]["second_half"]
					var layout := RoomTemplates.make(&"t2_lathe_hall", false, AssemblyPicks.new(), run_seed)
					var roles: Dictionary = director.call(&"_workshop_roles", type, layout, director.run.rng(RunDirector.STREAM_TIER + 9), second)
					var rows: Array = director.call(&"_tier_waves", type, second, director.run.rng(RunDirector.STREAM_TIER), roles)
					var size := 0
					for wave: Array in rows:
						size += wave.size()
					check(int(roles["fixers"]) + int(roles["fused"]) <= roundi(Tiers.tuned(&"t2/red_max")), "seed %d room %d: the red cap" % [run_seed, room])
					if rested:
						late += size
					else:
						early += size
				rested = rested or type == TierPlan.REST
			director.free()
		counts[density] = [early, late]
	check_eq(counts[1.2][0], counts[1.0][0], "§8ял.6 the rooms before the rest as they were")
	var ratio := float(counts[1.2][1]) / maxf(float(counts[1.0][1]), 1.0)
	check(ratio > 1.14 and ratio < 1.26, "§8ял.6 the late rooms' waves ×%.3f (1.2)" % ratio)
	return true
