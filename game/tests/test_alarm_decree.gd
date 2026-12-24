## Rules §8яю.2, the full alarm's decree: over the tier's own, in a room with an elite, in place of the crowd's last
## rung; where the path has no place for it the rung stays. The layouts over SEEDS runs, then the run itself.
extends TestCase

const ALARM := preload("res://run/alarm.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const MAIN_SCENE := preload("res://main.tscn")
const MAIN := preload("res://main.gd")
const SOURCE := &"test_alarm_decree"
const SEEDS := 24
const SEED_BASE := 11340
const TIERS: Array[int] = [1, 2, 3, 4]
## The ones that bring an elite of their own or him again.
const NEVER: Array[StringName] = [&"audit", &"overtime"]

var _scene: MAIN


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	ALARM.clear()
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _own(way: Dictionary) -> Array:
	return (way["rooms"] as Array).map(func(room: Dictionary) -> StringName: return &"" if room["added"] else room["decree"])


func _added(way: Dictionary) -> Array:
	return (way["rooms"] as Array).filter(func(room: Dictionary) -> bool: return room["added"])


func _ids(way: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for room: Dictionary in way["rooms"]:
		var id: StringName = room["decree"]
		if id != &"":
			out.append(id)
	return out


## Every way through a tier: its own decrees as with no alarm, one more at most, with an elite, none of the path's.
func test_one_more_with_an_elite() -> bool:
	for tier in TIERS:
		var ways := 0
		var laid := 0
		for n in SEEDS:
			var plain := TierPlan.paths_of(SEED_BASE + n, tier)
			var full := TierPlan.paths_of(SEED_BASE + n, tier, true, 2, [], 1)
			check_eq(full.size(), plain.size(), "control: the same ways")
			for index in full.size():
				var told := "tier %d seed %d way %s" % [tier, SEED_BASE + n, full[index]["doors"]]
				ways += 1
				check_eq(_own(full[index]).filter(func(id: StringName) -> bool: return id != &"").size(), _ids(plain[index]).size(), "%s: its own number" % told)
				var added := _added(full[index])
				check(added.size() <= 1, "%s: one at most" % told)
				var ids := _ids(full[index])
				check(ids.all(func(id: StringName) -> bool: return ids.count(id) == 1), "%s: none twice: %s" % [told, ids])
				for room: Dictionary in added:
					laid += 1 if room["type"] == Tiers.ELITE else 0
					check(not NEVER.has(room["decree"]), "%s: never %s" % [told, room["decree"]])
					var path: StringName = room["path"]
					check(path != Tiers.VENT, "%s: never in the vents" % told)
		check(laid * 4 >= ways * 3, "tier %d: with an elite on %d ways of %d" % [tier, laid, ways])
	return true


## With no elite room free it stands in an ordinary one by the tier's own rule - beside none where the tier keeps them
## apart; with no room at all nowhere.
func test_without_an_elite_room() -> bool:
	for tier in TIERS:
		var laid := 0
		for n in SEEDS:
			var plan := TierPlan.build(SEED_BASE + n, tier)
			for room in plan.rooms:
				if room["type"] == Tiers.ELITE:
					room["type"] = Tiers.FIGHT
					room.erase(ChiefRoom.MARK)
			plan.lay_decrees(SEED_BASE + n)
			plan.add_decrees(SEED_BASE + n, 1)
			laid += plan.added_decrees()
			var side := range(1, plan.size()).filter(func(room: int) -> bool: return plan.decree_of(room) != &"" and plan.decree_of(room + 1) != &"")
			check(side.is_empty() or not Decree.apart(tier), "tier %d seed %d: none beside another" % [tier, SEED_BASE + n])
			for room in plan.rooms:
				room["type"] = Tiers.REST
			plan.lay_decrees(SEED_BASE + n)
			plan.add_decrees(SEED_BASE + n, 1)
			check_eq(plan.added_decrees(), 0, "tier %d: no fighting room - none" % tier)
		check(laid > 0, "tier %d: in an ordinary room on %d of %d" % [tier, laid, SEEDS])
	return true


## The chief's room is his alone.
func test_never_in_the_chiefs_room() -> bool:
	for n in SEEDS:
		var plan := TierPlan.build(SEED_BASE + n, ChiefRoom.TIER)
		plan.lay_decrees(SEED_BASE + n)
		plan.add_decrees(SEED_BASE + n, 9)
		var chiefs := range(1, plan.size() + 1).filter(func(room: int) -> bool: return ChiefRoom.is_chief(plan.rooms[room - 1]))
		check(chiefs.size() == 1 and chiefs.all(func(room: int) -> bool: return plan.decree_of(room) == &""), "seed %d: the chief's room with none" % (SEED_BASE + n))
	return true


## A run draws in tier 2 none it had in tier 1, the added ones counted.
func test_a_run_repeats_none() -> bool:
	for n in SEEDS:
		var before := TierPlan.paths_of(SEED_BASE + n, 1, true, 2, [], 1)
		var had := _ids(before[n % before.size()])
		for way in TierPlan.paths_of(SEED_BASE + n, 2, true, 2, had, 1):
			check(_ids(way).all(func(id: StringName) -> bool: return not had.has(id)), "seed %d: %s after %s" % [SEED_BASE + n, _ids(way), had])
	return true


func _run(tier: int, level: int) -> RunState:
	var run := RunState.new()
	run.level = tier
	var kept := TierAlarm.new()
	kept.tier = Tiers.def(tier).alarm_tier
	kept.level = level
	kept.cap = ALARM.cap()
	kept.beaten = true
	run.alarms[kept.tier] = kept
	return run


## [the creeps' health, the next wave's share, the waves' scale, the boss's health] of a late room.
func _growth(tier: int, level: int, added: int) -> Array[float]:
	var run := _run(tier, level)
	ALARM.enter(run, 9, added)
	var key := Tiers.def(tier).boss.hp_key
	var out: Array[float] = [
		Tuning.f(&"creep/hp", Knob.default_of(&"creep/hp", 0.0)), TierPlan.tuned(&"tier/wave_next_share"),
		ALARM.count_scale(run, 9, added), Tuning.f(key, Knob.default_of(key, 0.0)),
	]
	ALARM.clear()
	return out


## The decree is the last rung: with it the crowd stands a level lower, its boss does not; without it both rungs are on.
func test_it_comes_in_place_of_the_last_rung() -> bool:
	var top := ALARM.cap()
	for tier in TIERS:
		var full := _growth(tier, top, 0)
		var under := _growth(tier, top - 1, 0)
		var with_it := _growth(tier, top, 1)
		check(full[0] > under[0] and full[1] < under[1] and full[2] > under[2] and full[3] > under[3], "control: tier %d: a rung more is heavier" % tier)
		check_eq(with_it.slice(0, 3), under.slice(0, 3), "tier %d: the crowd a rung lower" % tier)
		check_eq(with_it[3], full[3], "tier %d: the boss on the whole alarm" % tier)
		check_eq(_growth(tier, top - 1, 1), under, "tier %d: short of the full alarm nothing goes" % tier)
	return true


func test_who_gets_it() -> bool:
	for tier in TIERS:
		check_eq(ALARM.decrees(_run(tier, ALARM.cap())), roundi(ALARM.tuned(&"alarm/decrees_full")), "tier %d: at the full alarm" % tier)
		check_eq(ALARM.decrees(_run(tier, ALARM.cap() - 1)), 0, "tier %d: a level under it" % tier)
	check_eq(ALARM.decrees(_run(Tiers.roof_level(), ALARM.cap())), 0, "the roof has none")
	return true


## The run: tier 1's plan gets it as the hero leaves the shelter, tier 2's as it begins; its room has it on.
func test_in_the_run() -> bool:
	Tuning.add_modifier(SOURCE, ALARM.FORCE, Tuning.Op.SET, float(ALARM.cap()))
	MAIN.pending_seed = SEED_BASE
	_scene = MAIN_SCENE.instantiate() as MAIN
	add_node(_scene)
	await physics_frames(4)
	var director := _scene.director
	await RunSteps.out_of_basement(director)
	for tier: int in [1, 2]:
		if tier > 1:
			director.services.rooms.enter_tier(tier)
			await physics_frames(3)
		check_eq(director.plan().added_decrees(), 1, "tier %d's plan has one more" % tier)
		var at := -1
		for index in director.plan().size():
			if director.plan().type_of(index + 1) == Tiers.ELITE and director.plan().decree_of(index + 1) != &"":
				at = index + 1
		check(at > 0, "tier %d: with an elite" % tier)
		if at < 0:
			continue
		director.run.room = at
		director.start_room()
		await RunSteps.room_built(director)
		check_eq(director.decree_id(), director.plan().decree_of(at), "tier %d: the room has it on" % tier)
	return true
