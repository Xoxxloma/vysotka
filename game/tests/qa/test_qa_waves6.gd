## Acceptance, rules 8a.4 «Состав волн по типу, ярус 1» (D-043) with R-35 (ccfd70f)
## and R-36 (f6c06a3). Skirmish: 7c (in the second half 6c + S). Fight: 6c | 5c + 2S,
## in the second half 5c + B. Horde: 8c | 7c + 2S | 8c + B + H. Elite: E + 4c | 3c + S.
## The brute in a plain wave not before the second elite or the second fight. A
## path scales the creeps of a wave only (stairs x1.3, vents x0.7), to the nearest
## whole, half up, at least 1 (R-35); a borrowed room keeps the chosen path's
## numbers, only the place is borrowed (R-36).
##
## The code (game-developer): TierPlan.waves_of(type, second_half, brute_ok, path,
## elite_role) - waves of {role, elite}; RunDirector.room_info(), run.path. Read
## by name at run time; until the code holds `run/structure`, PENDING.
extends "res://tests/qa/qa_base.gd"

const C := &"creep"
const S := &"shooter"
const B := &"brute"
const H := &"support"
## Task 14 (§8ж.1-3, D-050; R-78): the author's table replaces 8a.4's, one for the whole
## tier - skirmish 8c | 6c + S; fight 8c | 6c + 2S | 6c + B; horde 10c | 8c + 2S |
## 8c + B + H | 10c + B; elite E + 6c | 5c + S, its third wave 6c + B in the second
## half only. The brute from the first fight (the «second elite or fight» rule gone);
## the healer only in the horde (R-78). The kamikaze and the jumper of the second half
## and the phantoms come over the table (not counted here). The paths scale the creeps
## (R-35). [type, second_half] -> the waves.
const TABLE_14: Array[Array] = [
	[&"skirmish", false, [{C: 8}, {C: 6, S: 1}]],
	[&"skirmish", true, [{C: 8}, {C: 6, S: 1}]],
	[&"fight", false, [{C: 8}, {C: 6, S: 2}, {C: 6, B: 1}]],
	[&"fight", true, [{C: 8}, {C: 6, S: 2}, {C: 6, B: 1}]],
	[&"horde", true, [{C: 10}, {C: 8, S: 2}, {C: 8, B: 1, H: 1}, {C: 10, B: 1}]],
	[&"elite", false, [{C: 6}, {C: 5, S: 1}]],
	[&"elite", true, [{C: 6}, {C: 5, S: 1}, {C: 6, B: 1}]],
]
## Rules 8yam.12b (57042578, game-developer's e05ac393): in tier 1's waves roles/brute_share 2 times the table's
## brutes, each more in a creep's place (the wave's count the same) - the table read through _with_share().
## The roles of the table (the ones over it - kamikaze, jumper - not counted).
const TABLE_ROLES: Array[StringName] = [C, S, B, H]
const SHARE_ROLES: Array[StringName] = [H, &"jumper", &"kamikaze"]


## TABLE_14 as the code holds it: with the shares the horde's third wave 9c + B.
func _table_14() -> Array[Array]:
	var out: Array[Array] = []
	for row in TABLE_14:
		var waves: Array = []
		for wave: Dictionary in row[2]:
			var copy := wave.duplicate()
			if copy.has(H):
				copy[C] = int(copy.get(C, 0)) + int(copy[H])
				copy.erase(H)
			waves.append(copy)
		out.append([row[0], row[1], waves])
	return out


## Whether TierPlan.waves_of is task 14's: its brute_ok no longer read, named
## `_brute_ok` (game-developer2).
static func _waves_14(tier: Script) -> bool:
	for method: Dictionary in tier.get_script_method_list():
		if method["name"] == "waves_of":
			return not (method["args"] as Array).any(func(arg: Dictionary) -> bool: return String(arg["name"]) == "brute_ok")
	return false


## 8yam.12b: the game's roles/brute_share; 1 (the table as it was) before the game has it.
static func _brute_share() -> float:
	var share := game_knob(&"roles/brute_share")
	return 1.0 if is_nan(share) else share


## A wave of the table on tier 1 with its brutes by `share` (8yam.12b): round(brutes x share), the creeps as
## many fewer.
static func _with_share(want: Dictionary, share: float) -> Dictionary:
	var brutes := int(want.get(B, 0))
	if brutes <= 0:
		return want
	var out := want.duplicate()
	out[B] = roundi(float(brutes) * share)
	out[C] = int(out.get(C, 0)) - (int(out[B]) - brutes)
	return out


## The waves of `type` by the code (its brute_ok given as true, read or not).
static func _waves_of(tier: Script, type: StringName, second_half: bool, path: StringName) -> Array:
	return tier.call(&"waves_of", type, second_half, true, path, C)


## [type, second_half, brute_ok] -> the waves the rules give, without a path.
const TABLE: Array[Array] = [
	[&"skirmish", false, false, [{C: 7}]],
	[&"skirmish", true, true, [{C: 6, S: 1}]],
	[&"fight", false, false, [{C: 6}, {C: 5, S: 2}]],
	[&"fight", true, true, [{C: 6}, {C: 5, B: 1}]],
	[&"horde", true, true, [{C: 8}, {C: 7, S: 2}, {C: 8, B: 1, H: 1}]],
	[&"elite", false, false, [{C: 4}, {C: 3, S: 1}]],
]


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


## R-35: the creeps of a wave on a path of `scale`: half up, at least 1.
static func scaled(creeps: int, scale: float) -> int:
	return maxi(floori(float(creeps) * scale + 0.5), 1) if creeps > 0 else 0


static func roles_of(wave: Array) -> Dictionary:
	var out: Dictionary = {}
	for enemy: Dictionary in wave:
		if enemy.get("elite", false):
			continue
		var role: StringName = enemy.get("role", &"")
		out[role] = int(out.get(role, 0)) + 1
	return out


func test_the_waves_by_type_and_the_paths_numbers() -> bool:
	var tier := global_script(&"TierPlan")
	var names := tier.get_script_constant_map()
	var paths: Dictionary = {names.get("FLATS", &"flats"): 1.0, names.get("STAIRS", &"stairs"): 1.3, names.get("VENT", &"vent"): 0.7}
	if _waves_14(tier):
		# The game's share once it has built a wave (its knob read then).
		_waves_of(tier, &"fight", false, paths.keys()[0])
		var share := _brute_share()
		for row in _table_14():
			for path: StringName in paths:
				var waves: Array = _waves_of(tier, row[0], row[1], path)
				var wanted: Array = row[2]
				var label := "%s%s on the %s path" % [row[0], " (second half)" if row[1] else " (first half)", path]
				check_eq(waves.size(), wanted.size(), "§8ж.1 a %s has %d waves" % [label, wanted.size()])
				for i in mini(waves.size(), wanted.size()):
					var want: Dictionary = (wanted[i] as Dictionary).duplicate()
					want[C] = scaled(int(want.get(C, 0)), paths[path])
					want = _with_share(want, share)
					var got := roles_of(waves[i])
					for role: StringName in got.keys():
						if not TABLE_ROLES.has(role):
							got.erase(role)
					check_eq(got, want, "§8ж.1/R-35/§8ям.12б %s, wave %d (brutes x%.0f)" % [label, i + 1, share])
				if row[0] == &"elite":
					var elites: Array = (waves[0] as Array).filter(func(e: Dictionary) -> bool: return e.get("elite", false))
					check_eq(elites.size(), 1, "§8ж.1 an elite's first wave holds one elite, not scaled by the path (%s)" % path)
		return true
	for row in TABLE:
		for path: StringName in paths:
			var waves: Array = tier.call(&"waves_of", row[0], row[1], row[2], path, C)
			var wanted: Array = row[3]
			check_eq(waves.size(), wanted.size(), "§8a.4 a %s has %d waves" % [row[0], wanted.size()])
			for i in mini(waves.size(), wanted.size()):
				var want: Dictionary = (wanted[i] as Dictionary).duplicate()
				want[C] = scaled(int(want.get(C, 0)), paths[path])
				check_eq(roles_of(waves[i]), want, "§8a.4/R-35 %s%s on the %s path, wave %d" % [row[0], " (second half)" if row[1] else "", path, i + 1])
			if row[0] == &"elite":
				var elites: Array = (waves[0] as Array).filter(func(e: Dictionary) -> bool: return e.get("elite", false))
				check_eq(elites.size(), 1, "§8a.4 an elite's first wave holds one elite, not scaled by the path (%s)" % path)
	return true


## R-36: room by room through a tier, the creeps that come are the chosen path's,
## a borrowed room too. Tiers are walked seed after seed till one meets a room
## borrowed from another path's pool.
func test_a_room_s_creeps_follow_the_chosen_path_a_borrowed_one_too() -> bool:
	var borrowed_seen := 0
	for run_seed in range(6510, 6522):
		borrowed_seen += await _walk(run_seed)
		if borrowed_seen > 0:
			break
	check(borrowed_seen >= 1, "control: a walk met a borrowed room (R-36)")
	return true


## A run of `run_seed` with no harm. R-36: its stairs' places spent from the start (the pools grew past what
## a walk spends) - a room of the stairs borrows its place from the flats; the doors take the stairs first
## (next_door).
func _start_spent(run_seed: int, tier: Script) -> void:
	await start_main(run_seed, {
		&"player/max_hp": 1000.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
		&"shooter/rivet_damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
	})
	no_hit_stop()
	for template: StringName in tier.call(&"pool", &"stairs"):
		for mirrored: bool in [false, true]:
			director.run.tier_used[tier.call(&"room_key", template, mirrored)] = true


## One tier walked; every fighting room's creeps against the chosen path's waves.
## How many rooms were borrowed.
func _walk(run_seed: int) -> int:
	var tier := global_script(&"TierPlan")
	# The path's creeps by its table and the shares; a fight or a horde past the middle has R-52's 1-2 specials
	# on top (§8в.15).
	await _start_spent(run_seed, tier)
	var known: Dictionary = {}
	var creeps := [0]
	var shares := [0]
	var brutes := [0]
	var elite_brutes := [0]
	var watch := func() -> void:
		if not is_instance_valid(waves):
			return
		for enemy in waves.get_enemies():
			if not is_instance_valid(enemy) or known.has(enemy.get_instance_id()):
				continue
			known[enemy.get_instance_id()] = true
			if enemy.get(&"role") == C and not enemy.get(&"is_elite"):
				creeps[0] += 1
			# §8як.17: a share's role in a creep's place (not an elite, not a phantom).
			if SHARE_ROLES.has(StringName(enemy.get(&"role"))) and not enemy.get(&"is_elite") and not Phantom.is_phantom(enemy):
				shares[0] += 1
			if enemy.get(&"role") == B:
				if enemy.get(&"is_elite"):
					elite_brutes[0] += 1
				else:
					brutes[0] += 1
	tree.physics_frame.connect(watch)
	var borrowed_seen := 0
	var fights_seen := 0
	for room in 11:
		creeps[0] = 0
		shares[0] = 0
		brutes[0] = 0
		elite_brutes[0] = 0
		await physics_frames(3)
		var info: Dictionary = director.call(&"room_info")
		var type: StringName = info.get("type", &"")
		if director.state == RunDirector.State.FIGHT:
			await clear_room(90.0)
		await physics_frames(3)
		if [&"skirmish", &"fight", &"horde", &"elite"].has(type):
			var chosen: StringName = director.get(&"run").get(&"path")
			var wanted := 0
			for wave: Array in _waves_of(tier, type, info.get("second_half", false), chosen):
				wanted += int(roles_of(wave).get(C, 0))
			if _waves_14(tier):
				var second := bool(info.get("second_half", false))
				# §8ж.3: the brute from the first fight - a fight's third wave, the
				# horde's, the elite room's third in the second half.
				# §8ям.12б: tier 1's brutes x roles/brute_share.
				var want_brutes := 0
				for row in _table_14():
					if row[0] == type and row[1] == second:
						for wave: Dictionary in row[2]:
							want_brutes += int(_with_share(wave, _brute_share()).get(B, 0))
				check_eq(brutes[0], want_brutes, "§8ж.1/8ж.3/§8ям.12б seed %d, %s, a %s%s: its brutes" % [run_seed, room_label(), type, " (second half)" if second else ""])
				if type == &"fight":
					fights_seen += 1
					if fights_seen == 1:
						check(brutes[0] >= 1, "§8ж.3 seed %d: a brute in the run's first fight (%s)" % [run_seed, room_label()])
				if not second:
					check_eq(elite_brutes[0], 0, "§8ж.3 seed %d, %s: no elite brute in the first half" % [run_seed, room_label()])
			# Borrowed: its template is not of the chosen path's pool.
			var borrowed := not (tier.call(&"pool", chosen) as Array).has(info.get("template", &""))
			if borrowed:
				borrowed_seen += 1
			# §8як.17: the shares take creeps' places - the creeps and the shares' roles together the table's.
			var got: int = creeps[0] + shares[0]
			_check_creeps(got, wanted, type, info, "seed %d, %s, a %s on the %s path%s" % [run_seed, room_label(), type, chosen, " (%s, borrowed)" % info.get("template") if borrowed else ""])
		var kind := next_door()
		if kind == &"" or not await walk_through(kind):
			break
	tree.physics_frame.disconnect(watch)
	await finish()
	return borrowed_seen


## A room's creeps and shares' roles against its table's creeps (§8a.4/R-36, §8як.17); a fight or a
## horde past the middle has R-52's 1-2 jumpers or kamikazes on top (§8в.15).
func _check_creeps(got: int, wanted: int, type: StringName, info: Dictionary, what: String) -> void:
	var second: bool = info.get("second_half", false)
	if second and (type == &"fight" or type == &"horde"):
		check(got >= wanted + 1 and got <= wanted + 2, "§8a.4/R-36 (+ §8як.17's shares, R-52's 1-2 on top) %s: its creeps %d, the table's %d" % [what, got, wanted])
	else:
		check_eq(got, wanted, "§8a.4/R-36 (+ §8як.17's shares) %s: its creeps" % what)
