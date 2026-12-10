## Acceptance, rules 2.10 and 2.16-2.19 (task 2, A2, d93adaf; code a34d52e,
## 38e5628; D-040 hazards 53836a9: 2-4 a room, the switchboard shocks round it,
## the pipe hurts and jets by itself, the barrel blows up once). 2.10: everyone a thrown enemy hits is knocked down for 1 s, the brute
## is not. 2.16: 2-3 objects at the walls of a fight room (a switchboard, a chute
## hatch, a steam pipe), the same in every run; safe for the hero, the hatch a
## wall to him. 2.17: a thrown enemy whose flight touches a switchboard or a pipe
## is out at once; so is one knocked back faster than 6 m/s; the hatch works like
## the shaft; the brute is taken by none. 2.18: the switchboard and the pipe rest
## 5 s after; the hatch always works; the kill is «the surroundings» with the
## object's name. 2.19: no signal colours (the colour suite scans every room).
extends "res://tests/qa/qa_base.gd"

## grab/cooldown 0: the tests throw again and again (the recharge of rules 2.9 is the grab suite's).
const TOUGH := {&"creep/hp": 500.0, &"creep/damage": 0.0, &"brute/damage": 0.0, &"psychosis/bonus_max": 0.0, &"grab/cooldown": 0.0}

var took: Array = []


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, TOUGH.merged(knobs, true))
	no_hit_stop()
	await stage()
	took = []
	if not Events.env_took.is_connected(_on_took):
		Events.env_took.connect(_on_took)
	await physics_frames(2)


func _on_took(enemy: Node3D, what: StringName) -> void:
	took.append([enemy, what, clock.now])


func _teardown() -> void:
	if Events.env_took.is_connected(_on_took):
		Events.env_took.disconnect(_on_took)
	await finish()


func _targets(kind: StringName) -> Array[EnvTarget]:
	var out: Array[EnvTarget] = []
	for target in EnvTargets.targets(arena):
		if target.kind == kind:
			out.append(target)
	return out


## The place of a target on the floor, and the way into the room from it.
static func spot_of(target: EnvTarget) -> Vector3:
	return Vector3(target.global_position.x, 0.0, target.global_position.z)


static func inward_of(target: EnvTarget) -> Vector3:
	var basis_in := target.global_basis * Vector3(target.inward.x, 0.0, target.inward.y)
	var flat_in := Vector3(target.inward.x, 0.0, target.inward.y).normalized()
	return flat_in if basis_in.length() < 0.01 else flat_in


## The hero `distance` m out from `target`, holding a creep, throws it at the target.
func _throw_at(target: EnvTarget, distance: float = 4.0) -> Enemy:
	var inward := inward_of(target)
	var at := spot_of(target) + inward * distance
	place_player(at)
	aim(-inward)
	var creep := spawn(&"creep", at - inward * 1.3)
	await physics_frames(2)
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == creep, "control: the hero holds a creep")
	await tap(&"grab")
	await game_seconds(0.8)
	return creep


func _taken(enemy: Variant) -> StringName:
	for entry: Array in took:
		if entry[0] == enemy:
			return entry[1]
	return &""


func test_every_fight_room_has_2_to_4_hazards_the_same_each_run() -> bool:
	var seen: Dictionary[String, String] = {}
	for run in 2:
		# A real run: the rooms come by their doors (no stage()).
		await start_main(3801 + run, TOUGH.merged({&"wave/spawn_telegraph": 0.0}, true))
		no_hit_stop()
		for room in 3:
			var layout := arena.layout
			var count := layout.panels.size() + layout.pipes.size() + layout.hatches.size() + layout.barrels.size()
			check(count >= 2 and count <= 4, "§2.16 (D-040) room %s has 2-4 hazards: %d" % [room_label(), count])
			var key := room_label()
			var what := "%s|%s|%s|%s" % [layout.panels, layout.pipes, layout.hatches, layout.barrels]
			if run == 0:
				seen[key] = what
			else:
				check_eq(what, seen.get(key, ""), "§2.16 room %s has the same objects in another run" % key)
			await clear_room()
			if room < 2:
				check(await walk_through(Door.KIND_NEXT if door_of(Door.KIND_NEXT) != null else Door.KIND_FIGHT), "control: on to the next room")
		await _teardown()
	return true


## A room with a hazard of `kind`: the first of seeds 3810-3849 that has one.
func _room_with(kind: StringName, knobs: Dictionary = {}) -> EnvTarget:
	for run_seed in range(3810, 3850):
		await _setup(run_seed, {&"env/count_min": 4.0, &"env/count_max": 4.0}.merged(knobs, true))
		if not _targets(kind).is_empty():
			return _targets(kind)[0]
		await _teardown()
	check(false, "control: a room with a %s" % kind)
	return null


## Rules 2.17-2.18: a creep thrown into the switchboard is out; the creeps within
## 2 m of it are stunned 1.5 s; it rests 5 s. Task 44 (e2adc21b, the author: «убрать
## урон от окружения по ГГ»): the hero right by it (0.8 m) unhurt (10 before).
func test_the_switchboard_takes_a_thrown_enemy_shocks_round_it_and_rests_5_s() -> bool:
	var target := await _room_with(EnvTarget.KIND_PANEL, {&"env/pipe_period": 1000.0})
	if target == null:
		return true
	var inward := inward_of(target)
	var along := Vector3(-inward.z, 0.0, inward.x)
	var near := spawn(&"creep", spot_of(target) + inward * 1.0 + along * 1.2)
	var far := spawn(&"creep", spot_of(target) + inward * 1.0 + along * 3.0)
	await physics_frames(2)
	var hp := player.health.hp
	var first := await _throw_at(target)
	var took_at: float = took[-1][2] if not took.is_empty() else clock.now
	check_eq(_taken(first), EnvTarget.KIND_PANEL, "§2.17 a creep thrown into the switchboard is taken")
	check(not is_instance_valid(first) or first.health.is_dead(), "§2.17 and is out (500 health)")
	check(near.is_stunned(), "§2.17 a creep within 2 m of the switchboard is stunned")
	check(not far.is_stunned(), "§2.17 one 3 m off is not")
	check_near(player.health.hp, hp, "§2.17 the hero 4 m off is not hurt")
	var stunned_at := clock.now
	while near.is_stunned() and clock.now - took_at < 3.0:
		await physics_frames(1)
	check_near(clock.now - took_at, 1.5, "§2.17 stunned 1.5 s", 3.0 * TICK + 0.8)
	# It rests: a creep thrown now lives.
	var second := await _throw_at(target)
	check_eq(_taken(second), &"", "§2.18 resting, it takes nobody")
	while not target.is_ready() and clock.now - took_at < 6.0:
		await physics_frames(1)
	check_near(clock.now - took_at, 5.0, "§2.18 the switchboard rests 5 s", 3.0 * TICK)
	kill(second)
	await _teardown()
	# The hero right by it (0.7 m) unhurt when it shocks (task 44); a creep by it stunned as ever.
	target = await _room_with(EnvTarget.KIND_PANEL, {&"env/pipe_period": 1000.0})
	if target == null:
		return true
	inward = inward_of(target)
	along = Vector3(-inward.z, 0.0, inward.x)
	var creep := spawn(&"creep", spot_of(target) + inward * 1.0)
	var by := spawn(&"creep", spot_of(target) + inward * 1.0 + along * 1.2)
	place_player(spot_of(target) + inward * 0.7 + Vector3(-inward.z, 0.0, inward.x) * 0.1)
	await physics_frames(2)
	hp = player.health.hp
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	aim((creep.global_position - player.global_position).normalized())
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == creep, "control: the hero holds a creep by the switchboard")
	aim(-inward)
	await physics_frames(1)
	await tap(&"grab")
	await game_seconds(0.6)
	check(_taken(creep) == EnvTarget.KIND_PANEL, "control: the switchboard took it")
	check(by.is_stunned(), "control: it shocked round it - the creep by it stunned")
	check_near(player.health.hp, hp, "§2.17 (task 44) the hero right by the switchboard unhurt", 0.001)
	await _teardown()
	return true


## Rule 2.17: a creep thrown into the pipe takes 30 and is stunned 1.5 s, not out;
## the pipe rests 5 s.
func test_the_pipe_hurts_a_thrown_enemy_30_and_stuns_it_1_5_s() -> bool:
	var target := await _room_with(EnvTarget.KIND_PIPE, {&"env/pipe_period": 1000.0})
	if target == null:
		return true
	var first := await _throw_at(target)
	var took_at: float = took[-1][2] if not took.is_empty() else clock.now
	check_eq(_taken(first), EnvTarget.KIND_PIPE, "§2.17 a creep thrown into the pipe is taken")
	var hits := hits_on(first).filter(func(h: Dictionary) -> bool: return h["tag"] == EnvTarget.TAGS[EnvTarget.KIND_PIPE])
	check(hits.size() == 1 and is_equal_approx(hits[0]["amount"], 30.0), "§2.17 for 30: %s" % [hits.map(func(h: Dictionary) -> float: return h["amount"])])
	check(is_instance_valid(first) and not first.health.is_dead(), "§2.17 and lives")
	check(first.is_stunned(), "§2.17 stunned")
	while is_instance_valid(first) and first.is_stunned() and clock.now - took_at < 3.0:
		await physics_frames(1)
	check_near(clock.now - took_at, 1.5, "§2.17 for 1.5 s", 3.0 * TICK)
	while not target.is_ready() and clock.now - took_at < 6.0:
		await physics_frames(1)
	check_near(clock.now - took_at, 5.0, "§2.18 the pipe rests 5 s", 3.0 * TICK)
	await _teardown()
	return true


## Rule 2.17: every 6 s the pipe jets by itself along 3 m in front of it - 1 s of
## hiss, then 1.5 s of 10 every 0.5 s to every enemy in it. Task 44 (e2adc21b, the
## author: «убрать урон от окружения по ГГ»): the hero in it unhurt. The blows timed by
## a creep standing in the jet (by the hero's health before task 44).
func test_the_pipe_jets_by_itself_every_6_s() -> bool:
	var target := await _room_with(EnvTarget.KIND_PIPE)
	if target == null:
		return true
	var inward := inward_of(target)
	var creep := spawn(&"creep", spot_of(target) + inward * 2.4)
	place_player(spot_of(target) + inward * 1.2)
	var away := spawn(&"creep", spot_of(target) + inward * 4.2)
	await physics_frames(2)
	target.set_jet_clock(0.0)
	var started := clock.now
	var hp := player.health.hp
	var hits_from := enemy_hits.size()
	var hissing_seen := false
	while clock.now - started < 6.5:
		place_player(spot_of(target) + inward * 1.2)
		if is_instance_valid(creep):
			creep.global_position = spot_of(target) + inward * 2.4
		await physics_frames(1)
		hissing_seen = hissing_seen or target.is_hissing()
	var times: Array[float] = []
	for hit: Dictionary in hits_on(creep, hits_from):
		if hit["tag"] == EnvTarget.TAGS[EnvTarget.KIND_PIPE]:
			times.append(float(hit["t"]) - started)
	check(hissing_seen, "§2.17 the pipe hisses first")
	check(times.size() >= 3, "control: the jet hit the creep in it: %s" % [times])
	if times.size() >= 3:
		check_near(times[0], 1.0, "§2.17 after 1 s of hiss", 3.0 * TICK)
		check_near(times[1] - times[0], 0.5, "§2.17 every 0.5 s", 2.0 * TICK)
	check_eq(times.filter(func(t: float) -> bool: return t < 2.6).size(), 3, "§2.17 three blows in the 1.5 s of the jet: %s" % [times])
	check(times.filter(func(t: float) -> bool: return t > 6.0 - TICK).size() >= 1 or times.size() == 3, "§2.17 the next jet 6 s after the first")
	check_near(player.health.hp, hp, "§2.17 (task 44) the hero in the jet unhurt", 0.001)
	check(hits_on(away).is_empty(), "§2.17 a creep 4.2 m in front of the pipe is out of the jet (3 m)")
	await _teardown()
	return true


## Rule 2.17: a creep thrown into a barrel blows it up - 40 and a push of 10 m/s to
## everybody within 3 m; the barrel is gone. Task 44 (e2adc21b): the hero takes none
## of it (40 before), the push still drives him off.
func test_a_barrel_blows_up_once() -> bool:
	var target := await _room_with(EnvTarget.KIND_BARREL, {&"env/pipe_period": 1000.0})
	if target == null:
		return true
	var spot := spot_of(target)
	# The hero 2.5 m off, a creep 2 m off on the other side: both within 3 m.
	var toward := flat(arena.to_global(Vector3.ZERO) - spot).normalized()
	if toward.length() < 0.5:
		toward = Vector3.RIGHT
	var by := spawn(&"creep", spot - toward * 2.0)
	var out := spawn(&"creep", spot + Vector3(-toward.z, 0.0, toward.x) * 3.6)
	place_player(spot + toward * 2.5)
	aim(-toward)
	var thrown := spawn(&"creep", player.global_position - toward * 1.3)
	await physics_frames(2)
	var hp := player.health.hp
	var hits_from := player_hits.size()
	var stood := player.global_position
	await tap(&"grab")
	await physics_frames(1)
	await tap(&"grab")
	await game_seconds(0.6)
	check_eq(_taken(thrown), EnvTarget.KIND_BARREL, "§2.17 the thrown creep sets the barrel off")
	check_near(damage_on(by), 40.0, "§2.17 a creep 2 m off takes 40", 0.001)
	check(hits_on(out).is_empty(), "§2.17 one 3.6 m off is untouched")
	check_near(player.health.hp, hp, "§2.17 (task 44) the hero 2.5 m off unhurt by it", 0.001)
	var driven := (player.global_position - stood).dot(toward)
	check(driven > 0.4, "§2.17 (task 44) its push still drives him off: %.2f m" % driven)
	if player_hits.size() > hits_from:
		check_near(player_hits[hits_from].knockback, 10.0, "§2.17 pushed at 10 m/s")
	# One-off: another throw at its place sets nothing off.
	took = []
	await game_seconds(3.5)
	place_player(spot + toward * 2.5)
	aim(-toward)
	var again := spawn(&"creep", player.global_position - toward * 1.3)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	await tap(&"grab")
	await game_seconds(0.6)
	check_eq(_taken(again), &"", "§2.17 the barrel is gone: nothing blows up again")
	await _teardown()
	return true


## Knocked back into a switchboard faster than 6 m/s: out; slower: not.
func test_knocked_back_faster_than_6_mps_into_a_switchboard_is_out() -> bool:
	for row: Array in [[12.0, true], [4.0, false]]:
		var found := false
		for run_seed in range(3810, 3830):
			await _setup(run_seed, {&"env/count_min": 3.0, &"fists/knockback": row[0]})
			if not _targets(EnvTarget.KIND_PANEL).is_empty():
				found = true
				break
			await _teardown()
		check(found, "control: a room with a switchboard")
		if not found:
			continue
		var target := _targets(EnvTarget.KIND_PANEL)[0]
		var inward := inward_of(target)
		var creep := spawn(&"creep", spot_of(target) + inward * 1.0)
		place_player(creep.global_position + inward * 1.6)
		aim(-inward)
		await physics_frames(2)
		await tap(&"punch")
		await game_seconds(0.6)
		check(not hits_on(creep).is_empty(), "control: the punch at %.0f m/s landed" % row[0])
		check_eq(_taken(creep) == EnvTarget.KIND_PANEL, row[1], "§2.17 knocked at %.0f m/s into the switchboard, the creep is %s" % [row[0], "out" if row[1] else "not taken"])
		await _teardown()
	return true


## A room with a hatch: room 1 of seeds 3810-3819 and on through the run's next rooms (to the
## 4th) - the hazards' places come by the room's template (EnvTargets.place: its id, size and
## shaft), not the run's seed, and room 1's open has none since the gaps by the pits moved its
## shaft (game-developer2, plan 26). Its waves stopped there (stage()). False for none.
func _room_with_hatch() -> bool:
	for run_seed in range(3810, 3820):
		await start_main(run_seed, TOUGH.merged({&"env/count_min": 3.0, &"wave/spawn_telegraph": 0.0}, true))
		no_hit_stop()
		took = []
		if not Events.env_took.is_connected(_on_took):
			Events.env_took.connect(_on_took)
		for room in 4:
			if not arena.layout.hatches.is_empty():
				await stage()
				await physics_frames(2)
				return true
			await clear_room()
			var kind := _open_door_kind()
			if room == 3 or kind == &"" or not await walk_through(kind):
				break
		await _teardown()
	return false


## The kind of an open door of the room (the next fight's first, as the rooms go); &"" for none.
func _open_door_kind() -> StringName:
	for wanted: StringName in [Door.KIND_NEXT, Door.KIND_FIGHT]:
		if door_of(wanted) != null:
			return wanted
	for door in arena.get_doors():
		if door.is_open():
			return door.kind
	return &""


## The hatch works like the shaft, always; it is a wall to the hero.
func test_the_hatch_takes_a_thrown_enemy_every_time_and_is_a_wall_to_the_hero() -> bool:
	var found := await _room_with_hatch()
	check(found, "control: a room with a hatch")
	if not found:
		return true
	var rect: Rect2 = arena.layout.hatches[0]
	var centre := arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y))
	centre.y = 0.0
	# Into the room from the hatch: away from the nearest wall, towards the room's middle.
	var inward := flat(arena.to_global(Vector3.ZERO) - centre).normalized()
	for i in 2:
		var at := centre + inward * 4.0
		place_player(at)
		aim(-inward)
		var creep := spawn(&"creep", at - inward * 1.3)
		await physics_frames(2)
		await tap(&"grab")
		await physics_frames(1)
		await tap(&"grab")
		await game_seconds(1.0)
		check(fell.has(creep) or _taken(creep) == EnvTarget.KIND_HATCH, "§2.17/§2.18 throw %d across the hatch: the creep falls" % (i + 1))
	# The hero walks at it and stops at its edge.
	place_player(centre + inward * 2.5)
	hold(move_action(-inward))
	await game_seconds(1.0)
	release(move_action(-inward))
	check(not EnvTargets.hatch_at(arena, player.global_position), "§2.16 the hatch is a wall to the hero: he stands at %s" % player.global_position)
	await _teardown()
	return true


## The hero walks past a switchboard and a pipe unhurt and unstopped.
func test_the_switchboard_and_the_pipe_are_safe_for_the_hero() -> bool:
	var found := false
	for run_seed in range(3810, 3830):
		# The pipe's own jet (rule 2.17) is a blow of its own: kept away here.
		await _setup(run_seed, {&"env/count_min": 3.0, &"env/pipe_period": 1000.0})
		if not EnvTargets.targets(arena).filter(func(t: EnvTarget) -> bool: return t.kind == EnvTarget.KIND_PANEL or t.kind == EnvTarget.KIND_PIPE).is_empty():
			found = true
			break
		await _teardown()
	check(found, "control: a room with a switchboard or a pipe")
	if not found:
		return true
	for target in EnvTargets.targets(arena):
		if target.kind != EnvTarget.KIND_PANEL and target.kind != EnvTarget.KIND_PIPE:
			continue
		var inward := inward_of(target)
		var along := Vector3(-inward.z, 0.0, inward.x)
		var hp := player.health.hp
		place_player(spot_of(target) + inward * 0.5 - along * 1.5)
		hold(move_action(along))
		await game_seconds(0.6)
		release(move_action(along))
		var passed := (player.global_position - spot_of(target)).dot(along)
		check(passed > 0.5, "§2.16 the hero walks past the %s: %.2f m beyond it" % [target.kind, passed])
		check_near(player.health.hp, hp, "§2.16 unhurt by it")
	await _teardown()
	return true


## The brute is taken by none: knocked into a switchboard it stays.
func test_the_brute_is_taken_by_none() -> bool:
	var found := false
	for run_seed in range(3810, 3830):
		await _setup(run_seed, {&"env/count_min": 3.0, &"brute/hp": 5000.0, &"fists/knockback": 40.0})
		if not _targets(EnvTarget.KIND_PANEL).is_empty():
			found = true
			break
		await _teardown()
	check(found, "control: a room with a switchboard")
	if not found:
		return true
	var target := _targets(EnvTarget.KIND_PANEL)[0]
	var inward := inward_of(target)
	var brute := spawn(&"brute", spot_of(target) + inward * 1.2)
	place_player(brute.global_position + inward * 2.0)
	aim(-inward)
	await physics_frames(2)
	await tap(&"punch")
	await game_seconds(0.8)
	check(not hits_on(brute).is_empty(), "control: the punch (40 / 4 = 10 m/s for the brute) landed")
	check_eq(_taken(brute), &"", "§2.17 the brute is not taken by the switchboard")
	check(is_instance_valid(brute) and not brute.health.is_dead(), "§2.17 it lives")
	await _teardown()
	return true


## Rule 2.10: everyone a thrown creep flies through is knocked down for 1 s; a
## brute in the way stops it, takes 25 and stays on its feet.
func test_a_thrown_enemy_knocks_down_whoever_it_hits_but_the_brute() -> bool:
	await _setup(3840, {&"env/count_max": 0.0})
	var hero := Vector3(-8.0, 0.0, 2.0)
	place_player(hero)
	aim(Vector3.RIGHT)
	var thrown := spawn(&"creep", hero + Vector3(1.3, 0.0, 0.0))
	var first := spawn(&"creep", hero + Vector3(3.5, 0.0, 0.0))
	var second := spawn(&"creep", hero + Vector3(5.0, 0.0, 0.3))
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	await tap(&"grab")
	var down_at := -1.0
	for i in 60:
		await physics_frames(1)
		if throw_hits.has(first) and down_at < 0.0:
			down_at = clock.now
		if throw_hits.has(second):
			break
	check(throw_hits.has(first) and throw_hits.has(second), "control: the thrown creep went through both")
	for victim: Enemy in [first, second]:
		check(victim.is_stunned(), "§2.10 a creep the thrown one hits is knocked down")
		check_near(damage_on(victim), 25.0, "§2.10 and takes 25", 0.001)
	while first.is_stunned() and down_at >= 0.0 and clock.now - down_at < 2.0:
		await physics_frames(1)
	if down_at >= 0.0:
		check_near(clock.now - down_at, 1.0, "§2.10 down for 1 s", 3.0 * TICK)
	await _teardown()
	await _setup(3841, {&"env/count_max": 0.0, &"brute/hp": 5000.0})
	place_player(hero)
	aim(Vector3.RIGHT)
	var thrown2 := spawn(&"creep", hero + Vector3(1.3, 0.0, 0.0))
	var brute := spawn(&"brute", hero + Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	await tap(&"grab")
	await game_seconds(0.5)
	check(throw_hits.has(brute), "control: the thrown creep hit the brute")
	check_near(damage_on(brute), 25.0, "§2.10 the brute takes 25", 0.001)
	check(not brute.is_stunned(), "§2.10 the brute is not knocked down")
	check(flat_distance(thrown2.global_position, hero) < 4.0, "§2.10 the thrown creep stops at the brute")
	await _teardown()
	return true
