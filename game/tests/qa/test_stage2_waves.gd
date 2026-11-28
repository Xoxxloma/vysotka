## Stage 2 acceptance: waves on the real run scene. A floor never hangs on a
## wave, enemies under their spawn mark cannot be hurt, and the boss floor waits
## for the raiders the boss calls in.
## Rules: docs/features/enemies/design.md (rules 4, 16-18, 24, 25).
extends "res://tests/qa/run_case.gd"

const SEED := 271828


func _tune(key: StringName, value: float) -> void:
	if not Tuning.has_key(key):
		failures.append("Tuning key `%s` is not registered yet" % key)
		return
	Tuning.set_value(key, value)


func _swing() -> void:
	await tap(&"melee")
	await physics_frames(ticks_for(tuned(&"melee/cooldown")) + 2)


func test_wave_changes_on_timeout_and_the_floor_still_needs_every_enemy_dead() -> bool:
	if not await start_run(SEED):
		return true
	_tune(&"wave/timeout", 3.0)
	var started: Array[int] = []
	listen(Events.wave_started, func(index: int, _total: int) -> void: started.append(index))
	check_eq(waves.wave_index, 0, "control: the floor starts on its first wave")
	check(waves.wave_count >= 2, "control: floor 50 has at least two waves")
	var first_wave := waves.alive_count()
	check(first_wave > 0, "control: the first wave is on the floor")

	# Nobody is killed. The player is kept alive from the outside so the floor can go on.
	var timeout_ticks := ticks_for(tuned(&"wave/timeout"))
	var changed_at := -1
	for tick in timeout_ticks * 3:
		player.health.heal(99.0)
		await physics_frames(1)
		if waves.wave_index == 1 and changed_at < 0:
			changed_at = tick
			break
	check(changed_at >= 0, "rule 16: the next wave comes although the first one is alive")
	# Hit-stops of the hits the player takes stretch the ticks, so the wave may come a little later.
	check(changed_at >= timeout_ticks - 2, "rule 16: not before wave/timeout (tick %d of %d)" % [changed_at, timeout_ticks])
	check_eq(started, [1] as Array[int], "the second wave was announced once")
	check(waves.alive_count() > first_wave, "both waves are on the floor now (%d enemies)" % waves.alive_count())
	check_eq(director.state, RunDirector.State.FIGHT, "the fight goes on")

	# The last wave has no timeout: the floor is cleared by kills only.
	if waves.wave_index == waves.wave_count - 1:
		for tick in timeout_ticks * 2:
			player.health.heal(99.0)
			await physics_frames(1)
		check_eq(director.state, RunDirector.State.FIGHT, "rule 17: the floor is not cleared while enemies of the last wave live")
	var killed_at := -1
	var cleared_at := -1
	for tick in 1200:
		player.health.heal(99.0)
		var alive := 0
		for enemy in enemies():
			if enemy.is_active():
				kill(enemy)
			if not enemy.health.is_dead():
				alive += 1
		if alive == 0 and waves.wave_index == waves.wave_count - 1 and killed_at < 0:
			killed_at = tick
		await physics_frames(1)
		if director.state != RunDirector.State.FIGHT:
			cleared_at = tick
			break
	check(killed_at >= 0 and cleared_at >= 0, "rule 17: the floor is cleared once every enemy is dead")
	check_eq(director.state, RunDirector.State.CHOOSING, "and the implant choice opens")
	if killed_at >= 0 and cleared_at >= 0:
		var beat := cleared_at - killed_at
		check(beat >= ticks_for(tuned(&"wave/clear_beat")) - 2, "rule 17: after the wave/clear_beat pause (%d ticks)" % beat)
	check(not player.health.is_dead(), "control: the player lived through it")
	return true


func test_enemy_under_its_spawn_mark_cannot_be_hurt_and_gives_no_ammo() -> bool:
	if not await start_run(SEED):
		return true
	# A long mark, then the same floor again: the value survives the restart.
	_tune(&"wave/spawn_telegraph", 8.0)
	await tap(&"restart")
	await frames(4)
	if not bind():
		return true
	var all := enemies()
	check(not all.is_empty(), "control: the first wave is on the floor")
	if all.is_empty():
		return true
	var target := all[0]
	check(not target.is_active(), "rule 4: an enemy under its mark is not active")
	check(target.health.invulnerable, "rule 4: and cannot take damage")
	check(target.get_node_or_null(^"SpawnMark") != null, "rule 4: the mark is on the floor")

	# Stand next to it, on the side of the room centre.
	var inward := -flat(target.global_position).normalized() if flat(target.global_position).length() > 0.1 else Vector2(0.0, 1.0)
	var stand := flat(target.global_position) + inward * 1.5
	await place_player(stand.x, stand.y)
	if not await aim_at(target.global_position):
		return true
	var enemy_hits := [0]
	var landed := [0]
	var swings := [0]
	var shots := [0]
	listen(Events.enemy_hit, func(_enemy: Node3D, _hit: HitInfo) -> void: enemy_hits[0] += 1)
	listen(melee.hit_landed, func(_hurtbox: Hurtbox, _hit: HitInfo) -> void: landed[0] += 1)
	listen(melee.swing_started, func() -> void: swings[0] += 1)
	listen(gun.fired, func(_from: Vector3, _to: Vector3) -> void: shots[0] += 1)
	var hp := target.health.hp
	var stood_at := target.global_position
	var player_hp := player.health.hp
	var maximum := gun.max_ammo()

	await tap(&"shoot")
	await physics_frames(ticks_for(tuned(&"gun/cooldown")) + 2)
	check_eq(shots[0], 1, "control: the shot was fired")
	check_eq(gun.ammo, maximum - 1, "the shot cost a round")
	check_near(target.health.hp, hp, "rule 4: a bullet does not hurt an enemy under its mark")

	await _swing()
	check_eq(swings[0], 1, "control: the swing was made")
	check_near(target.health.hp, hp, "rule 4: a swing does not hurt an enemy under its mark")
	check_eq(landed[0], 0, "the swing is not counted as landed")
	check_eq(gun.ammo, maximum - 1, "rule 4: and it returns no ammo")
	check_eq(enemy_hits[0], 0, "no enemy_hit event was sent")
	check(target.global_position.distance_to(stood_at) < 0.01, "rule 4: the enemy does not move under its mark")
	check_near(player.health.hp, player_hp, "rule 4: nor does anybody attack")

	# The mark ends: now the same swing lands.
	_tune(&"wave/spawn_telegraph", 0.7)
	var became_active := false
	for tick in ticks_for(8.0) + 30:
		if target.is_active():
			became_active = true
			break
		await physics_frames(1)
	check(became_active, "rule 4: the enemy becomes active when the mark ends")
	if not became_active:
		return true
	check(target.get_node_or_null(^"SpawnMark") == null or target.get_node(^"SpawnMark").is_queued_for_deletion(), "the mark is gone")
	check(not target.health.invulnerable, "and the enemy can be hurt")
	var target_health := target.health
	await tap(&"melee")
	await physics_frames(ticks_for(tuned(&"melee/windup")) + 3)
	check_eq(landed[0], 1, "control: the first swing after the mark lands")
	check(target_health.hp < hp, "and deals damage")
	check_eq(gun.ammo, maximum, "and returns the round")
	return true


func test_boss_floor_waits_for_the_summoned_raiders() -> bool:
	if not await start_run(SEED):
		return true
	# The debug entry of the game (command line floor=41): straight to the boss floor.
	director.begin(SEED, RunPlanner.LAST_FLOOR)
	await physics_frames(2)
	check_eq(director.run.current().number, RunPlanner.LAST_FLOOR, "control: this is floor 41")
	check(floor_text().contains("УПРАВДОМ"), "the HUD announces the boss, got `%s`" % floor_text())
	var boss: Miniboss = null
	var escorts: Array[Enemy] = []
	for enemy in enemies():
		if enemy is Miniboss:
			boss = enemy
		else:
			escorts.append(enemy)
	check(boss != null, "rule 25: the boss is on the floor")
	check_eq(escorts.size(), 2, "rule 25: two raiders come with the boss")
	if boss == null:
		return true
	check_near(boss.health.max_hp, tuned(&"boss/hp"), "the boss has boss/hp")
	for tick in 600:
		player.health.heal(99.0)
		if boss.is_active():
			break
		await physics_frames(1)
	for enemy in escorts:
		kill(enemy)
	check(boss.is_active(), "control: the boss is active")

	# Half of its hp: phase two calls two raiders in.
	var summoned: Array[Enemy] = []
	listen(boss.summoned, func(enemy: Enemy) -> void: summoned.append(enemy))
	boss.health.apply_hit(HitInfo.make(boss.health.max_hp * 0.5 + 1.0, HitInfo.KIND_AREA))
	for tick in 120:
		player.health.heal(99.0)
		await physics_frames(1)
		if summoned.size() >= 2:
			break
	check_eq(summoned.size(), roundi(tuned(&"boss/phase2_summons")), "rule 24: phase two summons boss/phase2_summons raiders")
	check(not boss.health.is_dead(), "control: the boss is alive in phase two")
	boss.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_AREA))
	await physics_frames(2)
	check_eq(summoned.size(), roundi(tuned(&"boss/phase2_summons")), "rule 24: it summons once")
	for enemy in summoned:
		check(not enemy.is_active(), "rule 24: a summoned raider comes with a spawn mark")

	# The boss dies first: the floor must wait for the raiders.
	kill(boss)
	for tick in ticks_for(tuned(&"wave/clear_beat")) * 3:
		player.health.heal(99.0)
		await physics_frames(1)
	check_eq(director.state, RunDirector.State.FIGHT, "rule 25: the floor is not cleared while summoned raiders live")
	for tick in 600:
		player.health.heal(99.0)
		for enemy in summoned:
			if is_instance_valid(enemy) and enemy.is_active():
				kill(enemy)
		await physics_frames(1)
		if director.state != RunDirector.State.FIGHT:
			break
	check_eq(director.state, RunDirector.State.VICTORY, "rule 25: the run is won when the boss and every raider are dead")
	check(end_screen_open() and end_screen_text().contains("ПОБЕДА"), "the victory screen is shown")
	return true
