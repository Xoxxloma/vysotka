## Acceptance, rules 8yam.1 with 73fe8bc (task 31, the decrees' layout): «обычные боевые» - fight, skirmish,
## horde (never an elite room, a rest, an event, a boss, the stairs, the vents); on any path through a tier
## decree/per_tier 2 decrees if its fighting rooms allow it - exactly on a path without the vents, at most
## through them (the vents take none: «вентиляция обходит указы Управдома»); never two in a row along the path;
## the tier's first fighting room without one; laid from the run's seed as the hero comes onto the tier, with
## the plan of its paths, mended after each fork's choice; only the decrees open on the tier (tier 1:
## Капремонт, Уплотнение, Очередь and from 8yam.12a Тяжёлое решение; from tier 2 all), none twice on a path.
## Read off every path of a tier as game-developer-3's TierPlan.paths_of(seed, tier) gives them (every door
## of every fork taken, each fork's edit drawn as the director draws it): [{doors, rooms: [{type, decree,
## path}]}]. All the game's decrees' scripts stood in by a stub (Decree.scripts - the layout by the rule, not by which
## decrees are written yet); decree/enabled 1 (TestCase pins 0). 150 seeds a tier, tiers 1 and 2.
## «If the fighting rooms allow it»: the most decrees the path's rooms can hold by the rule - its ordinary
## fighting rooms off the vents, not the tier's first fighting room, no two adjacent - against per_tier.
extends "res://tests/qa/qa_base.gd"

const ORDINARY: Array[StringName] = [&"skirmish", &"fight", &"horde"]
const FIGHTING: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]
## 8yam.6-11, 12a (the seventh, heavy, open from tier 1: in once the game gives it for decree/force 7).
const ALL: Array[StringName] = [&"capital", &"crowding", &"queue", &"flood", &"roulette", &"jog", &"heavy"]
const TIER_1: Array[StringName] = [&"capital", &"crowding", &"queue", &"heavy"]
const VENT := &"vent"
## Task 33.4 (docs/tasks/33_playtest_9dec.md, the critic's A after the author's room 8): «Русская рулетка» never
## on a horde - in the tier's layout and after a fork's edit; F1's force as it was.
const NOT_ON_HORDE := &"roulette"
const PER_TIER := 2
const SEEDS := 150
const FROM_SEED := 31500


## The decrees the game has: all seven once decree/force 7 gives the seventh (8yam.12a), the first six before.
func _all() -> Array[StringName]:
	knob(&"decree/force", float(ALL.size()))
	var seventh := Decree.forced() == ALL[-1]
	unknob(&"decree/force")
	return ALL.duplicate() if seventh else ALL.slice(0, ALL.size() - 1)


## 33.4 in the game: a decree's rooms by their type (game-developer-3's Decree.fits_room).
static func _roulette_off_hordes() -> bool:
	for method: Dictionary in (Decree as Script).get_script_method_list():
		if String(method.get("name", "")) == "fits_room":
			return true
	return false


func test_the_decrees_lie_by_8yam_1_on_every_path() -> bool:
	var all := _all()
	var off_hordes := _roulette_off_hordes()
	var tier_1: Array[StringName] = TIER_1.duplicate()
	tier_1.assign(TIER_1.filter(func(id: StringName) -> bool: return all.has(id)))
	knob(&"decree/enabled", 1.0)
	var stub := GDScript.new()
	stub.source_code = "extends Decree\n"
	stub.reload()
	for id in all:
		Decree.scripts[id] = stub
	check_near(Decree.tuned(&"decree/per_tier"), float(PER_TIER), "§8ям.1 decree/per_tier 2", 0.001)
	var problems: Array[String] = []
	var paths_seen := 0
	var through_vents := 0
	var vents_short := 0
	var laid := 0
	for tier: int in [1, 2]:
		var open := tier_1.size() if tier == 1 else all.size()
		for s in SEEDS:
			var run_seed := FROM_SEED + s
			var paths: Array = TierPlan.paths_of(run_seed, tier)
			var again: Array = TierPlan.paths_of(run_seed, tier)
			if var_to_str(paths) != var_to_str(again):
				problems.append("tier %d seed %d: the same seed laid otherwise the second time" % [tier, run_seed])
			if paths.is_empty():
				problems.append("tier %d seed %d: no path" % [tier, run_seed])
			for one: Dictionary in paths:
				paths_seen += 1
				var rooms: Array = one["rooms"]
				var tag := "tier %d seed %d doors %s" % [tier, run_seed, one.get("doors", [])]
				var vented := false
				var first_fighting := -1
				var places: Array[int] = []
				var decrees: Array[StringName] = []
				for i in rooms.size():
					var room: Dictionary = rooms[i]
					var type := StringName(room.get("type", &""))
					var decree := StringName(room.get("decree", &""))
					var path := StringName(room.get("path", &""))
					vented = vented or path == VENT
					if first_fighting < 0 and FIGHTING.has(type):
						first_fighting = i
					if ORDINARY.has(type) and path != VENT and i != first_fighting:
						places.append(i)
					if decree == &"":
						continue
					decrees.append(decree)
					if not ORDINARY.has(type):
						problems.append("%s: %s in a %s (room %d)" % [tag, decree, type, i])
					if path == VENT:
						problems.append("%s: %s in the vents (room %d)" % [tag, decree, i])
					if off_hordes and decree == NOT_ON_HORDE and type == &"horde":
						problems.append("%s: %s on a horde (room %d) - 33.4" % [tag, decree, i])
					if i == first_fighting:
						problems.append("%s: %s in the tier's first fighting room (room %d)" % [tag, decree, i])
					if not Decree.opens_on(decree, tier) or (tier == 1 and not tier_1.has(decree)):
						problems.append("%s: %s not open on tier %d" % [tag, decree, tier])
					if i > 0 and StringName((rooms[i - 1] as Dictionary).get("decree", &"")) != &"":
						problems.append("%s: two in a row - rooms %d and %d" % [tag, i - 1, i])
				for n in decrees.size():
					if decrees.find(decrees[n]) != n:
						problems.append("%s: %s twice on the path" % [tag, decrees[n]])
				laid += decrees.size()
				var want := mini(PER_TIER, mini(_most_apart(places), open))
				if vented:
					through_vents += 1
					if decrees.size() > PER_TIER:
						problems.append("%s: %d decrees through the vents, more than %d" % [tag, decrees.size(), PER_TIER])
					elif decrees.size() < want:
						vents_short += 1
				elif decrees.size() != want:
					problems.append("%s: %d decrees on a path without the vents, the rule's %d (its places %s)" % [tag, decrees.size(), want, places])
	Decree.scripts.clear()
	unknob(&"decree/enabled")
	check(paths_seen >= 2 * SEEDS, "control: every path of %d seeds a tier read: %d paths, %d decrees laid" % [SEEDS, paths_seen, laid])
	check(laid > 0, "control: decrees laid at all")
	check(problems.is_empty(), "§8ям.1 the decrees' layout on every path (%d problems): %s" % [problems.size(), problems.slice(0, 12)])
	print("NOTE §8ям.1 %d paths, %d through the vents (%d of them with fewer than per_tier), %d decrees laid" % [paths_seen, through_vents, vents_short, laid])
	return true


## The most rooms of `places` (the path's indexes, in order) none of them next to another.
static func _most_apart(places: Array[int]) -> int:
	var count := 0
	var last := -2
	for i in places:
		if i > last + 1:
			count += 1
			last = i
	return count
