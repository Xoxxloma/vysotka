## Rules §8яв.2-2г with the critic's §8яв.3а (the author's task 24, D-075): tier
## 2's workers. Tier 1's tables with the roles swapped (a creep's slot 0.75
## shock-worker, the brute's the loader, the shooter's the welder, the healer's
## the inspector, the late specials shock-workers); no tier 1's enemy on tier 2
## but the vents'; one inspector a room; one new role a room, the welder first,
## the loader, the fixer and the fused from room 2, the inspector from room 3;
## an elite of a met role only; all six met before the Brigade in every run
## (500 seeds through the director's own planning with the rooms' layouts); the
## vents at tier 2's fork's door with t2/vent_offer drawn as the tier begins,
## its first stretch never the vents; the shock-worker's windup never shorter.
extends TestCase

const SOURCE := &"test_workforce24"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _roles(rows: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if not out.has(enemy["role"]):
				out.append(enemy["role"])
	return out


func _count(rows: Array, role: StringName) -> int:
	var count := 0
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if enemy["role"] == role:
				count += 1
	return count


func test_the_swap_no_tier_1_enemy_and_0_75_a_creep_slot() -> bool:
	var rows := TierPlan.waves_of(TierPlan.HORDE, true, true, TierPlan.STAIRS, LevelTable.SUPPORT, [LevelTable.JUMPER, LevelTable.KAMIKAZE], 2)
	# §8як.17: the healer comes by its share (role_shares) - one put in its place here.
	(rows[2] as Array).append({"role": LevelTable.SUPPORT, "elite": false})
	var creeps := (rows[0] as Array).filter(func(enemy: Dictionary) -> bool: return enemy["role"] == LevelTable.CREEP).size()
	Workforce.swap(rows)
	for role in _roles(rows):
		check(not Workforce.TIER1.has(role), "§8яв.2 no tier 1's role: %s" % role)
	check_eq(_count([rows[0]], Tiers.SHOCK), roundi(float(creeps) * 0.75), "§8яв.3а a creep slot 0.75 shock-worker (of %d)" % creeps)
	check(_count(rows, Tiers.LOADER) > 0 and _count(rows, Tiers.WELDER) > 0 and _count(rows, Tiers.INSPECTOR) > 0, "§8яв.2 the brute's, the shooter's, the healer's: %s" % [_roles(rows)])
	var elite_healer := [[{"role": LevelTable.SUPPORT, "elite": true}]]
	Workforce.swap(elite_healer)
	check_eq((elite_healer[0] as Array)[0]["role"], Tiers.SHOCK, "§8яв.2 the inspector never an elite")
	return true


func test_one_new_a_room_and_the_assigned_in_the_second_wave() -> bool:
	# Room 1: the welder assigned; the brute's slot (the loader) not met, not assigned: a shock-worker.
	var rows := TierPlan.waves_of(TierPlan.FIGHT, false, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2)
	Workforce.compose(rows, TierPlan.FIGHT, 1, {}, [Tiers.WELDER] as Array[StringName])
	check_eq(_count(rows, Tiers.LOADER), 0, "§8яв.2б the loader not before room 2, one new a room")
	check(_count([rows[1]], Tiers.WELDER) > 0, "§8яв.2б the welder from room 1's second wave")
	# An assigned role the table has no slot for: in the second wave, a shock-worker's place.
	var skirmish := TierPlan.waves_of(TierPlan.SKIRMISH, false, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2)
	var met := {Tiers.SHOCK: true, Tiers.WELDER: true}
	Workforce.compose(skirmish, TierPlan.SKIRMISH, 2, met, [Tiers.LOADER] as Array[StringName])
	check_eq(_count([skirmish[1]], Tiers.LOADER), 1, "§8яв.2в the assigned loader in the second wave whatever the table")
	# §8як.17: the inspector by the healer's share (no slot of its own in a fight's
	# second wave, t2/inspector_fights 0); one a wave (the lead; one a room before).
	var fight := TierPlan.waves_of(TierPlan.FIGHT, true, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2)
	var all_met := {Tiers.SHOCK: true, Tiers.WELDER: true, Tiers.LOADER: true, Tiers.FIXER: true, Tiers.FUSED: true, Tiers.INSPECTOR: true}
	(fight[1] as Array).append({"role": LevelTable.SUPPORT, "elite": false})
	(fight[2] as Array).append({"role": LevelTable.SUPPORT, "elite": false})
	(fight[2] as Array).append({"role": LevelTable.SUPPORT, "elite": false})
	Workforce.compose(fight, TierPlan.FIGHT, 3, all_met, [] as Array[StringName])
	check_eq(_count([fight[1]], Tiers.INSPECTOR), 1, "§8як.17 the healer's share an inspector")
	check_eq(_count([fight[2]], Tiers.INSPECTOR), 1, "§8як.17 one inspector a wave (two healers' places: one)")
	check_eq(_count(fight, Tiers.INSPECTOR), 2, "one a wave, not one a room")
	return true


func test_the_assignment_s_order_and_rooms() -> bool:
	# §8яв.2б's order (task 30.12: `t2/mix` 0; §8яв.2б.1's in test_workforce30).
	_knob(&"t2/mix", 0.0)
	check_eq(Workforce.assign({}, 1, 6, true), [Tiers.WELDER] as Array[StringName], "§8яв.2б room 1: the welder")
	check_eq(Workforce.assign({Tiers.WELDER: true}, 2, 6, true), [Tiers.LOADER] as Array[StringName], "then one a room: the loader")
	var squeezed := Workforce.assign({Tiers.WELDER: true}, 2, 2, true)
	check_eq(squeezed, [Tiers.LOADER, Tiers.FIXER] as Array[StringName], "§8яв.2в two rooms left for four: two now (the critic: spread evenly), the inspector waits for room 3")
	# The critic's vents-at-the-door run: rooms 1-3 before the fork, a machine in room 3 - 1, 2, 2.
	check_eq(Workforce.assign({}, 1, 3, false), [Tiers.WELDER] as Array[StringName], "room 1: the welder")
	check_eq(Workforce.assign({Tiers.WELDER: true}, 2, 2, false), [Tiers.LOADER, Tiers.FIXER] as Array[StringName], "room 2: the loader and the fixer, the fused waits for a machine")
	check_eq(Workforce.assign({Tiers.WELDER: true, Tiers.LOADER: true, Tiers.FIXER: true}, 3, 1, true), [Tiers.FUSED, Tiers.INSPECTOR] as Array[StringName], "room 3: the fused at its machine and the inspector")
	check(Workforce.assign({}, 2, 1, true).size() == 4, "the last room before room 3: all it may (not the inspector)")
	var last := Workforce.assign({Tiers.WELDER: true}, 4, 1, false)
	check(last.has(Tiers.FUSED) and last.size() == 4, "§8яв.2в the last room: all, the fused too (at a wall): %s" % [last])
	check(not Workforce.assign({Tiers.WELDER: true, Tiers.LOADER: true, Tiers.FIXER: true}, 3, 4, false).has(Tiers.FUSED), "no machine's spot and rooms left: the fused waits")
	return true


## The critic: the snitch's wave (a copy of the last) keeps one inspector a wave
## (§8як.17, the lead: one a wave; one a room before).
func test_a_copied_wave_keeps_one_inspector() -> bool:
	var rows := TierPlan.waves_of(TierPlan.SKIRMISH, false, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2)
	var met := {Tiers.SHOCK: true, Tiers.WELDER: true, Tiers.LOADER: true, Tiers.FIXER: true, Tiers.FUSED: true}
	Workforce.compose(rows, TierPlan.SKIRMISH, 3, met, [Tiers.INSPECTOR] as Array[StringName])
	check_eq(_count([rows[-1]], Tiers.INSPECTOR), 1, "control: the assigned inspector in the last of two waves")
	(rows[-1] as Array).append({"role": Tiers.INSPECTOR, "elite": false})
	rows.append((rows[-1] as Array).duplicate(true))
	Workforce.one_inspector(rows)
	for wave: Array in rows:
		check(_count([wave], Tiers.INSPECTOR) <= 1, "§8як.17 one a wave after the copy")
	return true


func test_an_elite_of_a_met_role_only() -> bool:
	var rng := RandomNumberGenerator.new()
	for i in 200:
		rng.seed = i
		check_eq(Workforce.elite_role(true, {}, rng), Tiers.SHOCK, "§8яв.3а nothing met: the shock-worker")
	var seen := {}
	var met := {Tiers.WELDER: true, Tiers.LOADER: true, Tiers.FIXER: true, Tiers.FUSED: true, Tiers.INSPECTOR: true}
	for i in 400:
		rng.seed = i
		seen[Workforce.elite_role(false, met, rng)] = true
	check(not seen.has(Tiers.LOADER), "the loader's elite in the second half only")
	check(not seen.has(Tiers.FUSED) and not seen.has(Tiers.INSPECTOR), "§8яв.2 never the fused or the inspector")
	return true


func test_rooms_left_by_the_worst_path() -> bool:
	var plan := TierPlan.build(11, 2)
	var forks := plan.forks()
	check(not forks.is_empty(), "control: tier 2's fork")
	if forks.is_empty():
		return true
	var all := Workforce.rooms_left(plan, 1, TierPlan.STAIRS, false)
	var with_vents := Workforce.rooms_left(plan, 1, TierPlan.STAIRS, true)
	var before := 0
	for number in range(1, forks[0] + 1):
		if TierPlan.FIGHTING.has(plan.type_of(number)):
			before += 1
	check_eq(with_vents, before, "§8яв.2в the vents at the door: only the rooms before the fork count")
	check(all > with_vents, "without them the rooms after it count too")
	check_eq(Workforce.rooms_left(plan, forks[0] + 1, TierPlan.VENT, false), 0, "§8яв.2г the vents' rooms none")
	return true


## One tier 2 run of `seed` through the director's own planning
## (_draw_tier_paths, _workshop_roles, _tier_waves) with the rooms' layouts
## (TierPlan.pick_room, RoomTemplates.make, Workshops.lay), its fork taken as
## the worst path (the vents when at the door, else the workshop or the store):
## {met, tier1, elites, inspectors, vented, first_vents, horde_event}.
func _run_tier_2(seed: int) -> Dictionary:
	var out := {"met": {}, "tier1": 0, "elites": 0, "inspectors": 0, "vented": false, "first_vents": false, "horde_event": false}
	var director := RunDirector.new()
	director.run = RunState.start(seed)
	director.run.level = 2
	director.run.tier = TierPlan.build(seed, 2)
	director.call(&"_draw_tier_paths", 2)
	out["first_vents"] = director.run.path == TierPlan.VENT
	var horde := false
	for slot: Dictionary in director.run.tier.rooms:
		horde = horde or slot["type"] == TierPlan.HORDE
	out["horde_event"] = not horde
	var met: Dictionary = out["met"]
	for room in range(1, director.run.tier.size() + 1):
		director.run.room = room
		var slot: Dictionary = director.run.tier.rooms[room - 1]
		var type: StringName = slot["type"]
		if type == TierPlan.BOSS:
			break
		if TierPlan.FIGHTING.has(type):
			var rng := director.run.rng(RunDirector.STREAM_TIER)
			var pick := TierPlan.pick_room(director.run.path, director.run.tier_used, rng, 2)
			director.run.tier_used[TierPlan.room_key(pick["template"], pick["mirrored"])] = true
			var layout := RoomTemplates.make(pick["template"], pick["mirrored"], director.run.assembly_picks, hash([seed, 2, room, &"assemblies"]))
			layout.path = director.run.path
			var ordinal: int = director.call(&"_fighting_ordinal")
			var laid := Workshops.lay(layout, ordinal, hash([seed, 2, room, &"machines"]), ordinal >= 3 and not director.run.pair_laid)
			if laid.get("pair", false):
				director.run.pair_laid = true
			var roles := {}
			if director.run.path != TierPlan.VENT:
				roles = director.call(&"_workshop_roles", type, layout, director.run.rng(RunDirector.STREAM_TIER + 9))
			var before := met.duplicate()
			var rows: Array = director.call(&"_tier_waves", type, bool(slot["second_half"]), rng, roles)
			if director.run.path != TierPlan.VENT:
				for wave: Array in rows:
					for enemy: Dictionary in wave:
						if Workforce.TIER1.has(enemy["role"]):
							out["tier1"] = int(out["tier1"]) + 1
						if enemy.get("elite", false) and enemy["role"] != Tiers.SHOCK and not before.has(enemy["role"]):
							out["elites"] = int(out["elites"]) + 1
				# §8як.17 (the lead): one inspector a wave (one a room before).
				for wave: Array in rows:
					if wave.filter(func(e: Dictionary) -> bool: return e["role"] == Tiers.INSPECTOR and not e.get("elite", false)).size() > 1:
						out["inspectors"] = int(out["inspectors"]) + 1
				for role in _roles(rows):
					if Workforce.ALL.has(role):
						met[role] = true
				if int(roles.get("fused", 0)) > 0:
					met[Tiers.FUSED] = true
		if slot["fork_after"]:
			var path: StringName = TierPlan.VENT if director.run.vent_offer else (TierPlan.STAIRS if seed % 2 == 0 else TierPlan.FLATS)
			out["vented"] = out["vented"] or path == TierPlan.VENT
			var edits := director.run.tier.plan_fork(room, [path] as Array[StringName], director.run.rng(RunDirector.STREAM_TIER + 6), 2)
			director.run.tier.apply_edit(edits[path])
			director.run.path = path
	director.free()
	return out


## The guarantee (§8яв.2в, the critic's 500 seeds): every run meets all six of
## tier 2 before the Brigade; no tier 1's role off the vents; an elite of a role
## met before; one inspector a wave (§8як.17); tier 2's first stretch never the vents.
func test_all_six_before_the_brigade_in_500_runs() -> bool:
	# The critic: the author plays with the residents' event on (TestCase has it 0).
	_knob(&"tier/event_rooms", 1.0)
	var horde_events := 0
	var missed := 0
	var totals := {"tier1": 0, "elites": 0, "inspectors": 0}
	var vented := 0
	var first_vents := 0
	for seed in range(1, 501):
		var run := _run_tier_2(seed)
		for key: String in totals:
			totals[key] = int(totals[key]) + int(run[key])
		vented += 1 if run["vented"] else 0
		horde_events += 1 if run["horde_event"] else 0
		first_vents += 1 if run["first_vents"] else 0
		missed += _missed(seed, run["met"])
	check_eq(missed, 0, "§8яв.2в all six before the Brigade in every one of 500 runs")
	check_eq(int(totals["tier1"]), 0, "§8яв.2 no tier 1's enemy off the vents")
	check_eq(int(totals["elites"]), 0, "§8яв.3а an elite of a met role only")
	check_eq(int(totals["inspectors"]), 0, "§8як.17 one inspector a wave")
	check_eq(first_vents, 0, "§8яв.2г tier 2's first stretch never the vents")
	check(vented > 50 and vented < 200, "§8яв.2г the vents at the door in about a quarter of the runs: %d of 500" % vented)
	check(horde_events > 15 and horde_events < 70, "the critic: the event in the horde's place in about 7.7 %% of the plans: %d of 500" % horde_events)
	return true


## The critic's own seeds: the event in the horde's place and the vents taken,
## 20 of each.
func test_all_six_with_the_event_on_the_horde_and_on_the_vents() -> bool:
	_knob(&"tier/event_rooms", 1.0)
	var horde_events := 0
	var vents := 0
	for seed in range(501, 20001):
		if horde_events >= 20 and vents >= 20:
			break
		var plan := TierPlan.build(seed, 2)
		var horde_gone := true
		for slot: Dictionary in plan.rooms:
			horde_gone = horde_gone and slot["type"] != TierPlan.HORDE
		if not horde_gone and vents >= 20:
			continue
		var run := _run_tier_2(seed)
		if horde_gone and horde_events < 20:
			horde_events += 1
		elif run["vented"] and vents < 20:
			vents += 1
		else:
			continue
		check_eq(_missed(seed, run["met"]), 0, "§8яв.2в seed %d: all six (the event on the horde %s, the vents %s)" % [seed, horde_gone, run["vented"]])
	check_eq(vents, 20, "control: 20 runs through the vents")
	check_eq(horde_events, 20, "control: 20 runs with the event in the horde's place")
	return true


func _missed(seed: int, met: Dictionary) -> int:
	var missed := 0
	for role in Workforce.ALL:
		if not met.has(role):
			missed += 1
			if failures.size() < 5:
				failures.append("§8яв.2в seed %d met %s, not %s" % [seed, met.keys(), role])
	return missed


## The lead: an assigned fused with no machine's spot and no wall's stays unmet
## and is assigned again in the next fighting room; the last one before the
## Brigade stands him on any free floor. A 4 x 4 room with no machine: every
## wall spot within 5 m of the hero's way in - «no spot» forced.
func test_a_fused_with_no_spot_carried_then_any_free_floor() -> bool:
	# §8яв.2б's fused from room 2 (task 30.12: `t2/mix` 0; §8яв.2б.1's in test_workforce30).
	_knob(&"t2/mix", 0.0)
	var director := RunDirector.new()
	director.run = RunState.start(77)
	director.run.level = 2
	var plan := TierPlan.new()
	plan.number = 2
	for ordinal in [1, 2, 3]:
		plan.rooms.append({"type": TierPlan.FIGHT, "second_half": false, "fork_after": false, "ordinal": ordinal})
	plan.rooms.append({"type": TierPlan.REST_BOSS, "second_half": true, "fork_after": false, "ordinal": 0})
	plan.rooms.append({"type": TierPlan.BOSS, "second_half": true, "fork_after": false, "ordinal": 0})
	director.run.tier = plan
	director.run.path = TierPlan.STAIRS
	director.run.vent_offer = false
	director.run.met_roles = {Tiers.SHOCK: true, Tiers.WELDER: true, Tiers.LOADER: true, Tiers.FIXER: true, Tiers.INSPECTOR: true}
	var tiny := RoomLayout.new()
	tiny.size = Vector2(4.0, 4.0)
	tiny.player_spawn = Vector2.ZERO
	director.run.room = 2
	var roles: Dictionary = director.call(&"_workshop_roles", TierPlan.FIGHT, tiny, director.run.rng(RunDirector.STREAM_TIER + 9))
	check((roles["assigned"] as Array).has(Tiers.FUSED), "control: the fused assigned in room 2 (two rooms left)")
	check_eq(int(roles["fused"]), 0, "no machine's spot, no wall's: he stands nowhere")
	director.call(&"_with_workshop_roles", TierPlan.waves_of(TierPlan.FIGHT, false, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2), roles)
	check(not director.run.met_roles.has(Tiers.FUSED), "the lead: so he stays unmet")
	director.run.room = 3
	roles = director.call(&"_workshop_roles", TierPlan.FIGHT, tiny, director.run.rng(RunDirector.STREAM_TIER + 9))
	check((roles["assigned"] as Array).has(Tiers.FUSED), "the lead: assigned again in the next room")
	check_eq(int(roles["fused"]), 1, "the last room before the Brigade: he stands")
	var spots: PackedVector2Array = roles["fused_spots"]
	check(spots.size() == 1 and tiny.is_free(spots[0], Workshops.FUSED_CLEAR), "on free floor: %s" % [spots])
	director.call(&"_with_workshop_roles", TierPlan.waves_of(TierPlan.FIGHT, false, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2), roles)
	check(director.run.met_roles.has(Tiers.FUSED), "met")
	director.free()
	return true


func test_tier_1_unchanged_its_first_path_any() -> bool:
	var seen := {}
	for seed in range(1, 200):
		var director := RunDirector.new()
		director.run = RunState.start(seed)
		director.run.level = 1
		director.run.tier = TierPlan.build(seed, 1)
		director.call(&"_draw_tier_paths", 1)
		seen[director.run.path] = true
		check(not director.run.vent_offer, "no draw on tier 1")
		director.free()
	check(seen.has(TierPlan.VENT), "§8яв.2г tier 1 as it was: its first path the vents too")
	# The roof (the lead, the critic's note): its own fight, never the vents' path.
	_knob(&"run/tiers", 2.0)
	_knob(&"run/roof", 1.0)
	check(Tiers.is_roof(3), "control: the roof level 3")
	for seed in range(1, 200):
		var director := RunDirector.new()
		director.run = RunState.start(seed)
		director.run.level = 3
		director.run.tier = TierPlan.build(seed, 3)
		director.call(&"_draw_tier_paths", 3)
		check(director.run.path != TierPlan.VENT, "the roof: the workshop or the store")
		director.free()
	return true


func test_the_shock_worker_s_windup_never_shorter() -> bool:
	var shock := (load("res://enemies/shock.tscn") as PackedScene).instantiate() as Shock
	add_node(shock)
	await physics_frames(1)
	shock.lived = 60.0
	check(shock.growth() > 0.5, "control: grown")
	check_near(shock.tune(&"creep/windup"), Tuning.f(&"creep/windup", Creep.TUNING[&"creep/windup"]), "§8яв.3а the windup as a creep's", 0.0001)
	check(shock.tune(&"creep/recovery") < Tuning.f(&"creep/recovery", Creep.TUNING[&"creep/recovery"]), "the recovery shorter: the tempo")
	return true
