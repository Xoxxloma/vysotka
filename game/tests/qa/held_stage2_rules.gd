## Stage 2 and 3 rules the game does not meet yet (QA, held). Each test states what
## is expected and is red today, so this file is NOT named test_*.gd and the
## runner skips it. Defects: docs/qa/stage2-3-acceptance.md.
##
## To run it, copy it next to itself as test_stage2_held.gd and run
##   tools\check.ps1 -Filter stage2_held
## When a defect is fixed, move its test into the matching test_stage*.gd file.
extends "res://tests/qa/run_case.gd"

const SEED := 271828


func _projectiles() -> Array[EnemyProjectile]:
	var out: Array[EnemyProjectile] = []
	for node in tree.get_nodes_in_group(EnemyProjectile.GROUP):
		if node is EnemyProjectile and not node.is_queued_for_deletion():
			out.append(node)
	return out


## Pillar "damage is always deserved": once the floor is cleared and the player is
## frozen for the implant choice, a projectile that is still in the air must not hit.
func test_projectile_in_flight_does_not_hit_the_player_during_the_implant_choice() -> bool:
	return await _projectile_scenario(false)


## The same with one hp left: the run must not end on the choice screen.
func test_projectile_in_flight_does_not_kill_the_player_during_the_implant_choice() -> bool:
	return await _projectile_scenario(true)


func _projectile_scenario(last_hp: bool) -> bool:
	if not await start_run(SEED):
		return true
	# Go down to the first floor whose last wave has a shooter.
	var shooter: Shooter = null
	for step in RunPlanner.floor_count() - 1:
		var last_wave: Array = director.run.current().waves.back()
		if last_wave.has(RunPlanner.SHOOTER):
			break
		await play_floor()
		if director.state != RunDirector.State.CHOOSING or not await take_first_implant():
			failures.append("could not get to a floor with a shooter in its last wave")
			return true
	# Clear the floor down to one active shooter of the last wave.
	for tick in FLOOR_TICK_LIMIT:
		player.health.heal(99.0)
		var active: Array[Enemy] = []
		for enemy in enemies():
			if enemy.is_active():
				active.append(enemy)
		var whole_last_wave_is_up := waves.wave_index == waves.wave_count - 1 and active.size() == enemies().size()
		for enemy in active:
			if whole_last_wave_is_up and enemy is Shooter and shooter == null:
				shooter = enemy
			elif enemy != shooter:
				kill(enemy)
		if shooter != null and waves.alive_count() == 1:
			break
		await physics_frames(1)
	if shooter == null or waves.alive_count() != 1:
		failures.append("could not get the floor down to one shooter (floor %s, wave %d/%d, alive %d, shooter %s, state %s)" % [director.run.current().describe(), waves.wave_index + 1, waves.wave_count, waves.alive_count(), shooter, director.state])
		return true

	# Stand as far from the shooter as the room allows, in its sight, and wait for the shot.
	var best := player.global_position
	var best_distance := 0.0
	var bounds := arena.get_bounds().grow(-1.0)
	for ix in 12:
		for iz in 8:
			var point := Vector3(
				lerpf(bounds.position.x, bounds.end.x, ix / 11.0), 0.0,
				lerpf(bounds.position.y, bounds.end.y, iz / 7.0)
			)
			var local := arena.to_local(point)
			if not arena.layout.is_free(Vector2(local.x, local.z), BODY_RADIUS + 0.2):
				continue
			var distance := flat(point).distance_to(flat(shooter.global_position))
			if distance > best_distance and shooter.has_clear_line(point):
				best_distance = distance
				best = point
	await place_player(best.x, best.z)
	var fired := false
	for tick in 600:
		player.health.heal(99.0)
		if not _projectiles().is_empty():
			fired = true
			break
		# Stay where the shot is long: the shooter walks, the player follows the far spot.
		await physics_frames(1)
	check(fired, "control: the shooter fired")
	if not fired:
		return true
	var projectile := _projectiles()[0]
	var flight := flat(projectile.global_position).distance_to(flat(player.global_position))
	if last_hp:
		player.health.apply_hit(HitInfo.make(player.health.hp - 1.0, HitInfo.KIND_AREA))
		check_near(player.health.hp, 1.0, "control: the player has one hp left")
	kill(shooter)
	var hits_while_choosing := [0]
	var hits_before := [0]
	listen(Events.player_hit, func(_hit: HitInfo) -> void:
		if director.state == RunDirector.State.CHOOSING:
			hits_while_choosing[0] += 1
		else:
			hits_before[0] += 1)
	var chose_at := -1
	var projectile_alive_at_choice := false
	for tick in 240:
		await physics_frames(1)
		if director.state == RunDirector.State.CHOOSING and chose_at < 0:
			chose_at = tick
			projectile_alive_at_choice = not _projectiles().is_empty()
	print("QA projectile vs choice: flight %.1f m, choice opened at tick %d, projectile still flying then: %s, hits during the fight %d, hits during the choice %d" % [flight, chose_at, projectile_alive_at_choice, hits_before[0], hits_while_choosing[0]])
	check(chose_at >= 0, "control: the implant choice opened")
	check(not player.control_enabled, "control: the player cannot move during the choice")
	check_eq(hits_while_choosing[0], 0, "a projectile still in the air does not hit the player who is choosing an implant")
	check(not player.health.is_dead(), "the player is alive on the choice screen")
	check(director.state != RunDirector.State.DEAD, "the run does not end on the choice screen (state %s)" % director.state)
	return true
