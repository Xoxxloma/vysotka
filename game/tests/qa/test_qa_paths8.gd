## Acceptance, rules 8b.18-19 (task 8, D-044; 33613db, e054673 R-41, 665c2e8): the
## paths change the run up to the next fork, built first, the hints written from it.
## Stairs: skirmishes added till 3 fighting rooms, one at least. Vent: a skirmish out
## while a fighting room is left and no two elites meet; none to take out - a fight
## becomes a skirmish; neither - «Вентиляция: тесно, засады». Flats: a skirmish or a
## fight next to no elite becomes an elite («аугментация» while fewer than 2 elites
## stand before it in the plan, else «улучшение»); none - «Квартиры: опасности».
## Elites, the horde and the rests stay; only at forks - the first run as built; the
## room before a fork says no «дальше: …». Reward multipliers gone, the enemies' stay.
##
## The code (game-developer's slice 8.1, part C): TierPlan build, forks, plan_fork,
## hint_8b, apply_edit, rooms; the doors' get_label(). The expectations are the
## rules' own, worked out here from the plan's rooms. Until the code holds
## `func plan_fork`, PENDING.
extends "res://tests/qa/qa_base.gd"

const STAIRS := &"stairs"
const VENT := &"vent"
const FLATS := &"flats"
const PATHS: Array[StringName] = [STAIRS, VENT, FLATS]
const FIGHTING: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]
## Rules 8b.18-19, word for word.
const HINT_STAIRS := "Лестница: больше боёв — больше улучшений и лома"
const HINT_VENT := "Вентиляция: быстро, мало боёв, меньше наград"
const HINT_VENT_NOTHING := "Вентиляция: тесно, засады"
const HINT_FLATS_AUGMENT := "Квартиры: лишняя элитка — аугментация, но опасности"
const HINT_FLATS_UPGRADE := "Квартиры: лишняя элитка — улучшение, но опасности"
const HINT_FLATS_NOTHING := "Квартиры: опасности"
const SEEDS := 40
const QUIET := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 3.0,
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"player/max_hp": 1000.0,
}


static func types_of(rooms: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for room: Dictionary in rooms:
		out.append(room["type"])
	return out


## The run after the fork behind room `after` (from 1): indices (from 0) up to the
## room of the next fork, or up to the rest before the boss.
static func run_of(rooms: Array, after: int) -> Array[int]:
	var out: Array[int] = []
	for index in range(after, rooms.size()):
		var type: StringName = rooms[index]["type"]
		if type == &"rest_boss" or type == &"boss":
			break
		out.append(index)
		if rooms[index]["fork_after"]:
			break
	return out


static func count(types: Array[StringName], of: Array[StringName]) -> int:
	return types.filter(func(t: StringName) -> bool: return of.has(t)).size()


static func elite_next_to(types: Array[StringName], index: int, as_if_gone: bool) -> bool:
	var before := index > 0 and types[index - 1] == &"elite"
	var after := index + 1 < types.size() and types[index + 1] == &"elite"
	return (before and after) if as_if_gone else (before or after)


static func two_elites_meet(types: Array[StringName]) -> bool:
	for index in range(1, types.size()):
		if types[index] == &"elite" and types[index - 1] == &"elite":
			return true
	return false


static func without(types: Array[StringName], drop: Array[StringName]) -> Array[StringName]:
	return types.filter(func(t: StringName) -> bool: return not drop.has(t))


func _copy(plan: TierPlan) -> TierPlan:
	var copy := TierPlan.new()
	copy.rooms = plan.rooms.duplicate(true)
	return copy


## What rules 8b.18-19 make of the run after `after` for `path`, and the hint:
## {hint, check: Callable(before types, after types, run) -> String (empty when right)}.
func _expect(rooms: Array, after: int, path: StringName) -> Dictionary:
	var types := types_of(rooms)
	var run := run_of(rooms, after)
	var fighting := run.filter(func(i: int) -> bool: return FIGHTING.has(types[i]))
	match path:
		STAIRS:
			return {"hints": [HINT_STAIRS], "fighting": maxi(3, fighting.size() + 1)}
		VENT:
			var out := fighting.filter(func(i: int) -> bool: return types[i] == &"skirmish" and fighting.size() > 1 and not elite_next_to(types, i, true))
			if not out.is_empty():
				return {"hints": [HINT_VENT], "change": &"remove"}
			if fighting.any(func(i: int) -> bool: return types[i] == &"fight"):
				return {"hints": [HINT_VENT], "change": &"simplify"}
			return {"hints": [HINT_VENT_NOTHING], "change": &"none"}
		FLATS:
			var turn := fighting.filter(func(i: int) -> bool: return (types[i] == &"skirmish" or types[i] == &"fight") and not elite_next_to(types, i, false))
			if turn.is_empty():
				return {"hints": [HINT_FLATS_NOTHING], "change": &"none"}
			return {"hints": [HINT_FLATS_AUGMENT, HINT_FLATS_UPGRADE], "change": &"elite"}
	return {}


## The run after the edit is what the rules say: returns what is wrong, "" when right.
func _judge(path: StringName, before: Array, after_rooms: Array, at: int, hint: String) -> String:
	var expect := _expect(before, at, path)
	if not (expect["hints"] as Array).has(hint):
		return "the hint «%s», not %s" % [hint, expect["hints"]]
	var old := types_of(before)
	var new := types_of(after_rooms)
	var old_run: Array[StringName] = []
	for i in run_of(before, at):
		old_run.append(old[i])
	var new_run: Array[StringName] = []
	for i in run_of(after_rooms, at):
		new_run.append(new[i])
	if old.slice(0, at) != new.slice(0, at):
		return "the rooms before the fork changed"
	if two_elites_meet(new):
		return "two elites meet: %s" % [new]
	var keep: Array[StringName] = [&"skirmish", &"fight"]
	var keep_elite: Array[StringName] = [&"skirmish", &"fight", &"elite"]
	match path:
		STAIRS:
			if count(new_run, FIGHTING) != int(expect["fighting"]):
				return "stairs: %d fighting rooms, not %d (%s -> %s)" % [count(new_run, FIGHTING), expect["fighting"], old_run, new_run]
			if without(new_run, [&"skirmish"]) != without(old_run, [&"skirmish"]):
				return "stairs: more than skirmishes changed (%s -> %s)" % [old_run, new_run]
		VENT:
			match expect["change"]:
				&"remove":
					if count(new_run, [&"skirmish"]) != count(old_run, [&"skirmish"]) - 1 or without(new_run, [&"skirmish"]) != without(old_run, [&"skirmish"]):
						return "vent: not one skirmish out (%s -> %s)" % [old_run, new_run]
				&"simplify":
					if count(new_run, [&"fight"]) != count(old_run, [&"fight"]) - 1 or new_run.size() != old_run.size() or without(new_run, keep) != without(old_run, keep):
						return "vent: not one fight made a skirmish (%s -> %s)" % [old_run, new_run]
				&"none":
					if new_run != old_run:
						return "vent: nothing to do, yet %s -> %s" % [old_run, new_run]
		FLATS:
			if expect["change"] == &"none":
				if new_run != old_run:
					return "flats: nothing to do, yet %s -> %s" % [old_run, new_run]
			else:
				if count(new_run, [&"elite"]) != count(old_run, [&"elite"]) + 1 or new_run.size() != old_run.size() or without(new_run, keep_elite) != without(old_run, keep_elite):
					return "flats: not one room made an elite (%s -> %s)" % [old_run, new_run]
				var turned := -1
				for i in run_of(after_rooms, at):
					if new[i] == &"elite" and old[i] != &"elite":
						turned = i
				var elites_before := count(old.slice(0, turned), [&"elite"])
				var wanted := HINT_FLATS_AUGMENT if elites_before < 2 else HINT_FLATS_UPGRADE
				if hint != wanted:
					return "flats: %d elites before the new one - «%s», not «%s»" % [elites_before, wanted, hint]
	return ""


## 18-19 over 40 tiers: at each fork each path's edit is the rules' and its hint says it.
func test_each_path_changes_its_run_as_the_rules_say() -> bool:
	if not awaits_text("func plan_fork", "rules 8b.18-19: the paths"):
		return true
	TierPlan.register()
	var wrong: Array[String] = []
	var seen := {STAIRS: 0, VENT: 0, FLATS: 0, &"vent_nothing": 0, &"flats_nothing": 0, &"simplify": 0, &"upgrade": 0}
	for run_seed in SEEDS:
		var plan := TierPlan.build(9000 + run_seed)
		for at in plan.forks():
			var rng := RandomNumberGenerator.new()
			rng.seed = 77 * run_seed + at
			var edits: Dictionary = plan.plan_fork(at, PATHS, rng, 2)
			for path: StringName in PATHS:
				var copy := _copy(plan)
				copy.apply_edit(edits[path])
				var hint := TierPlan.hint_8b(edits[path])
				var problem := _judge(path, plan.rooms, copy.rooms, at, hint)
				if not problem.is_empty():
					wrong.append("seed %d, fork after %d: %s" % [9000 + run_seed, at, problem])
				seen[path] = int(seen[path]) + 1
				if hint == HINT_VENT_NOTHING:
					seen[&"vent_nothing"] = int(seen[&"vent_nothing"]) + 1
				if hint == HINT_FLATS_NOTHING:
					seen[&"flats_nothing"] = int(seen[&"flats_nothing"]) + 1
				if hint == HINT_FLATS_UPGRADE:
					seen[&"upgrade"] = int(seen[&"upgrade"]) + 1
				if path == VENT and _expect(plan.rooms, at, VENT).get("change") == &"simplify":
					seen[&"simplify"] = int(seen[&"simplify"]) + 1
	# A run of three fighting rooms (the builder rarely makes one): the stairs still add
	# one skirmish - «but one at least», four then.
	var plan := TierPlan.build(9050)
	var at: int = plan.forks()[0]
	var run := run_of(plan.rooms, at)
	while run.size() < 3:
		var extra: Dictionary = (plan.rooms[at] as Dictionary).duplicate()
		extra["fork_after"] = false
		plan.rooms.insert(at, extra)
		run = run_of(plan.rooms, at)
	for index in run:
		if plan.rooms[index]["type"] != &"elite" and plan.rooms[index]["type"] != &"horde":
			plan.rooms[index]["type"] = &"skirmish"
	if two_elites_meet(types_of(plan.rooms)):
		plan.rooms[run[0]]["type"] = &"skirmish"
	var three := run.filter(func(i: int) -> bool: return FIGHTING.has(plan.rooms[i]["type"])).size()
	check(three >= 3, "control: a run of %d fighting rooms" % three)
	var stairs_rng := RandomNumberGenerator.new()
	stairs_rng.seed = 9050
	var stairs: Dictionary = plan.plan_fork(at, [STAIRS], stairs_rng, 2)[STAIRS]
	var copy := _copy(plan)
	copy.apply_edit(stairs)
	var problem := _judge(STAIRS, plan.rooms, copy.rooms, at, TierPlan.hint_8b(stairs))
	check(problem.is_empty(), "§8b.18 the stairs over %d fighting rooms add one at least: %s" % [three, problem])
	check(wrong.is_empty(), "§8b.18-19 every fork of %d tiers, every path: %d wrong %s" % [SEEDS, wrong.size(), wrong.slice(0, 4)])
	check(int(seen[STAIRS]) >= SEEDS * 2, "control: %d forks seen" % seen[STAIRS])
	print("paths8: forks %d, vent nothing %d, vent simplify %d, flats nothing %d, flats upgrade %d" % [seen[STAIRS], seen[&"vent_nothing"], seen[&"simplify"], seen[&"flats_nothing"], seen[&"upgrade"]])
	return true


## 18-19, 665c2e8: a whole chain of choices - the first run as built, no two elites
## meet anywhere, the boss last after its rest, the elites, the horde and the rests
## of the builder all still there.
func test_a_chain_of_choices_keeps_the_tier_whole() -> bool:
	if not awaits_text("func plan_fork", "rules 8b.18-19: a chain of choices"):
		return true
	TierPlan.register()
	var wrong: Array[String] = []
	for run_seed in SEEDS:
		var plan := TierPlan.build(9100 + run_seed)
		var built := types_of(plan.rooms)
		var first_fork: int = plan.forks()[0] if not plan.forks().is_empty() else built.size()
		var rng := RandomNumberGenerator.new()
		rng.seed = 9100 + run_seed
		var k := 0
		while k < plan.forks().size():
			var at: int = plan.forks()[k]
			var edits: Dictionary = plan.plan_fork(at, PATHS, rng, 2)
			plan.apply_edit(edits[PATHS[rng.randi_range(0, PATHS.size() - 1)]])
			k += 1
		var final := types_of(plan.rooms)
		var label := "seed %d: %s" % [9100 + run_seed, final]
		if final.slice(0, first_fork) != built.slice(0, first_fork):
			wrong.append(label + " - the first run changed")
		if two_elites_meet(final):
			wrong.append(label + " - two elites meet")
		if final[final.size() - 1] != &"boss" or final[final.size() - 2] != &"rest_boss":
			wrong.append(label + " - not the rest and the boss last")
		for kind: StringName in [&"horde", &"rest", &"rest_boss", &"boss"]:
			if count(final, [kind]) != count(built, [kind]):
				wrong.append(label + " - the %s count changed" % kind)
		if count(final, [&"elite"]) < count(built, [&"elite"]):
			wrong.append(label + " - an elite of the builder gone")
	check(wrong.is_empty(), "§8b.18-19 %d chains of choices: %s" % [SEEDS, wrong.slice(0, 3)])
	return true


## 18-19 in the game: each fork's doors hint word for word what their paths do; the
## path taken changes the next run so; the room before a fork says no «дальше»;
## the stairs keep +30 % of creeps, the vent -30 %.
func test_the_fork_doors_tell_and_the_walk_follows() -> bool:
	if not awaits_text("func plan_fork", "rules 8b.18-19: the doors of the forks"):
		return true
	check_near(TierPlan.creep_scale(STAIRS), 1.3, "§8b.18 the stairs keep +30 % of creeps (path/stairs_enemies)")
	check_near(TierPlan.creep_scale(VENT), 0.7, "§8b.18 the vent keeps -30 % (path/vent_enemies)")
	await start_main(9201, QUIET)
	no_hit_stop()
	var names := (Door as Script).get_script_constant_map()
	var kind_of := {STAIRS: names.get("KIND_STAIRS", &""), VENT: names.get("KIND_VENT", &""), FLATS: names.get("KIND_FLATS", &"")}
	var order: Array[StringName] = [FLATS, VENT, STAIRS, FLATS]
	var forks := 0
	var built := types_of(director.run.tier.rooms)
	var first_fork: int = director.run.tier.forks()[0] if not director.run.tier.forks().is_empty() else built.size()
	for step in 16:
		await physics_frames(3)
		if director.call(&"room_type") == &"boss":
			break
		if director.state == RunDirector.State.FIGHT:
			await clear_room(120.0)
			await physics_frames(5)
		var labels := {}
		for path: StringName in PATHS:
			var door := door_of(kind_of[path]) if kind_of[path] != &"" else null
			if door != null:
				labels[path] = String(door.call(&"get_label"))
		if labels.size() >= 2:
			forks += 1
			var at: int = director.run.room
			check(not String(overlay.hud.call(&"get_room_text")).contains("дальше"), "§8b.19 (665c2e8) %s, before a fork: no «дальше»" % room_label())
			if forks == 1:
				check_eq(types_of(director.run.tier.rooms).slice(0, at), built.slice(0, mini(at, built.size())), "§8b.19 the first run as the builder made it")
			var before: Array = director.run.tier.rooms.duplicate(true)
			for path: StringName in labels:
				var expect := _expect(before, at, path)
				check((expect["hints"] as Array).has(labels[path]), "§8b.19 %s: the %s door says «%s» - the rules: %s" % [room_label(), path, labels[path], expect["hints"]])
			var take: StringName = order[(forks - 1) % order.size()]
			if not labels.has(take):
				take = labels.keys()[0]
			if not await walk_through(kind_of[take]):
				break
			var problem := _judge(take, before, director.run.tier.rooms, at, String(labels[take]))
			check(problem.is_empty(), "§8b.18-19 the %s taken after room %d: %s" % [take, at, problem])
			continue
		var kind := &""
		for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_REST"]:
			if names.has(key) and door_of(names[key]) != null:
				kind = names[key]
				break
		if kind == &"" or not await walk_through(kind):
			break
	check(forks >= 2, "control: the walk met %d forks" % forks)
	await finish()
	return true
