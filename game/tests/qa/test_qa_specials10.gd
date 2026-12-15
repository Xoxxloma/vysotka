## Acceptance, rules 7 (the jumper and the kamikaze, D-035/D-036) and 8c.15 (task
## 10; R-52, 85f78c6, 40cb438): the late specials of the tier, grey capsules.
## The jumper: 35 health, 6 m/s; hops 6-10 m off the hero; every 3 s it leaps at him
## - an aim of 2 m follows him 0.5 s and freezes 0.3 s before the landing; 15 to the
## hero in the circle (40cb438: the hero only); stuck 1.0 s after - a series (35)
## kills it; in the flight no stun and no push take it.
## The kamikaze: 40 health, 3.5 m/s; its fuse lights when the hero is within 2.5 m
## or it takes any damage - 1.2 s, standing (40cb438), then a blast of 3.5 m: 30 to
## everyone (its own too) and 14 m/s; killed lit - the blast at once; knocked into
## the shaft - an empty blast; the blast's kills are «area» (40cb438).
## 8c.15: with `tier/late_specials` 1, in every fight and horde of the tier's second
## half 1-2 of them together, each a kamikaze or a jumper, in the room's last wave;
## never two kamikazes in a wave (7); none in the first half, in skirmishes and elite
## rooms, none with the knob 0.
##
## The code (game-developer's e124de1): Jumper (is_leaping, is_stuck, aim_point,
## aim_follows), Kamikaze (is_lit, fuse_left), TierPlan.late_specials, LevelTable.
## Until the code holds `jumper/hp`, PENDING.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const JUMPER := "res://enemies/jumper.tscn"
const KAMIKAZE := "res://enemies/kamikaze.tscn"
const CALM := {&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0, &"creep/damage": 0.0, &"creep/hp": 500.0, &"drum/preset": 1.0}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## An enemy of the scene at `path` at `at`; `chase`: it hunts the hero.
func _special(path: String, at: Vector3, chase: bool = true) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate()
	enemy.setup(player if chase else null, arena.nav)
	enemy.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(enemy)
	waves.call(&"_track", enemy)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	return enemy


func _ahead(distance: float, degrees: float = 0.0) -> Vector3:
	return HERO + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


## 7: their health and the kamikaze's walk.
func test_their_numbers() -> bool:
	await _setup(10701)
	var jumper := await _special(JUMPER, _ahead(8.0), false)
	# It walks behind the pack: a pack of creeps going at the hero ahead of it.
	for i in 3:
		await _special("res://enemies/creep.tscn", _ahead(9.0, 80.0 + i * 5.0), true)
	var kamikaze := await _special(KAMIKAZE, _ahead(13.0, 85.0), true)
	check_near(jumper.health.max_hp, 35.0, "§7 the jumper has 35", 0.001)
	check_near(kamikaze.health.max_hp, 40.0, "§7 the kamikaze has 40", 0.001)
	# Its top speed over the next five seconds (a step of a tick times 60): 3.5 m/s.
	var fastest := 0.0
	var last := kamikaze.global_position
	for tick in 300:
		await physics_frames(1)
		fastest = maxf(fastest, flat_distance(kamikaze.global_position, last) / TICK)
		last = kamikaze.global_position
	check_near(fastest, 3.5, "§7 the kamikaze walks 3.5 m/s at most", 0.15)
	await finish()
	return true


## 7, 40cb438: a leap - the aim follows the hero 0.5 s then stands 0.3 s, he moving
## the whole time; the jumper lands where the aim stood; the hero in it takes 15, a
## creep in it nothing; stuck 1.0 s; a stun and a push in the flight change nothing.
func test_the_jumper_leaps_aims_lands_and_sticks() -> bool:
	await _setup(10702)
	var jumper := await _special(JUMPER, _ahead(8.0), true)
	var by := await _special("res://enemies/creep.tscn", HERO + Vector3.BACK * 0.9, false)
	# Waits for the leap; the hero walks slowly sideways meanwhile (he is placed).
	var began := -1.0
	var until := clock.now + 8.0
	while clock.now < until and began < 0.0:
		await physics_frames(1)
		if bool(jumper.call(&"is_leaping")):
			began = clock.now
	check(began > 0.0, "§7 the jumper leaps at the hero")
	if began < 0.0:
		await finish()
		return true
	var aims: Array = []
	var hp := player.health.hp
	var landed := -1.0
	var landed_at := Vector3.INF
	var stuck_till := -1.0
	var stunned_once := false
	while clock.now - began < 2.0:
		# The hero shifts 0.02 m a tick along z: the aim follows him or stands.
		place_player(player.global_position + Vector3.BACK * 0.02)
		by.global_position = player.global_position + Vector3.FORWARD * 0.9
		await physics_frames(1)
		if bool(jumper.call(&"is_leaping")):
			aims.append([clock.now - began, jumper.call(&"aim_point"), bool(jumper.call(&"aim_follows"))])
			if not stunned_once and clock.now - began > 0.2:
				stunned_once = true
				jumper.stun(2.0)
				jumper.apply_knockback(Vector3.LEFT * 12.0)
		elif bool(jumper.call(&"is_stuck")):
			if landed < 0.0:
				landed = clock.now
				landed_at = jumper.global_position
			stuck_till = clock.now
	var follows := aims.filter(func(a: Array) -> bool: return bool(a[2]))
	var locked := aims.filter(func(a: Array) -> bool: return not bool(a[2]))
	if not follows.is_empty():
		check_near(float(follows[-1][0]), 0.5, "§7 the aim follows the hero for 0.5 s", 3.0 * TICK)
	check(not locked.is_empty(), "§7 then the aim stands")
	if not locked.is_empty():
		var first_locked: Vector3 = locked[0][1]
		var last_locked: Vector3 = locked[-1][1]
		check(flat_distance(first_locked, last_locked) < 0.01, "§7 the aim stands still to the landing")
		check_near(landed - began - float(locked[0][0]), 0.3, "§7 the aim freezes 0.3 s before the landing", 3.0 * TICK)
	check(landed > 0.0, "§7 the jumper lands in spite of the stun and the push in its flight")
	if landed > 0.0 and not locked.is_empty():
		var aim_at: Vector3 = locked[-1][1]
		check(flat_distance(landed_at, aim_at) < 0.3, "§7 it lands where the aim stood (%.2f m off)" % flat_distance(landed_at, aim_at))
		check_near(hp - player.health.hp, 15.0 if flat_distance(player.global_position, aim_at) <= 2.0 else 0.0, "§7 15 to the hero in the 2 m circle", 0.001)
		check(hits_on(by).filter(func(h: Dictionary) -> bool: return h["tag"] != &"").is_empty() or hits_on(by).is_empty(), "§8c.15 (40cb438) the landing hits the hero only, not the creep in the circle")
		check_near(stuck_till - landed, 1.0, "§7 stuck 1.0 s after the landing", 3.0 * TICK)
	await finish()
	return true


## 7: stuck, a series of the fists (10 + 10 + 15 = 35) kills it.
func test_a_series_kills_the_stuck_jumper() -> bool:
	await _setup(10703, {&"jumper/stuck": 3.0})
	var jumper := await _special(JUMPER, _ahead(8.0), true)
	var until := clock.now + 10.0
	while clock.now < until and not bool(jumper.call(&"is_stuck")):
		await physics_frames(1)
	check(bool(jumper.call(&"is_stuck")), "control: the jumper is stuck after a leap")
	place_player(jumper.global_position + Vector3.LEFT * 1.5)
	aim_at(jumper.global_position)
	await physics_frames(1)
	for i in 3:
		await tap(&"punch")
		await game_seconds(0.3)
	check(not is_instance_valid(jumper) or jumper.health.is_dead(), "§7 the series (35) kills it in its window")
	await finish()
	return true


## 7, 40cb438: the fuse - lit when the hero comes within 2.5 m, standing, 1.2 s,
## then the blast: 30 to the hero and to a creep 3 m off, nothing at 4 m, 14 m/s.
func test_the_kamikaze_lights_stands_and_blows() -> bool:
	await _setup(10704)
	var kamikaze := await _special(KAMIKAZE, _ahead(6.0), true)
	var near := await _special("res://enemies/creep.tscn", _ahead(6.0) + Vector3.BACK * 3.0, false)
	var far := await _special("res://enemies/creep.tscn", _ahead(6.0) + Vector3.FORWARD * 4.0, false)
	check(not bool(kamikaze.call(&"is_lit")), "§7 unlit while the hero is far")
	var lit_at := -1.0
	var until := clock.now + 6.0
	while clock.now < until and lit_at < 0.0:
		await physics_frames(1)
		if bool(kamikaze.call(&"is_lit")):
			lit_at = clock.now
	check(lit_at > 0.0, "§7 the fuse lights as he comes near")
	if lit_at < 0.0:
		await finish()
		return true
	check(flat_distance(kamikaze.global_position, player.global_position) <= 2.5 + 0.2, "§7 at 2.5 m (%.2f)" % flat_distance(kamikaze.global_position, player.global_position))
	# Lit, it stands though the hero steps 5 m off (it would walk after him else).
	var at := kamikaze.global_position
	var moved := 0.0
	place_player(at + Vector3.LEFT * 5.0)
	while clock.now - lit_at < 0.6:
		await physics_frames(1)
		moved = maxf(moved, flat_distance(kamikaze.global_position, at))
	# Then the hero and the creeps by it for the blast.
	place_player(at + Vector3.LEFT * 2.0)
	near.global_position = at + Vector3.BACK * 3.0
	far.global_position = at + Vector3.FORWARD * 4.0
	var hp := player.health.hp
	var hits_from := player_hits.size()
	var blew := -1.0
	while clock.now - lit_at < 2.0 and blew < 0.0:
		await physics_frames(1)
		if is_instance_valid(kamikaze) and not kamikaze.health.is_dead():
			moved = maxf(moved, flat_distance(kamikaze.global_position, at))
		if player.health.hp < hp:
			blew = clock.now
	check(moved < 0.05, "§8c.15 (40cb438) the lit kamikaze stands (%.2f m)" % moved)
	check_near(blew - lit_at, 1.2, "§7 the blast 1.2 s after it lit", 3.0 * TICK)
	check_near(hp - player.health.hp, 30.0, "§7 30 to the hero within 3.5 m", 0.001)
	if player_hits.size() > hits_from:
		check_near(player_hits[hits_from].knockback, 14.0, "§7 a push of 14 m/s", 0.001)
	check_near(damage_on(near), 30.0, "§7 30 to its own 3 m off", 0.001)
	check(hits_on(far).is_empty(), "§7 nothing 4 m off")
	await finish()
	return true


## 7, 40cb438: any damage lights it; killed lit - the blast at once; the blast's
## kills are «area»; knocked into the shaft - no blast.
func test_the_kamikaze_damage_death_and_the_shaft() -> bool:
	await _setup(10705, {&"creep/hp": 20.0})
	var kamikaze := await _special(KAMIKAZE, _ahead(8.0), false)
	var victim := await _special("res://enemies/creep.tscn", _ahead(8.0) + Vector3.BACK * 2.0, false)
	kamikaze.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player))
	await physics_frames(2)
	check(bool(kamikaze.call(&"is_lit")), "§7 any damage lights the fuse")
	await game_seconds(0.3)
	var deaths_from := deaths.size()
	kill(kamikaze)
	await physics_frames(2)
	check(deaths.slice(deaths_from).any(func(d: Dictionary) -> bool: return d["tag"] == &"kamikaze_blast"), "§7 killed lit, it blows at once")
	check(not is_instance_valid(victim) or victim.health.is_dead(), "control: the blast killed the creep by it (20 health)")
	var by_blast := deaths.filter(func(d: Dictionary) -> bool: return d["tag"] == &"kamikaze_blast")
	check(by_blast.size() == 1 and by_blast[0]["kind"] == HitInfo.KIND_AREA, "§8c.15 (40cb438) a kill by its blast is «area»: %s" % [by_blast.map(func(d: Dictionary) -> StringName: return d["kind"])])
	await finish()
	# Into the shaft (rules 2.12-2.14): knocked over its rim faster than 6 m/s - no blast.
	await _setup(10706)
	var shaft := arena.get_shaft()
	if shaft.size == Vector2.ZERO:
		check(false, "control: the room has a shaft")
		await finish()
		return true
	var rim := Vector3(shaft.get_center().x, 0.0, shaft.position.y + shaft.size.y + 1.0)
	var faller := await _special(KAMIKAZE, rim, false)
	var witness := await _special("res://enemies/creep.tscn", rim + Vector3.BACK * 2.0, false)
	faller.apply_knockback(Vector3.FORWARD * 12.0)
	await game_seconds(2.0)
	check(fell.has(faller) or faller.health.is_dead(), "control: the kamikaze went down the shaft")
	check(hits_on(witness).is_empty(), "§7 down the shaft its blast is empty: the creep by the rim untouched")
	await finish()
	return true


## 8c.15, 7: the draw of the late specials (TierPlan.late_specials, as the tier's
## builder calls it) - 2000 draws of a fight and a horde past the middle: 1 or 2,
## both kinds, never two kamikazes; none before the middle, in a skirmish or an elite
## room, none with the knob 0.
func test_the_late_specials_draw() -> bool:
	await _setup(10707, {&"tier/late_specials": 1.0})
	var rng := RandomNumberGenerator.new()
	rng.seed = 10707
	var sizes := {}
	var kinds := {}
	for i in 2000:
		var type: StringName = [TierPlan.FIGHT, TierPlan.HORDE][i % 2]
		var drawn: Array = TierPlan.late_specials(type, true, rng)
		sizes[drawn.size()] = true
		for role: StringName in drawn:
			kinds[role] = true
		check(drawn.count(LevelTable.KAMIKAZE) <= 1, "§7 never two kamikazes in a wave: %s" % [drawn])
	check(sizes.keys().all(func(n: int) -> bool: return n == 1 or n == 2) and sizes.size() == 2, "§8c.15 (R-52) 1 or 2 a room: %s" % [sizes.keys()])
	check(kinds.has(LevelTable.KAMIKAZE) and kinds.has(LevelTable.JUMPER) and kinds.size() == 2, "§8c.15 each a kamikaze or a jumper: %s" % [kinds.keys()])
	for row: Array in [[TierPlan.FIGHT, false], [TierPlan.HORDE, false], [TierPlan.SKIRMISH, true], [TierPlan.ELITE, true]]:
		check((TierPlan.late_specials(row[0], row[1], rng) as Array).is_empty(), "§8c.15 none in a %s %s" % [row[0], "past the middle" if row[1] else "before the middle"])
	knob(&"tier/late_specials", 0.0)
	check((TierPlan.late_specials(TierPlan.FIGHT, true, rng) as Array).is_empty(), "§8c.15 none with the knob 0")
	await finish()
	return true


## Rules 8як.17 (3544a65; the author: «хилера и прыгуна я практически не видел»; game-developer-3's
## TierPlan.role_shares): each rare role its share of the tier's fighting rooms, in creeps' places -
##   - the healer from the 3rd fighting room in every second one, in the second half in every one; in such
##     a room at least one, at most roles/healer_per_wave a wave (how many a wave the author decides);
##   - the jumper from the 2nd in every second one, 1-2 a room, one a wave from the second wave (both in
##     the last when there are fewer);
##   - the kamikaze in the second half in every third, 1, in the last wave;
##   - nowhere else (elites apart: the room's elite as before).
## The fighting rooms numbered in a walk (skirmish, fight, horde, elite; the first 1) - checked against
## the director's room_info «ordinal» when it gives one.
const FIGHTING: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]


## The shares alone: tier/late_specials 0 (1 the default since task 32 T1, §8в.15 - its 1-2 on top in the second
## half are R-52's own case, not the shares').
func _walk_the_shares() -> bool:
	await start_main(10709, {
		&"run/structure": 1.0, &"tier/late_specials": 0.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0,
		&"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"jumper/damage": 0.0, &"kamikaze/blast_damage": 0.0,
	})
	no_hit_stop()
	var ordinal := 0
	var share_rooms := {"healer": 0, "jumper": 0, "kamikaze": 0}
	for room in 14:
		await physics_frames(3)
		var info: Dictionary = director.call(&"room_info")
		var type: StringName = info.get("type", &"")
		var second: bool = info.get("second_half", false)
		var waves_n := int(info.get("waves", 1))
		var fighting := FIGHTING.has(type)
		if fighting:
			ordinal += 1
			if info.has("ordinal"):
				check_eq(int(info["ordinal"]), ordinal, "control: room_info's ordinal as the walk counts (%s)" % room_label())
		# role -> wave index -> count (no elites, no phantoms)
		var seen := {"support": {}, "jumper": {}, "kamikaze": {}}
		var counted := {}
		var until := clock.now + 150.0
		while clock.now < until and director.state == RunDirector.State.FIGHT:
			var index := int(waves.get(&"wave_index"))
			for enemy in _live():
				var role := String(enemy.get(&"role"))
				if seen.has(role) and not enemy.is_elite and not Phantom.is_phantom(enemy) and not counted.has(enemy.get_instance_id()):
					counted[enemy.get_instance_id()] = true
					var by_wave: Dictionary = seen[role]
					by_wave[index] = int(by_wave.get(index, 0)) + 1
				if enemy.is_active():
					kill(enemy)
			await physics_frames(1)
		var label := "room %s (%s%s, fighting %d)" % [room_label(), type, ", second half" if second else "", ordinal]
		var healers: Dictionary = seen["support"]
		var jumpers: Dictionary = seen["jumper"]
		var kamikazes: Dictionary = seen["kamikaze"]
		var healer_room := fighting and (second or (ordinal >= 3 and (ordinal - 3) % 2 == 0))
		var jumper_room := fighting and ordinal >= 2 and (ordinal - 2) % 2 == 0
		var kamikaze_room := fighting and second and ordinal % 3 == 0
		print("SHARES %s: healers %s, jumpers %s, kamikazes %s" % [label, healers, jumpers, kamikazes])
		if healer_room:
			share_rooms["healer"] += 1
			# How many a wave is the author's still (the lead): by the knob roles/healer_per_wave - at most
			# that in a wave, at least one in the room.
			var per_wave := roundi(Tuning.f(&"roles/healer_per_wave", 2.0))
			var total := 0
			for wave: int in healers:
				total += int(healers[wave])
				check(int(healers[wave]) <= per_wave, "§8як.17 %s: at most roles/healer_per_wave (%d) healers in wave %d: %d" % [label, per_wave, wave + 1, int(healers[wave])])
			check(total >= 1, "§8як.17 %s: a healer's room has its healer" % label)
		else:
			check(healers.is_empty(), "§8як.17 %s: no healer here: %s" % [label, healers])
		if jumper_room:
			share_rooms["jumper"] += 1
			var total := 0
			for wave: int in jumpers:
				total += int(jumpers[wave])
				check(wave >= mini(1, waves_n - 1), "§8як.17 %s: a jumper from the second wave, seen in wave %d" % [label, wave + 1])
				check(int(jumpers[wave]) <= 1 or wave == waves_n - 1, "§8як.17 %s: one jumper a wave (both in the last when fewer): %s" % [label, jumpers])
			check(total >= 1 and total <= 2, "§8як.17 %s: a jumper's room - 1-2 jumpers: %d" % [label, total])
		else:
			check(jumpers.is_empty(), "§8як.17 %s: no jumper here: %s" % [label, jumpers])
		if kamikaze_room:
			share_rooms["kamikaze"] += 1
			check(kamikazes.keys() == [waves_n - 1] and int(kamikazes.get(waves_n - 1, 0)) == 1, "§8як.17 %s: one kamikaze, in the last wave: %s" % [label, kamikazes])
		else:
			check(kamikazes.is_empty(), "§8як.17 %s: no kamikaze here: %s" % [label, kamikazes])
		await physics_frames(5)
		if type == &"rest_boss":
			break
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
	for role: String in share_rooms:
		check(int(share_rooms[role]) >= 1, "control: a %s's room met in the walk: %s" % [role, share_rooms])
	await finish()
	return true


func _live() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in waves.get_enemies():
		if is_instance_valid(node) and node is Enemy and not (node as Enemy).health.is_dead():
			out.append(node as Enemy)
	return out


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## 8як.17: a walk of the tier by the shares alone (R-52's late specials apart: their own test below).
func test_the_specials_come_in_the_last_wave_past_the_middle() -> bool:
	return await _walk_the_shares()


## 8c.15 (R-52) as task 32 T1 has it (tier/late_specials 1 the default, on top of 8як.17's shares, §8в.15):
## the same tier walked twice, the knob 0 and its default - in each fight and horde past the middle 1-2
## jumpers or kamikazes more, all of them in its last wave; every other room the same both times.
func test_the_late_specials_come_on_top_of_the_shares() -> bool:
	var plain := await _specials_walk(0.0)
	var late := await _specials_walk(-1.0)
	check(plain.size() == late.size() and plain.size() >= 6, "control: the two walks the same rooms: %d and %d" % [plain.size(), late.size()])
	var topped := 0
	for n in mini(plain.size(), late.size()):
		var a: Dictionary = plain[n]
		var b: Dictionary = late[n]
		check_eq(b["label"], a["label"], "control: the walks' room %d the same" % (n + 1))
		var more := int(b["specials"]) - int(a["specials"])
		if (b["type"] == TierPlan.FIGHT or b["type"] == TierPlan.HORDE) and bool(b["second"]):
			topped += 1
			check(more >= 1 and more <= 2, "§8c.15 (R-52) %s: 1-2 specials on top of the shares: %d more" % [b["label"], more])
			check(int(b["last"]) - int(a["last"]) == more, "§8c.15 (R-52) %s: all of them in the last wave: %d of %d" % [b["label"], int(b["last"]) - int(a["last"]), more])
		else:
			check(more == 0, "§8c.15 (R-52) %s: none on top here: %d more" % [b["label"], more])
	check(topped >= 1, "control: a fight or a horde past the middle in the walk")
	return true


## A walk of a tier (seed 10710) with tier/late_specials at `late` (below 0 - its default), each room's enemies
## killed as they come: [{label, type, second, specials (jumpers and kamikazes, no elites, no phantoms),
## last (of them in its last wave)}].
func _specials_walk(late: float) -> Array:
	var knobs := {
		&"run/structure": 1.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0,
		&"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"jumper/damage": 0.0, &"kamikaze/blast_damage": 0.0,
	}
	if late >= 0.0:
		knobs[&"tier/late_specials"] = late
	await start_main(10710, knobs)
	no_hit_stop()
	var out: Array = []
	for room in 14:
		await physics_frames(3)
		var info: Dictionary = director.call(&"room_info")
		var type: StringName = info.get("type", &"")
		var waves_n := int(info.get("waves", 1))
		var specials := 0
		var last := 0
		var counted := {}
		var until := clock.now + 150.0
		while clock.now < until and director.state == RunDirector.State.FIGHT:
			var index := int(waves.get(&"wave_index"))
			for enemy in _live():
				var role := String(enemy.get(&"role"))
				if (role == "jumper" or role == "kamikaze") and not enemy.is_elite and not Phantom.is_phantom(enemy) and not counted.has(enemy.get_instance_id()):
					counted[enemy.get_instance_id()] = true
					specials += 1
					last += 1 if index == waves_n - 1 else 0
				if enemy.is_active():
					kill(enemy)
			await physics_frames(1)
		if FIGHTING.has(type):
			out.append({"label": "room %s (%s)" % [room_label(), type], "type": type, "second": bool(info.get("second_half", false)), "specials": specials, "last": last})
		await physics_frames(5)
		if type == &"rest_boss":
			break
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
	await finish()
	return out
