## A tier's plan (rules §8а): its rooms by type (the fight, not the place, §8а.2), forks, decrees and waves.
## A room's place is picked on entry from the pool of the path chosen at the last fork (pick_room, §8а.8).
## §8ят: tier 1's soft start (SOFT_START).
class_name TierPlan
extends RefCounted

const SHUFFLE := preload("res://core/shuffle.gd")
const SOFT_START := preload("res://run/soft_start.gd")

## §8ш.1: no event room before this one.
const EVENT_FROM := 4

## Rules §8а.8: an exhausted path borrows from its neighbour (flats - stairs - vent).
## Rules §8г.20: the vents borrow nothing - a stairs' or a flat's place with flat doors is no duct;
## the fork offers them only while their own places last its stretch (vent_fits).
const NEIGHBOURS: Dictionary[StringName, Array] = {
	Tiers.STAIRS: [Tiers.FLATS, Tiers.VENT],
	Tiers.VENT: [],
	Tiers.FLATS: [Tiers.STAIRS, Tiers.VENT],
}
## Never in a run the fork guards: the vents' own places all used up, a fighting
## room still takes a place of these rather than none.
const VENT_RESCUE: Array[StringName] = [Tiers.STAIRS, Tiers.FLATS]
## Rules §8б.18-19: the hints with the rewards of §8б -
## each promises only what its path does to the run after the fork.
const HINT_STAIRS_8B := &"ROUTE_STAIRS_8B"
const HINT_VENT_8B := &"ROUTE_VENT_8B"
const HINT_VENT_NOTHING := &"ROUTE_VENT_NOTHING"
const HINT_FLATS_AUGMENT := &"ROUTE_FLATS_AUGMENT"
const HINT_FLATS_UPGRADE := &"ROUTE_FLATS_UPGRADE"
const HINT_FLATS_NOTHING := &"ROUTE_FLATS_NOTHING"
## What a path does to the run after a fork (§8б.18): adds skirmishes (the stairs),
## takes one out or turns a fight into one (the vents), turns a skirmish or a
## fight into an elite room (the flats); nothing.
const EDIT_ADD := &"add"
const EDIT_REMOVE := &"remove"
const EDIT_SIMPLIFY := &"simplify"
const EDIT_ELITE := &"elite"
const EDIT_NONE := &"none"
## §8б.18: the stairs add skirmishes till the run has this many fighting rooms (one at least).
const STAIRS_FIGHTING := 3
## Rules §8а.12: the boss's three personalities, and the sign over
## the door to her room.
const BOSS_LINES: Array[StringName] = [&"BOSS_LINE_COOK", &"BOSS_LINE_CLEANER", &"BOSS_LINE_CONCIERGE"]
const BOSS_SIGN := &"BOSS_SIGN"
## Rules §8в.4: with the strong strike instead of the grab the concierge's creep
## is knocked into her, not thrown.
const CONCIERGE_GRAB := &"BOSS_CONCIERGE_GRAB"
const CONCIERGE_STRIKE := &"BOSS_CONCIERGE_STRIKE"
## Rules §8с.3: a hint's key on `tier` (TierDef.routes) - tier 2's paths are the workshop
## (the stairs' rules), the cable tunnel (the vents') and the store (the flats'):
## ROUTE_STAIRS_8B -> ROUTE_T2_WORKSHOP_8B and so on; a key the strings table lacks
## falls back to tier 1's own.
static func route_key(key: StringName, tier: int) -> StringName:
	var text := String(key)
	var routes := Tiers.def(tier).routes
	for from: String in routes:
		var own := StringName(routes[from] + text.substr(from.length()))
		if text.begins_with(from) and Strings.of(own) != String(own):
			return own
	return key


## The boss's three lines in words.
static func boss_lines() -> Array[String]:
	var out: Array[String] = []
	for key in BOSS_LINES:
		out.append(Strings.of(key))
	return out


## The boss's lines as the hero fights now (rules §8в.4): `text` (Strings.of(BOSS_SIGN) or a
## line of it) with «отбрось» for «швырни» when the strike has the grab's button.
static func boss_text(text: String) -> String:
	return text.replace(Strings.of(CONCIERGE_GRAB), Strings.of(CONCIERGE_STRIKE))


## Mean lengths, s (rules §8а.2): only the fighting types count toward the run's length.
const MEAN_SEC: Dictionary[StringName, float] = {
	Tiers.SKIRMISH: 37.5, Tiers.FIGHT: 75.0, Tiers.HORDE: 135.0, Tiers.ELITE: 75.0, Tiers.REST: 25.0, Tiers.REST_BOSS: 25.0, Tiers.BOSS: 150.0,
}
const TUNING: Dictionary[StringName, float] = {
	## 1: a run of the tier starts in the boss's arena, with her - no rooms before,
	## no screen before the climb.
	&"run/start_at_boss": 0.0,
	## Rules §8яе.0: 1, a run is the Host's arena
	## «Студия» alone (F1 «Арена Ведущего»), not in the run's tiers.
	&"run/start_at_host": 0.0,
	&"run/max_minutes": 12.0,
	&"tier/skirmishes": 3.0,
	&"tier/fights": 2.0,
	&"tier/hordes": 1.0,
	&"tier/elites": 2.0,
	&"tier/forks": 3.0,
	## Rules §8а.2: a rest room and the stairs heal this; 0 - only the doctor's «Отдых» heals.
	&"tier/rest_heal": 0.0,
	## Rules §8а.4: the creeps of every wave of the tier, whatever its type.
	&"tier/count_scale": 1.0,
	## Rules §8а.6: the creeps of a wave on the stairs and in the vents.
	&"path/stairs_enemies": 1.3,
	&"path/vent_enemies": 0.7,
	## Rules §8в.15: the next wave
	## of a skirmish, a fight or an elite room comes once this share of the one
	## before is killed (1: all of it; the horde keeps its half, §8а.2) ...
	&"tier/wave_next_share": 0.6,
	## ... or this long after the one before came, whatever is alive (every wave of the tier).
	&"tier/wave_timeout": 20.0,
	## Rules §8як.17: the rare roles' shares of the tier's fighting rooms
	## (role_shares; their number among the fighting rooms, the plan's ordinal).
	## The healer from fighting room healer_from in every healer_every-th, in the
	## second half in every one - 1..healer_per_wave in each wave of it.
	&"roles/healer_from": 3.0,
	&"roles/healer_every": 2.0,
	&"roles/healer_per_wave": 2.0,
	## The share of a healer's room's waves that have them (1: every wave; less -
	## some waves none, its last one at least one when none came before); 0.3 - about
	## a third of them, 1-2 in such a wave, ~1.5-2 a room.
	&"roles/healer_waves": 0.3,
	## The jumper from fighting room jumper_from in every jumper_every-th, 1..jumper_max a room.
	&"roles/jumper_from": 2.0,
	&"roles/jumper_every": 2.0,
	&"roles/jumper_max": 2.0,
	## The kamikaze in the second half in every kamikaze_every-th, kamikaze_count a room.
	&"roles/kamikaze_every": 3.0,
	&"roles/kamikaze_count": 1.0,
}
## Orders tried before the example of the rules is taken as it is.
const TRIES := 400

## Per room, in order: {type, second_half, fork_after, ordinal (its number among
## the fighting rooms, from 1; 0 for rest and boss), decree (rules §8ям:
## its decree's id, &"" none; decree_of() reads it - a room made elsewhere may
## have no such key)}.
var rooms: Array[Dictionary] = []
## Rules §8с: the tier this plan is (1; 2 the workshops).
var number: int = 1
## Skirmishes taken out for the length.
var removed_skirmishes: int = 0
## §8ям.1: the decrees the run had on the tiers before (lay_decrees): none of them here while the tier's set has others.
var had_before: Array[StringName] = []


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	SOFT_START.register()


## The tier of `rng_seed` (§8а.3): the counts of the types are knobs (tier/*; t2/* on tier 2, §8с.3, §8с.12);
## the horde in the second half, never two elites in a row (tier 3's chief's room one of them, ChiefRoom), one
## rest in the middle and one before the boss, the boss last; `tier/forks` forks cut the fighting rooms into
## near-equal runs of 2-3. Longer than `run/max_minutes` by the mean lengths of the fighting types - skirmishes
## go first.
static func build(rng_seed: int, tier: int = 1) -> TierPlan:
	var plan := TierPlan.new()
	plan.number = tier
	# Rules §8ф.1: the roof - its stairs (room 0) and the roof
	# itself, the run's last boss's room.
	if Tiers.is_roof(tier):
		plan.rooms.append({"type": Tiers.BOSS, "second_half": true, "fork_after": false, "ordinal": 0, "decree": &""})
		return plan
	var def := Tiers.def(tier)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, &"tier"]) if def.base else hash([rng_seed, &"tier", tier])
	var knob := func(key: String) -> int:
		return maxi(roundi(tuned(StringName("tier/" + key)) if def.base else def.knob(key)), 0)
	var counts: Dictionary[StringName, int] = {
		Tiers.SKIRMISH: knob.call("skirmishes"),
		Tiers.FIGHT: knob.call("fights"),
		Tiers.HORDE: knob.call("hordes"),
		Tiers.ELITE: knob.call("elites"),
	}
	var limit := tuned(&"run/max_minutes") * 60.0
	while counts[Tiers.SKIRMISH] > 0 and fighting_sec(counts) > limit:
		counts[Tiers.SKIRMISH] -= 1
		plan.removed_skirmishes += 1
	var order := _order(counts, rng, mini(SOFT_START.rooms(), counts[Tiers.SKIRMISH] + counts[Tiers.FIGHT]) if def.base else 0, ChiefRoom.marks(tier))
	var total := order.size()
	var middle := ceili(total / 2.0)
	var forks := _fork_points(total, knob.call("forks"))
	for index in total:
		plan.rooms.append({"type": order[index], "second_half": index >= total / 2, "fork_after": false, "ordinal": index + 1, "decree": &""})
		if index + 1 == middle and total > 1:
			plan.rooms.append({"type": Tiers.REST, "second_half": index + 1 >= total / 2, "fork_after": false, "ordinal": 0, "decree": &""})
	# A fork after the room before each next run's first fighting room (the rest when one stands there).
	for after in forks:
		for position in plan.rooms.size():
			if plan.rooms[position]["ordinal"] == after + 1:
				plan.rooms[position - 1]["fork_after"] = true
				break
	# §8ях (R-113): tier 3's chief's room right before its middle rest - marked before the event, which never
	# stands between them (an elite room the event does not take).
	ChiefRoom.mark(plan)
	# Rules §8ш.1, §8ш.7: a resident's event in place of the first skirmish from room EVENT_FROM on
	# (tier/event_rooms), else the first fight, else the horde; none on a plan whose skirmishes all stand in
	# tier 1's soft rooms (R-3).
	if ResidentEvents.rooms() >= 1 and not _skirmishes_all_soft(plan):
		for wanted: StringName in [Tiers.SKIRMISH, Tiers.FIGHT, Tiers.HORDE]:
			var placed := false
			for index in plan.rooms.size():
				if index + 1 >= EVENT_FROM and plan.rooms[index]["type"] == wanted:
					plan.rooms[index]["type"] = Tiers.EVENT
					placed = true
					break
			if placed:
				break
	plan.rooms.append({"type": Tiers.REST_BOSS, "second_half": true, "fork_after": false, "ordinal": 0, "decree": &""})
	plan.rooms.append({"type": Tiers.BOSS, "second_half": true, "fork_after": false, "ordinal": 0, "decree": &""})
	return plan


## Rules §8ш.1 with §8ят (R-3): the plan has skirmishes and every one of them stands in
## tier 1's soft rooms - the event would take a fight's place (§8ш.7) and leave one fight of §8а.2's 2-3, so the
## tier has no event. False with no soft start (tier 2 on, tier/soft_rooms 0): §8ш.7 as it is.
static func _skirmishes_all_soft(plan: TierPlan) -> bool:
	var skirmishes := range(plan.rooms.size()).filter(func(index: int) -> bool: return plan.rooms[index]["type"] == Tiers.SKIRMISH)
	return not skirmishes.is_empty() and skirmishes.all(func(index: int) -> bool: return SOFT_START.covers_index(plan, index))


## The mean length of the fighting rooms of `counts`, s.
static func fighting_sec(counts: Dictionary) -> float:
	var sum := 0.0
	for type: StringName in counts:
		if Tiers.FIGHTING.has(type):
			sum += MEAN_SEC[type] * float(counts[type])
	return sum


## The mean length of the plan's fighting rooms, s.
func estimate_sec() -> float:
	var counts := {}
	for room in rooms:
		counts[room["type"]] = int(counts.get(room["type"], 0)) + 1
	return fighting_sec(counts)


## The numbers (from 1) of the rooms after which a fork comes.
func forks() -> Array[int]:
	var out: Array[int] = []
	for index in rooms.size():
		if rooms[index]["fork_after"]:
			out.append(index + 1)
	return out


func size() -> int:
	return rooms.size()


func type_of(room: int) -> StringName:
	return rooms[room - 1]["type"] if room >= 1 and room <= rooms.size() else &""


## Rules §8ям: the decree of room `room` (from 1), &"" for none.
func decree_of(room: int) -> StringName:
	return StringName(rooms[room - 1].get("decree", &"")) if room >= 1 and room <= rooms.size() else &""


# --- the paths of rules §8б.18-19 --------------------------------------------------

## The run after the fork behind room `after` (from 1): the indices (from 0) of
## its rooms, up to the room of the next fork, or up to the rest before the boss.
func segment(after: int) -> Array[int]:
	var out: Array[int] = []
	for index in range(after, rooms.size()):
		var type: StringName = rooms[index]["type"]
		if type == Tiers.REST_BOSS or type == Tiers.BOSS:
			break
		out.append(index)
		if rooms[index]["fork_after"]:
			break
	return out


## What each of `paths` would do to the run after the fork behind room `after`
## (§8б.18-19): path -> {path, edit (EDIT_*), index (the room it adds before,
## takes out or turns; -1 for none), count (skirmishes added), augment (the
## flats' elite gives an augmentation: fewer than `augments` elites before it)}.
## The fork builds them first and writes the hints from them, so a hint
## promises only what its path does. `rng` picks the rooms.
func plan_fork(after: int, paths: Array[StringName], rng: RandomNumberGenerator, augments: int = 2) -> Dictionary:
	var out := {}
	for path in paths:
		out[path] = _edit_of(after, path, rng, augments)
	return out


## The hint over the way out of `edit`'s path (plan_fork); on tier 2 its path's.
static func hint_8b(edit: Dictionary, tier: int = 1) -> String:
	var key := &""
	match edit.get("path", &""):
		Tiers.STAIRS:
			key = HINT_STAIRS_8B
		Tiers.VENT:
			key = HINT_VENT_NOTHING if edit.get("edit", EDIT_NONE) == EDIT_NONE else HINT_VENT_8B
		Tiers.FLATS:
			if edit.get("edit", EDIT_NONE) == EDIT_NONE:
				key = HINT_FLATS_NOTHING
			else:
				key = HINT_FLATS_AUGMENT if edit.get("augment", false) else HINT_FLATS_UPGRADE
	return Strings.of(route_key(key, tier)) if key != &"" else ""


## Does `edit` (plan_fork) to the rooms: the plan of the tier changes from the fork on.
func apply_edit(edit: Dictionary) -> void:
	var index: int = edit.get("index", -1)
	if index < 0 or index >= rooms.size():
		return
	match edit.get("edit", EDIT_NONE):
		EDIT_ADD:
			for i in int(edit.get("count", 0)):
				rooms.insert(index, {"type": Tiers.SKIRMISH, "second_half": rooms[index]["second_half"], "fork_after": false, "ordinal": 0, "by_path": String(edit["path"]), "decree": &""})
		EDIT_REMOVE:
			if rooms[index]["fork_after"] and index > 0:
				rooms[index - 1]["fork_after"] = true
			rooms.remove_at(index)
		EDIT_SIMPLIFY:
			rooms[index]["type"] = Tiers.SKIRMISH
			rooms[index]["by_path"] = String(edit["path"])
		EDIT_ELITE:
			rooms[index]["type"] = Tiers.ELITE
			rooms[index]["by_path"] = String(edit["path"])


## This plan again, its rooms its own: what a path would make of it is tried on a copy.
func _copy() -> TierPlan:
	var out := TierPlan.new()
	out.number = number
	out.rooms = rooms.duplicate(true)
	out.had_before = had_before.duplicate()
	return out


## A short line of what `edit` did, for the record: "+2 skirmish", "-skirmish",
## "fight>skirmish", "fight>elite", "" for nothing.
static func edit_text(edit: Dictionary, rooms_before: Array[Dictionary]) -> String:
	var index: int = edit.get("index", -1)
	var type := String(rooms_before[index]["type"]) if index >= 0 and index < rooms_before.size() else ""
	match edit.get("edit", EDIT_NONE):
		EDIT_ADD:
			return "+%d skirmish" % int(edit.get("count", 0))
		EDIT_REMOVE:
			return "-" + type
		EDIT_SIMPLIFY:
			return type + ">skirmish"
		EDIT_ELITE:
			return type + ">elite"
	return ""


func _edit_of(after: int, path: StringName, rng: RandomNumberGenerator, augments: int) -> Dictionary:
	var edit := {"path": path, "edit": EDIT_NONE, "index": -1, "count": 0, "augment": false}
	var run := segment(after)
	if run.is_empty():
		return edit
	var fighting := run.filter(func(index: int) -> bool: return Tiers.FIGHTING.has(rooms[index]["type"]))
	match path:
		Tiers.STAIRS:
			# Skirmishes till 3 fighting rooms, one at least; before a room of the
			# run (never past its last: the fork after it stays where it is).
			edit["edit"] = EDIT_ADD
			edit["count"] = maxi(STAIRS_FIGHTING - fighting.size(), 1)
			var at: int = run[rng.randi_range(0, run.size() - 1)]
			# §8ях (R-113, S3b): nothing between the chief's room and the middle rest - the rest's draw puts them
			# right before his room (the same draw: the fork's other picks stay).
			if at > 0 and ChiefRoom.is_chief(rooms[at - 1]) and run.has(at - 1):
				at -= 1
			edit["index"] = at
		Tiers.VENT:
			# A skirmish out while a fighting room is left, never two elites brought together.
			var out := _vent_removable(fighting)
			if not out.is_empty():
				edit["edit"] = EDIT_REMOVE
				edit["index"] = out[rng.randi_range(0, out.size() - 1)]
			else:
				# No skirmish to take out: a fight becomes one.
				var fights := fighting.filter(func(index: int) -> bool: return rooms[index]["type"] == Tiers.FIGHT)
				if not fights.is_empty():
					edit["edit"] = EDIT_SIMPLIFY
					edit["index"] = fights[rng.randi_range(0, fights.size() - 1)]
		Tiers.FLATS:
			# A skirmish or a fight next to no elite room (§8а.3 first), the rooms on
			# both sides of the fork counted.
			var turn := fighting.filter(_flats_turnable)
			# §8ям.1 (Q-51): a decree's room stays a fight where another may turn - an elite takes no decree, and no
			# room after the fork may be left to take it again.
			var plain := turn.filter(func(index: int) -> bool: return rooms[index].get("decree", &"") == &"")
			if not plain.is_empty():
				turn = plain
			if not turn.is_empty():
				var index: int = turn[rng.randi_range(0, turn.size() - 1)]
				edit["edit"] = EDIT_ELITE
				edit["index"] = index
				var before := 0
				for other in index:
					if rooms[other]["type"] == Tiers.ELITE:
						before += 1
				edit["augment"] = before < augments
	return edit


## §8б.18: room `index` the flats may turn into an elite room - a skirmish or a fight next to no elite room
## (§8а.3), not a soft one (§8ят).
func _flats_turnable(index: int) -> bool:
	return (rooms[index]["type"] == Tiers.SKIRMISH or rooms[index]["type"] == Tiers.FIGHT) and not _elites_around(index, false) and not SOFT_START.covers_index(self, index)


## §8ям.1 (Q-51): the rooms past the stretch after the fork behind room `after` that their fork's flats would
## have to turn (the only one _flats_turnable of its stretch): a decree there that path loses, and no room after
## that fork may be left to take it again.
func _flats_bound(after: int) -> Array[int]:
	var out: Array[int] = []
	for fork in forks():
		if fork <= after:
			continue
		var turn := segment(fork).filter(_flats_turnable)
		if turn.size() == 1:
			out.append(turn[0])
	return out


## The skirmishes of `fighting` (indices) the vents may take out (§8б.18): while
## a fighting room is left, never two elites brought together.
func _vent_removable(fighting: Array) -> Array:
	return fighting.filter(func(index: int) -> bool:
		return rooms[index]["type"] == Tiers.SKIRMISH and fighting.size() > 1 and not _elites_around(index, true) and not SOFT_START.covers_index(self, index))


## Rules §8г.20: the places the vents' stretch after the fork behind room
## `after` takes - its fighting rooms, one less when the vents take a skirmish
## out of it (`edits_on`: the rewards of §8б are on, plan_fork edits the run).
func vent_rooms(after: int, edits_on: bool) -> int:
	var fighting := segment(after).filter(func(index: int) -> bool: return Tiers.FIGHTING.has(rooms[index]["type"]))
	var count := fighting.size()
	if edits_on and not _vent_removable(fighting).is_empty():
		count -= 1
	return count


## §8г.20: the fork behind room `after` may offer the vents - their own free
## places (`used`: room_key -> true) are no fewer than the rooms of the stretch.
func vent_fits(after: int, used: Dictionary, edits_on: bool) -> bool:
	return free_places(Tiers.VENT, used, number) >= vent_rooms(after, edits_on)


## True when an elite room stands next to room `index`; `removed`: as if `index`
## were taken out (its two neighbours would meet).
func _elites_around(index: int, removed: bool) -> bool:
	var before: bool = index > 0 and rooms[index - 1]["type"] == Tiers.ELITE
	var after: bool = index + 1 < rooms.size() and rooms[index + 1]["type"] == Tiers.ELITE
	return (before and after) if removed else (before or after)


## The fighting rooms in an order the rules allow: not an elite or the horde
## first, the horde in the second half, no two elites one after the other; §8ят: none in the first `soft`;
## `chief`: the room before the middle rest turns the chief's elite one (ChiefRoom.mark).
static func _order(counts: Dictionary[StringName, int], rng: RandomNumberGenerator, soft: int = 0, chief: bool = false) -> Array[StringName]:
	var bag: Array[StringName] = []
	for type: StringName in Tiers.FIGHTING:
		for i in counts[type]:
			bag.append(type)
	for attempt in TRIES:
		var order := bag.duplicate()
		SHUFFLE.in_place(order, rng)
		if allowed(order, soft, chief):
			return order
	return _example(counts)


## True when `order` (the fighting rooms) keeps the rules of §8а.3: it starts with a skirmish or a fight when
## there is one; the horde is in the second half; no elite comes right after an elite (the middle rest between
## two is enough); §8ят: the first `soft` (tier 1's soft rooms) skirmishes and fights only; `chief` (§8ях, S3b):
## the last room before the middle rest counts as an elite - ChiefRoom.mark turns it the chief's.
static func allowed(order: Array[StringName], soft: int = 0, chief: bool = false) -> bool:
	var total := order.size()
	if total == 0:
		return true
	var middle := ceili(total / 2.0)
	var chief_at := middle - 1 if chief and total > 1 else -1
	var mild := order.has(Tiers.SKIRMISH) or order.has(Tiers.FIGHT)
	if mild and order[0] != Tiers.SKIRMISH and order[0] != Tiers.FIGHT:
		return false
	for index in total:
		var type := order[index]
		if (type == Tiers.HORDE and index < total / 2) or (index < soft and type != Tiers.SKIRMISH and type != Tiers.FIGHT):
			return false
		if (type == Tiers.ELITE or index == chief_at) and index > 0 and order[index - 1] == Tiers.ELITE and index != middle:
			return false
	return true


## The example of the rules, cut or filled to `counts`: what is taken when no
## shuffle keeps the rules.
static func _example(counts: Dictionary[StringName, int]) -> Array[StringName]:
	var left := counts.duplicate()
	var order: Array[StringName] = []
	var pattern: Array[StringName] = [Tiers.SKIRMISH, Tiers.FIGHT, Tiers.SKIRMISH, Tiers.ELITE, Tiers.FIGHT, Tiers.ELITE, Tiers.HORDE, Tiers.SKIRMISH]
	for type in pattern:
		if int(left[type]) > 0:
			order.append(type)
			left[type] = int(left[type]) - 1
	for type: StringName in Tiers.FIGHTING:
		for i in int(left[type]):
			order.append(type)
	return order


## After which fighting rooms (their number, from 1) the forks come: `count`
## forks cut `total` rooms into count + 1 runs as equal as can be.
static func _fork_points(total: int, count: int) -> Array[int]:
	var out: Array[int] = []
	count = mini(count, maxi(total - 1, 0))
	for i in range(1, count + 1):
		var point := roundi(float(total) * float(i) / float(count + 1))
		if point > 0 and point < total and not out.has(point):
			out.append(point)
	return out


# --- the decrees (rules §8ям.1) ---------------------------------------------------

## Rules §8ям.1: the tier's decrees, drawn by the run's seed as the tier begins
## (with its paths; `first_path` the path its first stretch is on):
## `decree/per_tier` of them on the ordinary fighting rooms (Decree.fits), never
## the tier's first fighting room, never two rooms in a row, never in the vents
## (a stretch on that path), each a different one of the decrees open on the
## tier (Decree.open_on: their scripts there), none of `had` - the run's so far
## (RunState.decrees_had) - till the tier's set is out. None with `decree/enabled` 0. A
## fork's path and its edit are followed by fix_decrees, so the rules hold on
## whatever path is taken.
func lay_decrees(run_seed: int, first_path: StringName = &"", had: Array[StringName] = []) -> void:
	had_before = had.duplicate()
	for room in rooms:
		room["decree"] = &""
	if not Decree.enabled():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, &"decrees", number])
	var need := Decree.per_tier(number)
	var open := _draw_order(Decree.open_on(number), need, rng)
	var vents: Array[int] = segment(0) if first_path == Tiers.VENT else ([] as Array[int])
	var places := _early_first(decree_places(0).filter(func(index: int) -> bool: return not vents.has(index)), rng, 0)
	_lay_most(places, open, need)


## `ids` in the order the plan takes them (by `rng`), without the ones the run had on the tiers before (had_before)
## - fewer than `need` left, those after them: the tier's set is out.
func _draw_order(ids: Array[StringName], need: int, rng: RandomNumberGenerator) -> Array[StringName]:
	SHUFFLE.in_place(ids, rng)
	var fresh := ids.filter(func(id: StringName) -> bool: return not had_before.has(id))
	return fresh if fresh.size() >= need else fresh + ids.filter(func(id: StringName) -> bool: return had_before.has(id))


## Rules §8ям.1 after the fork behind room `after` (from 1) sent the run on
## `path` (its edit applied, apply_edit): the rooms after it that can no longer
## hold their decree (an elite now, the vents' stretch) or stand right after
## another decree's room lose it; then the path gets back to `decree/per_tier`
## (the rooms behind counted too) on the rooms after the fork - past the vents'
## stretch - the lost ones first, then the tier's others not had on it, by the
## run's seed and the fork. The rooms behind are never touched.
func fix_decrees(after: int, run_seed: int, path: StringName = &"") -> void:
	if not Decree.enabled():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, &"decrees", number, after])
	var vents: Array[int] = segment(after) if path == Tiers.VENT else ([] as Array[int])
	var lost: Array[StringName] = []
	for index in range(maxi(after, 0), rooms.size()):
		var id := StringName(rooms[index].get("decree", &""))
		if id == &"":
			continue
		if not Decree.fits_room(id, rooms[index]["type"]) or vents.has(index) or (Decree.apart(number) and index > 0 and StringName(rooms[index - 1].get("decree", &"")) != &""):
			rooms[index]["decree"] = &""
			lost.append(id)
	var had := decrees()
	var wanted := Decree.per_tier(number)
	var spare: Array[StringName] = []
	for id in lost:
		if not had.has(id) and not spare.has(id):
			spare.append(id)
	var others: Array[StringName] = []
	for id in Decree.open_on(number):
		if not had.has(id) and not spare.has(id):
			others.append(id)
	spare.append_array(_draw_order(others, wanted - had.size() - spare.size(), rng))
	var places := _early_first(decree_places(maxi(after, 0)).filter(func(index: int) -> bool: return not vents.has(index)), rng, after)
	# The kept ones after the fork and the ids to lay, before the rooms after it take more.
	var kept: Array[int] = []
	var ids: Array[StringName] = []
	for index in range(maxi(after, 0), rooms.size()):
		var id: StringName = rooms[index].get("decree", &"")
		if id != &"":
			kept.append(index)
			ids.append(id)
	ids.append_array(spare)
	var put := _lay_in_order(places, spare, wanted - had.size())
	var bound := _flats_bound(after)
	var risky := _decrees_on(bound)
	if had.size() + put >= wanted and risky == 0:
		return
	# Q-51: a kept one may stand where it leaves no room for the next (its neighbours the only places left), or
	# where a later fork's flats would have to turn it (_flats_bound) - the rooms after the fork laid again in
	# the places' order (_early_first: the last stretch's and the bound ones late), as many as fit (the rooms
	# behind as they are). Taken when it lays more; as many - with fewer bound, then fewer in the last stretch
	# (where a later stairs' skirmish would stand beside it).
	var points := forks()
	var last: Array[int] = segment(points[-1]) if not points.is_empty() else ([] as Array[int])
	var before := _score(kept.size() + put, risky, _decrees_on(last))
	var laid := rooms.slice(maxi(after, 0)).map(func(room: Dictionary) -> StringName: return room.get("decree", &""))
	for index in range(maxi(after, 0), rooms.size()):
		rooms[index]["decree"] = &""
	var order: Array = places.duplicate()
	order.append_array(kept.filter(func(index: int) -> bool: return not places.has(index)))
	var count := _lay_most(order, ids, wanted - (had.size() - kept.size()))
	if _score(count, _decrees_on(bound), _decrees_on(last)) <= before:
		for index in range(maxi(after, 0), rooms.size()):
			rooms[index]["decree"] = laid[index - maxi(after, 0)]


## Lays up to `need` of `ids` (each by Decree.take_fitting, `ids` losing it) on the rooms `places` in their
## order: a room with a decree skipped, none beside another where the tier keeps them apart. How many it laid.
func _lay_in_order(places: Array, ids: Array[StringName], need: int) -> int:
	var put := 0
	for index: int in places:
		if put >= need or ids.is_empty():
			break
		if rooms[index].get("decree", &"") != &"" or (_decree_beside(index) and Decree.apart(number)):
			continue
		var type: StringName = rooms[index]["type"]
		var id := Decree.take_fitting(ids, type)
		rooms[index]["decree"] = id
		put += 1 if id != &"" else 0
	return put


## §8ям.1 (Q-51): `need` of `ids` laid on the empty rooms `places` as many as fit - their order as it is when it
## lays as many as any; else the first order with each place in turn put first that lays the most (two where
## two fit apart: the order's first pick may stand between the only two). How many it laid; `ids` loses them.
func _lay_most(places: Array, ids: Array[StringName], need: int) -> int:
	var best_order := places
	var best := -1
	for first in places.size():
		var order: Array = [places[first]]
		order.append_array(places.filter(func(index: int) -> bool: return index != places[first]))
		var trial := ids.duplicate()
		var put := _lay_in_order(order, trial, need)
		for index: int in order:
			rooms[index]["decree"] = &""
		if put > best:
			best = put
			best_order = order
		if best >= need:
			break
	return _lay_in_order(best_order, ids, need)


## A layout's score after a fork (higher better): more decrees laid, then fewer of them `bound`, then fewer `late`.
static func _score(laid: int, bound: int, late: int) -> int:
	return laid * 10000 - bound * 100 - late


## How many of the rooms `indexes` hold a decree.
func _decrees_on(indexes: Array[int]) -> int:
	return indexes.filter(func(index: int) -> bool: return rooms[index].get("decree", &"") != &"").size()


## The decrees of the plan in its order (the path as it stands).
func decrees() -> Array[StringName]:
	var out: Array[StringName] = []
	for room in rooms:
		var id := StringName(room.get("decree", &""))
		if id != &"":
			out.append(id)
	return out


## The rooms (indices from 0, from `from` on) that may hold a decree (§8ям.1):
## the ordinary fighting rooms but the tier's first fighting room (§8ят: tier 1's soft rooms).
func decree_places(from: int) -> Array[int]:
	var out: Array[int] = []
	var first := -1
	for index in rooms.size():
		if Tiers.FIGHTING.has(rooms[index]["type"]):
			first = index
			break
	for index in range(maxi(from, 0), rooms.size()):
		if (index != first or not Decree.apart(number)) and not SOFT_START.covers_index(self, index) and Decree.fits(rooms[index]["type"]):
			out.append(index)
	return out


## `places` shuffled by `rng`, those of the tier's last stretch (after its last
## fork) after the others: a decree there the vents' door of that fork would
## take off the path for good, with no room after it to go to (§8ям.1). Last of all the rooms a later fork's
## flats would have to turn (_flats_bound, past the fork behind room `after`; Q-51).
func _early_first(places: Array, rng: RandomNumberGenerator, after: int) -> Array:
	var points := forks()
	var last: Array[int] = segment(points[-1]) if not points.is_empty() else ([] as Array[int])
	var early := places.filter(func(index: int) -> bool: return not last.has(index))
	var late := places.filter(func(index: int) -> bool: return last.has(index))
	SHUFFLE.in_place(early, rng)
	SHUFFLE.in_place(late, rng)
	var bound := _flats_bound(after)
	var order := early + late
	return order.filter(func(index: int) -> bool: return not bound.has(index)) + order.filter(func(index: int) -> bool: return bound.has(index))


## True when a room next to `index` holds a decree.
func _decree_beside(index: int) -> bool:
	for other in [index - 1, index + 1]:
		if other >= 0 and other < rooms.size() and StringName(rooms[other].get("decree", &"")) != &"":
			return true
	return false


## The decrees of the rooms after the fork behind room `after` as `path` would
## make them (`edit`: its plan_fork, {} for none), in the rooms' order, &"" none: the door's sign, «Разведка путей»
## (§8ям.2).
func decrees_after(after: int, path: StringName, edit: Dictionary, run_seed: int) -> Array[StringName]:
	var plan := _copy()
	if not edit.is_empty():
		plan.apply_edit(edit)
	plan.fix_decrees(after, run_seed, path)
	var out: Array[StringName] = []
	for index in plan.segment(after):
		out.append(plan.decree_of(index + 1))
	return out


## Rules §8ям.1 for the tests: every way through the tier of `run_seed`
## - its first stretch on the path the director draws (first_path), at each fork
## each of PATHS taken, its edit drawn as the director draws it at that fork
## (plan_fork on its stream, RunState.STREAM_TIER + 6; all three paths
## offered) and applied, the decrees fixed (fix_decrees) - with `edits` false
## none (the rewards of §8б off). [{doors: [the first path, then the paths
## taken], rooms: [{type, decree, path}]}]. The director offers a fork 2-3 of
## the paths (fork_paths), so its draws may differ from these; §8ям.1 holds for
## any edit. `had`: the run's decrees on the tiers before (lay_decrees).
static func paths_of(run_seed: int, tier: int = 1, edits: bool = true, augments: int = 2, had: Array[StringName] = []) -> Array[Dictionary]:
	var plan := build(run_seed, tier)
	var first := first_path(run_seed, tier)
	plan.lay_decrees(run_seed, first, had)
	var out: Array[Dictionary] = []
	var on: Array[StringName] = []
	for index in plan.segment(0):
		on.append(first)
	plan._walk_paths(run_seed, 0, [first] as Array[StringName], on, edits, augments, out)
	return out


## The path the director sends a tier's first stretch on (RunDirector: tier 1
## as the run begins, _draw_tier_paths for tier 2 and on - never the vents there).
static func first_path(run_seed: int, tier: int = 1) -> StringName:
	var base := Tiers.def(tier).base
	var first := RandomNumberGenerator.new()
	first.seed = hash([run_seed, &"path"]) if base else hash([run_seed, &"path", tier])
	var path := Tiers.PATHS[first.randi_range(0, Tiers.PATHS.size() - 1)]
	if base:
		return path
	var stretch: Array[StringName] = [Tiers.STAIRS, Tiers.FLATS]
	return stretch[first.randi_range(0, stretch.size() - 1)]


## `on`: the path of each room walked so far (by index).
func _walk_paths(run_seed: int, from: int, doors: Array[StringName], on: Array[StringName], edits: bool, augments: int, out: Array[Dictionary]) -> void:
	var fork := -1
	for index in range(from, rooms.size()):
		if rooms[index]["fork_after"]:
			fork = index + 1
			break
	if fork < 0:
		var list: Array[Dictionary] = []
		for index in rooms.size():
			var room := rooms[index]
			list.append({"type": room["type"], "decree": StringName(room.get("decree", &"")), "path": on[index] if index < on.size() else doors[-1]})
		out.append({"doors": doors.duplicate(), "rooms": list})
		return
	for path in Tiers.PATHS:
		var next := _copy()
		if edits:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([run_seed, number, fork, RunState.STREAM_TIER + 6])
			next.apply_edit(next.plan_fork(fork, Tiers.PATHS, rng, augments)[path])
		next.fix_decrees(fork, run_seed, path)
		var taken := doors.duplicate()
		taken.append(path)
		var walked := on.slice(0, fork)
		for index in next.segment(fork):
			walked.append(path)
		next._walk_paths(run_seed, fork, taken, walked, edits, augments, out)


# --- the places --------------------------------------------------------------------

## The places of `path` on `tier` (RoomTemplates.tier_pool).
static func pool(path: StringName, tier: int = 1) -> Array[StringName]:
	return RoomTemplates.tier_pool(path, tier)


## The places of `path` not had yet: each plain and mirrored version is one (§8а.8).
static func free_places(path: StringName, used: Dictionary, tier: int = 1) -> int:
	var count := 0
	for template in pool(path, tier):
		for mirrored: bool in [false, true]:
			if not used.has(room_key(template, mirrored)):
				count += 1
	return count


## The key a place is counted by: a mirrored one is another room (§8а.8).
static func room_key(template: StringName, mirrored: bool) -> String:
	return "%s/%s" % [template, "m" if mirrored else "n"]


## A place for the next room on `path` that `used` (room_key -> true) has not
## had: from the path's pool, its plain and mirrored versions; an exhausted path
## borrows from its neighbours (§8а.8), the vents never (§8г.20, VENT_RESCUE
## aside). {template, mirrored, path}; an empty template when every pool is used up.
## `machines`: the place lays tier 2's machines (§8с.13: an odd fighting place) -
## no room without them (RoomTemplates.NO_MACHINES) is picked for it.
## `only` (rules §8ям: a decree's own templates, Decree.templates()):
## the place is one of these not had yet, its path `path`; every one had - the
## path's own as without it. `fits` (a place {template, mirrored, path} -> bool; §8с.13 the sure pair's last
## chance): of a path's free places only those it passes, while one does.
static func pick_room(path: StringName, used: Dictionary, rng: RandomNumberGenerator, tier: int = 1, machines: bool = false, only: Array[StringName] = [], fits: Callable = Callable()) -> Dictionary:
	if not only.is_empty():
		var own: Array[Dictionary] = []
		for template in only:
			for mirrored: bool in [false, true]:
				if not used.has(room_key(template, mirrored)):
					own.append({"template": template, "mirrored": mirrored, "path": path})
		if not own.is_empty():
			return own[rng.randi_range(0, own.size() - 1)]
	var paths: Array[StringName] = [path]
	for other: StringName in NEIGHBOURS.get(path, []):
		paths.append(other)
	if path == Tiers.VENT and free_places(Tiers.VENT, used, tier) == 0:
		push_warning("TierPlan: the vents' own places are used up (R-57 should have kept the fork off them)")
		paths.append_array(VENT_RESCUE)
	for from: StringName in paths:
		var free: Array[Dictionary] = []
		for template in pool(from, tier):
			# Rules §8яв.4: the sewing hall and the shaft room once a tier.
			if RoomTemplates.ONCE_A_TIER.has(template) and (used.has(room_key(template, false)) or used.has(room_key(template, true))):
				continue
			if machines and RoomTemplates.NO_MACHINES.has(template):
				continue
			for mirrored: bool in [false, true]:
				if not used.has(room_key(template, mirrored)):
					free.append({"template": template, "mirrored": mirrored, "path": from})
		if fits.is_valid():
			var passed: Array[Dictionary] = []
			passed.assign(free.filter(fits))
			if not passed.is_empty():
				free = passed
		if not free.is_empty():
			# The path gives its first place (the vents' net of ducts) while
			# neither of its versions came yet.
			var first := first_place(from, tier)
			if from == path and first != &"" and not used.has(room_key(first, false)) and not used.has(room_key(first, true)):
				var firsts := free.filter(func(item: Dictionary) -> bool: return item["template"] == first)
				if not firsts.is_empty():
					return firsts[rng.randi_range(0, firsts.size() - 1)]
			return RoomTemplates.WideCorridors.pick(free, rng)
	return {"template": &"", "mirrored": false, "path": path}


## The place `path` gives first on `tier` (RoomTemplates.tier_first); &"" for none.
static func first_place(path: StringName, tier: int = 1) -> StringName:
	return RoomTemplates.tier_first(path, tier)


# --- the waves ---------------------------------------------------------------------

## The waves of a room of `type` (rules §8ж.1): lists of {role, elite}.
## `second_half`: the room is in the second half of the tier (the elite room's
## third wave comes only there); `_brute_ok` is unused (§8ж.3: the brute comes
## from the first fight on); `path` multiplies the
## creeps (tier/count_scale and path/*_enemies, half up, at least 1);
## `elite_role`: the role of a room's elite; `density`: each wave this many
## times larger, the more in creeps' places (§8ял.6: tier 2's late fighting
## rooms, RunDirector.Services.RoomsPart.late_density).
##
## | type     | wave 1    | wave 2      | wave 3           | wave 4    |
## | skirmish | 8 creeps  | 6 + shooter | -                | -         |
## | fight    | 8 creeps  | 6 + 2 shoot | 6 + brute        | -         |
## | horde    | 10 creeps | 8 + 2 shoot | 9 + brute        | 10 + brute|
## | elite    | elite + 6 | 5 + shooter | 6 + brute (2nd half) | -     |
## §8як.17: the healers, jumpers and kamikazes come by their shares of the rooms
## (role_shares, in the creeps' places) - the horde's healer of the table too.
static func waves_of(type: StringName, second_half: bool, _brute_ok: bool, path: StringName, elite_role: StringName, specials: Array[StringName] = [], tier: int = 1, density: float = 1.0) -> Array:
	var rows: Array = []
	match type:
		Tiers.SKIRMISH:
			rows = [_wave(8, 0, 0, 0), _wave(6, 1, 0, 0)]
		Tiers.FIGHT:
			rows = [_wave(8, 0, 0, 0), _wave(6, 2, 0, 0), _wave(6, 0, 1, 0)]
		Tiers.HORDE:
			# §8як.17: its third wave's healer a creep - the healer comes by its share.
			rows = [_wave(10, 0, 0, 0), _wave(8, 2, 0, 0), _wave(9, 0, 1, 0), _wave(10, 0, 1, 0)]
		Tiers.ELITE:
			var first := _wave(6, 0, 0, 0)
			first.push_front({"role": elite_role, "elite": true})
			rows = [first, _wave(5, 1, 0, 0)]
			if second_half:
				rows.append(_wave(6, 0, 1, 0))
	# Rules §8в.15: the late specials of the room, in its last wave.
	if not rows.is_empty():
		for role in specials:
			(rows[-1] as Array).push_front({"role": role, "elite": false})
	var scale := creep_scale(path, tier)
	for wave: Array in rows:
		var creeps := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == Roles.CREEP and not enemy.get("elite", false))
		var wanted := maxi(floori(float(creeps.size()) * scale + 0.5), 1) if not creeps.is_empty() else 0
		if wanted > 0 and not is_equal_approx(density, 1.0):
			var others := wave.size() - creeps.size()
			wanted = maxi(wanted + roundi(float(others + wanted) * (density - 1.0)), 1)
		while creeps.size() > wanted:
			wave.erase(creeps.pop_back())
		while creeps.size() < wanted:
			var creep := {"role": Roles.CREEP, "elite": false}
			wave.append(creep)
			creeps.append(creep)
	return BruteShare.apply(rows, tier)


## Rules §8як.17: a healer's room - fighting room `ordinal` of the tier from
## roles/healer_from on, every roles/healer_every-th, every one in the second half.
static func healer_room(ordinal: int, second_half: bool) -> bool:
	var from := roundi(tuned(&"roles/healer_from"))
	if ordinal < from or ordinal <= 0:
		return false
	return second_half or (ordinal - from) % maxi(roundi(tuned(&"roles/healer_every")), 1) == 0


## §8як.17: a jumper's room - from roles/jumper_from on, every roles/jumper_every-th.
static func jumper_room(ordinal: int) -> bool:
	var from := roundi(tuned(&"roles/jumper_from"))
	if ordinal < from or ordinal <= 0:
		return false
	return (ordinal - from) % maxi(roundi(tuned(&"roles/jumper_every")), 1) == 0


## §8як.17: a kamikaze's room - in the second half, every roles/kamikaze_every-th
## fighting room of the tier.
static func kamikaze_room(ordinal: int, second_half: bool) -> bool:
	return second_half and ordinal > 0 and ordinal % maxi(roundi(tuned(&"roles/kamikaze_every")), 1) == 0


## Rules §8як.17: the rare roles of fighting room `ordinal` put into `rows`, in
## the creeps' places (never an elite's; the density as it was): a healer's room
## 1..roles/healer_per_wave healers in each wave (roles/healer_waves of them);
## a jumper's 1..roles/jumper_max
## jumpers, one a wave from the second on; a kamikaze's roles/kamikaze_count in
## its last wave. `healer_only`: tier 2's workshops (the healer's share its
## inspector; the jumper's and the kamikaze's the fixer's and the fused's, by
## the director). A wave with no creep left takes none.
static func role_shares(rows: Array, ordinal: int, second_half: bool, rng: RandomNumberGenerator, healer_only: bool = false) -> Array:
	if rows.is_empty():
		return rows
	if healer_room(ordinal, second_half):
		var most := maxi(roundi(tuned(&"roles/healer_per_wave")), 1)
		var share := clampf(tuned(&"roles/healer_waves"), 0.0, 1.0)
		var put := 0
		for index in rows.size():
			var last := index == rows.size() - 1
			if share < 1.0 and rng.randf() >= share and not (last and put == 0):
				continue
			for i in rng.randi_range(1, most):
				if _in_creep_place(rows[index], Roles.SUPPORT):
					put += 1
	if healer_only:
		return rows
	if jumper_room(ordinal):
		var count := rng.randi_range(1, maxi(roundi(tuned(&"roles/jumper_max")), 1))
		for i in count:
			var at := 1 + i if rows.size() > 1 else 0
			_in_creep_place(rows[mini(at, rows.size() - 1)], Roles.JUMPER)
	if kamikaze_room(ordinal, second_half):
		for i in maxi(roundi(tuned(&"roles/kamikaze_count")), 0):
			_in_creep_place(rows[-1], Roles.KAMIKAZE)
	return rows


## `role` in the place of a creep of `wave` (not an elite); none left: not put.
static func _in_creep_place(wave: Array, role: StringName) -> bool:
	for enemy: Dictionary in wave:
		if enemy["role"] == Roles.CREEP and not enemy.get("elite", false):
			enemy["role"] = role
			return true
	return false


## The late specials of a room (rules §8в.15): in
## the second half, in a fight and a horde, 1-2 of them, each a kamikaze or a
## jumper by `rng`, never two kamikazes (§7: no more than one in a wave). None
## otherwise, and `rng` untouched then.
static func late_specials(type: StringName, second_half: bool, rng: RandomNumberGenerator) -> Array[StringName]:
	var out: Array[StringName] = []
	if not second_half or not (type == Tiers.FIGHT or type == Tiers.HORDE):
		return out
	var count := rng.randi_range(1, 2)
	for i in count:
		var role := Roles.KAMIKAZE if rng.randf() < 0.5 else Roles.JUMPER
		if role == Roles.KAMIKAZE and out.has(Roles.KAMIKAZE):
			role = Roles.JUMPER
		out.append(role)
	return out


## When the next wave of a room of `type` comes (rules §8в.15, WaveDef.next_share
## for each of its `count` waves): the horde at half of the one before alive
## (§8а.2); the others once `tier/wave_next_share` of it is killed (at 1 - all
## of it, no rule).
static func wave_rules(type: StringName, count: int) -> Array:
	var rules: Array = []
	var killed := tuned(&"tier/wave_next_share")
	for i in count:
		if type == Tiers.HORDE:
			rules.append({"next_share": 0.5})
		elif killed < 1.0:
			rules.append({"next_share": clampf(1.0 - killed, 0.0, 1.0)})
		else:
			rules.append({})
	return rules


## The multiplier of the creeps of a wave on `path`: tier/count_scale (§8а.4)
## times the path's (§8а.6); on tier 2 t2/density times too (§8с.6), tier 3 t3/density (§8яэ.1).
static func creep_scale(path: StringName, tier: int = 1) -> float:
	var scale := tuned(&"tier/count_scale")
	var def := Tiers.def(tier)
	if not def.base:
		scale *= def.knob("density")
	match path:
		Tiers.STAIRS:
			return scale * tuned(&"path/stairs_enemies")
		Tiers.VENT:
			return scale * tuned(&"path/vent_enemies")
	return scale


## The role of an elite (rules §8а.4): a creep, a shooter or a healer; a brute
## too in the second half; on tier 2 a fixer or a shock-worker too (§8т.5: never
## the fused).
static func elite_role(second_half: bool, rng: RandomNumberGenerator, tier: int = 1) -> StringName:
	var roles: Array[StringName] = [Roles.CREEP, Roles.SHOOTER, Roles.SUPPORT]
	if second_half:
		roles.append(Roles.BRUTE)
	if not Tiers.def(tier).base:
		roles.append_array([Roles.FIXER, Roles.SHOCK])
	return roles[rng.randi_range(0, roles.size() - 1)]


static func _wave(creeps: int, shooters: int, brutes: int, healers: int) -> Array:
	var wave: Array = []
	for i in brutes:
		wave.append({"role": Roles.BRUTE, "elite": false})
	for i in healers:
		wave.append({"role": Roles.SUPPORT, "elite": false})
	for i in shooters:
		wave.append({"role": Roles.SHOOTER, "elite": false})
	for i in creeps:
		wave.append({"role": Roles.CREEP, "elite": false})
	return wave
