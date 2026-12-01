## Acceptance, rules 8a «Ярус задания 6» (D-043, a9e64bb; R-34 and R-35 ccfd70f;
## after the critic 2cd3ec4): the assembler of the tier. 1: 9-11 rooms with 2 rests
## and the boss. 2: skirmish 3-4, fight 2-3, horde 1, elite 2-3, rest 2, boss 1.
## 3: the horde in the second half; elites never next to each other; one rest in
## the middle and one right before the boss; 2-3 forks; over 12 minutes
## (`run/max_minutes`) by the mean lengths of the fighting types only (skirmish 37.5,
## fight 75, horde 135, elite 75 s), the skirmishes go first. 7: the pools of the
## paths; 8: no room twice in a run, a mirrored one counting as another; a spent
## path borrows from its neighbour (flats - stairs - vents).
##
## The code (game-developer's names, his plan of slice 1): TierPlan.build(seed) with
## rooms [{type, second_half, fork_after}], forks(), estimate_sec(),
## removed_skirmishes; TierPlan.pick_room(path, used, rng) -> {template, mirrored,
## path} when a room is entered. Read by name at run time; until the code holds
## `run/structure`, PENDING.
extends "res://tests/qa/qa_base.gd"

const SKIRMISH := &"skirmish"
const FIGHT := &"fight"
const HORDE := &"horde"
const ELITE := &"elite"
const REST := &"rest"
const REST_BOSS := &"rest_boss"
const BOSS := &"boss"
## Rules 8a.3 (R-34): the mean length of each fighting type, s.
const MEAN_SEC: Dictionary[StringName, float] = {SKIRMISH: 37.5, FIGHT: 75.0, HORDE: 135.0, ELITE: 75.0}


## The global script called `name`, or null (read at run time: this file compiles
## before that class exists).
static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _plan(run_seed: int) -> Object:
	var tier := global_script(&"TierPlan")
	return tier.call(&"build", run_seed) if tier != null else null


static func types_of(plan: Object) -> Array[StringName]:
	var out: Array[StringName] = []
	for room: Dictionary in plan.get(&"rooms"):
		out.append(room.get("type", &""))
	return out


static func estimate(types: Array[StringName]) -> float:
	var total := 0.0
	for type in types:
		total += MEAN_SEC.get(type, 0.0)
	return total


func test_the_tier_is_built_by_its_rules_over_40_seeds() -> bool:
	if not awaits("run/structure", "rules 8a: the tier's assembler"):
		return true
	# The knobs are known once a run's scene is in.
	await start_main(6000)
	check_near(Tuning.default_of(&"run/structure"), 1.0, "§8a run/structure is 1 (the tier) by default")
	check_near(Tuning.default_of(&"run/max_minutes"), 12.0, "§8a.3 run/max_minutes is 12")
	await finish()
	for run_seed in range(6001, 6041):
		var plan := _plan(run_seed)
		check(plan != null, "control: seed %d gives a plan" % run_seed)
		if plan == null:
			continue
		var types := types_of(plan)
		var n := types.size()
		var label := "seed %d (%s)" % [run_seed, ", ".join(types)]
		check(n >= 9 and n <= 11, "§8a.1 9-11 rooms: %s" % label)
		check(types.count(REST) == 1 and types.count(REST_BOSS) == 1, "§8a.1 two rests, one before the boss: %s" % label)
		check(types.count(BOSS) == 1 and types[n - 1] == BOSS and types[n - 2] == REST_BOSS, "§8a.1/3 the boss last, a rest right before it: %s" % label)
		check_eq(types.count(HORDE), 1, "§8a.2 one horde: %s" % label)
		check(types.count(FIGHT) >= 2 and types.count(FIGHT) <= 3, "§8a.2 2-3 fights: %s" % label)
		check(types.count(ELITE) >= 2 and types.count(ELITE) <= 3, "§8a.2 2-3 elites: %s" % label)
		var removed := int(plan.get(&"removed_skirmishes"))
		check(types.count(SKIRMISH) + removed >= 3 and types.count(SKIRMISH) + removed <= 4, "§8a.2 3-4 skirmishes before the cut: %s" % label)
		check(types.find(HORDE) >= n / 2, "§8a.3 the horde in the second half: %s" % label)
		for i in n - 1:
			check(not (types[i] == ELITE and types[i + 1] == ELITE), "§8a.3 no two elites in a row: %s" % label)
		var rest := types.find(REST)
		check(rest >= n / 3 and rest <= 2 * n / 3, "§8a.3 the first rest in the middle (room %d of %d): %s" % [rest + 1, n, label])
		var forks: Array = plan.call(&"forks")
		check(forks.size() >= 2 and forks.size() <= 3, "§8a.3 2-3 forks: %s, %s" % [forks, label])
		# R-34: the estimate counts the fighting types; only skirmishes go, and only
		# as many as it takes.
		var sec := estimate(types)
		check_near(float(plan.call(&"estimate_sec")), sec, "§8a.3 the plan's estimate is the sum of the fighting types' means: %s" % label, 0.01)
		check(sec <= 720.0, "§8a.3 12 minutes at most: %.1f s, %s" % [sec, label])
		if removed > 0:
			check(sec + MEAN_SEC[SKIRMISH] > 720.0, "§8a.3 no more skirmishes go than it takes: %.1f s with %d gone, %s" % [sec, removed, label])
	return true


## 7-8: rooms are picked from the path's pool; none twice (a mirrored one is
## another); a spent pool borrows from a neighbour's.
func test_no_room_twice_and_a_spent_path_borrows_from_its_neighbour() -> bool:
	if not awaits("run/structure", "rules 8a: the paths' pools"):
		return true
	var tier := global_script(&"TierPlan")
	# The paths by the code's own names (TierPlan.STAIRS, VENT, FLATS).
	var names := tier.get_script_constant_map()
	var stairs: StringName = names.get("STAIRS", &"stairs")
	var vent: StringName = names.get("VENT", &"vent")
	var flats: StringName = names.get("FLATS", &"flats")
	var neighbours: Dictionary = {flats: [stairs], stairs: [flats, vent], vent: [stairs]}
	for path: StringName in [stairs, vent, flats]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 6100 + [stairs, vent, flats].find(path)
		var used: Dictionary = {}
		var seen: Array[String] = []
		var own: Array[StringName] = []
		# Six picks: no path has fewer rooms of its own and its neighbour's (the vent's
		# L-corridor twice and the stairs' other four); past that the rules say nothing.
		for i in 6:
			var room: Dictionary = tier.call(&"pick_room", path, used, rng)
			check(String(room.get("template", "")) != "", "§8a.8 the %s path, pick %d: a room (its pool, or a neighbour's when spent): %s" % [path, i + 1, room])
			var key := "%s/%s" % [room.get("template"), "m" if room.get("mirrored", false) else "n"]
			check(not seen.has(key), "§8a.8 the %s path, pick %d: %s not twice in a run" % [path, i + 1, key])
			seen.append(key)
			used[key] = true
			var from: StringName = room.get("path", &"")
			if i == 0:
				own.append(from)
			check(from == path or (neighbours[path] as Array).has(from), "§8a.8 the %s path, pick %d: from its pool or a neighbour's (%s)" % [path, i + 1, from])
		check_eq(own, [path] as Array[StringName], "§8a.6 the first pick of the %s path is its own" % path)
	return true
