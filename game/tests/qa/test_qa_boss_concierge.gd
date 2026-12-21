## Acceptance, rules 7a.4-5 «Вахтёрша» (task 7, 145c5dd, 918a409; code bd34289).
## Speed 0.8, keeps 6-8 m. The keys: a boomerang out to 9 m and back, 10 a pass; with
## 4 or more of her creeps out, not more often than once in 10 s, without them every
## 3-4 s. The whistle: 2-3 doors, 4-5 creeps, again every 8-10 s while fewer than 8
## creeps are out; never more than 8 with the shield's wave. The check of documents:
## a wave of 4-6, and while those live she cannot be hurt, stands still, and the
## whistle is silent; killing the wave or a creep flung into her faster than 6 m/s
## breaks the shield and stuns her 2 s; no shield in the last 5 s of her turn; at her
## switch it falls with no stun, her creeps leave by the doors in 2 s.
##
## The code (game-developer2): Boss, boss/concierge/*, boss/creeps_max, the metas
## Boss.TENANT_META and SHIELD_META, shielded, shield_raised, shield_broken(cause),
## is_stunned(), the group of the keys (BossKeysThrow.GROUP), the tag keys.
extends "res://tests/qa/qa_base.gd"

## boss/concierge/check_first for the tests of her whistle: no check of documents in her turn, her first combo
## «Обход» (§7а.12, 44.3).
const NO_CHECK := 1000.0

const HERO := Vector3(-3.0, 0.0, 0.75)
## Task 78.7: her waves pinned to one combo and its window 2 s (her moves paced as before the waves - the
## shield's times here count on it; her waves - test_trio_waves78).
const CALM := {&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0, &"creep/damage": 0.0, &"creep/hp": 500.0,
	&"boss/wave_min_1": 1.0, &"boss/wave_max_1": 1.0, &"boss/wave_single_1": 1.0, &"boss/combo_window": 2.0}

var _b: Enemy
## The hero's spot in her arena.
var _hero_at := Vector3.ZERO
var raised: Array[float] = []
var broken: Array = []


func _on_raised() -> void:
	raised.append(clock.now)


func _on_broken(cause: StringName) -> void:
	broken.append([clock.now, cause])


## The boss as the concierge, her turn `turn` s long: the cook's and the cleaner's
## turns of 1 s each, then hers read from the knob at her switch.
func _concierge(run_seed: int, turn: float = 1000.0, knobs: Dictionary = {}) -> Enemy:
	await start_main(run_seed, CALM.merged({&"boss/switch_sec_1": 1.0}, true).merged(knobs, true))
	no_hit_stop()
	await stage()
	# Her arena (§7a.8): her creeps come and go by its doors of flats.
	arena.build(RoomTemplates.make(RoomTemplates.TIER_BOSS, false))
	await physics_frames(3)
	var middle := arena.get_bounds().get_center()
	_hero_at = Vector3(middle.x - 3.0, 0.0, middle.y)
	place_player(_hero_at)
	var boss: Enemy = (load("res://enemies/%s.tscn" % "boss") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = _hero_at + Vector3(7.0, 0.0, 0.0)
	waves.add_child(boss)
	if waves.has_method(&"_track"):
		waves.call(&"_track", boss)
	var until := clock.now + 6.0
	while clock.now < until and boss.get(&"persona") != &"cleaner":
		await physics_frames(1)
	knob(&"boss/switch_sec_1", turn)
	until = clock.now + 6.0
	while clock.now < until and (boss.get(&"persona") != &"concierge" or bool(boss.call(&"is_glitching"))):
		await physics_frames(1)
	raised = []
	broken = []
	boss.connect(&"shield_raised", _on_raised)
	boss.connect(&"shield_broken", _on_broken)
	_b = boss
	return boss


func _meta(name: String) -> StringName:
	return StringName(_b.get_script().get_script_constant_map().get(name, name.to_lower()))


## Her creeps out now (tenants); `only_shield`: the shield's wave alone.
func _her_creeps(only_shield: bool = false) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var tenant := _meta("TENANT_META")
	var shield := _meta("SHIELD_META")
	# Her creeps are hers, not the wave director's: the group of enemies, as she looks.
	for enemy in tree.get_nodes_in_group(Enemy.GROUP):
		if not is_instance_valid(enemy) or not enemy is Enemy or enemy == _b or not main.is_ancestor_of(enemy):
			continue
		# Alive, entering by a door or in the room.
		var health := (enemy as Enemy).health
		if health == null or health.is_dead():
			continue
		if only_shield and not enemy.has_meta(shield):
			continue
		if not only_shield and not enemy.has_meta(tenant) and not enemy.has_meta(shield):
			continue
		out.append(enemy as Enemy)
	return out


## Kills her plain creeps (not the shield's wave): the hero thins her crowd, as in
## play - the shield needs room for its 4-6 within her 8.
func _thin_her_crowd() -> void:
	var shield := _meta("SHIELD_META")
	for creep in _her_creeps():
		if not creep.has_meta(shield):
			kill(creep)


## Waits (thinning her crowd) up to `limit` s for her shield; true when it is up.
func _wait_shield(limit: float) -> bool:
	var until := clock.now + limit
	while clock.now < until and not bool(_b.get(&"shielded")):
		place_player(_hero_at)
		_thin_her_crowd()
		await physics_frames(1)
	return bool(_b.get(&"shielded"))


func test_her_numbers_are_the_rules() -> bool:
	await _concierge(7101)
	check_eq(_b.get(&"persona"), &"concierge", "control: she is the concierge")
	for row: Array in [
		[&"boss/creeps_max", 8.0], [&"boss/concierge/speed", 0.8], [&"boss/concierge/keep_min", 6.0], [&"boss/concierge/keep_max", 8.0],
		[&"boss/concierge/keys_windup", 0.7], [&"boss/concierge/keys_windup_late", 0.5], [&"boss/concierge/keys_reach", 9.0],
		[&"boss/concierge/keys_damage", 8.0], [&"boss/concierge/keys_crowd", 4.0], [&"boss/concierge/keys_pause_crowd", 10.0],
		[&"boss/concierge/keys_pause_min", 3.0], [&"boss/concierge/keys_pause_max", 4.0],
		[&"boss/concierge/whistle_windup", 0.7], [&"boss/concierge/whistle_windup_late", 0.6],
		[&"boss/concierge/whistle_min", 4.0], [&"boss/concierge/whistle_max", 5.0],
		[&"boss/concierge/whistle_doors_min", 2.0], [&"boss/concierge/whistle_doors_max", 3.0],
		[&"boss/concierge/whistle_every_min", 8.0], [&"boss/concierge/whistle_every_max", 10.0],
		[&"boss/concierge/check_windup", 0.7], [&"boss/concierge/check_windup_late", 0.6],
		[&"boss/concierge/check_min", 4.0], [&"boss/concierge/check_max", 6.0],
		[&"boss/concierge/check_not_before_change", 5.0], [&"boss/concierge/check_stun", 2.0],
		[&"boss/concierge/break_speed", 6.0], [&"boss/concierge/leave_sec", 2.0],
	]:
		check_near(Tuning.default_of(row[0]), row[1], "§7a.4 %s is %s" % [row[0], row[1]])
	await finish()
	return true


## A long turn with nothing killed: never more than 8 of her creeps out; a whistle
## brings 4-5 (fewer only up to the 8); the keys strike 10 a pass; with 4+ of her
## creeps out, the keys not more often than once in 10 s.
func test_her_crowd_and_her_keys() -> bool:
	# Her first combo «Обход» with its whistle (44.3, ca642c95: it may be «Проверка», her shield then stands
	# while its wave lives, and nobody kills it here): boss/concierge/check_first held off.
	await _concierge(7102, 1000.0, {&"boss/concierge/check_first": NO_CHECK})
	var most := 0
	## [creeps of a whistle, her creeps out after it]
	var whistles: Array = []
	var seen: Dictionary = {}
	var keys_hits: Array[float] = []
	var hits_seen := player_hits.size()
	var batch_at := -10.0
	var until := clock.now + 45.0
	while clock.now < until:
		await physics_frames(1)
		place_player(_hero_at)
		var creeps := _her_creeps()
		most = maxi(most, creeps.size())
		var fresh := 0
		for creep in creeps:
			if not seen.has(creep.get_instance_id()):
				seen[creep.get_instance_id()] = true
				if not creep.has_meta(_meta("SHIELD_META")):
					fresh += 1
		if fresh > 0:
			if clock.now - batch_at > 1.5:
				whistles.append([0, 0])
			whistles[-1][0] += fresh
			batch_at = clock.now
		if not whistles.is_empty():
			whistles[-1][1] = creeps.size()
		while hits_seen < player_hits.size():
			var hit := player_hits[hits_seen]
			if hit.tag == &"keys":
				check_near(hit.amount, 8.0, "§7a.4 (85.3) a pass of the keys strikes 8", 0.01)
				if creeps.size() >= 4:
					keys_hits.append(clock.now)
			hits_seen += 1
	check(most <= 8, "§7a.4 never more than 8 of her creeps out: %d" % most)
	check(not whistles.is_empty(), "control: she whistled")
	for row: Array in whistles:
		check((row[0] >= 4 and row[0] <= 5) or row[1] == 8, "§7a.4 a whistle brings 4-5, fewer only up to the 8: %s" % [whistles])
	for i in range(1, keys_hits.size()):
		# A throw strikes going and coming back: passes 2 s apart or more are two throws.
		var gap := keys_hits[i] - keys_hits[i - 1]
		check(gap < 2.0 or gap >= 10.0 - 0.2, "§7a.4 with 4+ of her creeps out, the keys once in 10 s at most: %.2f s" % gap)
	await finish()
	return true


## Her shield (her plain creeps thinned so it has room): she cannot be hurt, stands
## still, no whistle under it; the wave never takes her crowd over 8.
func test_under_her_shield_she_is_unhurt_stands_still_and_does_not_whistle() -> bool:
	await _concierge(7107)
	check(await _wait_shield(30.0), "control: she raised her shield")
	await game_seconds(0.5)
	var wave := _her_creeps(true).size()
	check(wave >= 4 and wave <= 6, "§7a.4 the shield's wave is 4-6: %d" % wave)
	var at := _b.global_position
	var hp := _b.health.hp
	_b.hurtbox.take_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE, player))
	await physics_frames(1)
	check_near(_b.health.hp, hp, "§7a.4 under the shield a blow does her nothing")
	var moved := 0.0
	var whistled := false
	var known: Dictionary = {}
	for creep in _her_creeps():
		known[creep.get_instance_id()] = true
	var until := clock.now + 10.0
	while clock.now < until and bool(_b.get(&"shielded")):
		place_player(_hero_at)
		await physics_frames(1)
		moved = maxf(moved, flat_distance(_b.global_position, at))
		for creep in _her_creeps():
			if not known.has(creep.get_instance_id()):
				known[creep.get_instance_id()] = true
				whistled = whistled or not creep.has_meta(_meta("SHIELD_META"))
		check(_her_creeps().size() <= 8, "§7a.4 never more than 8 with the shield's wave")
	check(moved < 0.3, "§7a.4 under the shield she stands still: %.2f m" % moved)
	check(not whistled, "§7a.4 under the shield no whistle")
	await finish()
	return true


## Killing the shield's wave breaks it and stuns her 2 s; so does a creep flung into
## her faster than 6 m/s.
func test_the_shield_breaks_by_its_wave_killed_or_a_creep_flung_into_her() -> bool:
	for way in ["wave", "thrown"]:
		await _concierge(7103 if way == "wave" else 7104)
		check(await _wait_shield(30.0), "control (%s): she raised her shield" % way)
		if way == "wave":
			# The wave in from its doors, then killed to the last.
			var wait := clock.now + 3.0
			while clock.now < wait and not _her_creeps(true).all(func(c: Enemy) -> bool: return c.is_active()):
				await physics_frames(1)
			for creep in _her_creeps(true):
				kill(creep)
		else:
			var creep := spawn(&"creep", _b.global_position + Vector3(-2.5, 0.0, 0.0))
			await physics_frames(2)
			creep.apply_knockback((_b.global_position - creep.global_position).normalized() * 12.0)
		var broke_at := -1.0
		var until := clock.now + 3.0
		while clock.now < until and broken.is_empty():
			await physics_frames(1)
		if not broken.is_empty():
			broke_at = float(broken[0][0])
		check(not broken.is_empty() and broken[0][1] == StringName(way), "§7a.4 the shield breaks: %s (%s)" % [broken, way])
		if broke_at > 0.0:
			while clock.now - broke_at < 0.1 and not _b.is_stunned():
				await physics_frames(1)
			var from := clock.now
			while clock.now - from < 4.0 and _b.is_stunned():
				await physics_frames(1)
			check_near(clock.now - broke_at, 2.0, "§7a.4 and she is stunned 2 s (%s)" % way, 4.0 * TICK)
		await finish()
	return true


## Rules 8c.4 (task 10; 58b3cbc, R-46): a creep knocked into her faster than 6 m/s
## breaks the shield - by any push, the strong strike too; one that touches her
## slower does not.
func test_the_shield_breaks_from_6_mps_the_strike_s_creep_too_a_slow_one_not() -> bool:
	for way in ["slow", "strike"]:
		await _concierge(7105 if way == "slow" else 7106, 1000.0, {&"grab/enabled": 0.0, &"drum/preset": 7.0})
		check(await _wait_shield(30.0), "control (%s): she raised her shield" % way)
		var toward := flat(player.global_position - _b.global_position).normalized()
		if toward.length() < 0.5:
			toward = Vector3.LEFT
		if way == "slow":
			# 0.3 m between the bodies, 5 m/s at her: it slides 0.42 m - into her body,
			# at under 3 m/s.
			var creep := spawn(&"creep", _b.global_position + toward * 2.0)
			var stepped := clock.now + 1.5
			while not creep.is_active() and clock.now < stepped:
				await physics_frames(1)
			creep.global_position = _b.global_position + toward * (_b.body_radius + creep.body_radius + 0.3)
			creep.clear_knockback()
			await physics_frames(1)
			var start := creep.global_position
			creep.apply_knockback(-toward * 5.0)
			await game_seconds(1.0)
			check(flat_distance(creep.global_position, start) > 0.2, "control: the slow creep moved into her")
			check(broken.is_empty(), "§8c.4/§2.14 a creep slower than 6 m/s does not break the shield: %s" % [broken])
		else:
			# The hero 1.6 m beyond a creep 2.5 m from her: the strike (16 m/s) sends it in.
			var creep := spawn(&"creep", _b.global_position + toward * 2.5)
			var until := clock.now + 1.5
			while not creep.is_active() and clock.now < until:
				await physics_frames(1)
			creep.global_position = _b.global_position + toward * 2.5
			creep.clear_knockback()
			place_player(creep.global_position + toward * 1.6)
			aim(-toward)
			await physics_frames(2)
			await tap(&"grab")
			var wait := clock.now + 1.5
			while clock.now < wait and broken.is_empty():
				await physics_frames(1)
			check(not hits_on(creep).is_empty(), "control: the strike landed on the creep")
			check(not broken.is_empty(), "§8c.4 the creep the strike sent into her breaks the shield")
		await finish()
	return true


## Rules 8c.12 (3ab9ddb): in the loop at psychosis 75 her whistle brings phantoms
## within her limit of creeps (`boss/creeps_max`; 6 here); the wave of her shield
## («проверка документов») never has one. On `psychosis/ladder` 0 (TestCase's pin): the
## phantoms of 70+ the old rules' 3-4 a whistle, their knobs gone (§8яу.41, batch 58).
func test_her_whistle_brings_phantoms_within_8_never_in_the_shield_wave() -> bool:
	# Her first combo «Обход» with its whistle (as in test_her_crowd_and_her_keys): her check held off for
	# her crowd's 15 s, then let come (her next combo «Проверка», never «Обход» twice running).
	await _concierge(7107, 1000.0, {&"drum/preset": 7.0, &"grab/enabled": 0.0, &"boss/creeps_max": 6.0,
		&"boss/concierge/check_first": NO_CHECK})
	drum.call(&"set_psychosis_total", 75.0)
	var shield := _meta("SHIELD_META")
	var seen: Dictionary = {}
	var most := 0
	var batches: Array[int] = []
	var batch_at := -10.0
	var in_shield := 0
	var shield_seen := false
	var crowd_till := clock.now + 15.0
	var check_let := false
	var until := clock.now + 45.0
	while clock.now < until:
		await physics_frames(1)
		place_player(_hero_at)
		drum.call(&"set_psychosis_total", 75.0)
		var all: Array[Enemy] = []
		for enemy in tree.get_nodes_in_group(Enemy.GROUP):
			if enemy is Enemy and enemy != _b and main.is_ancestor_of(enemy) and not (enemy as Enemy).health.is_dead():
				all.append(enemy as Enemy)
		most = maxi(most, all.size())
		for enemy in all:
			if enemy.has_meta(shield):
				shield_seen = true
				if enemy.has_meta(&"phantom"):
					in_shield += 1
			if not enemy.has_meta(&"phantom") or seen.has(enemy.get_instance_id()):
				continue
			seen[enemy.get_instance_id()] = true
			if clock.now - batch_at > 1.5:
				batches.append(0)
			batches[-1] += 1
			batch_at = clock.now
		# 15 s of her crowd as it comes; then room for the next whistles and the
		# shield (as _wait_shield): her plain creeps and phantoms thinned once seen.
		if clock.now < crowd_till:
			continue
		if not check_let:
			# Her wait of this turn read check_first as it began (Boss._check_wait): run down to now.
			check_let = true
			unknob(&"boss/concierge/check_first")
			check(_b.get(&"_check_wait") != null, "control: her check's wait (Boss._check_wait)")
			_b.set(&"_check_wait", 0.0)
		for enemy in all:
			if not enemy.has_meta(shield) and enemy.is_active():
				kill(enemy)
	check(not batches.is_empty(), "§8c.12 (3ab9ddb) her whistle brings phantoms at psychosis 75")
	for count in batches:
		check(count <= 4, "§8c.12 at 70+ 3-4 phantoms a whistle at most: %s" % [batches])
	check(most <= 6, "§8c.12 (3ab9ddb) her creeps with the phantoms never over her limit (6 here): %d" % most)
	check(shield_seen, "control: her shield's wave came")
	check_eq(in_shield, 0, "§8c.12 (3ab9ddb) no phantom in the wave of her shield")
	await finish()
	return true


## No shield in the last 5 s of her turn. Her first check brought to 2 s in
## (boss/concierge/check_first; with its windup and room the shield stands about 4.2 s
## in or later): a turn of 14 s has it (control), a turn of 6 s has none. At her switch the shield falls with no stun and her
## creeps leave by the doors in 2 s.
func test_no_shield_late_in_her_turn_and_at_her_switch_it_falls_and_her_creeps_leave() -> bool:
	for row: Array in [[14.0, true], [6.0, false]]:
		await _concierge(7105 + int(row[0]), row[0], {&"boss/concierge/check_first": 2.0})
		var started := clock.now
		var until := clock.now + float(row[0]) + 2.0
		while clock.now < until and _b.get(&"persona") == &"concierge":
			place_player(_hero_at)
			_thin_her_crowd()
			await physics_frames(1)
		var late := raised.filter(func(t: float) -> bool: return t - started > float(row[0]) - 5.0)
		if row[1]:
			check(not raised.is_empty(), "control: in a turn of 14 s her shield comes: %s" % [raised.map(func(t: float) -> float: return t - started)])
		else:
			check(raised.is_empty(), "§7a.4 no shield in the last 5 s of her turn (a turn of 6 s, the check due at 2 s): raised at %s" % [raised.map(func(t: float) -> float: return t - started)])
		check(late.is_empty(), "§7a.4 never in the last 5 s: %s" % [late.map(func(t: float) -> float: return t - started)])
		await finish()
	# A long turn with the shield up, then her switch by the timer.
	await _concierge(7106)
	check(await _wait_shield(30.0), "control: she raised her shield")
	await game_seconds(0.5)
	var hers: Array[Enemy] = _her_creeps()
	check(not hers.is_empty(), "control: her creeps are out")
	_b.set(&"_switch_left", 0.05)
	var waited := clock.now + 3.0
	while clock.now < waited and _b.get(&"persona") == &"concierge" and not bool(_b.call(&"is_glitching")):
		await physics_frames(1)
	var switched := clock.now
	await physics_frames(2)
	check(not broken.is_empty() and broken[-1][1] == &"change", "§7a.5 at her switch the shield falls: %s" % [broken])
	# The very creeps out at the switch, watched till they are gone through the doors.
	var gone := -1.0
	while clock.now - switched < 5.0 and gone < 0.0:
		await physics_frames(1)
		if hers.all(func(c: Variant) -> bool: return not is_instance_valid(c) or not (c as Node).is_inside_tree()):
			gone = clock.now - switched
	check(gone >= 0.0 and gone <= 2.0 + 0.3, "§7a.5 her creeps leave by the doors in 2 s: %.2f s" % gone)
	while bool(_b.call(&"is_glitching")) and clock.now - switched < 6.0:
		await physics_frames(1)
	await physics_frames(3)
	check(not _b.is_stunned(), "§7a.5 the shield fallen at the switch stuns her not")
	await finish()
	return true
