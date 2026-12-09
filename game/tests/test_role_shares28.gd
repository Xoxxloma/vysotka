## Rules §8як.17 (the author, 7 December, by his logs): the rare roles by their
## shares of the tier's fighting rooms (TierPlan.role_shares, knobs roles/*), in
## the creeps' places - the density as it was. Tier 1: the healer from fighting
## room 3 in every second, every one in the second half, 1-2 in each wave; the
## jumper from room 2 in every second, 1-2; the kamikaze in the second half in
## every third, 1. Tier 2's workshops: the inspector by the healer's share, one a
## wave at most (the lead); the fixer by the jumper's, the fused by the
## kamikaze's (one a room) - the guarantee's assigned ones besides. Through the
## director's own planning (_tier_waves, _workshop_roles) on SEEDS runs; the
## shares of rooms printed (the metrics).
extends TestCase

const SEEDS := 50


func _count(rows: Array, role: StringName, elites: bool = false) -> int:
	var n := 0
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if enemy["role"] == role and (elites or not enemy.get("elite", false)):
				n += 1
	return n


func _total(rows: Array) -> int:
	var n := 0
	for wave: Array in rows:
		n += wave.size()
	return n


## The fighting rooms of one run's tier `tier` (the workshop's or the store's
## path; on tier 2 the rooms' layouts and machines as the director lays them):
## [{ordinal, second, type, rows, roles}].
func _tier(seed: int, tier: int) -> Array:
	var out := []
	var director := RunDirector.new()
	director.run = RunState.start(seed)
	director.run.level = tier
	director.run.tier = TierPlan.build(seed, tier)
	director.call(&"_draw_tier_paths", tier)
	for room in range(1, director.run.tier.size() + 1):
		director.run.room = room
		var slot: Dictionary = director.run.tier.rooms[room - 1]
		var type: StringName = slot["type"]
		if type == TierPlan.BOSS:
			break
		if TierPlan.FIGHTING.has(type):
			var rng := director.run.rng(RunDirector.STREAM_TIER)
			var roles := {}
			var ordinal: int = director.call(&"_fighting_ordinal")
			if tier >= 2 and director.run.path != TierPlan.VENT:
				var pick := TierPlan.pick_room(director.run.path, director.run.tier_used, rng, 2)
				director.run.tier_used[TierPlan.room_key(pick["template"], pick["mirrored"])] = true
				var layout := RoomTemplates.make(pick["template"], pick["mirrored"], director.run.assembly_picks, hash([seed, 2, room, &"assemblies"]))
				layout.path = director.run.path
				var laid := Workshops.lay(layout, ordinal, hash([seed, 2, room, &"machines"]), ordinal >= 3 and not director.run.pair_laid)
				if laid.get("pair", false):
					director.run.pair_laid = true
				roles = director.call(&"_workshop_roles", type, layout, director.run.rng(RunDirector.STREAM_TIER + 9), bool(slot["second_half"]))
			var rows: Array = director.call(&"_tier_waves", type, bool(slot["second_half"]), rng, roles)
			out.append({"ordinal": ordinal, "second": bool(slot["second_half"]), "type": type, "rows": rows, "roles": roles, "vents": director.run.path == TierPlan.VENT})
		if slot["fork_after"]:
			var path: StringName = TierPlan.STAIRS if seed % 2 == 0 else TierPlan.FLATS
			var edits := director.run.tier.plan_fork(room, [path] as Array[StringName], director.run.rng(RunDirector.STREAM_TIER + 6), tier)
			director.run.tier.apply_edit(edits[path])
			director.run.path = path
	director.free()
	return out


func test_tier_1_s_shares_in_the_creeps_places() -> bool:
	var rooms := 0
	var with := {LevelTable.SUPPORT: 0, LevelTable.JUMPER: 0, LevelTable.KAMIKAZE: 0}
	var wrong: Array[String] = []
	var most := roundi(TierPlan.tuned(&"roles/healer_per_wave"))
	# Fighting room's number -> [rooms, with a healer, a jumper, a kamikaze, healers, jumpers].
	var by := {}
	for seed in range(1, SEEDS + 1):
		for room: Dictionary in _tier(seed, 1):
			rooms += 1
			var rows: Array = room["rows"]
			var ordinal: int = room["ordinal"]
			var second: bool = room["second"]
			var tag := "seed %d room %d (%s%s)" % [seed, ordinal, room["type"], ", 2nd half" if second else ""]
			var healers := _count(rows, LevelTable.SUPPORT)
			var row: Array = by.get(ordinal, [0, 0, 0, 0, 0, 0])
			row[0] += 1
			row[1] += 1 if healers > 0 else 0
			row[2] += 1 if _count(rows, LevelTable.JUMPER) > 0 else 0
			row[3] += 1 if _count(rows, LevelTable.KAMIKAZE) > 0 else 0
			row[4] += healers
			row[5] += _count(rows, LevelTable.JUMPER)
			by[ordinal] = row
			if TierPlan.healer_room(ordinal, second):
				with[LevelTable.SUPPORT] += 1
				var cap := roundi(TierPlan.tuned(&"roles/healer_room_max"))
				if healers < 1 and _count(rows, LevelTable.CREEP) > 0:
					wrong.append("%s: a healer's room without its healer" % tag)
				if cap > 0 and healers > cap:
					wrong.append("%s: %d healers over roles/healer_room_max %d" % [tag, healers, cap])
				for wave: Array in rows:
					var here := wave.filter(func(e: Dictionary) -> bool: return e["role"] == LevelTable.SUPPORT and not e.get("elite", false)).size()
					var creeps := wave.filter(func(e: Dictionary) -> bool: return e["role"] == LevelTable.CREEP).size()
					if here > most or (here == 0 and creeps > 0 and TierPlan.tuned(&"roles/healer_waves") >= 1.0):
						wrong.append("%s: a wave with %d healers" % [tag, here])
			elif healers > 0:
				wrong.append("%s: %d healers out of their share" % [tag, healers])
			var jumpers := _count(rows, LevelTable.JUMPER)
			if TierPlan.jumper_room(ordinal):
				with[LevelTable.JUMPER] += 1
				if jumpers < 1 or jumpers > roundi(TierPlan.tuned(&"roles/jumper_max")):
					wrong.append("%s: %d jumpers" % [tag, jumpers])
			elif jumpers > 0:
				wrong.append("%s: %d jumpers out of their share" % [tag, jumpers])
			var kamikazes := _count(rows, LevelTable.KAMIKAZE)
			if TierPlan.kamikaze_room(ordinal, second):
				with[LevelTable.KAMIKAZE] += 1
				if kamikazes != roundi(TierPlan.tuned(&"roles/kamikaze_count")):
					wrong.append("%s: %d kamikazes" % [tag, kamikazes])
			elif kamikazes > 0:
				wrong.append("%s: %d kamikazes out of their share" % [tag, kamikazes])
	check(wrong.is_empty(), "§8як.17 tier 1's shares: %s" % [wrong.slice(0, 6)])
	var ordinals := by.keys()
	ordinals.sort()
	for ordinal: int in ordinals:
		var row: Array = by[ordinal]
		print("ROLE SHARES tier 1 room %d: %d rooms - healer in %.0f %% (%.1f a room), jumper %.0f %% (%.1f), kamikaze %.0f %%" % [ordinal, row[0], 100.0 * row[1] / row[0], float(row[4]) / row[0], 100.0 * row[2] / row[0], float(row[5]) / row[0], 100.0 * row[3] / row[0]])
	print("ROLE SHARES tier 1, %d runs, %d fighting rooms: healer %.0f %%, jumper %.0f %%, kamikaze %.0f %%" % [SEEDS, rooms, 100.0 * with[LevelTable.SUPPORT] / rooms, 100.0 * with[LevelTable.JUMPER] / rooms, 100.0 * with[LevelTable.KAMIKAZE] / rooms])
	check(with[LevelTable.SUPPORT] > rooms / 4 and with[LevelTable.JUMPER] > rooms / 4 and with[LevelTable.KAMIKAZE] > 0, "the rare roles met now: %s of %d" % [with, rooms])
	return true


func test_the_density_as_it_was() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for type: StringName in [TierPlan.SKIRMISH, TierPlan.FIGHT, TierPlan.HORDE, TierPlan.ELITE]:
		for ordinal in range(1, 10):
			for second: bool in [false, true]:
				var rows := TierPlan.waves_of(type, second, true, TierPlan.STAIRS, LevelTable.CREEP, [], 1)
				var before := _total(rows)
				var creeps := _count(rows, LevelTable.CREEP)
				TierPlan.role_shares(rows, ordinal, second, rng)
				check_eq(_total(rows), before, "§8як.17 %s room %d: the density as it was" % [type, ordinal])
				check(_count(rows, LevelTable.CREEP) <= creeps, "in the creeps' places")
	var horde := TierPlan.waves_of(TierPlan.HORDE, true, true, TierPlan.STAIRS, LevelTable.CREEP, [], 1)
	check_eq(_count(horde, LevelTable.SUPPORT), 0, "§8як.17 the horde's table without its healer (it comes by its share)")
	return true


## Task 30.12: tier 2's shares are §8яв.2б's mix (`t2/mix` 0); §8яв.2б.1's own
## (the inspector one in each wave, met roles on) is test_workforce30's.
func pinned() -> Dictionary:
	# Task 32 (T1): the late specials (R-52) on by default now - over the shares,
	# not in the creeps' places these count.
	return {&"t2/mix": 0.0, &"tier/late_specials": 0.0}


func test_tier_2_s_shares_and_one_inspector_a_wave() -> bool:
	var rooms := 0
	var inspector_rooms := 0
	var fixer_rooms := 0
	var fused_rooms := 0
	var wrong: Array[String] = []
	for seed in range(1, SEEDS + 1):
		for room: Dictionary in _tier(seed, 2):
			if room["vents"]:
				continue
			rooms += 1
			var rows: Array = room["rows"]
			var roles: Dictionary = room["roles"]
			var ordinal: int = room["ordinal"]
			var second: bool = room["second"]
			var tag := "seed %d room %d" % [seed, ordinal]
			for wave: Array in rows:
				var here := wave.filter(func(e: Dictionary) -> bool: return e["role"] == Tiers.INSPECTOR and not e.get("elite", false)).size()
				if here > 1:
					wrong.append("%s: %d inspectors in a wave" % [tag, here])
			if _count(rows, Tiers.INSPECTOR) > 0:
				inspector_rooms += 1
			var assigned: Array = roles.get("assigned", [])
			var fixers := int(roles.get("fixers", 0))
			if fixers > 0:
				fixer_rooms += 1
				if not TierPlan.jumper_room(ordinal) and not assigned.has(Tiers.FIXER):
					wrong.append("%s: %d fixers out of the jumper's share" % [tag, fixers])
			var fused := int(roles.get("fused", 0))
			if fused > 0:
				fused_rooms += 1
				if fused > 1:
					wrong.append("%s: %d fused" % [tag, fused])
				if not TierPlan.kamikaze_room(ordinal, second) and not assigned.has(Tiers.FUSED):
					wrong.append("%s: a fused out of the kamikaze's share" % tag)
	check(wrong.is_empty(), "§8як.17 tier 2's shares: %s" % [wrong.slice(0, 6)])
	print("ROLE SHARES tier 2, %d runs, %d workshop rooms: inspector %.0f %%, fixer %.0f %%, fused %.0f %%" % [SEEDS, rooms, 100.0 * inspector_rooms / maxi(rooms, 1), 100.0 * fixer_rooms / maxi(rooms, 1), 100.0 * fused_rooms / maxi(rooms, 1)])
	return true


## The lead's variants of the healer's count (till the author's word): (b) the
## default - about a third of a healer's room's waves have them, ~1.5-2 a room; (a) healer_waves 1
## - every wave; (c) healer_room_max 2 - at most two a room. A healer's room has
## one at least in each.
func test_the_healer_s_variants() -> bool:
	var waves := [0, 0]
	var per_room: Array[int] = []
	for seed in range(1, SEEDS + 1):
		for room: Dictionary in _tier(seed, 1):
			if not TierPlan.healer_room(room["ordinal"], room["second"]):
				continue
			var rows: Array = room["rows"]
			per_room.append(_count(rows, LevelTable.SUPPORT))
			for wave: Array in rows:
				waves[0] += 1
				waves[1] += 1 if wave.any(func(e: Dictionary) -> bool: return e["role"] == LevelTable.SUPPORT and not e.get("elite", false)) else 0
	var mean := 0.0
	for n in per_room:
		mean += n
	mean /= maxf(per_room.size(), 1.0)
	var share := float(waves[1]) / maxf(waves[0], 1.0)
	print("ROLE SHARES (b): healers in %.0f %% of a healer's room's waves, %.2f a room (%d rooms)" % [100.0 * share, mean, per_room.size()])
	check(share > 0.25 and share < 0.6, "(b) about a third of its waves: %.2f" % share)
	check(mean >= 1.4 and mean <= 2.2, "(b) ~1.5-2 a room: %.2f" % mean)
	check(per_room.min() >= 1, "(b) one at least a room")
	Tuning.add_modifier(&"test_role_shares28", &"roles/healer_room_max", Tuning.Op.SET, 2.0)
	var over := 0
	for seed in range(1, 21):
		for room: Dictionary in _tier(seed, 1):
			if TierPlan.healer_room(room["ordinal"], room["second"]):
				var n := _count(room["rows"], LevelTable.SUPPORT)
				over += 1 if n > 2 or n < 1 else 0
	Tuning.remove_modifiers(&"test_role_shares28")
	check_eq(over, 0, "(c) one or two a room")
	Tuning.add_modifier(&"test_role_shares28", &"roles/healer_waves", Tuning.Op.SET, 1.0)
	var empty := 0
	for seed in range(1, 21):
		for room: Dictionary in _tier(seed, 1):
			if TierPlan.healer_room(room["ordinal"], room["second"]):
				for wave: Array in room["rows"]:
					var creeps := wave.any(func(e: Dictionary) -> bool: return e["role"] == LevelTable.CREEP)
					if creeps and not wave.any(func(e: Dictionary) -> bool: return e["role"] == LevelTable.SUPPORT and not e.get("elite", false)):
						empty += 1
	Tuning.remove_modifiers(&"test_role_shares28")
	check_eq(empty, 0, "(a) every wave its healer")
	return true
