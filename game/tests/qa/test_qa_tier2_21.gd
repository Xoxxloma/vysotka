## Acceptance, rules 8s (task 21, idea 3, D-060) with the critic's 8s.12 (bb6294d): tier 2
## «Цеха», slice A - the run through two tiers (game-developer's 02016e5).
## 1: the Trio's win leads on from the first run (8ya-g.2; it was: the first win ended the run,
##    8н.12) - the stairs, tier 2 (reached at her fall, 8ya-g.4), its boss's stand-in the end.
##    run/tiers 1 the old way (TestCase pins it for every test - the old acceptance unchanged).
## 2 with 12: the stairs - no fight, a rest as the middle one: t2/stair_heal 50 (not
##    tier/rest_heal), what psychosis piled up halved; E at the way up - tier 2's room 1.
## 3 with 12: tier 2 8-9 rooms, 1 fork; the record's paths workshop / cable / store.
## 6 with 12: on tier 2 only - the creep's health x1.15, the other roles' x1.3, their damage
##    x1.2, a room's scrap x1.5.
## 7: health, the drum's modules, psychosis, the run's scrap carried over; R-51 (her fall
##    clears psychosis) at the run's last boss only.
## 8: «Ярус 2 · Цеха» on the HUD and in the summary; «комнат N» - the rooms of the whole run.
## 9: the record - each room's tier, each tier's time, the tier of a death.
## 12: the stand-in - the brigadier (an elite brute) in wave 3, no other elite; the end when
##    all are down, not at his fall.
## Slices B (the belt, the press) and C (the forms, the kits, the haze, the lines) - their own
## tests with their code.
## The code by name (game-developer): Tiers, run/tiers, run/start_tier, director.room_info(),
## summary(), basement_exit(), RunLog.snapshot().
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name Tiers"
const TIER2 := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
}
## The enemies' damage off (not in the test of tier 2's numbers: a knob's SET would stand
## over tier 2's multiplier).
const HARMLESS := {&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0}
const HUD_STAIRS := "Ярус 2 · Цеха · лестница"
const HUD_ROOM_1 := "^Ярус 1 · комната (\\d+)/(\\d+)"
const HUD_ROOM_2 := "^Ярус 2 · Цеха · комната (\\d+)/(\\d+)"
const SUMMARY_2 := "^Ярус 2 · Цеха · комнат (\\d+) · лом \\+(\\d+) · психоз (\\d+)$"
## 8s.12: tier 2 is 8-9 rooms (the stairs, room 0, out of the count) with 1 fork.
const ROOMS_MIN := 8
const ROOMS_MAX := 9
const STAIR_HEAL := 50.0
## 8c (R-51), 8s.2: a rest in the middle halves what psychosis piled up.
const REST_SHARE := 0.5
const CREEP_HP := 1.15
const ROLE_HP := 1.3
const DAMAGE := 1.2
const SCRAP := 1.5
## 8c.12: a room's scrap by its type (psychosis under 40). Not the skirmish: §8а - it may pay a
## scrap reward of its path at once besides.
const ROOM_SCRAP := {&"fight": 10, &"horde": 15, &"elite": 20}
const ROLE_PATHS: Dictionary[StringName, String] = {
	&"creep": "res://enemies/creep.tscn", &"shooter": "res://enemies/shooter.tscn",
	&"support": "res://enemies/support.tscn", &"brute": "res://enemies/brute.tscn",
	&"jumper": "res://enemies/jumper.tscn", &"kamikaze": "res://enemies/kamikaze.tscn",
}
const RECORD_PATHS: Array[String] = ["workshop", "cable", "store"]

var _ended: Array = []


func _fresh_meta(tier_reached: int) -> void:
	MetaStore.path = qa_meta_path("tier2_21")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	# A game begun: one return.
	MetaStore.add_story_return()
	if tier_reached >= 2:
		MetaStore.reach_tier(tier_reached)
		MetaStore.set_breakthroughs(1)


func _done() -> void:
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	if ResourceLoader.exists("res://story/story_director.gd"):
		(load("res://story/story_director.gd") as GDScript).set(&"pending_summary", {})


func _start(run_seed: int, knobs: Dictionary, harmless: bool = true) -> void:
	_ended = []
	var all := TIER2.duplicate()
	if harmless:
		all.merge(HARMLESS, true)
	all.merge(knobs, true)
	await start_main(run_seed, all)
	no_hit_stop()
	catch_restarts()
	director.run_ended.connect(func(summary: Dictionary) -> void: _ended.append(summary))


func _hud() -> String:
	return overlay.hud.get_room_text()


static func _match(pattern: String, text: String) -> RegExMatch:
	return RegEx.create_from_string(pattern).search(text)


## The Trio of the room (the enemy with a persona).
func _her() -> Node3D:
	for enemy in waves.get_enemies():
		if is_instance_valid(enemy) and enemy.get(&"persona") != null:
			return enemy
	return null


## She falls for real (her health to nought, her creeps killed): true when Events.boss_fell came.
func _her_fall() -> bool:
	var fell_now: Array[bool] = [false]
	var on_fell := func(_boss: Node3D) -> void: fell_now[0] = true
	Events.boss_fell.connect(on_fell)
	var steps := 0
	while not fell_now[0] and steps < 60 * 25:
		var boss := _her()
		if boss != null and steps % 30 == 0:
			_down(boss)
		for enemy in waves.get_enemies():
			if enemy != boss and is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
				kill(enemy)
		await physics_frames(1)
		steps += 1
	Events.boss_fell.disconnect(on_fell)
	await physics_frames(10)
	return fell_now[0]


## Her health to nought (her own `health`, or a Health child), while she has some.
func _down(enemy: Node) -> void:
	var health: Variant = enemy.get(&"health")
	if not (health is Health) and enemy.has_node(^"Health"):
		health = enemy.get_node(^"Health")
	if health is Health and (health as Health).hp > 0.0:
		(health as Health).invulnerable = false
		(health as Health).apply_hit(HitInfo.make((health as Health).hp + 10000.0, HitInfo.KIND_MELEE, player))


func _open_doors() -> Array[StringName]:
	var out: Array[StringName] = []
	for door in arena.get_doors():
		if door.is_open():
			out.append(door.kind)
	return out


## The run on its way out of her room: through her room's open door.
func _out_of_her_room() -> bool:
	var kinds := _open_doors()
	return not kinds.is_empty() and await walk_through(kinds[0])


## E at the stairs' way up (BasementExit, as the shelter's door): true in tier 2's room 1.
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
	while int(director.run.room) == 0 and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return int(director.run.level) == 2 and int(director.run.room) == 1


## On the stairs before tier 2 (run/start_tier 2), then up to its room 1.
func _to_tier_2_room_1(run_seed: int, knobs: Dictionary = {}, harmless: bool = true) -> bool:
	var all := knobs.duplicate()
	all[&"run/start_tier"] = 2.0
	await _start(run_seed, all, harmless)
	await physics_frames(5)
	check_eq(_hud(), HUD_STAIRS, "control: run/start_tier 2 - the run on the stairs")
	return await _up_the_stairs()


## The open path doors now (a fork: two or more).
func _path_doors() -> Array[StringName]:
	var out: Array[StringName] = []
	for kind in _open_doors():
		if kind in [Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT] and not out.has(kind):
			out.append(kind)
	return out


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_FLATS", "KIND_VENT", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## 1 as 8ya-g.2 changed it (the author: a breakthrough is a pass of the whole game): the first win
## over the Trio leads on - no end, her room's door to the stairs; the shelter's tier-2 lock
## opens at her fall (tier_reached 2, 8ya-g.4 as 59b961d set it). (It was: the first win ended
## the run and opened tier 2.)
func test_the_trio_s_first_win_still_ends_the_run() -> bool:
	if not awaits_text(MARK, "rules 8s.1: the run through two tiers"):
		return true
	_fresh_meta(1)
	await _start(21101, {&"run/start_at_boss": 1.0, &"player/max_hp": 100000.0})
	check_eq(MetaStore.tier_reached(), 1, "control: a fresh save - tier 2 not reached yet")
	check(await _her_fall(), "control: she fell")
	await physics_frames(10)
	check(int(director.state) != int(RunDirector.State.VICTORY), "§8яг.2 the first win over the Trio leads on, not the end")
	check(_ended.is_empty(), "§8яг.2 no end of the run at her fall")
	check_eq(MetaStore.tier_reached(), 2, "§8яг.4 (59b961d) the shelter's tier-2 lock open at her fall (tier_reached 2)")
	check(await _out_of_her_room(), "§8яг.2 her room's door open after the first win: %s" % [_open_doors()])
	check(await _up_the_stairs(), "§8яг.2 the stairs and E - tier 2 from the first run")
	await _done()
	return true


## 1, 2, 7 (R-51), 8: a win with tier 2 open - no end; her psychosis kept; the stairs: no
## fight, «Ярус 2 · Цеха · лестница», heals 50 (not tier/rest_heal), psychosis piled up
## halved, the doors shut, E at the way up - room 1 of tier 2, 8-9 rooms; health, the
## modules, psychosis and the scrap carried.
func test_a_win_after_goes_up_the_stairs_to_tier_2() -> bool:
	if not awaits_text(MARK, "rules 8s.1-2: the stairs"):
		return true
	_fresh_meta(2)
	await _start(21102, {&"run/start_at_boss": 1.0, &"player/max_hp": 400.0, &"tier/rest_heal": 17.0})
	player.health.invulnerable = true
	drum.call(&"set_psychosis_total", 60.0)
	var piled := float(drum.psychosis.accumulated)
	check(piled > 1.0, "control: psychosis piled up: %.1f" % piled)
	check(await _her_fall(), "control: she fell")
	await physics_frames(10)
	check(int(director.state) != int(RunDirector.State.VICTORY), "§8с.1 a win with tier 2 open: not the end")
	check(_ended.is_empty(), "§8с.1 no end of the run at her fall")
	check_near(float(drum.psychosis.accumulated), piled, "§8с.7 (R-51 at the run's last boss only) her fall keeps psychosis", 0.5)
	# Hurt before the stairs: their heal measured.
	player.health.invulnerable = false
	player.set_casing(0)
	player.health.apply_hit(HitInfo.make(220.0, HitInfo.KIND_AREA))
	await physics_frames(2)
	var hp := player.health.hp
	check(hp <= player.health.max_hp - STAIR_HEAL - 1.0, "control: the hero hurt: %.0f of %.0f" % [hp, player.health.max_hp])
	var modules := drum.drum.module_ids()
	var scrap := int(director.run.scrap)
	var heals := healed.size()
	var said_before := captions.size()
	check(await _out_of_her_room(), "§8с.1 her room's door open after the win: %s" % [_open_doors()])
	await physics_frames(10)
	# §8с.13 (the critic's play-review): the rest's banner with what was healed and taken off.
	var rest := ""
	for i in range(said_before, captions.size()):
		if captions[i].begins_with("ОТДЫХ"):
			rest = captions[i].get_slice("|", 0)
	check(_match("здоровье \\+50", rest) != null and _match("психоз [−-]\\d+", rest) != null, "§8с.13 the stairs' banner «ОТДЫХ: здоровье +N, психоз −N»: «%s»" % rest)
	check_eq(_hud(), HUD_STAIRS, "§8с.7 the stairs: «Ярус 2 · Цеха · лестница»")
	check(int(director.state) != int(RunDirector.State.FIGHT) and waves.get_enemies().is_empty(), "§8с.2 the stairs: no fight")
	check_near(player.health.hp - hp, STAIR_HEAL, "§8с.12 the stairs heal t2/stair_heal 50, not tier/rest_heal", 0.5)
	check(Array(healed.slice(heals)).has(STAIR_HEAL), "§8с.12 the heal of 50 told: %s" % [healed.slice(heals)])
	check_near(float(drum.psychosis.accumulated), piled * REST_SHARE, "§8с.2 the stairs halve what psychosis piled up", 0.5)
	check_eq(drum.drum.module_ids(), modules, "§8с.7 the drum's modules carried")
	check_eq(int(director.run.scrap), scrap, "§8с.7 the run's scrap carried")
	await game_seconds(2.0)
	check(waves.get_enemies().is_empty(), "§8с.2 no enemy comes on the stairs")
	check(_open_doors().is_empty(), "§8с.2 the way up shut (E only): %s" % [_open_doors()])
	var hp_up := player.health.hp
	check(await _up_the_stairs(), "§8с.2 E at the way up - tier 2's room 1")
	var line := _match(HUD_ROOM_2, _hud())
	check(line != null, "§8с.8 tier 2's room: «Ярус 2 · Цеха · комната N/M»: «%s»" % _hud())
	if line != null:
		check_eq(int(line.get_string(1)), 1, "§8с.2 room 1 of tier 2")
		var rooms := int(line.get_string(2))
		check(rooms >= ROOMS_MIN and rooms <= ROOMS_MAX, "§8с.12 tier 2 is 8-9 rooms: %d" % rooms)
	check_near(player.health.hp, hp_up, "§8с.7 health carried into tier 2", 0.5)
	await _done()
	return true


## 6 with 12: the numbers of tier 2 on it only - health x1.15 the creep, x1.3 the other
## roles, damage x1.2 (the creep's hit on the hero), measured on a spawned one of each in
## room 1 of tier 1 and of tier 2.
func test_tier_2_s_numbers_on_tier_2_only() -> bool:
	if not awaits_text(MARK, "rules 8s.6: tier 2's numbers"):
		return true
	_fresh_meta(2)
	var hp_1 := {}
	await _start(21103, {&"player/max_hp": 100000.0}, false)
	await stage()
	hp_1 = _spawned_health()
	var hit_1 := await _a_creep_s_hit()
	await finish()
	check(await _to_tier_2_room_1(21104, {&"player/max_hp": 100000.0}, false), "control: in tier 2's room 1")
	await stage()
	var hp_2 := _spawned_health()
	var hit_2 := await _a_creep_s_hit()
	for role: StringName in ROLE_PATHS:
		var wanted := CREEP_HP if role == &"creep" else ROLE_HP
		var before := float(hp_1.get(role, 0.0))
		check(before > 0.0, "control: %s's health on tier 1: %.1f" % [role, before])
		if before > 0.0:
			check_near(float(hp_2.get(role, 0.0)) / before, wanted, "§8с.12 %s's health on tier 2 x%.2f: %.1f of %.1f" % [role, wanted, float(hp_2.get(role, 0.0)), before], 0.005)
	check(hit_1 > 0.0, "control: a creep's hit on tier 1: %.1f" % hit_1)
	if hit_1 > 0.0:
		check_near(hit_2 / hit_1, DAMAGE, "§8с.6 the enemies' damage on tier 2 x1.2: %.2f of %.2f" % [hit_2, hit_1], 0.01)
	await _done()
	return true


## One of each role spawned standing: their health, by role.
func _spawned_health() -> Dictionary:
	var out := {}
	var at := 0
	for role: StringName in ROLE_PATHS:
		var enemy := (load(ROLE_PATHS[role]) as PackedScene).instantiate() as Enemy
		enemy.setup(null, arena.nav)
		enemy.position = Vector3(-6.0 + 2.5 * at, 0.0, -4.0)
		waves.add_child(enemy)
		at += 1
		out[role] = (enemy.get_node(^"Health") as Health).max_hp
		enemy.queue_free()
	return out


## A creep beside the hero, hunting him: its first hit's amount (0 if none in 6 s).
func _a_creep_s_hit() -> float:
	player.set_casing(0)
	var from := player_hits.size()
	spawn(&"creep", player.global_position + Vector3(1.2, 0.0, 0.0), true)
	var until := clock.now + 6.0
	while player_hits.size() == from and clock.now < until:
		await physics_frames(1)
	return player_hits[from].amount if player_hits.size() > from else 0.0


## 3 with 12, 6, 9: tier 2 walked from the stairs to its boss's stand-in - 8-9 rooms, one
## fork; room 1's scrap x1.5; the record: each room's tier 2, the paths workshop / cable /
## store.
func test_tier_2_s_plan_its_fork_its_scrap_and_record() -> bool:
	if not awaits_text(MARK, "rules 8s.3: tier 2's plan"):
		return true
	_fresh_meta(2)
	check(await _to_tier_2_room_1(21105, {&"player/max_hp": 100000.0}), "control: in tier 2's room 1")
	var first := _match(HUD_ROOM_2, _hud())
	var planned := int(first.get_string(2)) if first != null else 0
	var forks := 0
	var walked := 0
	for room in 14:
		await physics_frames(3)
		walked += 1
		if director.state == RunDirector.State.FIGHT:
			await clear_room(150.0)
		await physics_frames(5)
		if _path_doors().size() >= 2:
			forks += 1
		if int(director.state) == int(RunDirector.State.VICTORY) or not _ended.is_empty():
			break
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
	check(planned >= ROOMS_MIN and planned <= ROOMS_MAX, "§8с.12 tier 2 is 8-9 rooms: %d" % planned)
	check_eq(walked, planned, "§8с.12 its rooms walked to the end: %d of %d" % [walked, planned])
	check_eq(forks, 1, "§8с.12 one fork on tier 2")
	check(int(director.state) == int(RunDirector.State.VICTORY) and _ended.size() == 1, "§8с.1 the run's end at tier 2's boss")
	var log := (main.get(&"run_log") as RunLog).snapshot()
	var rooms: Array = log.get("rooms", [])
	var paths: Array[String] = []
	for row: Dictionary in rooms:
		if int(row.get("room", -1)) == 0:
			continue
		check_eq(int(row.get("tier", 0)), 2, "§8с.9 room %s's tier in the record" % row.get("room", "?"))
		var path := String(row.get("path", ""))
		if not path.is_empty() and not paths.has(path):
			paths.append(path)
	check(not paths.is_empty() and paths.all(func(p: String) -> bool: return RECORD_PATHS.has(p)), "§8с.3, §8с.9 tier 2's paths in the record workshop / cable / store: %s" % [paths])
	await _done()
	return true


## 6: a fighting room's scrap on tier 2 x1.5 (§8б.17's by its type; run/rewards 1, as the game
## comes) - room 1 of tier 2 of the first seed whose room 1 is a fight, a horde or an elite.
func test_a_room_s_scrap_on_tier_2() -> bool:
	if not awaits_text(MARK, "rules 8s.6: tier 2's scrap"):
		return true
	_fresh_meta(2)
	var measured := false
	for run_seed in range(21130, 21140):
		# §8б's rewards (its room scrap) with the presets that have them - the loop's, as the game comes.
		check(await _to_tier_2_room_1(run_seed, {&"player/max_hp": 100000.0, &"run/rewards": 1.0, &"drum/preset": 7.0, &"psychosis/bonus_max": 0.0}), "control: tier 2's room 1 (seed %d)" % run_seed)
		var type := StringName(director.room_info().get("type", &""))
		if ROOM_SCRAP.has(type) and float(drum.call(&"psychosis_total")) < 40.0:
			var scrap := int(director.run.scrap)
			await clear_room(150.0)
			await physics_frames(5)
			var base := float(ROOM_SCRAP[type])
			var got := int(director.run.scrap) - scrap
			check(got == floori(base * SCRAP) or got == ceili(base * SCRAP), "§8с.6 a %s's scrap on tier 2 x1.5 (%d): %d" % [type, int(base), got])
			measured = true
		await finish()
		if measured:
			break
	check(measured, "control: a fighting room's scrap measured")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	return true


## 12, 8, 9: the boss's stand-in - a horde, the brigadier (an elite loader since 8ya-v.2, a brute
## before) in wave 3, no other
## elite; his fall alone does not end it; all down - the end: «Ярус 2 · Цеха» on the end
## screen, the summary's tier 2 and «Цеха», the record's tier 2 and its time.
func test_the_stand_in_ends_when_all_are_down() -> bool:
	if not awaits_text(MARK, "rules 8s.12: the boss's stand-in"):
		return true
	_fresh_meta(2)
	await _start(21106, {&"run/start_tier": 2.0, &"run/start_at_boss": 1.0, &"player/max_hp": 100000.0})
	await physics_frames(5)
	var elites: Array = []
	var brigadier: Node3D = null
	var held_from := -1.0
	var others := 0
	var ended_early := false
	var seen := elites_spawned.size()
	var until := clock.now + 180.0
	while director.state == RunDirector.State.FIGHT and clock.now < until:
		await physics_frames(1)
		if elites_spawned.size() > seen:
			var wave := _match("волна (\\d+)/(\\d+)", _hud())
			for i in range(seen, elites_spawned.size()):
				var elite: Variant = elites_spawned[i]
				var role := ""
				if is_instance_valid(elite):
					role = String((elite as Node).get_script().resource_path).get_file()
					if brigadier == null:
						brigadier = elite
				elites.append([int(wave.get_string(1)) if wave != null else -1, role])
			seen = elites_spawned.size()
		# His fall first, the rest alive 2 s: not the end yet.
		if brigadier != null and held_from < 0.0 and is_instance_valid(brigadier):
			for enemy in waves.get_enemies():
				if enemy != brigadier and is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
					others += 1
			kill(brigadier)
			held_from = clock.now
		if held_from >= 0.0 and clock.now - held_from < 2.0:
			if not _ended.is_empty():
				ended_early = true
			continue
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
				kill(enemy)
	check_eq(elites.size(), 1, "§8с.12 one elite in the stand-in: %s" % [elites])
	if not elites.is_empty():
		check_eq(int(elites[0][0]), 3, "§8с.12 the brigadier in wave 3: %s" % [elites])
		# Rules 8ya-v.2 (task 24): no tier 1 enemy on tier 2 - the brute's slot is the loader's,
		# the stand-in's brigadier an elite loader (it was an elite brute, §8с.1).
		var brigadier_role := "loader" if code_holds("class_name Loader") else "brute"
		check(String(elites[0][1]).begins_with(brigadier_role), "§8с.1, §8яв.2 the brigadier an elite %s: %s" % [brigadier_role, elites])
	check(held_from >= 0.0 and others > 0, "control: the brigadier down with others alive: %d" % others)
	check(not ended_early, "§8с.12 his fall alone is not the end")
	check_eq(int(director.state), int(RunDirector.State.VICTORY), "§8с.12 all down - the end of the run")
	check_eq(_ended.size(), 1, "§8с.1 the run ended once")
	var summary := director.summary()
	check_eq(int(summary.get("tier", 0)), 2, "§8с.8 the summary's tier 2")
	check_eq(String(summary.get("tier_name", "")), "Цеха", "§8с.8 «Цеха»")
	if overlay.get(&"end_screen") != null and bool(overlay.end_screen.call(&"is_open")):
		check(String(overlay.end_screen.call(&"get_text")).contains("Ярус 2 · Цеха"), "§8с.8 «Ярус 2 · Цеха» on the end screen: %s" % String(overlay.end_screen.call(&"get_text")).replace("\n", " | "))
	var result: Dictionary = (main.get(&"run_log") as RunLog).snapshot().get("result", {})
	check_eq(int(result.get("tier", 0)), 2, "§8с.9 the record: the run ended on tier 2")
	var tier_sec: Dictionary = result.get("tier_sec", {})
	check(float(tier_sec.get("2", 0.0)) > 0.0, "§8с.9 the record: tier 2's time: %s" % [tier_sec])
	await _done()
	return true


## 1, 7, 8, 9: a death on tier 2 after her - the summary over the shelter «Ярус 2 · Цеха · комнат
## N · …», N the rooms of the whole run (tier 1's and tier 2's: a death in its room 2 - one
## more than tier 1); the record: the death's tier 2, each tier's time, the rooms' tiers.
func test_a_death_on_tier_2_its_summary_and_record() -> bool:
	if not awaits_text(MARK, "rules 8s.8-9: the summary and the record"):
		return true
	_fresh_meta(2)
	var knobs := {&"story/intro": 1.0, &"run/end_screen": 0.0, &"run/basement": 0.0, &"run/start_at_boss": 1.0, &"player/max_hp": 400.0}
	await _start(21107, knobs)
	var at_her := _match(HUD_ROOM_1, _hud())
	var tier_1 := int(at_her.get_string(2)) if at_her != null else 0
	check(tier_1 > 0, "control: tier 1's rooms on the HUD: «%s»" % _hud())
	player.health.invulnerable = true
	check(await _her_fall(), "control: she fell")
	check(await _out_of_her_room(), "control: on to the stairs")
	await physics_frames(5)
	check(await _up_the_stairs(), "control: tier 2's room 1")
	await clear_room(150.0)
	await physics_frames(5)
	var kind := _a_door()
	check(kind != &"" and await walk_through(kind), "control: on to tier 2's room 2")
	await physics_frames(5)
	player.health.invulnerable = false
	drum.call(&"set_psychosis_total", 33.0)
	knob(&"player/hurt_invuln", 0.0)
	var hit := HitInfo.new()
	hit.amount = player.health.hp + 1000.0
	player.health.apply_hit(hit)
	var waited := 0
	while _ended.is_empty() and waited < 60 * 5:
		await physics_frames(1)
		waited += 1
	await physics_frames(2)
	check_eq(_ended.size(), 1, "control: the run ended at the death")
	var log := (main.get(&"run_log") as RunLog).snapshot()
	var death: Dictionary = {}
	for event: Dictionary in log.get("events", []):
		if String(event.get("type", "")) == "death":
			death = event
	check_eq(int(death.get("tier", 0)), 2, "§8с.9 the record: the death's tier 2: %s" % [death])
	var tier_sec: Dictionary = (log.get("result", {}) as Dictionary).get("tier_sec", {})
	check(float(tier_sec.get("1", 0.0)) > 0.0 and float(tier_sec.get("2", 0.0)) > 0.0, "§8с.9 the record: each tier's time: %s" % [tier_sec])
	var tiers_seen: Array[int] = []
	for row: Dictionary in log.get("rooms", []):
		if not tiers_seen.has(int(row.get("tier", 0))):
			tiers_seen.append(int(row.get("tier", 0)))
	check(tiers_seen.has(1) and tiers_seen.has(2), "§8с.9 the record: the rooms' tiers 1 and 2: %s" % [tiers_seen])
	# The shelter after the death (the game asks for its scene again - built here).
	var back := knobs.duplicate()
	back.merge(TIER2, false)
	back[&"run/start_at_boss"] = 0.0
	back[&"run/basement"] = 1.0
	var steps := 0
	while restarts.is_empty() and steps < 60 * 10:
		await physics_frames(1)
		steps += 1
	check(not restarts.is_empty(), "control: the shelter asked for after the death")
	if not restarts.is_empty():
		await reload(restarts[restarts.size() - 1], back)
		var plate: Object = null
		steps = 0
		while steps < 60 * 5:
			var story: Object = director.call(&"story") if director.has_method(&"story") else null
			plate = story.get(&"plate") if story != null else null
			if plate != null and bool(plate.call(&"is_open")):
				break
			await physics_frames(1)
			steps += 1
		check(plate != null and bool(plate.call(&"is_open")), "§8н.8 the summary over the shelter")
		if plate != null:
			var text := String(plate.call(&"text"))
			var found := _match(SUMMARY_2, text)
			check(found != null, "§8с.8 «Ярус 2 · Цеха · комнат N · лом +N · психоз N»: «%s»" % text)
			if found != null:
				# Her room and tier 2's room 1 cleared at least; the rooms skipped by
				# run/start_at_boss - as the game counts them (NOTE).
				var done := int(found.get_string(1))
				check(done >= 2, "§8с.8 «комнат N» the whole run's, tier 1's in it: %d" % done)
				print("NOTE §8с.8 «комнат %d» after tier 1 of %d rooms (run/start_at_boss) and tier 2's room 1" % [done, tier_1])
				check_eq(int(found.get_string(3)), 33, "§8н.8 the psychosis at the run's end")
	await _done()
	return true


## 1: run/tiers 1 - the old way: a win with tier 2 open still ends the run with her.
func test_run_tiers_1_ends_the_run_with_her() -> bool:
	if not awaits_text(MARK, "rules 8s.1: run/tiers 1"):
		return true
	_fresh_meta(2)
	await _start(21108, {&"run/tiers": 1.0, &"run/start_at_boss": 1.0, &"player/max_hp": 100000.0})
	check(await _her_fall(), "control: she fell")
	await physics_frames(10)
	check_eq(int(director.state), int(RunDirector.State.VICTORY), "§8с.1 run/tiers 1: her fall ends the run")
	check_eq(_ended.size(), 1, "§8с.1 run/tiers 1: the run ended once")
	await _done()
	return true
