## Acceptance, rules 8yam.12a-b (the author, 9 Dec; 57042578):
##   12a «Тяжёлое решение» (heavy, from tier 1, decree/force 7): every enemy of the room a heavy of its tier -
##     brutes on tier 1, loaders on tier 2; their number by weight: one heavy for decree/heavy_weight 3 ordinary
##     enemies of the wave, no fewer than 2 a wave; the armour by the brutes' rule (12b);
##   12b the brutes: in tier 1's waves twice as often (roles/brute_share 2, a factor of their share; the creeps
##     give up their places, the density the same); front armour only on brute/armored_share 0.3 of the brutes
##     and the loaders (the rest none, hit from the front too); the elites as they were.
## By game-developer2 (the heavy waves: max(2, round(N / 3)) a wave, as many of them elite as the wave had
## elites, elite heavies, the informer's double heavies too) and game-developer (31.17b: the armour's lot by the
## wave director's room-seeded draw at an enemy's spawn, the elites armoured; one placed by hand armoured as
## before). Each part PENDING till the game has its knob (decree/heavy_weight, roles/brute_share,
## brute/armored_share). 12b's brutes by the waves the game builds (the rooms walked: test_qa_waves6). 12a's
## room walks as test_qa_decree_crowding31's: the tier's first fighting room on a seed off the vents, every enemy
## down once its wave is all out (none pending), each seen once with its wave.
extends "res://tests/qa/qa_base.gd"

const WEIGHT := 3.0
const LEAST := 2
const ARMORED := 0.3
## 3.3 sigma of 160 draws at 0.3: +-0.12 (test_qa_guards10's elites the same way).
const DRAWS := 160
const SLACK := 0.12
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"t2/enemy_dmg": 0.0, &"shooter/rivet_damage": 0.0,
	&"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"psychosis/bonus_max": 0.0, &"run/structure": 1.0,
}
## The drum's loop (the armour's only there, 8c.13) and nobody hurting him - test_qa_guards10's.
const LOOP := {
	&"drum/preset": 7.0, &"grab/enabled": 0.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0,
	&"brute/hp": 5000.0, &"brute/damage": 0.0, &"brute/piston_range_max": 0.0, &"brute/charge_length": 0.0,
	&"player/max_hp": 100000.0,
}
const LOADER := preload("res://enemies/loader.tscn")
## [tier, its heavy's role, the first seed tried].
const CASES: Array = [[1, &"brute", 31201], [2, &"loader", 31211]]
const SEEDS_TRIED := 8
const HEAVY := &"heavy"


## 12a: the same room plain and heavy - every enemy the tier's heavy; a wave of N ordinary ones max(2, round(N /
## 3)) heavies, as many elite as the plain wave had elites (no more than the heavies).
func test_the_heavy_room_all_heavies_by_weight() -> bool:
	for case: Array in CASES:
		var tier: int = case[0]
		var role: StringName = case[1]
		var plain := {}
		var run_seed := -1
		for n in SEEDS_TRIED:
			plain = await _walk_room(int(case[2]) + n, tier, false, {})
			if StringName(plain["path"]) != RoomTemplates.PATH_VENT and StringName(plain["path"]) != &"":
				run_seed = int(case[2]) + n
				break
		if run_seed < 0:
			check(false, "control: tier %d a seed with its first room off the vents" % tier)
			continue
		if is_nan(float(plain["weight"])):
			pending("§8ям.12а «Тяжёлое решение» - awaits decree/heavy_weight in the game")
			return true
		check_near(float(plain["weight"]), WEIGHT, "§8ям.12а decree/heavy_weight 3", 0.001)
		var heavy := await _walk_room(run_seed, tier, true, {})
		var tag := "tier %d (%s, seed %d)" % [tier, heavy["path"], run_seed]
		check_eq(StringName(heavy["decree"]), HEAVY, "control: %s the room under «Тяжёлое решение»" % tag)
		check_eq(String(heavy["template"]), String(plain["template"]), "control: %s the same room plain and heavy" % tag)
		var others := {}
		for one: Dictionary in heavy["seen"]:
			if StringName(one["role"]) != role:
				others[one["role"]] = int(others.get(one["role"], 0)) + 1
		check(others.is_empty() and not (heavy["seen"] as Array).is_empty(), "§8ям.12а %s every enemy a %s: %d of them, others %s" % [tag, role, (heavy["seen"] as Array).size(), others])
		var waves_plain: Dictionary = _by_wave(plain["seen"])
		var waves_heavy: Dictionary = _by_wave(heavy["seen"])
		check_eq(waves_heavy.size(), waves_plain.size(), "§8ям.12а %s as many waves as the plain room" % tag)
		for wave: int in waves_plain:
			var was: Vector2i = waves_plain[wave]
			var now: Vector2i = waves_heavy.get(wave, Vector2i.ZERO)
			var want := maxi(LEAST, roundi(float(was.x) / WEIGHT))
			check_eq(now.x, want, "§8ям.12а %s wave %d: %d ordinary %s -> max(2, round(%d / 3)) heavies" % [tag, wave + 1, was.x, _roles((plain["seen"] as Array).filter(func(o: Dictionary) -> bool: return int(o["wave"]) == wave)), was.x])
			check_eq(now.y, mini(was.y, now.x), "§8ям.12а %s wave %d: elite heavies as the wave's elites (%d), no more than the heavies" % [tag, wave + 1, was.y])
	return true


## 12b: tier 1's waves as the game builds them (TierPlan.waves_of) with roles/brute_share 1 and as the game has
## it (2) - a wave with brutes twice as many, its creeps giving up their places, the wave's count the same; tier
## 2's untouched. In the rooms themselves: test_qa_waves6 (the brutes of every fighting room walked).
func test_tier_1_brutes_twice_as_often() -> bool:
	TierPlan.waves_of(&"fight", true, true, &"flats", &"creep")
	if is_nan(game_knob(&"roles/brute_share")):
		pending("§8ям.12б the brutes twice as often - awaits roles/brute_share in the game")
		return true
	check_near(game_knob(&"roles/brute_share"), 2.0, "§8ям.12б roles/brute_share 2", 0.001)
	var once := 0
	var twice := 0
	for row: Array in [[&"fight", false], [&"fight", true], [&"horde", true], [&"elite", true]]:
		knob(&"roles/brute_share", 1.0)
		var single: Array = TierPlan.waves_of(row[0], row[1], true, &"flats", &"creep")
		var tier_2_single := var_to_str(TierPlan.waves_of(row[0], row[1], true, &"flats", &"creep", [], 2))
		unknob(&"roles/brute_share")
		var as_set: Array = TierPlan.waves_of(row[0], row[1], true, &"flats", &"creep")
		var tag := "%s%s" % [row[0], " (second half)" if row[1] else ""]
		check_eq(as_set.size(), single.size(), "§8ям.12б a %s: as many waves" % tag)
		for w in mini(single.size(), as_set.size()):
			var a := _plain_roles(single[w])
			var b := _plain_roles(as_set[w])
			var more := int(b.get(&"brute", 0)) - int(a.get(&"brute", 0))
			check_eq((as_set[w] as Array).size(), (single[w] as Array).size(), "§8ям.12б a %s wave %d: the count the same" % [tag, w + 1])
			check_eq(int(b.get(&"brute", 0)), 2 * int(a.get(&"brute", 0)), "§8ям.12б a %s wave %d: the brutes twice: %s -> %s" % [tag, w + 1, a, b])
			check_eq(int(a.get(&"creep", 0)) - int(b.get(&"creep", 0)), more, "§8ям.12б a %s wave %d: the creeps give up the brutes' places" % [tag, w + 1])
			once += int(a.get(&"brute", 0))
			twice += int(b.get(&"brute", 0))
		check_eq(var_to_str(TierPlan.waves_of(row[0], row[1], true, &"flats", &"creep", [], 2)), tier_2_single, "§8ям.12б a %s on tier 2 as it was (tier 1's waves only)" % tag)
	check(once > 0, "control: tier 1's waves with brutes: %d brutes at the share 1, %d as set" % [once, twice])
	return true


## {role: count} of a planned wave's [{role, elite}], the elites aside.
func _plain_roles(wave: Array) -> Dictionary:
	var out := {}
	for enemy: Dictionary in wave:
		if not bool(enemy.get("elite", false)):
			out[enemy["role"]] = int(out.get(enemy["role"], 0)) + 1
	return out


## 12b: of the brutes and the loaders the wave director sends, brute/armored_share 0.3 armoured; 0 and 1 none
## and all; an elite always (as it was).
func test_armour_on_30_percent_of_brutes_and_loaders() -> bool:
	for scene: PackedScene in [ROLE_SCENES[&"brute"], LOADER]:
		var name := scene.resource_path.get_file().get_basename()
		for row: Array in [[-1.0, false], [0.0, false], [1.0, false], [0.0, true]]:
			var knobs := LOOP.duplicate()
			if float(row[0]) >= 0.0:
				knobs[&"brute/armored_share"] = row[0]
			await start_main(31231, knobs)
			no_hit_stop()
			if is_nan(game_knob(&"brute/armored_share")):
				pending("§8ям.12б armour on 30 % - awaits brute/armored_share in the game")
				await finish()
				return true
			var armoured := 0
			var draws := DRAWS if float(row[0]) < 0.0 else 40
			for i in draws:
				var at := player.global_position + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(float(i % 12) * 30.0)) * 6.0
				var enemy: Node = waves.call(&"_spawn_enemy", scene, at, bool(row[1]))
				if enemy is Enemy:
					if (enemy as Enemy).guard_of(BruteArmor) != null:
						armoured += 1
					enemy.queue_free()
				if i % 20 == 19:
					await physics_frames(1)
			var share := float(armoured) / float(draws)
			if float(row[0]) < 0.0:
				check_near(game_knob(&"brute/armored_share"), ARMORED, "§8ям.12б brute/armored_share 0.3", 0.001)
				check(absf(share - ARMORED) <= SLACK, "§8ям.12б %s: 0.3 armoured: %d of %d" % [name, armoured, draws])
			elif bool(row[1]):
				check_eq(armoured, draws, "§8ям.12б %s: an elite armoured as ever (armored_share 0)" % name)
			else:
				check_eq(armoured, roundi(float(row[0]) * draws), "§8ям.12б %s brute/armored_share %.0f: %d of %d" % [name, row[0], armoured, draws])
			await finish()
	return true


## {wave index: Vector2i(enemies, elites)} of `seen`.
func _by_wave(seen: Array) -> Dictionary:
	var out := {}
	for one: Dictionary in seen:
		var at: Vector2i = out.get(int(one["wave"]), Vector2i.ZERO)
		out[int(one["wave"])] = at + Vector2i(1, 1 if bool(one["elite"]) else 0)
	return out


## {role: count} of `seen`.
func _roles(seen: Array) -> Dictionary:
	var out := {}
	for one: Dictionary in seen:
		out[one["role"]] = int(out.get(one["role"], 0)) + 1
	return out


## The tier's first fighting room on `run_seed` - heavy (decree/force at «Тяжёлое решение») or plain - every
## enemy down once its wave is all out, each seen once: [{wave, role, elite}]; the room's path, template, decree, the game's
## knobs of these rules.
func _walk_room(run_seed: int, tier: int, heavy: bool, extra: Dictionary) -> Dictionary:
	var knobs := KNOBS.merged(extra, true)
	knobs[&"decree/force"] = float(Decree.ORDER.find(HEAVY) + 1) if heavy else 0.0
	if tier >= 2:
		MetaStore.reach_tier(2)
		knobs.merge({&"run/tiers": 2.0, &"run/start_tier": 2.0}, true)
	await start_main(run_seed, knobs)
	no_hit_stop()
	await physics_frames(5)
	if int(director.run.room) == 0:
		await _up_the_stairs()
	var out := {"path": StringName(director.run.path) if director.run != null else &"", "decree": StringName(director.call(&"decree_id")),
		"template": String(arena.layout.id), "seen": [], "weight": game_knob(&"decree/heavy_weight"),
		"brute_share": game_knob(&"roles/brute_share")}
	if StringName(out["path"]) == RoomTemplates.PATH_VENT:
		await finish()
		return out
	var seen := {}
	var until := clock.now + 120.0
	var frames := 0
	while director.state == RunDirector.State.FIGHT and clock.now < until and frames < 120 * 60 * 2 and not tree.paused:
		await physics_frames(1)
		frames += 1
		for enemy in waves.get_enemies():
			if not is_instance_valid(enemy) or not (enemy is Enemy) or Phantom.is_phantom(enemy):
				continue
			if not seen.has(enemy.get_instance_id()):
				seen[enemy.get_instance_id()] = true
				(out["seen"] as Array).append({"wave": int(waves.wave_index), "role": StringName(enemy.get(&"role")), "elite": (enemy as Enemy).is_elite})
			# Down only once the whole wave is out: a wave thinned early opens the next while its last ones are
			# still on their way, and they would come under the next one's index (game-developer2).
			if (enemy as Enemy).is_active() and waves.pending_count() == 0:
				kill(enemy)
	check(director.state != RunDirector.State.FIGHT, "control: seed %d tier %d the room cleared (%.0f s)" % [run_seed, tier, clock.now])
	await finish()
	return out


func _up_the_stairs() -> bool:
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and clock.now < until and not tree.paused:
		await physics_frames(1)
	await physics_frames(3)
	return int(director.run.room) == 1
