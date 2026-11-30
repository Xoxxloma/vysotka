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


func _start(run_seed: int, knobs: Dictionary = {}) -> void:
	_waves = {}
	_known = {}
	_rooms = PackedStringArray()
	_rest_doors = 0
	_elites = 0
	_brute_times = {}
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
	for enemy in waves.get_enemies():
		var id := enemy.get_instance_id()
		if _known.has(id):
			continue
		_known[id] = true
		# Before the first wave_started the index is still -1: those are wave 1.
		var key := "%s.%d" % [label, maxi(waves.wave_index, 0) + 1]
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
		check_near(float(both[1]) - float(both[0]), 5.0, "§8 the second brute comes 5 s after the first", 0.5)
	await _stop()
	return true


## The next wave comes when half of the current one is dead.
func test_the_next_wave_comes_when_half_of_this_one_is_dead() -> bool:
	await _start(4002)
	await physics_frames(5)
	check_eq(waves.wave_index, 0, "control: wave 1 of 1·1")
	var first := waves.get_enemies()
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


## The third wave comes when no more than 3 of the second are alive and no
## shooter: room 1·2, wave 2 is 7 creeps and 2 shooters.
func test_the_third_wave_waits_for_3_left_and_no_shooter() -> bool:
	await _start(4003)
	await clear_room(60.0)
	var kind := Door.KIND_FIGHT if door_of(Door.KIND_FIGHT) != null else Door.KIND_NEXT
	check(await walk_through(kind), "control: into 1·2")
	# Wave 1 (8 creeps) all dead: the second comes.
	await physics_frames(5)
	for enemy in waves.get_enemies():
		kill(enemy)
	var until := clock.now + 3.0
	while clock.now < until and waves.wave_index < 1:
		await physics_frames(1)
	await game_seconds(1.0)
	check_eq(waves.wave_index, 1, "control: wave 2 of 1·2")
	var creeps: Array[Node] = []
	var shooters: Array[Node] = []
	for enemy in waves.get_enemies():
		if enemy.get(&"role") == S:
			shooters.append(enemy)
		else:
			creeps.append(enemy)
	check(creeps.size() == 7 and shooters.size() == 2, "control: 7 creeps and 2 shooters: %d, %d" % [creeps.size(), shooters.size()])
	# The shooters dead, 5 creeps left: more than 3.
	for shooter in shooters:
		kill(shooter)
	for i in 2:
		kill(creeps[i])
	await game_seconds(1.0)
	check_eq(waves.wave_index, 1, "§8 5 of the second alive: the third waits")
	await _stop()
	# 3 creeps and a shooter left: a shooter alive.
	await _start(4003)
	await clear_room(60.0)
	kind = Door.KIND_FIGHT if door_of(Door.KIND_FIGHT) != null else Door.KIND_NEXT
	await walk_through(kind)
	await physics_frames(5)
	for enemy in waves.get_enemies():
		kill(enemy)
	until = clock.now + 3.0
	while clock.now < until and waves.wave_index < 1:
		await physics_frames(1)
	await game_seconds(1.0)
	creeps = []
	shooters = []
	for enemy in waves.get_enemies():
		if enemy.get(&"role") == S:
			shooters.append(enemy)
		else:
			creeps.append(enemy)
	for i in creeps.size() - 2:
		kill(creeps[i])
	kill(shooters[0])
	await game_seconds(1.0)
	check_eq(waves.wave_index, 1, "§8 2 creeps and a shooter alive: the third waits for the shooter")
	kill(shooters[1])
	var came := false
	for i in 90:
		await physics_frames(1)
		if waves.wave_index == 2:
			came = true
			break
	check(came, "§8 2 creeps left and no shooter: the third comes")
	await _stop()
	return true
