## Acceptance, rules 8yam.8 with 093642f (task 31, «Очередь»; game-developer-3's a98421a):
##   - a circle decree/queue_radius 1.5 m (3 m across) on the open floor, not nearer than 5 m to where the hero
##     came in;
##   - the progress decree/queue_sec 30 s in all - it grows while the hero is in the circle and no enemy is in
##     it; out of it it melts decree/queue_decay 0.5 s a second, never below 0;
##   - the enemies go to the circle first and stand in it; on the hero out of it as usual when he is near
##     (game-developer-3's [РЕШЕНИЕ]: nearer than decree/queue_near 4 m they go at him);
##   - at 100 % the board «СЛЕДУЮЩИЙ» (QUEUE_NEXT_<N>), the enemies left run to the doors and vanish - no
##     scrap for them, not killed - the door open, the room's reward as always;
##   - the record: the time till «следующий», the seconds the enemies held the circle.
## The queue by F1 (decree/force 3) in the first ordinary fighting room of a tier's plan (run/structure 1).
## Read by game-developer-3's names: director.decree() - centre, radius, progress, done, enemy_in_circle();
## its counters next_sec, held_sec; the boards' reaction_waiting() / shown. The other enemies killed as they
## come where a test wants the circle clear.
extends "res://tests/qa/qa_base.gd"

const MARK := "func _gate("
const RADIUS := 1.5
const QUEUE_SEC := 30.0
const DECAY := 0.5
const FROM_ENTRY := 5.0
## decree/queue_loop 1 (the author's text: the room's last wave round again; 4370a45 made 0 the default): the
## progress checks below at its own pace, the table never «all down» (31.13d's x3 is its own test).
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"psychosis/bonus_max": 0.0, &"decree/force": 3.0, &"run/structure": 1.0,
	&"decree/queue_loop": 1.0,
}
const FINISH_RATE := 3.0
const QUEUE_CODE := "res://run/decrees/queue.gd"
## 31.13e (4370a45): no looped waves on tier 1 either - the knob's default 0 in queue.gd.
const LOOP_0 := "&\"decree/queue_loop\": 0.0"

var _entry := Vector3.ZERO


## 8yam.8: its place, its numbers; the progress growing in the circle, melting out of it to 0 and no lower,
## standing while an enemy is in it; at 30 s - «СЛЕДУЮЩИЙ», the enemies left run off and vanish unkilled,
## the room cleared, a door open; the record's time and held seconds.
func test_the_queue_comes_up_in_its_circle() -> bool:
	if not awaits_text(MARK, "rules 8ям.8: «Очередь»"):
		return true
	var queue: Object = await _to_the_queue(31801)
	if queue == null:
		await finish()
		return true
	for pair: Array in [[&"decree/queue_radius", RADIUS], [&"decree/queue_sec", QUEUE_SEC], [&"decree/queue_decay", DECAY], [&"decree/queue_from_entry", FROM_ENTRY]]:
		check_near(game_knob(pair[0]), float(pair[1]), "§8ям.8 %s %s" % [pair[0], pair[1]], 0.001)
	var centre: Vector3 = queue.get(&"centre")
	check(centre.is_finite(), "§8ям.8 the circle has its place")
	if not centre.is_finite():
		await finish()
		return true
	check_near(float(queue.get(&"radius")), RADIUS, "§8ям.8 the circle 1.5 m round", 0.001)
	check(not player.body_blocked_at(centre) and not arena.over_pit(centre, RADIUS), "§8ям.8 the circle on the open floor: %s" % centre.snappedf(0.01))
	check(flat_distance(centre, _entry) >= FROM_ENTRY - 0.05, "§8ям.8 not nearer than 5 m to where the hero came in: %.2f m" % flat_distance(centre, _entry))
	var started := clock.now
	# In the circle, its floor clear: +1 s a second.
	place_player(centre)
	var from := float(queue.get(&"progress"))
	await _clear_for(3.0)
	check_near(float(queue.get(&"progress")) - from, 3.0, "§8ям.8 in the circle, no enemy in it: the queue +3 s in 3 s", 0.1)
	# Out of it: -0.5 s a second.
	var out := _out_of(centre)
	place_player(out)
	from = float(queue.get(&"progress"))
	await _clear_for(2.0)
	check_near(float(queue.get(&"progress")) - from, -2.0 * DECAY, "§8ям.8 out of the circle: -1 s in 2 s", 0.1)
	# Never below 0.
	await _clear_for(float(queue.get(&"progress")) / DECAY + 1.5)
	check_near(float(queue.get(&"progress")), 0.0, "§8ям.8 it melts to 0 and no lower", 0.001)
	# An enemy in the circle: it stands, the hero in it.
	place_player(centre)
	await _clear_for(1.0)
	var keep := spawn(&"creep", centre + Vector3(0.6, 0.0, 0.0))
	await physics_frames(3)
	from = float(queue.get(&"progress"))
	await _clear_for(2.0, [keep])
	check(bool(queue.call(&"enemy_in_circle")), "control: the creep stands in the circle")
	check_near(float(queue.get(&"progress")) - from, 0.0, "§8ям.8 an enemy in the circle: the queue stands", 0.02)
	kill(keep)
	# The queue up to 30 s, the circle kept clear; a second short of it two enemies left alive at the floor
	# farthest from the circle (spawned then: the enemies go to the circle first, and any spared longer stands
	# in it and holds the queue - 50 s on bd2b9d9).
	var left: Array = []
	var left_ids: Array[int] = []
	var deaths_before := deaths.size()
	var until := clock.now + QUEUE_SEC + 5.0
	while not bool(queue.get(&"done")) and clock.now < until:
		if left.is_empty() and float(queue.get(&"progress")) >= QUEUE_SEC - 1.0:
			for at in _far_from(centre, 2):
				var one := spawn(&"creep", at)
				left.append(one)
				left_ids.append(one.get_instance_id())
			deaths_before = deaths.size()
		await _clear_for(0.1 if not left.is_empty() else 0.5, left)
		place_player(centre)
	check(left.size() == 2, "control: two enemies left alive as the queue comes up")
	check(bool(queue.get(&"done")), "§8ям.8 the queue came up at 100 %%: %.1f s of %.0f" % [float(queue.get(&"progress")), QUEUE_SEC])
	var done_at := clock.now
	# «СЛЕДУЮЩИЙ» on the boards: waiting its turn or shown.
	var next_lines: Array[String] = []
	for n in range(1, 6):
		var key := "QUEUE_NEXT_%d" % n
		if ui_text(StringName(key)) != key:
			next_lines.append(ui_text(StringName(key)))
	var boards := 0
	var said := 0
	for board in tree.get_nodes_in_group(LedBoard.GROUP):
		if board is LedBoard and arena.is_ancestor_of(board):
			boards += 1
			if next_lines.has(String((board as LedBoard).reaction_waiting())) or next_lines.has(String(board.get(&"shown"))):
				said += 1
	if boards > 0:
		check(said == boards, "§8ям.8 the boards: «СЛЕДУЮЩИЙ» (%d of %d)" % [said, boards])
	# The two left run to the doors and vanish, not killed; the room cleared, a door open.
	var gone_until := clock.now + 10.0
	# Untyped: a vanished one is freed (a typed parameter would not take it).
	var still := func(e: Variant) -> bool: return is_instance_valid(e) and (e as Node).is_inside_tree()
	while clock.now < gone_until and left.any(still):
		await physics_frames(1)
	check(not left.any(still), "§8ям.8 the enemies left run off and vanish")
	# By the ids (two freed objects compare equal: the enemies cleared before matched the vanished two).
	var killed: Array[String] = []
	for n in range(deaths_before, deaths.size()):
		if left_ids.has(int(deaths[n].get("id", 0))):
			killed.append("%s/%s at %.2f s after it came up" % [deaths[n]["kind"], deaths[n]["tag"], float(deaths[n]["t"]) - done_at])
	check(killed.is_empty(), "§8ям.8 they vanish, not killed (no scrap for them): %s" % [killed])
	var clear_until := clock.now + 5.0
	while director.state == RunDirector.State.FIGHT and clock.now < clear_until:
		await physics_frames(1)
	check(director.state != RunDirector.State.FIGHT, "§8ям.8 the room cleared")
	var open := false
	for door in arena.get_doors():
		open = open or door.is_open()
	check(open, "§8ям.8 a door open")
	# The record: the time till «следующий», the seconds the enemies held the circle (the creep's 2 s).
	var stats: Dictionary = queue.get(&"counters") if queue.get(&"counters") is Dictionary else {}
	check(stats.has("next_sec") and absf(float(stats.get("next_sec", -1.0)) - (done_at - started)) <= 2.0, "§8ям.8 the record: the time till «следующий» %.1f s (the queue's own %.1f)" % [float(stats.get("next_sec", -1.0)), done_at - started])
	check(float(stats.get("held_sec", -1.0)) >= 1.8 and float(stats.get("held_sec", -1.0)) <= 3.5, "§8ям.8 the record: the enemies held the circle ~2 s: %.2f" % float(stats.get("held_sec", -1.0)))
	await finish()
	return true


## 8yam.8: the enemies go to the circle first - the hero standing 8 m off it, they come and stand in it.
func test_the_enemies_go_to_the_circle() -> bool:
	if not awaits_text(MARK, "rules 8ям.8: the enemies to the circle"):
		return true
	var queue: Object = await _to_the_queue(31802)
	if queue == null:
		await finish()
		return true
	var centre: Vector3 = queue.get(&"centre")
	if not centre.is_finite():
		check(false, "control: the circle has its place")
		await finish()
		return true
	place_player(_out_of(centre, 8.0))
	var held := 0.0
	var until := clock.now + 10.0
	while clock.now < until:
		await physics_frames(1)
		if bool(queue.call(&"enemy_in_circle")):
			held += TICK
	check(held >= 1.0, "§8ям.8 the enemies go to the circle and stand in it, the hero 8 m off: %.1f s of 10 in it" % held)
	await finish()
	return true


## The game, a tier's plan, decree/force 3: walked to the first room the queue takes, its circle laid
## (the decree begins with the first wave); the queue, or null.
func _to_the_queue(run_seed: int, knobs: Dictionary = KNOBS) -> Object:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await physics_frames(3)
	if int(knobs.get(&"run/start_tier", 1.0)) >= 2 and int(director.run.room) == 0:
		await _up_the_stairs()
	_entry = player.global_position
	for step in 5:
		if StringName(director.call(&"decree_id")) == &"queue":
			break
		await clear_room()
		await physics_frames(8)
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS]:
			if kind == &"" and door_of(k) != null:
				kind = k
		if kind == &"" or not await walk_through(kind):
			break
		await physics_frames(2)
		_entry = player.global_position
	check_eq(StringName(director.call(&"decree_id")), &"queue", "control: the queue in a fighting room (room %d)" % int(director.run.room))
	var queue: Object = director.call(&"decree")
	var until := clock.now + 6.0
	while queue != null and not (queue.get(&"centre") as Vector3).is_finite() and clock.now < until:
		await physics_frames(1)
	return queue


## Rules 8yam.8 with 31.13d (0cb86d2) and 31.13e (4370a45): no wave comes round (decree/queue_loop 0, the
## default) - after the room's table none come; once all are down (none alive, none on the way in) the rest of
## the progress runs decree/queue_finish_rate 3 times as fast in the clear circle. Tier 2 (31.13d); tier 1
## once queue.gd's default is 0 (31.13e), PENDING till then.
func test_the_rest_runs_x3_once_all_are_down() -> bool:
	if not awaits_text(MARK, "rules 8ям.8: «Очередь»"):
		return true
	for tier in [2, 1]:
		if tier == 1 and not awaits_in(QUEUE_CODE, LOOP_0, "rules 8ям.8 (31.13e, 4370a45): no looped waves on tier 1 either"):
			continue
		await _all_down_then_x3(tier)
	return true


func _all_down_then_x3(tier: int) -> void:
	var knobs := KNOBS.duplicate()
	knobs.erase(&"decree/queue_loop")
	if tier >= 2:
		MetaStore.reach_tier(2)
		knobs.merge({&"run/tiers": 2.0, &"run/start_tier": 2.0, &"t2/enemy_dmg": 0.0}, true)
	var queue: Object = await _to_the_queue(31810 + tier, knobs)
	var tag := "tier %d" % tier
	if queue == null or not (queue.get(&"centre") as Vector3).is_finite():
		check(false, "control: %s the queue and its circle (seed %d)" % [tag, 31810 + tier])
		await finish()
		return
	check_near(game_knob(&"decree/queue_finish_rate"), FINISH_RATE, "§8ям.8 decree/queue_finish_rate 3", 0.001)
	var centre: Vector3 = queue.get(&"centre")
	# The table's waves down as they come, the hero in the circle (each wave comes with it clear).
	var table := int(waves.wave_count)
	var until := clock.now + 90.0
	while clock.now < until and not _all_down() and not bool(queue.get(&"done")):
		place_player(centre)
		await _clear_for(0.2)
	check(_all_down(), "control: %s the table's %d waves all down (in 90 s; done %s)" % [tag, table, queue.get(&"done")])
	if not _all_down() or bool(queue.get(&"done")):
		await finish()
		return
	# Room for 2 s of x3 under 30: out of the circle it melts (0.5 s a second) to 10 s at most.
	var progress := float(queue.get(&"progress"))
	if progress > QUEUE_SEC - 12.0:
		place_player(_out_of(centre))
		await _clear_for((progress - (QUEUE_SEC - 12.0)) / DECAY + 0.3)
	place_player(centre)
	await physics_frames(2)
	var from := float(queue.get(&"progress"))
	await _clear_for(2.0)
	check_near(float(queue.get(&"progress")) - from, 2.0 * FINISH_RATE, "§8ям.8 %s all down, the circle clear: the rest x3 - +6 s in 2 s" % tag, 0.15)
	check_eq(int(waves.wave_count), table, "§8ям.8 %s no wave after the room's table (none round again)" % tag)
	check(_all_down(), "§8ям.8 %s none come after the table: still all down" % tag)
	await finish()


## The room's table down: its last wave under way, none alive, none on the way in.
func _all_down() -> bool:
	return int(waves.wave_index) >= int(waves.wave_count) - 1 and waves.alive_count() == 0 and waves.pending_count() == 0


## From the basement's stairs to the tier's room 1 (as test_qa_enemies21).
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


## `seconds` of the game with every enemy but `spare` killed as it comes (the circle clear).
func _clear_for(seconds: float, spare: Array = []) -> void:
	var until := clock.now + seconds
	while clock.now < until:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy is Enemy and not spare.has(enemy) and (enemy as Enemy).is_active():
				kill(enemy)
		await physics_frames(1)


## `count` free points of the room farthest from `centre`, 3 m apart at least (every 1 m of its floor).
func _far_from(centre: Vector3, count: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var size: Vector2 = arena.layout.size
	var x := -size.x / 2.0 + 1.0
	while x <= size.x / 2.0 - 1.0:
		var z := -size.y / 2.0 + 1.0
		while z <= size.y / 2.0 - 1.0:
			var at := arena.to_global(Vector3(x, 0.0, z))
			if not player.body_blocked_at(at) and not arena.over_pit(at, 0.6):
				points.append(at)
			z += 1.0
		x += 1.0
	points.sort_custom(func(a: Vector3, b: Vector3) -> bool: return flat_distance(a, centre) > flat_distance(b, centre))
	var out: Array[Vector3] = []
	for p in points:
		if out.size() >= count:
			break
		if out.all(func(q: Vector3) -> bool: return flat_distance(p, q) >= 3.0):
			out.append(p)
	return out


## A free point `away` m from `centre` (around it), out of the circle.
func _out_of(centre: Vector3, away: float = 4.0) -> Vector3:
	for degrees in range(0, 360, 30):
		var at := centre + Vector3(away, 0.0, 0.0).rotated(Vector3.UP, deg_to_rad(float(degrees)))
		var local := arena.to_local(at)
		if arena.layout.bounds().grow(-0.6).has_point(Vector2(local.x, local.z)) and not player.body_blocked_at(at) and not arena.over_pit(at, 0.5):
			return at
	return centre + Vector3(absf(away), 0.0, 0.0)
