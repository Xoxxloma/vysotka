## Rules §8яз, task 42 (the author's run 253900, tier 1, room 9 - corridor_t:
## «враги столкнулись в левом верхнем углу и не бегут на меня»; his run's log:
## the wave's four healers, the last of it, stood by their far way in 8-10 s, the
## wave unending till he walked there; the lead's ruling): healers left alone -
## nobody but supports alive - come up to the hero, as an enraged one does, and
## stop Support.CLOSE_UP off him; his fists end them, and the wave with them.
## The real room and its ways: a wave of two creeps and three healers comes in
## by the ways (from the world, far from him), the creeps die as they step in.
extends "res://tests/qa/qa_base.gd"

const SUPPORT_SCENE := preload("res://enemies/support.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
## How long the healers take to reach him at most, once the creeps are down.
const COME_SEC := 8.0
## How long his fists take to end the three.
const PUNCH_SEC := 20.0


func test_lone_healers_come_up_and_die_to_his_fists() -> bool:
	await start_main(42253, {&"wave/spawn_telegraph": 0.6})
	no_hit_stop()
	await stage()
	var layout := RoomTemplates.make(&"corridor_t", false, AssemblyPicks.new(), 253900)
	arena.build(layout)
	await physics_frames(3)
	var hero := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
	place_player(hero)
	aim(Vector3.FORWARD)
	await physics_frames(2)
	var cleared := [false]
	waves.cleared.connect(func() -> void: cleared[0] = true)
	var wave := WaveDef.new().add(CREEP_SCENE, 2, 0, false).add(SUPPORT_SCENE, 3, 0, false)
	wave.from_world = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	waves.start([wave] as Array[WaveDef], arena, player, rng)
	# The creeps die as they come in (his work elsewhere): the healers are left.
	var healers: Array[Support] = []
	var waited := 0.0
	while waited < 10.0:
		for enemy in waves.get_enemies():
			if not is_instance_valid(enemy):
				continue
			if enemy is Support and not healers.has(enemy):
				healers.append(enemy as Support)
			elif enemy is Creep and (enemy as Enemy).is_active():
				kill(enemy)
		var was := clock.now
		await physics_frames(1)
		waited += wait_step(was)
		if healers.size() == 3 and healers.all(func(h: Support) -> bool: return h.is_active()) and waves.get_enemies().all(func(e: Node3D) -> bool: return e is Support):
			break
	check_eq(healers.size(), 3, "control: three healers came in")
	check(waves.get_enemies().all(func(e: Node3D) -> bool: return e is Support), "control: nobody but the healers alive")
	var far := 0.0
	for healer in healers:
		far = maxf(far, Enemy.flat_distance(healer.global_position, player.global_position))
	check(far > 5.0, "control: they came in far from him: %.1f m" % far)
	check(healers.all(func(h: Support) -> bool: return not h.has_company()), "control: no company")
	# §8яз (task 42): up to him within COME_SEC, CLOSE_UP off, facing him.
	var came := 0.0
	while came < COME_SEC and not healers.all(func(h: Support) -> bool: return h.distance_to_target() <= Support.CLOSE_UP + 0.4):
		var was := clock.now
		await physics_frames(1)
		came += wait_step(was)
	for healer in healers:
		check(healer.distance_to_target() <= Support.CLOSE_UP + 0.4, "§8яз alone, a healer comes up to the hero within %.0f s: %.2f m" % [COME_SEC, healer.distance_to_target()])
	print("TASK42 healers by him in %.1f s from %.1f m" % [came, far])
	# His fists, real input: each one in turn till none is left (a dead one freed: Variant).
	var punched := 0.0
	while punched < PUNCH_SEC:
		var alive := healers.filter(func(h: Variant) -> bool: return is_instance_valid(h) and not (h as Support).health.is_dead())
		if alive.is_empty():
			break
		var next: Support = alive[0]
		aim_at(next.global_position)
		var was := clock.now
		await tap(&"punch")
		await game_seconds(0.15)
		punched += clock.now - was
	check(healers.all(func(h: Variant) -> bool: return not is_instance_valid(h) or (h as Support).health.is_dead()), "his fists end the three within %.0f s" % PUNCH_SEC)
	await game_seconds(2.0)
	check(cleared[0], "§8яз the wave ends with them (WaveDirector.cleared)")
	await finish()
	return true
