## Task 31.10, the layout (rules §8ям.1): on every path through a tier
## `decree/per_tier` 2 decrees when its ordinary fighting rooms allow, never two
## rooms in a row, never the tier's first fighting room, only on a skirmish, a
## fight or a horde, only the decrees open on the tier (tier 1: capital,
## crowding, heavy - §8яп.1: «Очередь» gone), none twice on a path; by the run's seed (the same seed, the
## same layout); a fork's edit fixed so all of it still holds (paths_of walks
## every way through the tier). A test decree stands for each of the six.
extends TestCase

const PROBE := preload("res://tests/stubs/decree_probe.gd")
const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_decree_layout31"
const SEEDS := 120

var _scene: Node


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Decree.scripts.clear()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _all_six() -> void:
	for id in Decree.ORDER:
		Decree.scripts[id] = PROBE


## The places a path's rooms give (§8ям.1): the ordinary fighting rooms but
## the first fighting one and the vents' - how many decrees fit on them, no two
## in a row.
static func _room_for(rooms: Array) -> int:
	var first := -1
	for index in rooms.size():
		if TierPlan.FIGHTING.has(rooms[index]["type"]):
			first = index
			break
	var count := 0
	var last := -10
	for index in rooms.size():
		if index != first and Decree.fits(rooms[index]["type"]) and rooms[index]["path"] != TierPlan.VENT and index - last >= 2:
			count += 1
			last = index
	return count


## The rules on one path's rooms; the failures' words. `exact`: the count
## too - min(wanted, what the path allows); else no more than `wanted`.
static func _broken(rooms: Array, tier: int, wanted: int, exact: bool = true) -> Array[String]:
	var out: Array[String] = []
	var seen: Array[StringName] = []
	var first := -1
	for index in rooms.size():
		if first < 0 and TierPlan.FIGHTING.has(rooms[index]["type"]):
			first = index
	for index in rooms.size():
		var id: StringName = rooms[index]["decree"]
		if id == &"":
			continue
		if not Decree.fits_room(id, rooms[index]["type"]):
			out.append("room %d a %s with %s" % [index + 1, rooms[index]["type"], id])
		if index == first:
			out.append("room %d the tier's first fighting room" % [index + 1])
		if rooms[index]["path"] == TierPlan.VENT:
			out.append("room %d in the vents" % [index + 1])
		if index > 0 and rooms[index - 1]["decree"] != &"":
			out.append("rooms %d and %d in a row" % [index, index + 1])
		if not Decree.opens_on(id, tier):
			out.append("room %d %s not open on tier %d" % [index + 1, id, tier])
		if seen.has(id):
			out.append("%s twice" % id)
		seen.append(id)
	var fits := mini(wanted, _room_for(rooms))
	if (exact and seen.size() != fits) or seen.size() > wanted:
		out.append("%d decrees, %d wanted (%d fit)" % [seen.size(), wanted, _room_for(rooms)])
	return out


## The count's failure alone (`_broken` with the count and without it).
static func _short(rooms: Array, tier: int, wanted: int) -> bool:
	return _broken(rooms, tier, wanted, false).is_empty() and not _broken(rooms, tier, wanted, true).is_empty()


## Every path: the rules; the count exact on a path with no vents taken; with
## the vents, a decree may be lost when no room after their stretch could take
## it ([РЕШЕНИЕ] of 31.10 - the vents' door shows none) - rarely (`short`).
func test_every_path_keeps_the_rules() -> bool:
	_all_six()
	_knob(&"decree/enabled", 1.0)
	var paths := 0
	var bad: Array[String] = []
	var used := {}
	var full := 0
	var short := 0
	for tier in [1, 2]:
		for n in SEEDS:
			var seed := 31100 + n
			for path: Dictionary in TierPlan.paths_of(seed, tier):
				paths += 1
				var rooms: Array = path["rooms"]
				var vents := (path["doors"] as Array).has(TierPlan.VENT)
				var broken := _broken(rooms, tier, 2, not vents)
				if vents and _short(rooms, tier, 2):
					short += 1
				if not broken.is_empty() and bad.size() < 12:
					bad.append("seed %d tier %d doors %s: %s" % [seed, tier, path["doors"], "; ".join(broken)])
				var laid := 0
				for room: Dictionary in rooms:
					if room["decree"] != &"":
						used[room["decree"]] = true
						laid += 1
				if laid == 2:
					full += 1
	check(bad.is_empty(), "§8ям.1 on every path: %s" % "\n".join(bad))
	check(paths >= SEEDS * 2 * 3, "control: paths walked: %d" % paths)
	# Every fork offering all three paths here (paths_of): the game offers the
	# vents far less (R-57's places, tier 2's vent_offer) - the bound is loose.
	check(short * 10 <= paths, "§8ям.1 a decree lost to the vents on few paths: %d of %d" % [short, paths])
	check(full * 4 >= paths * 3, "control: two on most paths: %d of %d" % [full, paths])
	for id in Decree.ORDER:
		# §8яэ.3: tier 3's own are never laid on tiers 1-2 (test_decrees_t3_71).
		check(used.has(id) or Decree.TIER3.has(id), "control: %s laid somewhere" % id)
	return true


## Task 33.4 (the critic on the author's playtest of task-31d: «Русская
## рулетка» on a horde - 126 s of fists x0.5, wearing): the plan never lays the
## roulette on a horde, a fork's edit neither (paths_of walks them all); it
## still lies on skirmishes and fights, the hordes still take the others.
func test_no_roulette_on_a_horde() -> bool:
	_all_six()
	_knob(&"decree/enabled", 1.0)
	check(not Decree.fits_room(Decree.ROULETTE, TierPlan.HORDE), "33.4 the roulette never on a horde")
	check(Decree.fits_room(Decree.ROULETTE, TierPlan.SKIRMISH) and Decree.fits_room(Decree.ROULETTE, TierPlan.FIGHT), "on a skirmish and a fight as before")
	for id in Decree.ORDER:
		if not Decree.NOT_ON.has(id):
			check(Decree.fits_room(id, TierPlan.HORDE), "33.4 %s on a horde as before" % id)
		check(not Decree.fits_room(id, TierPlan.ELITE), "§8ям.1 %s never on an elite room" % id)
	var on_horde := 0
	var roulette := 0
	var horde_others := 0
	for n in SEEDS:
		for path: Dictionary in TierPlan.paths_of(33400 + n, 2):
			for room: Dictionary in path["rooms"]:
				if room["decree"] == Decree.ROULETTE:
					roulette += 1
					if room["type"] == TierPlan.HORDE:
						on_horde += 1
				elif room["decree"] != &"" and room["type"] == TierPlan.HORDE:
					horde_others += 1
	check_eq(on_horde, 0, "33.4 the roulette laid on a horde")
	check(roulette >= SEEDS / 4, "control: the roulette still laid on tier 2: %d" % roulette)
	check(horde_others >= SEEDS / 4, "control: the hordes still take the others: %d" % horde_others)
	return true


func test_tier_1_has_its_three_only() -> bool:
	_all_six()
	_knob(&"decree/enabled", 1.0)
	for n in 60:
		var plan := TierPlan.build(31300 + n, 1)
		plan.lay_decrees(31300 + n)
		for id in plan.decrees():
			check([Decree.CAPITAL, Decree.CROWDING, Decree.HEAVY].has(id), "§8ям tier 1: capital, crowding, heavy (§8ям.12а; §8яп.1 no queue) - not %s" % id)
	return true


func test_the_same_seed_the_same_layout() -> bool:
	_all_six()
	_knob(&"decree/enabled", 1.0)
	for n in 20:
		var a := TierPlan.paths_of(31400 + n, 2)
		var b := TierPlan.paths_of(31400 + n, 2)
		check_eq(a, b, "§8ям.1 by the seed: %d" % (31400 + n))
	var differ := 0
	for n in 20:
		var a := TierPlan.build(31400 + n, 2)
		a.lay_decrees(31400 + n)
		var b := TierPlan.build(31400 + n, 2)
		b.lay_decrees(31500 + n)
		if a.decrees() != b.decrees():
			differ += 1
	check(differ >= 5, "control: other seeds, other layouts: %d of 20" % differ)
	return true


func test_none_when_off_or_with_no_scripts() -> bool:
	_all_six()
	for path: Dictionary in TierPlan.paths_of(31500, 2):
		for room: Dictionary in path["rooms"]:
			check_eq(room["decree"], &"", "decree/enabled 0 (TestCase): none laid")
	_knob(&"decree/enabled", 1.0)
	Decree.scripts.clear()
	Decree.scripts[Decree.CROWDING] = PROBE
	var only := TierPlan.build(31501, 1)
	only.lay_decrees(31501)
	for id in only.decrees():
		check(id == Decree.CROWDING or Decree.exists(id), "only the decrees whose scripts are there: %s" % id)
	check(only.decrees().count(Decree.CROWDING) <= 1, "the crowding once on a path")
	return true


## The per_tier knob: 1 - one on every path.
func test_per_tier_is_a_knob() -> bool:
	_all_six()
	_knob(&"decree/enabled", 1.0)
	_knob(&"decree/per_tier", 1.0)
	for n in 30:
		for path: Dictionary in TierPlan.paths_of(31600 + n, 2):
			var broken := _broken(path["rooms"], 2, 1, not (path["doors"] as Array).has(TierPlan.VENT))
			check(broken.is_empty(), "§8ям.1 per_tier 1, seed %d %s: %s" % [31600 + n, path["doors"], "; ".join(broken)])
	return true


## The director lays them as the run begins (tier 1) and as a tier is entered.
func test_the_director_lays_them_with_the_tier() -> bool:
	_all_six()
	_knob(&"decree/enabled", 1.0)
	_knob(&"run/tiers", 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 31700)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	var plan := TierPlan.build(31700, 1)
	plan.lay_decrees(31700)
	check_eq(director.run.tier.decrees(), plan.decrees(), "§8ям.1 tier 1's decrees as the run begins")
	check_eq(director.run.tier.decrees().size(), 2, "two of them")
	check_eq(director.decree(), null, "the first room none")
	director.call(&"_enter_tier", 2)
	await physics_frames(3)
	var two := TierPlan.build(31700, 2)
	two.lay_decrees(31700)
	check_eq(director.run.tier.decrees(), two.decrees(), "tier 2's as it is entered")
	return true
