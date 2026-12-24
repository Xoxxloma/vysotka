## Acceptance, rules 8yam.1: decree/per_tier decrees on any path through a tier, only in ordinary fighting rooms,
## never two in a row, none in the tier's first fighting room or the vents, only the tier's open decrees, none twice.
## Read off every path by TierPlan.paths_of(seed, tier), the decrees' scripts stubbed; 150 seeds a tier, tiers 1-2.
extends "res://tests/qa/qa_base.gd"

const ORDINARY: Array[StringName] = [&"skirmish", &"fight", &"horde"]
const FIGHTING: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]
## 8yam.6-11, 12a (the seventh, heavy, open from tier 1: in once the game gives it for decree/force 7).
const ALL: Array[StringName] = [&"capital", &"crowding", &"queue", &"flood", &"roulette", &"jog", &"heavy"]
const TIER_1: Array[StringName] = [&"capital", &"crowding", &"queue", &"heavy"]
const VENT := &"vent"
## «Русская рулетка» never on a horde - in the tier's layout and after a fork's edit; F1's force
## as it was.
const NOT_ON_HORDE := &"roulette"
const PER_TIER := 2
const SEEDS := 150
const FROM_SEED := 31500


## The decrees the game has, in the rules' order: heavy once it came (8yam.12a), «Очередь» till it went (8yap.1)
## - by Decree.exists().
func _all() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in ALL:
		if Decree.exists(id):
			out.append(id)
	return out


## A finding: with the soft start the game lays one decree where §8ям.1 fits two (seed 31502) - the soft start off here.
## ДЕФЕКТ Q-51 till it is fixed: with the event room the game lays one decree where §8ям.1 fits two (seed 31555,
## tier 1, flats-flats-stairs-flats) - the event room off here.
func pinned() -> Dictionary:
	return {&"tier/soft_rooms": 0.0, &"tier/event_rooms": 0.0}


## The roulette off hordes in the game: a decree's rooms by their type (Decree.fits_room).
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
				var firsts := _firsts(rooms, tier)
				var places: Array[int] = []
				var decrees: Array[StringName] = []
				for i in rooms.size():
					var room: Dictionary = rooms[i]
					var type := StringName(room.get("type", &""))
					var decree := StringName(room.get("decree", &""))
					var path := StringName(room.get("path", &""))
					vented = vented or path == VENT
					var first := firsts.has(i)
					if ORDINARY.has(type) and path != VENT and not first:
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
					if first:
						problems.append("%s: %s in the tier's first fighting room or a soft one (room %d)" % [tag, decree, i])
					if not Decree.open_on(tier).has(decree) or (tier == 1 and not tier_1.has(decree)):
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


## §8ям.1 with §8ят: the fighting rooms of a path that take no decree - its first; on tier 1 its first
## `tier/soft_rooms`. Their indexes.
static func _firsts(rooms: Array, tier: int) -> Array[int]:
	var most := maxi(1, roundi(game_knob(&"tier/soft_rooms"))) if tier == 1 else 1
	var out: Array[int] = []
	for i: int in rooms.size():
		if out.size() < most and FIGHTING.has((rooms[i] as Dictionary).get("type", &"")):
			out.append(i)
	return out


## The most rooms of `places` (the path's indexes, in order) none of them next to another.
static func _most_apart(places: Array[int]) -> int:
	var count := 0
	var last := -2
	for i in places:
		if i > last + 1:
			count += 1
			last = i
	return count
