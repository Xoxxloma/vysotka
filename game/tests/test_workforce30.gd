## Rules §8яв.2б.1 (task 30.12, question 42 - the lead's default; the author, 8
## Dec: «градация врагов странная — видел одного высокого и одного прилипшего,
## прошёл почти до конца»; his run: 75 % shock-workers, 3 inspectors, 1 fused).
## Tier 2's fighting rooms (not the vents'), §8яв.2б.1's mix:
## - one new role a room in its order - the welder (fighting room 1), the
##   inspector (2), the fixer (3), the loader (4), the fused in the first room
##   from 3 with a spot by its machines bringing no other; the last room before
##   the Brigade takes all still unmet (the guarantee, §8яв.2в);
## - a met role on in every fighting room after: the inspector one in each wave
##   from room 2, the welder and the loader each, the fixers t2/fixers_met, the
##   fused one where it has a spot (in the second half one a rail, up to two) -
##   under t2/red_max: the guarantee's, the presses, the fused, the fixers;
## - the shock-workers at most half of a room's enemies (the fused counted) from
##   fighting room 3 (t2/shock_share_from; the lead, 1c06cac: rooms 1-2 the
##   introduction), the room's count as it was; the second half's elite room's elite a welder or a
##   loader. 200 runs through the director's own planning hold it all.
extends TestCase

const SOURCE := &"test_workforce30"
const SEEDS := 200


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _count(rows: Array, role: StringName) -> int:
	var count := 0
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if enemy["role"] == role:
				count += 1
	return count


func _size(rows: Array) -> int:
	var count := 0
	for wave: Array in rows:
		count += wave.size()
	return count


func test_one_new_role_a_room_in_its_order() -> bool:
	var met := {}
	check_eq(Workforce.assign(met, 1, 6, true), [Tiers.WELDER] as Array[StringName], "room 1: the welder")
	met[Tiers.WELDER] = true
	check_eq(Workforce.assign(met, 2, 5, true), [Tiers.INSPECTOR] as Array[StringName], "room 2: the inspector")
	met[Tiers.INSPECTOR] = true
	check_eq(Workforce.assign(met, 3, 4, true), [Tiers.FIXER] as Array[StringName], "room 3: the fixer, a machine's spot or not (one new a room)")
	met[Tiers.FIXER] = true
	check_eq(Workforce.assign(met, 4, 3, true), [Tiers.LOADER] as Array[StringName], "room 4: the loader")
	met[Tiers.LOADER] = true
	check_eq(Workforce.assign(met, 5, 2, false), [Tiers.FUSED] as Array[StringName], "§8як.9 the first room from 3 with no other new role: the fused - a wall will do, he never waits")
	check_eq(Workforce.assign(met, 5, 2, true), [Tiers.FUSED] as Array[StringName], "the same with a machine's spot")
	check_eq(Workforce.assign(met, 6, 1, false), [Tiers.FUSED] as Array[StringName], "§8яв.2в the last room before the Brigade: he comes anyway")
	# The vents at the fork's door after room 2: the last room takes all, its number or not.
	var last := Workforce.assign({Tiers.WELDER: true}, 2, 1, false)
	for role: StringName in [Tiers.INSPECTOR, Tiers.FIXER, Tiers.LOADER, Tiers.FUSED]:
		check(last.has(role), "§8яв.2в the last room: %s too (%s)" % [role, last])
	return true


## A room's waves (Workforce.compose_mix): the table's 0.75 a creep's slot, then
## the rule - its count as it was.
func test_a_room_s_waves() -> bool:
	# Room 1 (the lead, 1c06cac: rooms 1-2 the introduction, t2/shock_share_from
	# 3): the welder assigned; no inspector yet; the table's shock-workers.
	var rows := TierPlan.waves_of(TierPlan.FIGHT, false, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2)
	var plain := Workforce.swap(rows.duplicate(true))
	var count := _size(plain)
	var table_shocks := _count(plain, Tiers.SHOCK)
	Workforce.compose_mix(rows, 1, {Tiers.SHOCK: true}, [Tiers.WELDER] as Array[StringName], 0, 0)
	check_eq(_size(rows), count, "the room's count as it was (%d)" % count)
	check(_count(rows, Tiers.SHOCK) * 2 > count and _count(rows, Tiers.SHOCK) >= table_shocks - 1, "room 1: the table's shock-workers (%d of %d, the table %d)" % [_count(rows, Tiers.SHOCK), count, table_shocks])
	check_eq(_count(rows, Tiers.INSPECTOR) + _count(rows, Tiers.LOADER) + _count(rows, Tiers.FIXER), 0, "nothing not met nor assigned")
	check_eq(_count(rows, Tiers.SHOCK) + _count(rows, Tiers.WELDER), count, "room 1: the shock-workers and the welders")
	# Room 3: the shock-workers at most half.
	rows = TierPlan.waves_of(TierPlan.FIGHT, false, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2)
	Workforce.compose_mix(rows, 3, {Tiers.SHOCK: true, Tiers.WELDER: true, Tiers.INSPECTOR: true}, [Tiers.FIXER] as Array[StringName], 1, 0)
	check_eq(_size(rows), count, "room 3: its count as it was")
	check(_count(rows, Tiers.SHOCK) * 2 <= count, "room 3: the shock-workers at most half: %d of %d" % [_count(rows, Tiers.SHOCK), count])
	# Room 2: the inspector assigned - one in each wave.
	rows = TierPlan.waves_of(TierPlan.FIGHT, false, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2)
	Workforce.compose_mix(rows, 2, {Tiers.SHOCK: true, Tiers.WELDER: true}, [Tiers.INSPECTOR] as Array[StringName], 0, 0)
	for index in rows.size():
		check_eq(_count([rows[index]], Tiers.INSPECTOR), 1, "room 2: one inspector in wave %d" % (index + 1))
	# Room 5, all met, a fixer and a fused: each of the met in it, the fixer in
	# the second wave, the fused standing in a shock-worker's place.
	var all := {Tiers.SHOCK: true, Tiers.WELDER: true, Tiers.INSPECTOR: true, Tiers.FIXER: true, Tiers.LOADER: true, Tiers.FUSED: true}
	rows = TierPlan.waves_of(TierPlan.FIGHT, true, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2)
	count = _size(Workforce.swap(rows.duplicate(true)))
	Workforce.compose_mix(rows, 5, all, [] as Array[StringName], 1, 1)
	check_eq(_size(rows) + 1, count, "the fused counted: the room's count as it was")
	check(_count(rows, Tiers.SHOCK) * 2 <= count, "the shock-workers at most half with the fused: %d of %d" % [_count(rows, Tiers.SHOCK), count])
	for role: StringName in [Tiers.WELDER, Tiers.LOADER, Tiers.INSPECTOR]:
		check(_count(rows, role) > 0, "a met %s on" % role)
	check_eq(_count([rows[1]], Tiers.FIXER), 1, "the fixer in the second wave")
	# The knob at 1: room 1 half too (its welders).
	_knob(&"t2/shock_share_from", 1.0)
	rows = TierPlan.waves_of(TierPlan.FIGHT, false, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2)
	Workforce.compose_mix(rows, 1, {Tiers.SHOCK: true}, [Tiers.WELDER] as Array[StringName], 0, 0)
	check(_count(rows, Tiers.SHOCK) * 2 <= _size(rows), "t2/shock_share_from 1: room 1 at most half")
	return true


## The red cap (t2/red_max 3): the guarantee's, the presses, the fused, the
## fixers - cut from the end; §8як.9: a met fused in every room (a machine's
## spot or a wall), two in the second half.
func test_the_red_cap_and_the_fused_in_every_room() -> bool:
	var director := RunDirector.new()
	director.run = RunState.start(30)
	director.run.level = 2
	director.run.tier = TierPlan.build(30, 2)
	director.run.path = TierPlan.STAIRS
	director.run.vent_offer = false
	director.run.met_roles = {Tiers.SHOCK: true, Tiers.WELDER: true, Tiers.INSPECTOR: true, Tiers.FIXER: true, Tiers.LOADER: true, Tiers.FUSED: true}
	var layout: RoomLayout = null
	var rails := 0
	for seed in 24:
		var tried := RoomTemplates.make(&"t2_lathe_hall", seed % 2 == 1, director.run.assembly_picks, seed)
		Workshops.lay(tried, 3, seed, false)
		var found := Workshops.fused_spots(tried, 2, RandomNumberGenerator.new()).size()
		if found > rails:
			layout = tried
			rails = found
	check(layout != null and rails >= 1, "control: a lathe hall with a machine's spot")
	if layout == null:
		director.free()
		return true
	layout.presses.clear()
	var roles: Dictionary = director.call(&"_mix_roles", TierPlan.FIGHT, layout, 5, 3, [] as Array[StringName], true, false)
	check_eq(int(roles["fused"]), 1, "a met fused: one")
	check_eq(int(roles["fixers"]), 1, "a met fixer: t2/fixers_met")
	roles = director.call(&"_mix_roles", TierPlan.FIGHT, layout, 5, 3, [] as Array[StringName], true, true)
	check_eq(int(roles["fused"]), 2, "§8як.9 the second half: two (t2/fused_late), %d of them at the machines" % mini(rails, 2))
	var spots: PackedVector2Array = roles["fused_spots"]
	check(spots.size() == 2 and spots[0].distance_to(spots[1]) >= Workshops.FUSED_APART, "apart: %s" % [spots])
	# A room with no machine's spot: at a wall.
	var bare := RoomTemplates.make(&"t2_shaft_room", false, director.run.assembly_picks, 3)
	roles = director.call(&"_mix_roles", TierPlan.FIGHT, bare, 5, 3, [] as Array[StringName], false, false)
	check_eq(int(roles["fused"]), 1, "§8як.9 no machine's spot: one at a wall")
	layout.presses.append(Rect2(0, 0, 1, 1))
	layout.presses.append(Rect2(2, 0, 1, 1))
	roles = director.call(&"_mix_roles", TierPlan.FIGHT, layout, 5, 3, [] as Array[StringName], true, false)
	check_eq([int(roles["fused"]), int(roles["fixers"])], [1, 0], "two presses: the fused before the fixer (3 red)")
	layout.presses.append(Rect2(4, 0, 1, 1))
	roles = director.call(&"_mix_roles", TierPlan.FIGHT, layout, 5, 3, [Tiers.FIXER] as Array[StringName], true, false)
	check_eq([int(roles["fused"]), int(roles["fixers"])], [0, 1], "three presses: the guarantee's fixer only, never cut")
	director.free()
	return true


func test_the_second_half_s_elite_room_a_welder_or_a_loader() -> bool:
	var rng := RandomNumberGenerator.new()
	var met := {Tiers.WELDER: true, Tiers.LOADER: true, Tiers.FIXER: true, Tiers.INSPECTOR: true}
	var seen := {}
	for i in 200:
		rng.seed = i
		seen[Workforce.elite_role(true, met, rng, true)] = true
	check_eq(seen.size(), 2, "both: %s" % [seen.keys()])
	check(seen.has(Tiers.WELDER) and seen.has(Tiers.LOADER), "a welder or a loader: %s" % [seen.keys()])
	return true


## 200 runs through the director's planning (as test_workforce24's, the fork
## taken as the workshop or the store): every fighting room by the rule.
func test_200_runs_by_the_rule() -> bool:
	_knob(&"tier/event_rooms", 1.0)
	var wrong: Array[String] = []
	var shares := {}
	var total := 0
	for seed in range(1, SEEDS + 1):
		for room in _run(seed):
			var roles: Dictionary = room["roles"]
			var tag := "seed %d room %d (%d, %s)" % [seed, room["room"], room["ordinal"], room["type"]]
			total += int(room["total"])
			for role: StringName in roles:
				shares[role] = int(shares.get(role, 0)) + int(roles[role])
			if int(room["ordinal"]) >= 3 and int(roles.get(Tiers.SHOCK, 0)) * 2 > int(room["total"]):
				wrong.append("%s: %d shock-workers of %d" % [tag, roles.get(Tiers.SHOCK, 0), room["total"]])
			if int(room["ordinal"]) >= 2:
				for count: int in room["inspectors"]:
					if count != 1:
						wrong.append("%s: %d inspectors in a wave" % [tag, count])
			var specials := roles.keys().filter(func(role: StringName) -> bool: return role != Tiers.SHOCK).size()
			var need := 3 if int(room["ordinal"]) >= 3 and room["type"] != TierPlan.SKIRMISH else (2 if int(room["ordinal"]) >= 2 else 0)
			if specials < need:
				wrong.append("%s: %d special roles, %d wanted: %s" % [tag, specials, need, roles])
			for role: StringName in room["met_before"]:
				if role in [Tiers.FUSED, Tiers.FIXER] or roles.has(role):
					continue
				wrong.append("%s: a met %s missing" % [tag, role])
			if int(roles.get(Tiers.FUSED, 0)) + int(roles.get(Tiers.FIXER, 0)) + int(room["presses"]) > 3 and not room["guarantee_red"]:
				wrong.append("%s: red sources %s + %d presses" % [tag, roles, room["presses"]])
			var met_fused: bool = (room["met_before"] as Dictionary).has(Tiers.FUSED)
			var want := (2 if room["second_half"] else 1) if met_fused else 0
			var red_left := 3 - int(room["presses"]) - (1 if room["guarantee_red"] else 0)
			if met_fused and int(roles.get(Tiers.FUSED, 0)) != mini(want, maxi(red_left, 0)):
				wrong.append("%s: %d fused, the rule %d (red left %d)" % [tag, roles.get(Tiers.FUSED, 0), want, red_left])
			if room["late_elite"] != &"" and not Workforce.LATE_ELITES.has(room["late_elite"]):
				wrong.append("%s: the second half's elite a %s" % [tag, room["late_elite"]])
	check(wrong.is_empty(), "§8яв.2б.1 on %d runs (%d): %s" % [SEEDS, wrong.size(), wrong.slice(0, 8)])
	var shock_share := float(shares.get(Tiers.SHOCK, 0)) / float(maxi(total, 1))
	check(shock_share < 0.65, "§8яв.2б.1 the shock-workers well under the 82 %% before (rooms 1-2 the table's): %.2f" % shock_share)
	print("NOTE §8яв.2б.1 shares on %d runs: %s of %d" % [SEEDS, shares, total])
	return true


## One tier 2 run of `seed` (the fork taken as the workshop or the store): its
## fighting rooms off the vents - {room, ordinal, type, roles (the fused in),
## total, inspectors a wave, presses, met_before, guarantee_red, late_elite}.
func _run(seed: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var director := RunDirector.new()
	director.run = RunState.start(seed)
	director.run.level = 2
	director.run.tier = TierPlan.build(seed, 2)
	director.call(&"_draw_tier_paths", 2)
	for room in range(1, director.run.tier.size() + 1):
		director.run.room = room
		var slot: Dictionary = director.run.tier.rooms[room - 1]
		var type: StringName = slot["type"]
		if type == TierPlan.BOSS:
			break
		if TierPlan.FIGHTING.has(type) and director.run.path != TierPlan.VENT:
			var rng := director.run.rng(RunDirector.STREAM_TIER)
			var ordinal: int = director.call(&"_fighting_ordinal")
			var pick := TierPlan.pick_room(director.run.path, director.run.tier_used, rng, 2, Workshops.machine_room(ordinal))
			director.run.tier_used[TierPlan.room_key(pick["template"], pick["mirrored"])] = true
			var layout := RoomTemplates.make(pick["template"], pick["mirrored"], director.run.assembly_picks, hash([seed, 2, room, &"assemblies"]))
			layout.path = director.run.path
			var laid := Workshops.lay(layout, ordinal, hash([seed, 2, room, &"machines"]), ordinal >= 3 and not director.run.pair_laid)
			if laid.get("pair", false):
				director.run.pair_laid = true
			var met_before: Dictionary = director.run.met_roles.duplicate()
			var roles: Dictionary = director.call(&"_workshop_roles", type, layout, director.run.rng(RunDirector.STREAM_TIER + 9), bool(slot["second_half"]))
			var rows: Array = director.call(&"_tier_waves", type, bool(slot["second_half"]), rng, roles)
			var counts := {}
			var inspectors: Array[int] = []
			var late_elite := &""
			for wave: Array in rows:
				inspectors.append(wave.filter(func(e: Dictionary) -> bool: return e["role"] == Tiers.INSPECTOR).size())
				for enemy: Dictionary in wave:
					counts[enemy["role"]] = int(counts.get(enemy["role"], 0)) + 1
					if enemy.get("elite", false) and bool(slot["second_half"]) and type == TierPlan.ELITE:
						late_elite = enemy["role"]
			var fused := int(roles.get("fused", 0))
			if fused > 0:
				counts[Tiers.FUSED] = fused
			var assigned: Array = roles.get("assigned", [])
			out.append({
				"room": room, "ordinal": ordinal, "type": type, "roles": counts, "total": _size(rows) + fused,
				"inspectors": inspectors, "presses": layout.presses.size(), "met_before": met_before,
				"guarantee_red": assigned.has(Tiers.FIXER) or assigned.has(Tiers.FUSED), "late_elite": late_elite,
				"second_half": bool(slot["second_half"]),
			})
		if slot["fork_after"]:
			var path: StringName = TierPlan.STAIRS if seed % 2 == 0 else TierPlan.FLATS
			var edits := director.run.tier.plan_fork(room, [path] as Array[StringName], director.run.rng(RunDirector.STREAM_TIER + 6), 2)
			director.run.tier.apply_edit(edits[path])
			director.run.path = path
	director.free()
	return out
