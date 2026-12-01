## Acceptance, rules 8 (task 2, A4, step 4; rules f08f2e4, code df53167): the
## wave set of the stream (`level/waves_set` = 2) and `level/rooms` = 3. Three
## rooms a level, all fights, no choice room. Three waves a room by the table; the
## next wave comes when half of the current one is dead; the third when no more
## than 3 of the second are alive and none of them a shooter; a second brute 5 s
## after the first. No elites in this set.
extends "res://tests/qa/qa_base.gd"

const C := &"creep"
const S := &"shooter"
const B := &"brute"
const H := &"support"
const TABLE: Dictionary[String, Array] = {
	"1·1": [{C: 6}, {C: 8}, {C: 10}],
	"1·2": [{C: 8}, {C: 7, S: 2}, {C: 8, B: 1}],
	"1·3": [{C: 10}, {C: 8, S: 2}, {C: 9, B: 1, H: 1}],
	"2·1": [{C: 10}, {C: 8, S: 2, H: 1}, {C: 8, B: 1}],
	"2·2": [{C: 12}, {C: 9, S: 3}, {C: 10, B: 1, H: 1}],
	"2·3": [{C: 12}, {C: 10, S: 3}, {C: 8, B: 2, H: 1}],
}
## Rules 8 «Волны задания 4» (D-041, 1f58d9b): wave set 3, the default since the
## autonomous run 1. The brute from the second wave, 1-2 a room, none in the first
## room; the stream's rules as in set 2.
const TABLE_3: Dictionary[String, Array] = {
	"1·1": [{C: 6}, {C: 8}, {C: 10}],
	"1·2": [{C: 8}, {C: 6, B: 1}, {C: 7, S: 2}],
	"1·3": [{C: 10}, {C: 7, S: 2, B: 1}, {C: 8, B: 1}],
	"2·1": [{C: 10}, {C: 7, B: 1, H: 1}, {C: 8, S: 2}],
	"2·2": [{C: 12}, {C: 8, S: 2, B: 1}, {C: 9, B: 1, H: 1}],
	"2·3": [{C: 12}, {C: 8, B: 1, H: 1}, {C: 8, S: 2, B: 1}],
}
const STREAM := {
	&"level/waves_set": 2.0, &"level/rooms": 3.0, &"wave/spawn_telegraph": 0.0,
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0,
}

## "1·2.3" -> {role: count}: every enemy that came, by the wave it came in.
var _waves: Dictionary[String, Dictionary] = {}
var _known: Dictionary[int, bool] = {}
var _rooms: PackedStringArray = []
var _rest_doors := 0
var _elites := 0
var _brute_times: Dictionary[String, Array] = {}
## The entries of WaveDirector._pending seen last tick: [entry, wave, scene]. Since
## ab0ccd1 a wave steps out of the ways in one by one, the last of it after the
## next wave began: the wave an enemy belongs to is its pending entry's (no public
## call tells it).
var _pending_seen: Array = []


func _start(run_seed: int, knobs: Dictionary = {}) -> void:
	_waves = {}
	_known = {}
	_rooms = PackedStringArray()
	_rest_doors = 0
	_elites = 0
	_brute_times = {}
	_pending_seen = []
	await start_main(run_seed, STREAM.merged(knobs, true))
	no_hit_stop()
	if not tree.physics_frame.is_connected(_track):
		tree.physics_frame.connect(_track)
	# The tracker sees the first wave before anything is killed.
	await physics_frames(2)


func _stop() -> void:
	if tree.physics_frame.is_connected(_track):
		tree.physics_frame.disconnect(_track)
	await finish()


func _track() -> void:
	if not is_instance_valid(waves) or not is_instance_valid(director):
		return
	var label := room_label()
	if not _rooms.has(label):
		_rooms.append(label)
	# The pending entries gone since last tick: the enemies they became.
	var pending: Array = waves.get(&"_pending")
	var gone: Array = []
	for seen: Array in _pending_seen:
		var still := false
		for entry in pending:
			if is_same(entry, seen[0]):
				still = true
				break
		if not still:
			gone.append(seen)
	_pending_seen = []
	for entry: Dictionary in pending:
		_pending_seen.append([entry, int(entry["wave"]), entry["scene"]])
	for enemy in waves.get_enemies():
		var id := enemy.get_instance_id()
		if _known.has(id):
			continue
		_known[id] = true
		# Its wave: the pending entry of its scene that just went; else the current
		# one (before the first wave_started the index is still -1: wave 1).
		var wave := maxi(waves.wave_index, 0)
		for k in gone.size():
			if gone[k][2] == enemy.get_meta(&"wave_scene", null) or gone[k][2] == _scene_of(enemy):
				wave = gone[k][1]
				gone.remove_at(k)
				break
		var key := "%s.%d" % [label, wave + 1]
		var roles: Dictionary = _waves.get(key, {})
		var role: StringName = enemy.get(&"role")
		roles[role] = int(roles.get(role, 0)) + 1
		_waves[key] = roles
		if enemy.get(&"is_elite"):
			_elites += 1
		if role == B:
			var times: Array = _brute_times.get(key, [])
			times.append(clock.now)
			_brute_times[key] = times


static func _scene_of(enemy: Node) -> Variant:
	for key in enemy.get_meta_list():
		var value: Variant = enemy.get_meta(key)
		if value is PackedScene:
			return value
	return null


func _play(rooms: int) -> void:
	for step in rooms:
		if director.state == RunDirector.State.VICTORY or director.state == RunDirector.State.DEAD:
			return
		if director.state == RunDirector.State.FIGHT:
			await clear_room(60.0)
		if director.state != RunDirector.State.CLEARED:
			return
		if door_of(Door.KIND_REST) != null:
			_rest_doors += 1
		var kind := Door.KIND_FIGHT if door_of(Door.KIND_FIGHT) != null else Door.KIND_NEXT
		if not await walk_through(kind):
			return


func test_three_rooms_a_level_all_fights_and_the_waves_of_the_table() -> bool:
	await _start(4001)
	await _play(8)
	check_eq(director.state, RunDirector.State.VICTORY, "§8 (level/rooms 3) clearing 2·3 wins the run")
	check_eq(_rooms, PackedStringArray(["1·1", "1·2", "1·3", "2·1", "2·2", "2·3"]), "§8 three rooms a level")
	check_eq(_rest_doors, 0, "§8 no choice room: no rest door")
	for label: String in TABLE:
		var table: Array = TABLE[label]
		for index in table.size():
			var key := "%s.%d" % [label, index + 1]
			check_eq(_waves.get(key, {}), table[index], "§8 set 2: %s wave %d is made of what the table says" % [label, index + 1])
		check(not _waves.has("%s.%d" % [label, table.size() + 1]), "§8 set 2: %s has 3 waves" % label)
	check_eq(_elites, 0, "§8 set 2 has no elites")
	var both: Array = _brute_times.get("2·3.3", [])
	check_eq(both.size(), 2, "control: two brutes in 2·3, wave 3")
	if both.size() == 2:
		# Q-13, closed in fd196a0: 5 s after the first brute stepped in, not after
		# the wave began (the first may wait in its way's queue).
		var gap := float(both[1]) - float(both[0])
		check_near(gap, 5.0, "§8 the second brute comes 5 s after the first", 0.3)
	await _stop()
	return true


## Waits until `count` enemies have stepped into the room and act (up to `limit` s).
func _until_in(count: int, limit: float = 8.0) -> Array[Node3D]:
	var until := clock.now + limit
	while clock.now < until:
		var ready: Array[Node3D] = []
		for enemy in waves.get_enemies():
			if (enemy as Enemy).is_active():
				ready.append(enemy)
		if ready.size() >= count:
			return ready
		await physics_frames(1)
	return waves.get_enemies()


## The next wave comes when half of the current one is dead.
func test_the_next_wave_comes_when_half_of_this_one_is_dead() -> bool:
	await _start(4002)
	var first := await _until_in(6)
	check_eq(waves.wave_index, 0, "control: wave 1 of 1·1")
	check_eq(first.size(), 6, "control: 6 creeps")
	for i in 2:
		kill(first[i])
	await game_seconds(1.0)
	check_eq(waves.wave_index, 0, "§8 2 of 6 dead: the next wave waits")
	kill(first[2])
	var came := false
	for i in 90:
		await physics_frames(1)
		if waves.wave_index == 1:
			came = true
			break
	check(came, "§8 3 of 6 dead (half): the next wave comes")
	await _stop()
	return true


## Into the second wave of room 1·2 (7 creeps and 2 shooters); the two lists.
func _second_wave_of_1_2(run_seed: int) -> Array:
	await _start(run_seed)
	await clear_room(60.0)
	var kind := Door.KIND_FIGHT if door_of(Door.KIND_FIGHT) != null else Door.KIND_NEXT
	check(await walk_through(kind), "control: into 1·2")
	for enemy in await _until_in(8):
		kill(enemy)
	var until := clock.now + 3.0
	while clock.now < until and waves.wave_index < 1:
		await physics_frames(1)
	await _until_in(9)
	check_eq(waves.wave_index, 1, "control: wave 2 of 1·2")
	var creeps: Array[Node] = []
	var shooters: Array[Node] = []
	for enemy in waves.get_enemies():
		if enemy.get(&"role") == S:
			shooters.append(enemy)
		else:
			creeps.append(enemy)
	check(creeps.size() == 7 and shooters.size() == 2, "control: 7 creeps and 2 shooters: %d, %d" % [creeps.size(), shooters.size()])
	return [creeps, shooters]


## Waits up to `limit` s for the third wave; the seconds it took, or -1.
func _third_in(limit: float) -> float:
	var from := clock.now
	while clock.now - from < limit:
		if waves.wave_index == 2:
			return clock.now - from
		await physics_frames(1)
	return -1.0


## Rules 8 (bc2566e): the third wave comes when no more than 3 of the second are
## alive; with a shooter among them it waits no longer than 3 s
## (`wave/shooter_grace`), and at once when the shooter dies.
func test_the_third_wave_comes_at_3_left_and_waits_a_shooter_3_s_at_most() -> bool:
	# 5 alive (no shooter): it waits.
	var lists: Array = await _second_wave_of_1_2(4003)
	var creeps: Array = lists[0]
	var shooters: Array = lists[1]
	for shooter in shooters:
		kill(shooter)
	for i in 2:
		kill(creeps[i])
	await game_seconds(1.0)
	check_eq(waves.wave_index, 1, "§8 5 of the second alive: the third waits")
	# 3 alive, no shooter: it comes.
	for i in range(2, 4):
		kill(creeps[i])
	var came := await _third_in(1.5)
	check(came >= 0.0, "§8 3 alive and no shooter: the third comes")
	await _stop()
	# 2 creeps and a shooter alive: it waits for the shooter 3 s, then comes.
	lists = await _second_wave_of_1_2(4004)
	creeps = lists[0]
	shooters = lists[1]
	for i in creeps.size() - 2:
		kill(creeps[i])
	kill(shooters[0])
	came = await _third_in(4.0)
	check(came >= 0.0, "§8 with a shooter alive the third still comes")
	check_near(came, 3.0, "§8 after waiting 3 s for the shooter", 3.0 * TICK + 0.05)
	await _stop()
	# 2 creeps and a shooter: the shooter killed after 1 s - it comes at once.
	lists = await _second_wave_of_1_2(4005)
	creeps = lists[0]
	shooters = lists[1]
	for i in creeps.size() - 2:
		kill(creeps[i])
	kill(shooters[0])
	await game_seconds(1.0)
	check_eq(waves.wave_index, 1, "§8 1 s with the shooter alive: the third waits")
	kill(shooters[1])
	came = await _third_in(1.0)
	check(came >= 0.0 and came < 0.3, "§8 the shooter dead, the third comes at once: %.2f s" % came)
	await _stop()
	return true


func test_wave_set_3_by_its_table_and_the_default() -> bool:
	if not awaits_text("&\"level/waves_set\": 3.0", "rules 8 D-041: wave set 3 by default"):
		return true
	check_near(Tuning.default_of(&"level/waves_set"), 3.0, "§8 D-041: wave set 3 is the default")
	await _start(4007, {&"level/waves_set": 3.0})
	await _play(8)
	check_eq(director.state, RunDirector.State.VICTORY, "§8 set 3 (level/rooms 3): clearing 2·3 wins the run")
	check_eq(_rooms, PackedStringArray(["1·1", "1·2", "1·3", "2·1", "2·2", "2·3"]), "§8 set 3: three rooms a level")
	for label: String in TABLE_3:
		var table: Array = TABLE_3[label]
		for index in table.size():
			var key := "%s.%d" % [label, index + 1]
			check_eq(_waves.get(key, {}), table[index], "§8 set 3: %s wave %d is made of what the table says" % [label, index + 1])
		check(not _waves.has("%s.%d" % [label, table.size() + 1]), "§8 set 3: %s has 3 waves" % label)
	for key: String in _waves:
		var brutes := int((_waves[key] as Dictionary).get(B, 0))
		check(brutes == 0 or not key.ends_with(".1"), "§7 D-041: no brute in a first wave: %s" % key)
	await _stop()
	return true
