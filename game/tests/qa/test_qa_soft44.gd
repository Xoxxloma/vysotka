## Acceptance, rules 8yat (task 44.4, step 1; the author: «на первом уровне мне было вначале очень тяжело»): the
## soft start of tier 1 - its first tier/soft_rooms 3 fighting rooms in every run only skirmishes and fights, no
## brute, jumper or kamikaze (creeps in their places), no elite, no decree, a fall 10 (tier/soft_fall) not 25;
## nothing on the screen; the record: a room's «soft» 1, the run's health entering tier 1's fourth fighting room.
## 0: the rule off; tier 2 has none. In the game: runs walked room by room, every enemy that came watched.
## (Every path of the plan on 50 seeds: game-developer's test_soft_start44.)
extends "res://tests/qa/qa_base.gd"

const SEEDS: Array[int] = [44401, 44402, 44403, 44404, 44405, 44406]
const SOFT := 3
const SOFT_FALL := 10.0
const FALL := 25.0
const MILD: Array[StringName] = [&"skirmish", &"fight"]
const HARD: Array[StringName] = [&"brute", &"jumper", &"kamikaze"]
const RUN := {
	&"run/structure": 1.0, &"tier/soft_rooms": float(SOFT), &"decree/enabled": 1.0, &"creep/damage": 0.0,
	&"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0, &"wave/spawn_telegraph": 0.0,
	&"psychosis/bonus_max": 0.0, &"player/max_hp": 100000.0,
}


## The room's fight to its end, every enemy that came seen: its role (and «elite»).
func _clear_watching(seen: Dictionary) -> void:
	var left := 150.0
	while director.state == RunDirector.State.FIGHT and left > 0.0:
		for node in waves.get_enemies():
			var enemy := node as Enemy
			if enemy == null or not is_instance_valid(enemy):
				continue
			seen[String(enemy.role)] = true
			if enemy.is_elite:
				seen["elite"] = true
			if enemy.is_active():
				kill(enemy)
		var was := clock.now
		await physics_frames(1)
		left -= wait_step(was)
	if director.state == RunDirector.State.FIGHT:
		failures.append("QA harness: %s not cleared in 150 s" % room_label())


func _next_door() -> bool:
	for kind: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_REST]:
		if door_of(kind) != null:
			var went := await walk_through(kind)
			await physics_frames(3)
			return went
	return false


## §8ят.1-2, 6: on each seed the first three fighting rooms of tier 1 - a skirmish or a fight, no decree, no
## brute, jumper, kamikaze, no elite among all that came; the record «soft» 1 there; the fourth fighting room
## entered - «soft» 0, the health he came in with kept (run.hp_fight4).
func test_the_first_three_fighting_rooms_are_soft() -> bool:
	for run_seed in SEEDS:
		await start_main(run_seed, RUN)
		no_hit_stop()
		keyboard_device()
		await physics_frames(5)
		var fighting := 0
		for step in 14:
			var type: StringName = director.call(&"room_type")
			if TierPlan.FIGHTING.has(type):
				fighting += 1
				if fighting > SOFT:
					check_near(float(director.run.hp_fight4), player.health.hp, "§8ят.6 seed %d: the health entering the 4th fighting room kept" % run_seed, 0.5)
					break
				var seen := {}
				check(MILD.has(type), "§8ят.2 seed %d, %s (fight %d): a skirmish or a fight, not %s" % [run_seed, room_label(), fighting, type])
				check_eq(StringName(director.call(&"decree_id")), &"", "§8ят.2 seed %d, %s: no decree" % [run_seed, room_label()])
				await _clear_watching(seen)
				for role: StringName in HARD:
					check(not seen.has(String(role)), "§8ят.2 seed %d, %s: no %s came (%s)" % [run_seed, room_label(), role, seen.keys()])
				check(not seen.has("elite"), "§8ят.2 seed %d, %s: no elite came" % [run_seed, room_label()])
				var rooms: Array = (main.get(&"run_log") as RunLog).snapshot().get("rooms", [])
				check(not rooms.is_empty() and int((rooms[-1] as Dictionary).get("soft", -1)) == 1, "§8ят.6 seed %d, %s: the record «soft» 1" % [run_seed, room_label()])
			else:
				await clear_room(60.0)
			if not await _next_door():
				break
		check(fighting > SOFT, "control: seed %d reached tier 1's 4th fighting room" % run_seed)
		await finish()
	return true


## A dash into the room's shaft from 1.5 m off an edge of it with open floor (3.5 m: it ends over the shaft or at
## its wall): the damage of the fall; -1 with no shaft or no such edge.
func _fall_in_the_shaft() -> float:
	var shaft := arena.get_shaft()
	if not shaft.has_area():
		return -1.0
	var centre := Vector3(shaft.get_center().x, 0.0, shaft.get_center().y)
	for dir: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
		var half := (shaft.size.y if absf(dir.z) > 0.5 else shaft.size.x) * 0.5
		var start := centre + dir * (half + 1.5)
		if arena.over_pit(start, 0.6) or player.body_blocked_at(start):
			continue
		place_player(start)
		aim(-dir)
		await physics_frames(2)
		var hp := player.health.hp
		Input.action_press(&"dash")
		for i in 4:
			await physics_frames(1)
			if player.is_dashing():
				break
		Input.action_release(&"dash")
		var cap := clock.now + 10.0
		while player.is_dashing() and clock.now < cap:
			await physics_frames(1)
		await physics_frames(3)
		return hp - player.health.hp
	return -1.0


## §8ят.2, 7: a fall in a soft room (tier 1's first fighting room) takes 10; at tier/soft_rooms 0 the 25 as
## before; at tier 2 (run/start_tier 2) its first fighting room 25, the rule there none.
func test_a_fall_in_a_soft_room_takes_10() -> bool:
	for row: Array in [[float(SOFT), 1, SOFT_FALL, "a soft room"], [0.0, 1, FALL, "tier/soft_rooms 0"], [float(SOFT), 2, FALL, "tier 2"]]:
		# Tier 2 needs run/tiers 2 (TestCase pins 1, clamping run/start_tier); its run begins on the stairs (room 0):
		# through their way out into its first room.
		await start_main(44411, RUN.merged({&"tier/soft_rooms": row[0], &"run/start_tier": float(row[1]), &"run/tiers": float(row[1]), &"env/count_max": 0.0}, true))
		no_hit_stop()
		keyboard_device()
		await physics_frames(5)
		if int(row[1]) == 2:
			check_eq(int(director.run.level), 2, "control: the run on tier 2")
			check(await _up_the_stairs(), "control: up the stairs into tier 2's room 1")
		await stage()
		await physics_frames(2)
		check(TierPlan.FIGHTING.has(StringName(director.call(&"room_type"))), "control: %s - a fighting room (%s)" % [row[3], room_label()])
		check_near(Tuning.f(&"hero/fall_damage", -1.0), float(row[2]), "§8ят.2 %s: hero/fall_damage %.0f" % [row[3], float(row[2])], 0.001)
		var taken := await _fall_in_the_shaft()
		if taken >= 0.0:
			check_near(taken, float(row[2]), "§8ят.2 %s: a fall takes %.0f" % [row[3], float(row[2])], 0.001)
		await finish()
	return true


## Tier 2's run begins on its stairs (room 0): E at the exit (as test_qa_decree_capital31) - into its room 1.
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
