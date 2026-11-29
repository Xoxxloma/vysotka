## Stage 7 acceptance: attempts to break the big floor on the real run scene.
## Whole floors woken at once, a run across the floor with a group on the heels,
## a pause, a restart and a death in the middle of it, the last sleeper far away,
## an attacker on the other side of a wall. Then what the player sees and hears.
## Rules: docs/features/big-floor/design.md.
extends "res://tests/qa/big_floor_case.gd"

const SEED := 271828
const RAIDER_SCENE := preload("res://enemies/raider.tscn")
const HEAVY_SCENE := preload("res://enemies/heavy.tscn")
const HALLS_LINE := "залы %d из %d"


## Every group of a floor is woken from afar and has to find its way to a player
## who stays in the start hall: doorways, obstacles and each other on the way.
## Floor 47 has the first heavies, floor 42 is the fullest floor of the run.
func test_everybody_woken_from_afar_reaches_the_player() -> bool:
	if not await start_run(SEED):
		return true
	for floor_number: int in [47, 42]:
		director.begin(SEED, floor_number)
		await physics_frames(3)
		var start := start_hall()
		# The snitch (stage 8) runs to a loudspeaker, not to the player: he is taken off the floor.
		for enemy in enemies():
			if kind_of(enemy) == "Snitch":
				enemy.queue_free()
		await physics_frames(2)
		journal.clear()
		var everybody := enemies()
		var kinds: Dictionary[String, bool] = {}
		for enemy in everybody:
			kinds[kind_of(enemy)] = true
		check(kinds.has("Heavy"), "control: floor %d has a heavy (%s)" % [floor_number, kinds.keys()])
		for index in halls().size():
			if index != start and not waves.is_garrison_awake(index):
				# A scratch: one of the group is hurt, the whole group wakes.
				group(index)[0].hurtbox.take_hit(HitInfo.make(0.01, HitInfo.KIND_BULLET, player))
		await physics_frames(2)
		check_eq(said("woken"), 3, "8: a hurt sleeper wakes its group, on floor %d all three (%s)" % [floor_number, journal])
		var arrived := await wait_for(func() -> bool: return _far_ones(everybody).is_empty(), 4200)
		check(arrived, "9: on floor %d all %d enemies get to the player (still away after 70 s: %s)" % [floor_number, everybody.size(), _far_ones(everybody)])
		check_eq(hall_at(player.global_position), start, "control: the player stayed in the start hall")
		check(not player_hits.is_empty(), "9: and they fight when they arrive")
		journal.clear()
		player_hits.clear()
	return true


## Edge case: the player wakes a hall and leaves for another one. The run is made
## with the movement keys, through doorways, with the woken group behind.
func test_a_player_who_wakes_a_hall_and_runs_across_the_floor_is_followed() -> bool:
	if not await start_run(SEED):
		return true
	var start := start_hall()
	kill_group(start)
	await physics_frames(3)
	var next := _open_neighbour()
	var far := diagonal(start)
	var door := doorway(start, next)
	var inside := door + (hall_centre(next) - hall_centre(start)).normalized() * 3.0
	if not await walk_to(inside):
		return true
	check(waves.is_garrison_awake(next), "8: the first hall wakes when the player walks in")
	var followers := group(next)
	check(followers.size() > 0, "control: the first hall has a group")
	if not await walk_to(_free_point_near(hall_centre(far))):
		return true
	check_eq(hall_at(player.global_position), far, "control: the player crossed the floor to hall %d" % far)
	check(waves.is_garrison_awake(far), "8: the hall the player ran into wakes too")
	for index in halls().size():
		if index == start:
			continue
		check_eq(waves.is_garrison_awake(index), visited.has(index), "8: hall %d is awake only if the player walked through it (walked through: %s)" % [index, visited.keys()])
	var caught_up := await wait_for(func() -> bool: return _left_behind(followers, far).is_empty(), 1800)
	check(caught_up, "9: the group woken first follows the player across the floor (left behind: %s)" % [_left_behind(followers, far)])
	return true


func test_a_pause_freezes_sleepers_and_the_alert_mark() -> bool:
	if not await start_run(SEED):
		return true
	var start := start_hall()
	kill_group(start)
	var next := _open_neighbour()
	var visit := _free_point_near(hall_centre(next))
	await place_player(visit.x, visit.z)
	check(await wait_for(func() -> bool: return waves.is_garrison_awake(next), 10), "control: the hall woke")
	await tap(&"pause", 1)
	await frames(2)
	check(tree.paused, "control: the game is paused during the alert mark")
	var woken := group(next)
	var places: Dictionary[int, Vector3] = {}
	for enemy in enemies():
		places[enemy.get_instance_id()] = enemy.global_position
	await frames(180)
	for enemy in woken:
		check(not enemy.is_active(), "the alert mark does not run out in a pause")
	for enemy in enemies():
		check(enemy.global_position.distance_to(places[enemy.get_instance_id()]) < 0.001, "nobody moves in a pause")
	check(is_asleep(diagonal(start)), "sleepers sleep through a pause")
	check_eq(player_hits.size(), 0, "nobody attacks in a pause")
	await tap(&"pause", 1)
	await frames(2)
	check(not tree.paused, "control: the game goes on")
	var acted := await wait_for(func() -> bool: return _all_active(next), ticks_for(tuned(&"wave/alert_delay")) + 6)
	check(acted, "after the pause the group acts when the rest of the alert mark has passed")
	return true


## R, N and R from the pause screen on a floor that is half fought.
func test_a_restart_puts_the_whole_floor_back() -> bool:
	if not await start_run(SEED):
		return true
	var first := plan().describe()
	var count := plan().enemy_count()
	for way: String in ["restart", "restart from the pause", "new_run"]:
		var start := start_hall()
		kill_group(start)
		var visit := _free_point_near(hall_centre(_open_neighbour()))
		await place_player(visit.x, visit.z)
		await wait_for(func() -> bool: return _all_active(_open_neighbour()), 120)
		check_eq(said("woken"), 1, "control: one hall is awake and one is dead before %s" % way)
		var old_scene := main
		if way == "restart from the pause":
			await tap(&"pause", 1)
			await frames(2)
			await tap(&"restart")
		else:
			await tap(StringName(way))
		await frames(6)
		check(not is_instance_valid(old_scene), "control: %s reloads the run" % way)
		if not bind():
			return true
		journal.clear()
		check(not tree.paused, "%s: the new run is not paused" % way)
		check(plan().is_big(), "%s: the new run is made of big floors" % way)
		if way == "new_run":
			check(director.run.run_seed != SEED, "N starts another seed")
		else:
			check_eq(plan().describe(), first, "%s: the same floor again" % way)
			check_eq(plan().enemy_count(), count, "%s: with as many enemies" % way)
		check_eq(_enemy_nodes(), plan().enemy_count(), "%s: only the enemies of the new floor exist" % way)
		check_eq(enemies().size(), plan().enemy_count(), "%s: and all of them are counted" % way)
		check_eq(hall_at(player.global_position), start_hall(), "%s: the player stands in the start hall" % way)
		for index in halls().size():
			check_eq(waves.is_garrison_awake(index), index == start_hall(), "%s: only the start group is awake (hall %d)" % [way, index])
		check_eq(overlay.hud.get_wave_text(), HALLS_LINE % [0, 4], "%s: the halls line starts over" % way)
		await physics_frames(60)
		check_eq(said("woken"), 0, "%s: nothing of the old floor wakes anybody" % way)
	return true


func test_death_on_a_big_floor_leaves_the_sleepers_asleep() -> bool:
	if not await start_run(SEED):
		return true
	var start := start_hall()
	player.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_AREA))
	await physics_frames(3)
	await frames(2)
	check_eq(director.state, RunDirector.State.DEAD, "control: the player is dead")
	check(end_screen_open(), "the death screen opens on a big floor")
	check_eq(end_screen_stat("Этаж"), "50", "it names the floor by its number")
	check(not overlay.hud.get_enemy_pointer().is_arrow_visible(), "no arrow to the enemies over the death screen")
	await physics_frames(180)
	for index in halls().size():
		if index != start:
			check(is_asleep(index), "the group of hall %d sleeps on after the death" % index)
	check_eq(said("woken"), 0, "nothing wakes after the death")
	var first := plan().describe()
	await tap(&"restart")
	await frames(6)
	if not bind():
		return true
	check_eq(plan().describe(), first, "R after the death gives the same floor")
	check_eq(director.state, FIGHT, "and the fight starts again")
	return true


## The floor ends with a clear, so the last enemy has to be found. One sleeper is
## left in the hall across the floor.
func test_the_last_sleeper_far_away_keeps_the_floor_open_and_is_pointed_at() -> bool:
	if not await start_run(SEED):
		return true
	var far := diagonal(start_hall())
	var last: Enemy = null
	var last_distance := -1.0
	for enemy in group(far):
		var distance := flat(enemy.global_position).distance_to(flat(player.global_position))
		if distance > last_distance:
			last_distance = distance
			last = enemy
	for enemy in enemies():
		if enemy != last:
			# Straight through Health: the rest of the far group dies without a hurt signal waking it.
			enemy.health.invulnerable = false
			enemy.health.hp = 0.01
	for enemy in enemies():
		if enemy != last:
			kill(enemy)
	await physics_frames(ticks_for(5.0))
	check_eq(waves.alive_count(), 1, "control: one enemy is left")
	check_eq(director.state, FIGHT, "10: the floor is not cleared while one enemy lives, awake or not")
	check_eq(overlay.hud.get_wave_text(), HALLS_LINE % [3, 4], "the halls line says three of four")
	var pointer := overlay.hud.get_enemy_pointer()
	await frames(2)
	check(pointer.is_arrow_visible(), "an arrow shows the way when no enemy is in the frame")
	check(pointer.get_pointed() == last, "it points at the last enemy")
	var camera := tree.root.get_camera_3d()
	var on_screen := camera.unproject_position(last.global_position)
	check((on_screen - pointer.get_arrow_position()).normalized().dot(pointer.get_arrow_direction()) > 0.95, "the arrow points towards it on the screen")

	# Go and find it.
	if not await walk_to(_free_point_near(last.global_position + (hall_centre(far) - last.global_position).normalized() * 3.0)):
		return true
	await frames(2)
	check(not last.is_dormant(), "8: the last sleeper wakes when the player comes")
	check(not pointer.is_arrow_visible(), "the arrow goes away when the enemy is in the frame")
	last.health.invulnerable = false
	kill(last)
	check(await wait_for(func() -> bool: return director.state == CHOOSING, 200), "10: with the last one dead the floor is cleared")
	await frames(2)
	check(not pointer.is_arrow_visible(), "no arrow over the implant choice")
	return true


## Rule 3: the wall stops a blow. A raider right behind the wall, the doorways far away.
func test_a_raider_behind_the_wall_cannot_hit_the_player() -> bool:
	if not await start_run(SEED):
		return true
	kill_all_but_sleepers_of([])
	var hits := await _attacker_across_the_wall(RAIDER_SCENE)
	check_eq(hits, 0, "3: a raider on the other side of the wall does not hit the player through it")
	return true


## Was Q7-1. Rule 3: a wall between halls stops a blow. A heavy stands right behind
## the wall, the player against it on the other side, the doorways 8 m away.
func test_a_heavy_behind_the_wall_cannot_hit_the_player() -> bool:
	if not await start_run(SEED):
		return true
	for index in halls().size():
		kill_group(index)
	var start := start_hall()
	var rect := halls()[start].rect
	var x := NAN
	var probe := rect.position.x + 4.0
	while probe <= rect.end.x - 4.0 and is_nan(x):
		var solid := true
		for offset: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
			solid = solid and not arena.layout.is_free(Vector2(probe + offset, 0.0), 0.05)
		if solid and arena.layout.is_free(Vector2(probe, 1.0), 0.45) and arena.layout.is_free(Vector2(probe, -1.4), 0.75):
			x = probe
		probe += 0.5
	if is_nan(x):
		failures.append("arrangement: no stretch of wall 8 m away from every doorway")
		return true
	var stand := Vector3(x, 0.0, FloorComposer.WALL * 0.5 + 0.45)
	await place_player(stand.x, stand.z)
	var heavy := HEAVY_SCENE.instantiate() as Enemy
	heavy.setup(player, arena.nav)
	heavy.position = Vector3(x, 0.0, -(FloorComposer.WALL * 0.5 + heavy.body_radius + 0.1))
	main.add_child(heavy)
	var through := 0
	var seen := 0
	var moved := 0.0
	var from := heavy.position
	for tick in ticks_for(8.0):
		player.health.heal(99.0)
		player.global_position = stand
		await physics_frames(1)
		moved = maxf(moved, flat(heavy.global_position).distance_to(flat(from)))
		if player_hits.size() > seen:
			seen = player_hits.size()
			if heavy.global_position.z < -FloorComposer.WALL * 0.5:
				through += 1
	check_eq(through, 0, "3: a heavy on the other side of the wall does not hit the player through it (hits in 8 s)")
	check(moved > 3.0, "9: the heavy goes for a doorway instead of standing behind the wall (it moved %.1f m in 8 s)" % moved)
	return true


## Rule 3 on the boss floor (after Q7-1): a pillar of the arena stops the blows of
## the mini-boss. The boss is held right behind a pillar, the player against it on
## the other side, within the radius of the boss's slam.
func test_the_miniboss_behind_a_pillar_cannot_hit_the_player() -> bool:
	if not await start_run(SEED):
		return true
	director.begin(SEED, RunPlanner.LAST_FLOOR)
	await physics_frames(3)
	var boss: Miniboss = null
	for enemy in enemies():
		if enemy is Miniboss:
			boss = enemy
		else:
			enemy.health.invulnerable = false
			kill(enemy)
	if boss == null:
		failures.append("arrangement: no mini-boss on the boss floor")
		return true
	check(await wait_for(func() -> bool: return boss.is_active(), 120), "control: the mini-boss is active")
	# The pillar nearest to the camera.
	var pillar := Rect2()
	for rect in arena.layout.obstacles:
		if not pillar.has_area() or rect.position.y > pillar.position.y:
			pillar = rect
	var stand := Vector3(pillar.get_center().x, 0.0, pillar.end.y + 0.45)
	var lair := Vector3(pillar.get_center().x, 0.0, pillar.position.y - boss.body_radius - 0.1)
	var gap := stand.distance_to(lair)
	check(gap < tuned(&"boss/slam_radius"), "control: the player is inside the radius of the slam (%.2f m of %.1f)" % [gap, tuned(&"boss/slam_radius")])
	var from := Vector3(lair.x, WeaponBase.ATTACK_HEIGHT, lair.z)
	var to := Vector3(stand.x, WeaponBase.ATTACK_HEIGHT, stand.z)
	var blocked := not arena.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)).is_empty()
	check(blocked, "control: the pillar is between them")
	var behind := await _held_boss_hits(boss, stand, lair)
	check_eq(behind, 0, "3: the mini-boss behind a pillar does not hit the player through it (hits in 8 s)")
	# The same distance with nothing between them: the test is not blind.
	var open_stand := Vector3(0.0, 0.0, 2.0)
	var open := await _held_boss_hits(boss, open_stand, open_stand + Vector3(0.0, 0.0, -gap))
	check(open > 0, "control: from the same distance in the open the mini-boss does hit (hits in 8 s: %d)" % open)
	return true


# --- what the player sees and hears -------------------------------------------------------

func test_the_halls_line_counts_cleared_halls() -> bool:
	if not await start_run(SEED):
		return true
	check_eq(floor_text(), "ЭТАЖ 50", "the floor line is as before")
	check_eq(overlay.hud.get_wave_text(), HALLS_LINE % [0, 4], "the line under it counts the halls")
	var start := start_hall()
	var order: Array[int] = [diagonal(start), start, start ^ 1]
	for step in order.size():
		kill_group(order[step])
		await physics_frames(3)
		await frames(1)
		check_eq(overlay.hud.get_wave_text(), HALLS_LINE % [step + 1, 4], "a cleared hall is counted at once, wherever it is")
	check(not overlay.hud.get_hunt_meter().visible, "no hunt line on a big floor")
	director.begin(SEED, RunPlanner.LAST_FLOOR)
	await physics_frames(3)
	await frames(1)
	check(not overlay.hud.get_wave_text().begins_with("залы"), "the boss floor has no halls line (%s)" % overlay.hud.get_wave_text())
	return true


func test_the_arrow_to_the_enemies_comes_only_when_none_is_in_sight() -> bool:
	if not await start_run(SEED):
		return true
	var pointer := overlay.hud.get_enemy_pointer()
	var start := start_hall()
	await physics_frames(30)
	await frames(1)
	check(not pointer.is_arrow_visible(), "no arrow while the start group is in the frame")
	kill_group(start)
	await physics_frames(3)
	await frames(1)
	check(not pointer.is_arrow_visible(), "the arrow does not flash up the moment the frame is empty")
	await physics_frames(ticks_for(EnemyPointer.SHOW_DELAY) + 6)
	await frames(2)
	check(pointer.is_arrow_visible(), "after %.1f s with nobody in sight the arrow comes" % EnemyPointer.SHOW_DELAY)
	check_eq(pointer.get_label_text(), EnemyPointer.LABEL_TEXT, "it is named ВРАГИ")
	var nearest: Enemy = null
	for enemy in enemies():
		if nearest == null or flat(enemy.global_position).distance_to(flat(player.global_position)) < flat(nearest.global_position).distance_to(flat(player.global_position)):
			nearest = enemy
	check(pointer.get_pointed() == nearest, "it points at the nearest living enemy, a sleeper too")
	var view := Rect2(Vector2.ZERO, Vector2(tree.root.size))
	check(view.has_point(pointer.get_arrow_position()), "the arrow is on the screen")
	check(view.encloses(pointer.get_label_rect()), "its word is on the screen")
	for block: String in ["Resources", "FloorLine"]:
		var rect := (overlay.hud.get_node(NodePath(block)) as Control).get_global_rect()
		check(not rect.has_point(pointer.get_arrow_position()), "the arrow does not lie on the %s block" % block)
		check(not rect.intersects(pointer.get_label_rect()), "its word does not lie on the %s block" % block)

	# Next to that enemy, still outside its hall when it is across a wall: in the frame either way.
	var beside := _free_point_near(nearest.global_position + (hall_centre(start) - nearest.global_position).normalized() * 5.0)
	await place_player(beside.x, beside.z)
	await frames(3)
	check(not pointer.is_arrow_visible(), "the arrow goes away when an enemy is in the frame")
	return true


func test_a_hall_wakes_with_its_own_sound_and_the_loudspeakers_stay_silent() -> bool:
	if not await start_run(SEED):
		return true
	var audio := _first_child_of_type(main, "AudioDirector") as AudioDirector
	var hunt := _first_child_of_type(main, "HuntDirector") as HuntDirector
	var hunt_events: Array[String] = []
	listen(Events.hunt_call_started, func(_speaker: Node3D, _duration: float) -> void: hunt_events.append("call"))
	listen(Events.hunt_reinforcements_called, func(_speaker: Node3D, _count: int) -> void: hunt_events.append("wave"))
	await physics_frames(60)
	check_eq(audio.play_count(&"hall_alert"), 0, "the start group gives no wake sound")
	var start := start_hall()
	kill_group(start)
	var count := enemies().size()
	var visit := _free_point_near(hall_centre(_open_neighbour()))
	await place_player(visit.x, visit.z)
	await wait_for(func() -> bool: return said("woken") > 0, 10)
	await frames(2)
	check_eq(audio.play_count(&"hall_alert"), 1, "a hall that wakes is heard once")
	check_near(Engine.time_scale, 1.0, "waking a hall does not slow time", 0.001)
	# The house has loudspeakers on a big floor but nobody to use them yet.
	await wait_for(func() -> bool: return false, ticks_for(20.0))
	check_eq(hunt_events.size(), 0, "no loudspeaker calls on a big floor on its own (%s)" % [hunt_events])
	check_near(hunt.level, 0.0, "the hunt meter stays empty", 0.0001)
	check(not overlay.hud.get_hunt_meter().visible, "no hunt line on the HUD")
	check(enemies().size() <= count, "nobody comes as reinforcements")
	check_eq(audio.play_count(&"hunt_beep"), 0, "no call is heard")
	return true


# --- helpers -----------------------------------------------------------------------------------

## Kills everybody except the sleeping groups of the given halls.
func kill_all_but_sleepers_of(keep: Array[int]) -> void:
	for index in halls().size():
		if not keep.has(index):
			kill_group(index)


func _open_neighbour() -> int:
	for index in neighbours(start_hall()):
		if doorway(start_hall(), index) != Vector3.INF:
			return index
	return -1


func _all_active(group_index: int) -> bool:
	for enemy in group(group_index):
		if not enemy.is_active():
			return false
	return true


func _free_point_near(centre: Vector3) -> Vector3:
	for ring in 8:
		for step in 8:
			var angle := TAU * step / 8.0
			var point := centre + Vector3(cos(angle), 0.0, sin(angle)) * float(ring)
			var local := arena.to_local(point)
			if arena.layout.is_free(Vector2(local.x, local.z), 0.6):
				return point
	return centre


## Living enemies that are neither in the player's hall nor within 14 m of the player.
func _far_ones(everybody: Array[Enemy]) -> Array[String]:
	return _left_behind(everybody, hall_at(player.global_position), 14.0)


func _left_behind(followers: Array[Enemy], hall: int, near: float = 12.0) -> Array[String]:
	var out: Array[String] = []
	for enemy in followers:
		if not is_instance_valid(enemy) or enemy.health.is_dead():
			continue
		if hall_at(enemy.global_position) == hall:
			continue
		if flat(enemy.global_position).distance_to(flat(player.global_position)) <= near:
			continue
		out.append("%s@%s" % [kind_of(enemy), _point_text(enemy.global_position)])
	return out


func _enemy_nodes() -> int:
	var count := 0
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		if is_instance_valid(node) and not node.is_queued_for_deletion() and node is Enemy:
			var enemy: Enemy = node
			if not enemy.health.is_dead():
				count += 1
	return count


## Puts the player against the wall between the start hall and the hall north of
## it, far from the doorways, and an attacker of `scene` right behind that wall.
## Returns how many times in 4 s the player was hit while the attacker was still
## on its own side.
func _attacker_across_the_wall(scene: PackedScene) -> int:
	var start := start_hall()
	var rect := halls()[start].rect
	var x := NAN
	var probe := rect.position.x + 4.0
	while probe <= rect.end.x - 4.0 and is_nan(x):
		var solid := true
		for offset: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
			solid = solid and not arena.layout.is_free(Vector2(probe + offset, 0.0), 0.05)
		if solid and arena.layout.is_free(Vector2(probe, 1.0), 0.45) and arena.layout.is_free(Vector2(probe, -1.4), 0.75):
			x = probe
		probe += 0.5
	if is_nan(x):
		failures.append("arrangement: no stretch of wall 8 m away from every doorway")
		return -1
	await place_player(x, FloorComposer.WALL * 0.5 + 0.45)
	var attacker := scene.instantiate() as Enemy
	attacker.setup(player, arena.nav)
	attacker.position = Vector3(x, 0.0, -(FloorComposer.WALL * 0.5 + attacker.body_radius + 0.1))
	main.add_child(attacker)
	var gap := flat(player.global_position).distance_to(flat(attacker.global_position))
	check(gap < 2.6, "control: the attacker is %.2f m from the player, with the wall between them" % gap)
	var through := 0
	var seen := 0
	for tick in ticks_for(4.0):
		player.health.heal(99.0)
		# Held against the wall: a blow must not push the player out of the test.
		player.global_position = Vector3(x, 0.0, FloorComposer.WALL * 0.5 + 0.45)
		await physics_frames(1)
		if player_hits.size() > seen:
			seen = player_hits.size()
			if is_instance_valid(attacker) and attacker.global_position.z < -FloorComposer.WALL * 0.5:
				through += 1
	if is_instance_valid(attacker):
		attacker.queue_free()
	await physics_frames(2)
	return through


## Holds the player at `stand` and the mini-boss at `lair` for 8 s. Returns how
## many times the player was hit.
func _held_boss_hits(boss: Miniboss, stand: Vector3, lair: Vector3) -> int:
	await place_player(stand.x, stand.z)
	boss.global_position = lair
	boss.reset_physics_interpolation()
	await physics_frames(2)
	player_hits.clear()
	for tick in ticks_for(8.0):
		player.health.heal(99.0)
		player.global_position = stand
		if is_instance_valid(boss):
			boss.global_position = lair
		await physics_frames(1)
	return player_hits.size()
