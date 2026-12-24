## Rules §8а.2-8, the tier's assembler: the types and their counts, the
## rules of the order (the horde in the second half, no elites one after the
## other, a rest in the middle and one before the boss, the boss last), the forks,
## the length (fighting types only, skirmishes go first past run/max_minutes),
## the waves by type and the creeps by path, the places by path never repeated
## (a mirrored one is another room, an exhausted path borrows from its neighbour).
extends TestCase

const SEEDS := 300
## R-3: tier 1 with no soft start (§8ш.7's fight in its place).
const R3 := &"test_tier_plan_r3"


## The waves by type quote the tables of §8ж.1: tier 1's brutes as the table has
## them (§8ям.12б's roles/brute_share 2 is test_brute_share31's).
func pinned() -> Dictionary:
	return {&"roles/brute_share": 1.0}


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(R3)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])


func _defaults() -> void:
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])


func _types(plan: TierPlan) -> Array[StringName]:
	var out: Array[StringName] = []
	for room in plan.rooms:
		out.append(room["type"])
	return out


func test_a_tier_is_eleven_rooms_by_its_rules_for_every_seed() -> bool:
	_defaults()
	var broken: Array[String] = []
	for seed_value in SEEDS:
		var plan := TierPlan.build(seed_value)
		var types := _types(plan)
		var why := ""
		if types.size() < 9 or types.size() > 11:
			why = "rooms %d" % types.size()
		elif types[-1] != Tiers.BOSS or types[-2] != Tiers.REST_BOSS:
			why = "the rest before the boss, the boss last"
		elif types.count(Tiers.REST) != 1:
			why = "one rest in the middle"
		else:
			var fighting := types.filter(func(t: StringName) -> bool: return Tiers.FIGHTING.has(t))
			var middle := types.find(Tiers.REST)
			var before := types.slice(0, middle).filter(func(t: StringName) -> bool: return Tiers.FIGHTING.has(t)).size()
			if absi(before - (fighting.size() - before)) > 1:
				why = "the rest not in the middle: %d before, %d after" % [before, fighting.size() - before]
			elif fighting.find(Tiers.HORDE) < fighting.size() / 2:
				why = "the horde in the first half"
			elif fighting[0] == Tiers.ELITE or fighting[0] == Tiers.HORDE:
				why = "it starts hard"
			else:
				for i in range(1, types.size()):
					if types[i] == Tiers.ELITE and types[i - 1] == Tiers.ELITE:
						why = "two elites one after the other"
			if why == "" and (plan.forks().size() < 2 or plan.forks().size() > 3):
				why = "forks %d" % plan.forks().size()
		if why != "":
			broken.append("%d: %s %s" % [seed_value, why, types])
	check(broken.is_empty(), "§8а.3 every seed of %d keeps the rules: %s" % [SEEDS, broken.slice(0, 3)])
	# §8ш.1 with §8ят (R-3): seed 7's skirmishes all stand in the soft rooms - no event room, §8а.2's counts whole.
	var plan := TierPlan.build(7)
	var types := _types(plan)
	check_eq(types.count(Tiers.EVENT), 0, "R-3 seed 7: its skirmishes all soft - no event room")
	check_eq(types.count(Tiers.SKIRMISH), 3, "§8а.2 3 skirmishes")
	check_eq(types.count(Tiers.FIGHT), 2, "2 fights")
	check_eq(types.count(Tiers.HORDE), 1, "1 horde")
	check_eq(types.count(Tiers.ELITE), 2, "2 elite rooms")
	check_eq(types.size(), 11, "§8а.1 11 rooms with the 2 rests and the boss")
	return true


## Rules §8ш.1, §8ш.7 with §8ят (R-3): the event room in place of the first skirmish from room 4;
## a plan of tier 1 whose skirmishes all stand in its first tier/soft_rooms fighting rooms has none - its fights stay
## §8а.2's 2; with no soft start (tier/soft_rooms 0) that plan's event takes the fight (§8ш.7).
func test_no_event_room_when_the_skirmishes_are_all_soft() -> bool:
	_defaults()
	var soft := roundi(Tuning.default_of(&"tier/soft_rooms"))
	check_eq(soft, 3, "§8ят tier/soft_rooms 3")
	var with_event := 0
	var without := 0
	var broken: Array[String] = []
	for seed_value in SEEDS:
		var types := _types(TierPlan.build(seed_value))
		var ordinal := 0
		var all_soft := true
		for type in types:
			if Tiers.FIGHTING.has(type):
				ordinal += 1
			if type == Tiers.SKIRMISH and ordinal > soft:
				all_soft = false
		var events := types.count(Tiers.EVENT)
		if events == 1:
			with_event += 1
			# A skirmish past the soft rooms the event took (from room 4): two left, the fights whole.
			if types.find(Tiers.EVENT) < 3 or types.count(Tiers.SKIRMISH) != 2 or types.count(Tiers.FIGHT) != 2:
				broken.append("%d: %s" % [seed_value, types])
		else:
			without += 1
			if events != 0 or not all_soft or types.count(Tiers.SKIRMISH) != 3 or types.count(Tiers.FIGHT) != 2:
				broken.append("%d: %s" % [seed_value, types])
	check(broken.is_empty(), "§8ш.1, R-3 the event in a skirmish's place past the soft rooms, else none: %s" % [broken.slice(0, 3)])
	check(without > 0 and with_event > without * 4, "control: plans without the event %d, with it %d" % [without, with_event])
	Tuning.add_modifier(R3, &"tier/soft_rooms", Tuning.Op.SET, 0.0)
	var on_fight := 0
	for seed_value in SEEDS:
		var types := _types(TierPlan.build(seed_value))
		check_eq(types.count(Tiers.EVENT), 1, "§8ш.7 tier/soft_rooms 0, seed %d: the event room" % seed_value)
		on_fight += 1 if types.count(Tiers.FIGHT) == 1 else 0
	check(on_fight > 0, "§8ш.7 tier/soft_rooms 0: the event in the first fight's place from room 4 when no skirmish is there: %d" % on_fight)
	Tuning.remove_modifiers(R3)
	return true


func test_forks_cut_the_fighting_rooms_into_runs_of_two_or_three() -> bool:
	_defaults()
	for seed_value in 50:
		var plan := TierPlan.build(seed_value)
		var runs: Array[int] = [0]
		for room in plan.rooms:
			if Tiers.FIGHTING.has(room["type"]):
				runs[-1] += 1
			if room["fork_after"]:
				runs.append(0)
		check_eq(runs.size(), 4, "%d: 3 forks, 4 runs: %s" % [seed_value, runs])
		for count in runs.slice(1):
			check(count >= 1 and count <= 3, "%d: a path runs 2-3 rooms till the next fork: %s" % [seed_value, runs])
		for room in plan.rooms:
			if room["fork_after"]:
				check(room["type"] != Tiers.REST_BOSS and room["type"] != Tiers.BOSS, "no fork before the boss")
	return true


func test_the_length_counts_the_fighting_rooms_and_cuts_skirmishes_first() -> bool:
	_defaults()
	var plan := TierPlan.build(3)
	# §8ш.1: seed 3's event room stands in a skirmish's place (room 4) and counts nothing - two skirmishes left.
	check_eq(_types(plan).count(Tiers.EVENT), 1, "control: seed 3's event room")
	check_near(plan.estimate_sec(), 2 * 37.5 + 2 * 75.0 + 135.0 + 2 * 75.0, "§8а.3 the mean lengths of the fighting rooms only", 0.01)
	check_eq(plan.removed_skirmishes, 0, "9.1 min: nothing cut")
	Tuning.set_value(&"tier/fights", 3.0)
	Tuning.set_value(&"tier/elites", 3.0)
	Tuning.set_value(&"tier/skirmishes", 4.0)
	plan = TierPlan.build(3)
	check(plan.estimate_sec() <= 12.0 * 60.0, "never past run/max_minutes: %.0f s" % plan.estimate_sec())
	check_eq(plan.removed_skirmishes, 1, "§8а.3 735 s: one skirmish cut")
	check_eq(_types(plan).count(Tiers.FIGHT), 3, "the fights kept")
	Tuning.set_value(&"run/max_minutes", 8.0)
	plan = TierPlan.build(3)
	check_eq(_types(plan).count(Tiers.SKIRMISH), 0, "skirmishes first, all of them")
	return true


## Rules §8ж.1-3: the tier's waves by the table - the
## brute from the first fight on, the elite room's third wave in the second
## half only; the creeps by tier/count_scale and the path (half up, at least 1).
func test_the_waves_by_type_and_the_creeps_by_path() -> bool:
	_defaults()
	var skirmish := TierPlan.waves_of(Tiers.SKIRMISH, false, false, Tiers.FLATS, Roles.CREEP)
	check_eq(skirmish.size(), 2, "§8ж.1 a skirmish: two waves")
	check_eq(_count(skirmish[0], Roles.CREEP), 8, "a skirmish: 8 creeps")
	check(_count(skirmish[1], Roles.CREEP) == 6 and _count(skirmish[1], Roles.SHOOTER) == 1, "then 6 + a shooter")
	for second: bool in [false, true]:
		var fight := TierPlan.waves_of(Tiers.FIGHT, second, false, Tiers.FLATS, Roles.CREEP)
		check_eq(fight.size(), 3, "§8ж.1 a fight: three waves")
		check_eq(_count(fight[0], Roles.CREEP), 8, "a fight: 8")
		check(_count(fight[1], Roles.CREEP) == 6 and _count(fight[1], Roles.SHOOTER) == 2, "then 6 + 2 shooters")
		check(_count(fight[2], Roles.CREEP) == 6 and _count(fight[2], Roles.BRUTE) == 1, "§8ж.3 then 6 + a brute, from the first fight (second half %s)" % second)
		check_eq(_count(fight[1], Roles.SUPPORT), 0, "R-78 no healer in a fight")
	var horde := TierPlan.waves_of(Tiers.HORDE, true, true, Tiers.FLATS, Roles.CREEP)
	check_eq(horde.size(), 4, "§8ж.1 a horde: four waves")
	check_eq(_count(horde[0], Roles.CREEP), 10, "a horde: 10")
	check(_count(horde[1], Roles.CREEP) == 8 and _count(horde[1], Roles.SHOOTER) == 2, "then 8 + 2 shooters")
	check(_count(horde[2], Roles.CREEP) == 9 and _count(horde[2], Roles.BRUTE) == 1 and _count(horde[2], Roles.SUPPORT) == 0, "then 9 + a brute (§8як.17: its healer a creep - the healer by its share)")
	check(_count(horde[3], Roles.CREEP) == 10 and _count(horde[3], Roles.BRUTE) == 1, "then 10 + a brute")
	var elite := TierPlan.waves_of(Tiers.ELITE, false, false, Tiers.FLATS, Roles.SHOOTER)
	check_eq(elite.size(), 2, "§8ж.1 an elite room in the first half: two waves")
	check(elite[0].any(func(e: Dictionary) -> bool: return e["elite"] and e["role"] == Roles.SHOOTER) and _count(elite[0], Roles.CREEP) == 6, "the elite + 6 creeps")
	check(_count(elite[1], Roles.CREEP) == 5 and _count(elite[1], Roles.SHOOTER) == 1, "then 5 + a shooter")
	var later := TierPlan.waves_of(Tiers.ELITE, true, false, Tiers.FLATS, Roles.CREEP)
	check(later.size() == 3 and _count(later[2], Roles.CREEP) == 6 and _count(later[2], Roles.BRUTE) == 1, "in the second half a third: 6 + a brute")
	var stairs := TierPlan.waves_of(Tiers.SKIRMISH, false, false, Tiers.STAIRS, Roles.CREEP)
	check_eq(_count(stairs[0], Roles.CREEP), 10, "§8а.6 the stairs: 8 x 1.3 = 10.4 -> 10")
	var vent := TierPlan.waves_of(Tiers.ELITE, false, false, Tiers.VENT, Roles.CREEP)
	check_eq(_count(vent[0], Roles.CREEP), 4, "the vents: 6 x 0.7 = 4.2 -> 4; the elite not counted")
	check_eq(vent[0].filter(func(e: Dictionary) -> bool: return e["elite"]).size(), 1, "the elite not multiplied")
	check_eq(_count(TierPlan.waves_of(Tiers.FIGHT, true, false, Tiers.VENT, Roles.CREEP)[1], Roles.SHOOTER), 2, "the shooters not multiplied")
	check_eq(_count(TierPlan.waves_of(Tiers.FIGHT, true, false, Tiers.VENT, Roles.CREEP)[2], Roles.BRUTE), 1, "nor the brute")
	Tuning.set_value(&"tier/count_scale", 1.3)
	check_eq(_count(TierPlan.waves_of(Tiers.HORDE, false, false, Tiers.FLATS, Roles.CREEP)[0], Roles.CREEP), 13, "§8ж.2 the common creeps' knob: 10 x 1.3 = 13")
	Tuning.set_value(&"tier/count_scale", 0.1)
	check_eq(_count(TierPlan.waves_of(Tiers.SKIRMISH, false, false, Tiers.FLATS, Roles.CREEP)[0], Roles.CREEP), 1, "at least 1 creep")
	return true


func _count(wave: Array, role: StringName) -> int:
	return wave.filter(func(e: Dictionary) -> bool: return e["role"] == role and not e.get("elite", false)).size()


func test_the_elite_is_a_creep_shooter_or_healer_and_a_brute_only_later() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var early: Dictionary = {}
	var late: Dictionary = {}
	for i in 200:
		early[TierPlan.elite_role(false, rng)] = true
		late[TierPlan.elite_role(true, rng)] = true
	check(not early.has(Roles.BRUTE) and early.size() == 3, "§8а.4 in the first half: %s" % [early.keys()])
	check(late.has(Roles.BRUTE), "a brute elite in the second half")
	return true


func test_no_place_repeats_a_mirrored_one_is_another_and_a_path_borrows() -> bool:
	_defaults()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var used := {}
	var keys: Array[String] = []
	var flats := TierPlan.pool(Tiers.FLATS).size() * 2
	for i in flats + 2:
		var pick := TierPlan.pick_room(Tiers.FLATS, used, rng)
		var key := TierPlan.room_key(pick["template"], pick["mirrored"])
		check(not used.has(key), "§8а.8 never the same room twice: %s" % key)
		used[key] = true
		keys.append(key)
		if i < flats:
			check_eq(pick["path"], Tiers.FLATS, "the flats' own while they last")
		else:
			check_eq(pick["path"], Tiers.STAIRS, "§8а.8 then the neighbour's: the stairs")
	check(keys.has(TierPlan.room_key(TierPlan.pool(Tiers.FLATS)[0], true)) and keys.has(TierPlan.room_key(TierPlan.pool(Tiers.FLATS)[0], false)), "a mirrored room is another room")
	return true
