## Acceptance, rules 2.10 and 2.16-2.19 (task 2, A2, d93adaf; code a34d52e,
## 38e5628). 2.10: everyone a thrown enemy hits is knocked down for 1 s, the brute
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


func test_every_fight_room_has_2_to_3_objects_at_the_walls_the_same_each_run() -> bool:
	var seen: Dictionary[String, String] = {}
	for run in 2:
		# A real run: the rooms come by their doors (no stage()).
		await start_main(3801 + run, TOUGH.merged({&"wave/spawn_telegraph": 0.0}, true))
		no_hit_stop()
		for room in 3:
			var layout := arena.layout
			var count := layout.panels.size() + layout.pipes.size() + layout.hatches.size()
			check(count >= 2 and count <= 3, "§2.16 room %s has 2-3 objects: %d" % [room_label(), count])
			var key := room_label()
			var what := "%s|%s|%s" % [layout.panels, layout.pipes, layout.hatches]
			if run == 0:
				seen[key] = what
			else:
				check_eq(what, seen.get(key, ""), "§2.16 room %s has the same objects in another run" % key)
			await clear_room()
			if room < 2:
				check(await walk_through(Door.KIND_NEXT if door_of(Door.KIND_NEXT) != null else Door.KIND_FIGHT), "control: on to the next room")
		await _teardown()
	return true


## A thrown creep into a switchboard and a pipe: out at once; 5 s of rest after;
## the kill is a throw into the surroundings.
func test_a_thrown_enemy_into_a_switchboard_or_a_pipe_is_out_and_it_rests_5_s() -> bool:
	for kind: StringName in [EnvTarget.KIND_PANEL, EnvTarget.KIND_PIPE]:
		var found := false
		for run_seed in range(3810, 3830):
			await _setup(run_seed, {&"env/count_min": 3.0})
			if not _targets(kind).is_empty():
				found = true
				break
			await _teardown()
		check(found, "control: a room with a %s" % kind)
		if not found:
			continue
		var target := _targets(kind)[0]
		var first := await _throw_at(target)
		var took_at: float = took[-1][2] if not took.is_empty() else clock.now
		check_eq(_taken(first), kind, "§2.17 a creep thrown into the %s is taken by it" % kind)
		check(not is_instance_valid(first) or first.health.is_dead(), "§2.17 and is out at once (500 health)")
		check(not target.is_ready(), "§2.18 then the %s rests" % kind)
		# Thrown again at once: it rests, the creep lands and lives.
		var second := await _throw_at(target)
		check_eq(_taken(second), &"", "§2.18 resting, the %s takes nobody" % kind)
		check(is_instance_valid(second) and not second.health.is_dead(), "§2.18 the creep lives")
		var rested_at := clock.now
		while not target.is_ready() and clock.now - rested_at < 6.0:
			await physics_frames(1)
		check(target.is_ready(), "control: the %s is ready again" % kind)
		check_near(clock.now - took_at, 5.0, "§2.18 the %s rests 5 s" % kind, 3.0 * TICK)
		kill(second)
		var third := await _throw_at(target)
		check_eq(_taken(third), kind, "§2.18 after its rest the %s takes again" % kind)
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


## The hatch works like the shaft, always; it is a wall to the hero.
func test_the_hatch_takes_a_thrown_enemy_every_time_and_is_a_wall_to_the_hero() -> bool:
	var found := false
	for run_seed in range(3810, 3850):
		await _setup(run_seed, {&"env/count_min": 3.0})
		if not arena.layout.hatches.is_empty():
			found = true
			break
		await _teardown()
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
		await _setup(run_seed, {&"env/count_min": 3.0})
		if not EnvTargets.targets(arena).is_empty():
			found = true
			break
		await _teardown()
	check(found, "control: a room with a switchboard or a pipe")
	if not found:
		return true
	for target in EnvTargets.targets(arena):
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
