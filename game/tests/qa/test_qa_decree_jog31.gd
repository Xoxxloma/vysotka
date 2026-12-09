## Acceptance, rules 8yam.11 (task 31, «Бег трусцой», from tier 2; game-developer's f7ba05f):
##   - idle - the hero not moving (faster than 0.5 m/s) and doing nothing; idle longer than decree/jog_grace 1 s:
##     decree/jog_dps 3 a second, as a hazard's harm;
##   - not idle: the strong blow's windup and blow, the fists' series, the grab and the throw, the drum's shot,
##     a stun, E (a pick-up, a talk) - and 0.3 s after each;
##   - from 0.5 s idle the floor under him heats - a spot from a dark amber to the danger's red, a haze;
##   - the enemies untouched;
##   - the record: the harm of standing.
## By F1 (decree/force 6) in tier 2's first fighting room, the room kept in its fight by a creep standing in its
## corner (the decree ends with the room). Read by game-developer's names: the harm's hits tagged `jog`, the
## decree's JogHeat spot, its counters' idle_damage.
extends "res://tests/qa/qa_base.gd"

const MARK := "&\"decree/jog_dps\":"
const GRACE := 1.0
const DPS := 3.0
const TAG := &"jog"
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"t2/enemy_dmg": 0.0, &"wave/spawn_telegraph": 0.0,
	&"psychosis/bonus_max": 0.0, &"decree/force": 6.0, &"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0,
}

var _keeper: Enemy
var _stuck := false


func test_standing_idle_burns_and_moving_does_not() -> bool:
	if not awaits_text(MARK, "rules 8ям.11: «Бег трусцой»"):
		return true
	var jog: Object = await _to_the_decree(&"jog", 31101)
	if jog == null:
		await finish()
		return true
	check_near(game_knob(&"decree/jog_grace"), GRACE, "§8ям.11 decree/jog_grace 1 s", 0.001)
	check_near(game_knob(&"decree/jog_dps"), DPS, "§8ям.11 decree/jog_dps 3", 0.001)
	player.health.invulnerable = false
	var spot := (jog as Node).find_child("JogHeat", true, false) as Node3D if jog is Node else null
	# Stand still, from a walk (busy before it): no harm in the first second, then 3 a second.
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
		if clock.now - from < HEAT_BEFORE:
			warm_early = warm_early or hot
		elif clock.now - from > 0.7:
			warm_late = warm_late or hot
		while seen < player_hits.size():
			var hit: HitInfo = player_hits[seen]
			seen += 1
			if hit.tag == TAG:
				harm += hit.amount
				if first < 0.0:
					first = clock.now - from
	check(first >= GRACE - 0.05, "§8ям.11 no harm in the first second standing: the first at %.2f s" % first)
	check_near(harm, (3.0 - GRACE) * DPS, "§8ям.11 standing 3 s: 3 a second after the first (a tick 0.5 s)", 0.5 * DPS + 0.01)
	check(spot != null, "control: the decree's heat spot (JogHeat)")
	check(not warm_early, "§8ям.11 the floor not yet hot before 0.5 s standing")
	check(warm_late, "§8ям.11 the floor heats under him from 0.5 s standing")
	# Moving: no harm.
	_drop_pickups()
	seen = player_hits.size()
	await _walk(4.0)
	check(_jog_harm(seen) == 0.0, "§8ям.11 moving 4 s: no harm (%.1f)" % _jog_harm(seen))
	# Punching every 0.9 s: busy, and 0.3 s after each - no harm.
	seen = player_hits.size()
	var until := clock.now + 4.0
	while clock.now < until and not _stuck and not tree.paused:
		await tap(&"punch")
		await _wait(0.9)
	check(_jog_harm(seen) == 0.0, "§8ям.11 punching every 0.9 s standing: never idle 1 s, no harm (%.1f)" % _jog_harm(seen))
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


const HEAT_BEFORE := 0.4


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
	await start_main(run_seed, KNOBS)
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
