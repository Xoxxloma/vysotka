## Acceptance, rules 8yam.11 (task 31, «Бег трусцой», from tier 2; game-developer's f7ba05f):
##   - idle - the hero not moving (faster than 0.5 m/s) and doing nothing; idle longer than decree/jog_grace 1 s:
##     decree/jog_dps 3 a second, as a hazard's harm;
##   - not idle: the strong blow's windup and blow, the fists' series, the grab and the throw, the drum's shot,
##     a stun, E (a pick-up, a talk) - and 0.3 s after each;
##   - from half the grace idle (decree/jog_grace x 0.5: 0.25 s of 0.5, the lead on QA's find after 31.16b)
##     the floor under him heats - a spot from a dark amber to the danger's red, a haze;
##   - the enemies untouched;
##   - the record: the harm of standing.
## By F1 (decree/force at the jog's place in the game's order: 6, 5 since 8yap.1) in tier 2's first fighting room, the room kept in its fight by a creep standing in its
## corner (the decree ends with the room). Read by game-developer's names: the harm's hits tagged `jog`, the
## decree's JogHeat spot, its counters' idle_damage.
extends "res://tests/qa/qa_base.gd"

## decree/jog_grace: 1 s (8yam.11), 0.5 s with question 46's trail (df57c81d) - the trail's knob in the game
## (decree/jog_trail_sec) says which rule it plays.
const GRACE_FIRST := 1.0
const GRACE_46 := 0.5
const TRAIL_SEC := 2.0
const TRAIL_RADIUS := 1.0
const DPS := 3.0
const TAG := &"jog"
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"t2/enemy_dmg": 0.0, &"wave/spawn_telegraph": 0.0,
	&"psychosis/bonus_max": 0.0, &"decree/force": 6.0, &"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0,
}

var _keeper: Enemy
var _stuck := false


func test_standing_idle_burns_and_moving_does_not() -> bool:
	var jog: Object = await _to_the_decree(&"jog", 31101)
	if jog == null:
		await finish()
		return true
	var grace := GRACE_FIRST if is_nan(game_knob(&"decree/jog_trail_sec")) else GRACE_46
	check_near(game_knob(&"decree/jog_grace"), grace, "§8ям.11 decree/jog_grace %.1f s" % grace, 0.001)
	check_near(game_knob(&"decree/jog_dps"), DPS, "§8ям.11 decree/jog_dps 3", 0.001)
	player.health.invulnerable = false
	var spot := (jog as Node).find_child("JogHeat", true, false) as Node3D if jog is Node else null
	# Stand still, from a walk (busy before it): no harm for the grace, then 3 a second.
	await _walk(0.6)
	var from := clock.now
	var seen := player_hits.size()
	var first := -1.0
	var harm := 0.0
	var warm_early := false
	var warm_late := false
	var frames := 0
	while clock.now < from + 3.0 and not _stuck:
		await physics_frames(1)
		frames += 1
		_still_running(frames, 3.0)
		var hot := spot != null and spot.is_visible_in_tree()
		if clock.now - from < grace * HEAT_SHARE - HEAT_EARLY:
			warm_early = warm_early or hot
		elif clock.now - from > grace * HEAT_SHARE + HEAT_LATE:
			warm_late = warm_late or hot
		while seen < player_hits.size():
			var hit: HitInfo = player_hits[seen]
			seen += 1
			if hit.tag == TAG:
				harm += hit.amount
				if first < 0.0:
					first = clock.now - from
	check(first >= grace - 0.05, "§8ям.11 no harm for the first %.1f s standing: the first at %.2f s" % [grace, first])
	check_near(harm, (3.0 - grace) * DPS, "§8ям.11 standing 3 s: 3 a second after the first (a tick 0.5 s)", 0.5 * DPS + 0.01)
	check(spot != null, "control: the decree's heat spot (JogHeat)")
	check(not warm_early, "§8ям.11 the floor not yet hot before %.2f s standing (half the grace)" % (grace * HEAT_SHARE - HEAT_EARLY))
	check(warm_late, "§8ям.11 the floor heats under him from half the grace: hot after %.2f s standing" % (grace * HEAT_SHARE + HEAT_LATE))
	# Moving: no harm - on fresh floor 4 m off or more (the spot he stood on burns 2 s more once he left it, question 46:
	# the trail's own test).
	_drop_pickups()
	var stood := player.global_position
	await _step_off()
	place_player(_free_floor([stood], 4.0))
	seen = player_hits.size()
	await _walk(4.0)
	check(_jog_harm(seen) == 0.0, "§8ям.11 moving 4 s: no harm (%.1f)" % _jog_harm(seen))
	# Punching (busy, and 0.3 s after each) more often than the grace lets him idle - no harm. On fresh floor
	# 4 m off again (no trail of his there).
	place_player(_free_floor([stood, player.global_position], 4.0))
	var every := minf(0.9, grace + 0.1)
	seen = player_hits.size()
	var until := clock.now + 4.0
	while clock.now < until and not _stuck and not tree.paused:
		await tap(&"punch")
		await _wait(every)
	check(_jog_harm(seen) == 0.0, "§8ям.11 punching every %.1f s standing: never idle %.1f s, no harm (%.1f)" % [every, grace, _jog_harm(seen)])
	# The enemies untouched; the record.
	var on_enemies := 0
	for entry: Dictionary in enemy_hits:
		if StringName(entry.get("tag", &"")) == TAG:
			on_enemies += 1
	check(on_enemies == 0, "§8ям.11 the enemies untouched: %d jog hits on them" % on_enemies)
	var stats: Dictionary = jog.get(&"counters") if jog.get(&"counters") is Dictionary else {}
	check(absf(float(stats.get("idle_damage", -1.0)) - _jog_harm(0)) <= 0.6, "§8ям.11 the record: the harm of standing %.1f (taken %.1f)" % [float(stats.get("idle_damage", -1.0)), _jog_harm(0)])
	await finish()
	return true


## The floor heats from this share of the grace (§8ям.11, the lead after 31.16b); the checks' slack about it:
## not hot 0.05 s before, hot 0.1 s after (at grace 0.5 - before 0.2 s, after 0.35 s).
const HEAT_SHARE := 0.5
const HEAT_EARLY := 0.05
const HEAT_LATE := 0.1


## Question 46 (df57c81d, §8ям.11): where he stood idle (a circle of 1 m) burns decree/jog_trail_sec 2 s more
## after he left - the same harm if he comes back; then it is cold. Tried by coming back busy (punching: the
## idle rule takes nothing from him then) - within the 2 s harmed, after them not. PENDING till the game has
## the trail's knob.
func test_the_trail_burns_2_s_where_he_stood() -> bool:
	var jog: Object = await _to_the_decree(&"jog", 31102)
	if jog == null:
		await finish()
		return true
	if is_nan(game_knob(&"decree/jog_trail_sec")):
		pending("§8ям.11 (question 46) the trail where he stood - awaits decree/jog_trail_sec in the game")
		await finish()
		return true
	check_near(game_knob(&"decree/jog_trail_sec"), TRAIL_SEC, "§8ям.11 decree/jog_trail_sec 2 s", 0.001)
	player.health.invulnerable = false
	for round in 2:
		# Idle on a spot till it burns, then off it the way a player leaves: walking (a teleport keeps him
		# idle - the burning goes with him), then 2 m off (out of its circle of 1 m).
		await _walk(0.6)
		var spot := player.global_position
		await _wait(GRACE_46 + 0.8)
		await _step_off()
		var left := clock.now
		check(_trail_near(jog, spot), "control: a trail where he stood (round %d)" % round)
		place_player(_free_floor([spot], TRAIL_RADIUS + 1.0))
		# Round 0: back within the trail's 2 s; round 1: back after them (walking away the while: never idle).
		if round == 1:
			# Its walk 4 m off (right and left there - never across the spot's circle).
			place_player(_free_floor([spot], 4.0))
			await _walk(TRAIL_SEC + 0.6)
		else:
			await _wait(0.3)
		place_player(spot)
		var seen := player_hits.size()
		var until := clock.now + 1.0
		while clock.now < until and not _stuck and not tree.paused:
			await tap(&"punch")
			await _wait(0.25)
		var since := clock.now - left
		if round == 0:
			check(_jog_harm(seen) > 0.0, "§8ям.11 (q46) back on the spot %.1f s after he left, busy: it burns (%.1f)" % [since, _jog_harm(seen)])
		else:
			check(_jog_harm(seen) == 0.0, "§8ям.11 (q46) back on the spot %.1f s after he left, busy: cold (%.1f)" % [since, _jog_harm(seen)])
		# Off for the next round, walking (no new trail of his to come back to).
		place_player(_free_floor([spot], 4.0))
		await _walk(TRAIL_SEC + 0.5)
	await finish()
	return true


## The free floor nearest the first of `avoid`, at least `gap` from each of them, with room for _walk's
## steps (3 m to its right): none blocked, none over a pit - the room's grid by 1 m, 1.5 m off its walls.
func _free_floor(avoid: Array, gap: float) -> Vector3:
	var size: Vector2 = arena.layout.size
	var best := Vector3(INF, 0.0, INF)
	for i in int(size.x) - 2:
		for j in int(size.y) - 2:
			var at := arena.to_global(Vector3(-size.x / 2.0 + 1.5 + i, 0.0, -size.y / 2.0 + 1.5 + j))
			var ok := true
			for other: Vector3 in avoid:
				ok = ok and flat_distance(at, other) >= gap
			for step in 4:
				var on := at + Vector3(step, 0.0, 0.0)
				ok = ok and not player.body_blocked_at(on) and not arena.over_pit(on, 0.6)
			if ok and (not best.is_finite() or flat_distance(at, avoid[0]) < flat_distance(best, avoid[0])):
				best = at
	check(best.is_finite(), "control: free floor %.1f m off where he stood (room %s)" % [gap, room_label()])
	return best if best.is_finite() else avoid[0]


## Off the spot walking (0.2 s right): idle no more, his burning spot left as a trail where he stood.
func _step_off() -> void:
	hold(&"move_right")
	await _wait(0.2)
	release(&"move_right")


## A hot trail within half a metre of `at` - by the decree's trails() ([{at, left}]); true without it (the
## harm the checks).
func _trail_near(jog: Object, at: Vector3) -> bool:
	if not jog.has_method(&"trails"):
		return true
	for one: Dictionary in jog.call(&"trails"):
		if flat_distance(one["at"], at) <= 0.5:
			return true
	return false


func _jog_harm(from: int) -> float:
	var sum := 0.0
	for n in range(from, player_hits.size()):
		var hit: HitInfo = player_hits[n]
		if hit.tag == TAG:
			sum += hit.amount
	return sum


## Walking right and left by the keys for `seconds` (never idle), back where he was.
func _walk(seconds: float) -> void:
	var until := clock.now + seconds
	var right := true
	# Till less than a frame is left (a remainder under _wait's slack waited nothing: step 1 froze here twice).
	while until - clock.now > TICK * 0.5 and not _stuck and not tree.paused:
		var key := &"move_right" if right else &"move_left"
		hold(key)
		await _wait(minf(0.5, until - clock.now))
		release(key)
		right = not right


## Waits `seconds` of game time - never longer than twice their frames: a pause (a pick-up's screen) stops the
## game's clock, a failure then, not a hang (step 1 on 4fa7801 hung here 24 min).
func _wait(seconds: float) -> void:
	var until := clock.now + seconds - 0.0001
	# At least one frame whatever is asked (a loop of zero waits never lets the game go on).
	await physics_frames(1)
	var frames := 1
	while clock.now < until and not _stuck and not tree.paused:
		await physics_frames(1)
		frames += 1
		_still_running(frames, seconds)
	_still_running(frames, seconds)


## False (and one failure) once the game is paused or `frames` are past twice `seconds`' worth.
func _still_running(frames: int, seconds: float) -> bool:
	if _stuck:
		return false
	if tree.paused or frames > int(ceil(seconds * 120.0)) + 30:
		_stuck = true
		check(false, "control: the game's clock stopped (paused %s) at %.2f s, room %s" % [tree.paused, clock.now, room_label()])
	return not _stuck


## No pick-up in the room (one taken opens its screen and pauses the game).
func _drop_pickups() -> void:
	for group: StringName in [ModulePickup.GROUP, AugmentPickup.GROUP, UpgradePickup.GROUP]:
		for node in tree.get_nodes_in_group(group):
			node.queue_free()


## Tier 2 with decree/force `force`: up the stairs, to the first room `id` takes, the room quiet but its
## fight on (a creep standing in a far corner, the rest killed, no more waves); the decree, or null.
func _to_the_decree(id: StringName, run_seed: int) -> Object:
	MetaStore.reach_tier(2)
	await start_main(run_seed, KNOBS.merged({&"decree/force": _force_of(&"jog")}, true))
	no_hit_stop()
	keyboard_device()
	await physics_frames(5)
	_note("started")
	if int(director.run.room) == 0:
		await _up_the_stairs()
	for step in 5:
		_note("step %d" % step)
		if StringName(director.call(&"decree_id")) == id or tree.paused:
			break
		await clear_room()
		await physics_frames(8)
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS]:
			if kind == &"" and door_of(k) != null:
				kind = k
		if kind == &"" or not await walk_through(kind):
			break
		await physics_frames(3)
	_note("at the decree")
	check_eq(StringName(director.call(&"decree_id")), id, "control: %s in a fighting room of tier 2 (room %d)" % [id, int(director.run.room)])
	var decree: Object = director.call(&"decree")
	if decree == null:
		return null
	var size: Vector2 = arena.layout.size
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := arena.to_global(Vector3(corner.x * (size.x / 2.0 - 1.5), 0.0, corner.y * (size.y / 2.0 - 1.5)))
		if not player.body_blocked_at(at) and not arena.over_pit(at, 0.6):
			_keeper = spawn(&"creep", at)
			break
	waves.stop()
	for enemy in waves.get_enemies():
		if enemy != _keeper:
			kill(enemy)
	await physics_frames(5)
	_drop_pickups()
	# The hero in the room's middle (free), off the keeper.
	place_player(arena.to_global(Vector3(arena.layout.player_spawn.x, 0.0, arena.layout.player_spawn.y)))
	await physics_frames(3)
	return decree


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


## Where the way to the decree is (the check's log): the room, its type, decree, the director's state, a pause.
func _note(what: String) -> void:
	print("NOTE %s %s: room %s %s, decree %s, state %d, paused %s, t %.1f" % [get_script().resource_path.get_file(), what, room_label(), director.call(&"room_type") if director != null else "?", director.call(&"decree_id") if director != null else "?", int(director.state) if director != null else -1, tree.paused, clock.now if clock != null else -1.0])


## F1's decree/force for `id`: its place in the game's own order (8yap.1 took «Очередь» out of it).
static func _force_of(id: StringName) -> float:
	return float(Decree.ORDER.find(id) + 1)
