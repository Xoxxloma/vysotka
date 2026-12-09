## Acceptance, rules section 8 (and 1.4): the run of two levels on the real scene.
## Rooms are cleared by killing what is in them; doors are taken with real input.
extends "res://tests/qa/qa_base.gd"

const C := &"creep"
const B := &"brute"
const S := &"support"
const T := &"shooter"
## The table of section 8 (D-038: the author chose it; `level/waves_set` = 1 by default).
const WAVES: Dictionary[String, Array] = {
	"1·1": [{C: 3}, {C: 4}],
	"1·2": [{C: 4}, {C: 4}],
	"1·3": [{B: 1}, {B: 1, C: 3}],
	"1·4": [{C: 4}, {B: 1, C: 3}],
	"1·5": [{S: 1, C: 2}, {S: 1, B: 1, C: 3}],
	"1·6": [{C: 5}, {S: 1, B: 1, C: 4}],
	"2·1": [{S: 1, C: 4}, {B: 1, C: 4}],
	"2·2": [{C: 5}, {S: 1, B: 1, C: 3}],
	"2·3": [{B: 1, C: 3}, {B: 1, S: 1, C: 4}],
	"2·4": [{S: 1, C: 5}, {B: 2, C: 3}],
	"2·5": [{S: 2, C: 4}, {B: 2, C: 3}],
	"2·6": [{S: 1, C: 6}, {B: 1, S: 2, C: 3}, {B: 2, S: 1, C: 4}],
}
## The table of D-035 under `level/waves_set` = 0 (section 8): the places of the
## jumper and the kamikaze stay empty while they are not in the game.
const WAVES_D035: Dictionary[String, Array] = {
	"1·1": [{C: 3}, {C: 4}],
	"1·2": [{C: 4}, {C: 4}],
	"1·3": [{B: 1}, {B: 1, C: 3}],
	"1·4": [{C: 4}, {B: 1, C: 3}],
	"1·5": [{S: 1, C: 2}, {S: 1, B: 1, C: 3}],
	"1·6": [{C: 2}, {S: 1, B: 1, C: 3}],
	"2·1": [{S: 1, C: 4}, {B: 1, C: 3}],
	"2·2": [{C: 3}, {S: 1, B: 1, C: 3}],
	"2·3": [{B: 1, C: 2}, {B: 1, S: 1, C: 3}],
	"2·4": [{S: 1, C: 4}, {B: 1, C: 3}],
	"2·5": [{S: 2, C: 3}, {B: 2, C: 2}],
	"2·6": [{S: 1, C: 4}, {B: 1, S: 2, C: 2}, {B: 2, S: 1, C: 2}],
}
## The elite places of section 8 in the order `level/elites` switches them on.
const ELITE_ORDER: Array[Array] = [
	["1·2.2.creep", "1·5.2.brute", "1·3.2.creep", "1·5.2.support", "1·2.1.creep"],
	["2·1.2.brute", "2·3.2.support", "2·5.1.creep", "2·2.2.creep", "2·5.2.brute"],
]
## Section 8.10: what an elite of each role drops.
const LOOT: Dictionary[StringName, Array] = {
	B: [&"ram", &"uppercut"], S: [&"casing", &"rewind"], C: [&"arson", &"heartburst", &"rage"],
}
const FAST := {&"wave/spawn_telegraph": 0.0}

## Per wave seen: "level·room.wave" -> {role: count}; and the elites "level·room.wave.role".
var _waves_seen: Dictionary[String, Dictionary] = {}
var _elites_seen: PackedStringArray = []
var _rooms_seen: Array[Dictionary] = []


func _start(run_seed: int, knobs: Dictionary = {}) -> void:
	_waves_seen = {}
	_elites_seen = PackedStringArray()
	_rooms_seen = []
	await start_main(run_seed, knobs)
	no_hit_stop()
	waves.wave_started.connect(_on_wave)
	director.room_started.connect(_on_room)
	# The first room and its first wave began before the test could listen.
	_on_room(director.room_info())
	_on_wave(waves.wave_index, waves.wave_count)


func _on_room(info: Dictionary) -> void:
	var shaft := arena.get_shaft()
	var entry := info.duplicate()
	entry["shaft"] = shaft
	entry["bounds"] = arena.get_bounds()
	entry["spawn"] = arena.get_player_spawn()
	_rooms_seen.append(entry)


func _on_wave(index: int, _total: int) -> void:
	var roles: Dictionary = {}
	for enemy in waves.get_enemies():
		var role: StringName = enemy.get(&"role")
		roles[role] = roles.get(role, 0) + 1
		if enemy.get(&"is_elite"):
			_elites_seen.append("%s.%d.%s" % [room_label(), index + 1, role])
	_waves_seen["%s.%d" % [room_label(), index + 1]] = roles


## Clears rooms and takes doors (`choice` at the two doors) until the run ends or `rooms` rooms are done.
func _play(choice: StringName, rooms: int = 12) -> void:
	for step in rooms:
		if director.state == RunDirector.State.VICTORY or director.state == RunDirector.State.DEAD:
			return
		player.health.heal(1000.0)
		if director.state == RunDirector.State.FIGHT:
			await clear_room()
		if director.state != RunDirector.State.CLEARED:
			return
		var kind := choice if door_of(choice) != null else Door.KIND_NEXT
		if not await walk_through(kind):
			return


func _check_waves(label: String, tables: Dictionary[String, Array] = WAVES) -> void:
	var table: Array = tables[label]
	for index in table.size():
		var key := "%s.%d" % [label, index + 1]
		check(_waves_seen.has(key), "§8.2 %s wave %d came" % [label, index + 1])
		if _waves_seen.has(key):
			check_eq(_waves_seen[key], with_shooters(label, table[index]), "§8 %s wave %d is made of what the table says (a shooter for a creep from 1·4)" % [label, index + 1])
	check(not _waves_seen.has("%s.%d" % [label, table.size() + 1]), "§8.2 %s has %d waves, no more" % [label, table.size()])


## Rules 8 (D-038): from 1·4 on and on all of level 2, in every wave of 3 creeps
## or more one creep is a shooter (`shooter/per_wave` = 1, D-039); the table counts creeps.
static func with_shooters(label: String, wave: Dictionary) -> Dictionary:
	var parts := label.split("·")
	var level := int(parts[0])
	var room := int(parts[1])
	if (level == 1 and room < 4) or int(wave.get(C, 0)) < 3:
		return wave
	var out := wave.duplicate()
	out[C] = int(wave[C]) - 1
	out[T] = 1
	return out


func _check_elites(count: int) -> void:
	var wanted: Array[String] = []
	for level in 2:
		for i in count:
			wanted.append(ELITE_ORDER[level][i])
	wanted.sort()
	var seen: Array[String] = []
	for entry in _elites_seen:
		seen.append(entry)
	seen.sort()
	check_eq(seen, wanted, "§8 level/elites %d: the elites stand where the table puts them" % count)


func test_whole_run_rooms_waves_shafts_and_three_elites() -> bool:
	await _start(1901, FAST)
	await _play(Door.KIND_FIGHT)
	check_eq(director.state, RunDirector.State.VICTORY, "§8.6 clearing 2·6 wins the run")
	var labels: Array[String] = []
	for info in _rooms_seen:
		labels.append("%d·%d" % [info["level"], info["room"]])
		check(info["fight"], "§8.4 with the fight door every room is a fight: %d·%d" % [info["level"], info["room"]])
		var shaft: Rect2 = info["shaft"]
		var bounds: Rect2 = info["bounds"]
		var spawn: Vector3 = info["spawn"]
		check_eq(shaft.size, Vector2(3.0, 3.0), "§2.12 %d·%d has a 3 x 3 m shaft" % [info["level"], info["room"]])
		var far_z := bounds.position.y if spawn.z > bounds.get_center().y else bounds.end.y
		check(is_equal_approx(shaft.position.y, far_z) or is_equal_approx(shaft.end.y, far_z), "§2.12 %d·%d: the shaft is at the wall far from the entrance" % [info["level"], info["room"]])
	var wanted: Array[String] = []
	for level in [1, 2]:
		for room in 6:
			wanted.append("%d·%d" % [level, room + 1])
	check_eq(labels, wanted, "§8.1 two levels of six rooms, in order")
	for label: String in WAVES:
		_check_waves(label)
	_check_elites(3)
	await finish()
	return true


## `level/waves_set` = 0 (section 8, df53167) gives the table of D-035 with the
## places of the jumper and the kamikaze empty; the elites stand where they stand.
func test_waves_set_0_gives_the_table_of_d035() -> bool:
	await _start(1925, FAST.merged({&"level/waves_set": 0.0}))
	await _play(Door.KIND_FIGHT)
	check_eq(director.state, RunDirector.State.VICTORY, "control: the run is won")
	for label: String in WAVES_D035:
		_check_waves(label, WAVES_D035)
	_check_elites(3)
	await finish()
	return true


func test_level_elites_five_and_one() -> bool:
	await _start(1902, FAST.merged({&"level/elites": 5.0}))
	await _play(Door.KIND_REST)
	check_eq(director.state, RunDirector.State.VICTORY, "control: the run is won")
	_check_elites(5)
	var rests := 0
	for info in _rooms_seen:
		if info["kind"] == &"rest":
			rests += 1
	check_eq(rests, 2, "§8.4 the rest door leads to a rest room on each level")
	await finish()
	await _start(1903, FAST.merged({&"level/elites": 1.0}))
	await _play(Door.KIND_FIGHT)
	_check_elites(1)
	await finish()
	return true


func test_next_wave_comes_when_the_last_one_dies_or_after_45_s() -> bool:
	await _start(1904, {&"creep/damage": 0.0})
	check_eq(waves.wave_index, 0, "control: the first wave")
	var start := clock.now
	while waves.wave_index == 0 and clock.now - start < 50.0:
		await physics_frames(1)
	check_near(clock.now - start, 45.0, "§8.2 the second wave comes after 45 s", 3.0 * TICK)
	check_eq(waves.alive_count(), 3 + 4, "§8.2 while the first one still lives")
	await finish()
	await _start(1905, FAST)
	await physics_frames(2)
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(2)
	check_eq(waves.wave_index, 1, "§8.2 the next wave comes as soon as the last enemy dies")
	check_eq(waves.alive_count(), 4, "§8.2 the four creeps of 1·1 wave 2")
	await finish()
	return true


func test_cleared_room_heals_nothing_opens_the_far_doors_and_waits() -> bool:
	await _start(1906, FAST)
	# Down to 50 from his maximum (100; 120 since task 32 T1).
	player.health.apply_hit(HitInfo.make((player.health.max_hp - 50.0) * (1.0 + rules_bonus(9.0)), HitInfo.KIND_AREA))
	check_near(player.health.hp, 50.0, "control: 50 health")
	await clear_room()
	await game_seconds(0.1)
	check_eq(director.state, RunDirector.State.CLEARED, "§8.3 the room is cleared")
	check_near(player.health.hp, 50.0, "§1.4/§8.3 a cleared fight room heals nothing (D-038)")
	var open: Array[Door] = []
	for door in arena.get_doors():
		if door.is_open():
			open.append(door)
	check_eq(open.size(), 1, "§8.3 a door opens")
	var bounds := arena.get_bounds()
	for door in open:
		check(is_equal_approx(door.global_position.z, bounds.position.y), "§8.3 in the far wall")
	await game_seconds(3.0)
	check_eq(director.run.room, 1, "§8.3 the hero leaves by himself: nothing happens while he stays")
	check_eq(doors_taken.size(), 0, "§8.3 no door is taken for him")
	check(player.control_enabled, "§8.3 he walks freely")
	check(await walk_through(Door.KIND_NEXT), "§8.3 walking into the door takes him on")
	check_eq(director.run.room, 2, "§8.3 to the next room")
	check_near(player.health.hp, 50.0, "§1.4 a door heals nothing")
	await finish()
	return true


## Stands the hero in the open doorway and holds the move input `degrees` off
## straight into the wall (a stick: two actions at partial strength) for `hold_sec`.
## Returns the seconds until the door took him, -1 when it did not.
func _push_door(degrees: float, hold_sec: float) -> float:
	var door: Door = null
	for candidate in arena.get_doors():
		if candidate.is_open() and door == null:
			door = candidate
	var into := -door.global_basis.z
	place_player(door.get_entry_point())
	await physics_frames(2)
	var wanted := into.rotated(Vector3.UP, deg_to_rad(-degrees))
	var taken := doors_taken.size()
	for action: StringName in MOVES:
		var strength := MOVES[action].dot(wanted)
		if strength > 0.001:
			Input.action_press(action, strength)
	var start := clock.now
	var took := -1.0
	while clock.now - start < hold_sec:
		await physics_frames(1)
		if doors_taken.size() > taken:
			took = clock.now - start
			break
	release_all()
	await physics_frames(3)
	return took


func test_door_takes_a_push_into_the_wall_of_0_15_s_not_a_diagonal() -> bool:
	# Rules 8.3 [РЕШЕНИЕ]: the hero stands in the doorway and pushes into the wall,
	# no more than 30 degrees off, for 0.15 s; a keyboard diagonal is no push.
	await _start(1921, FAST)
	await clear_room()
	for degrees: float in [45.0, 35.0, -35.0]:
		var took := await _push_door(degrees, 1.0)
		check_eq(took, -1.0, "§8.3 pushing %+.0f deg off the wall for 1 s does not go through the door" % degrees)
	check_eq(director.run.room, 1, "control: still in 1·1")
	var straight := await _push_door(0.0, 1.0)
	check(straight > 0.0, "§8.3 a push straight into the wall goes through the door")
	check_near(straight, 0.15, "§8.3 after 0.15 s of pushing", 2.0 * TICK)
	check_eq(room_label(), "1·2", "control: in 1·2")
	await clear_room()
	var slanted := await _push_door(25.0, 1.0)
	check(slanted > 0.0, "§8.3 a push 25 deg off the wall still goes through")
	await clear_room()
	# Q-2 (fixed): rules 8.3, no more than 30 degrees off the wall; 31 is too much.
	var over := await _push_door(31.0, 1.0)
	check_eq(over, -1.0, "§8.3 a push 31 deg off the wall does not go through the door")
	await finish()
	return true


func test_third_room_offers_rest_and_fight_the_rest_takes_25_psychosis_and_heals_30() -> bool:
	await _start(1907, FAST.merged({&"psychosis/start_accumulated": 40.0}))
	await _play(Door.KIND_FIGHT, 2)
	check_eq(room_label(), "1·3", "control: in 1·3")
	await clear_room()
	var labels: PackedStringArray = []
	for door in arena.get_doors():
		if door.is_open():
			labels.append(door.get_label())
	check_eq(labels, PackedStringArray(["ОТДЫХ: здоровье +30, психоз −25", "БОЙ"]), "§8.4 after the third room two doors, signed (D-038: the rest heals, and says so)")
	player.health.apply_hit(HitInfo.make(60.0, HitInfo.KIND_AREA))
	await game_seconds(0.7)
	var hp := player.health.hp
	# Wounded enough for the rest's +30 to show under his maximum (100; 120 since task 32 T1).
	check(hp < player.health.max_hp - 30.0, "control: the hero is wounded: %.1f of %.0f" % [hp, player.health.max_hp])
	var accumulated := drum.psychosis_accumulated()
	check(await walk_through(Door.KIND_REST), "control: through the rest door")
	var info := director.room_info()
	check_eq(info["room"], 4, "§8.5 the rest is the fourth room")
	check_eq(info["kind"], &"rest", "§8.5 a rest room")
	check_eq(waves.alive_count(), 0, "§8.5 no enemies")
	check_near(drum.psychosis_accumulated(), accumulated - 25.0, "§5.3/§8.5 accumulated psychosis -25 on entering")
	check(has_caption_with(PackedStringArray(["ОТДЫХ", "25"])), "§8.5 a caption says so")
	check_near(player.health.hp, hp + RULES[&"rest/heal"], "§1.4/§8.5 the rest room heals %s on entering (D-038)" % RULES[&"rest/heal"])
	var open := 0
	for door in arena.get_doors():
		if door.is_open():
			open += 1
	check_eq(open, 1, "§8.5 one door further")
	check(await walk_through(Door.KIND_NEXT), "control: on to the fifth room")
	check_eq(room_label(), "1·5", "§8.5 the fifth room follows")
	check_near(drum.psychosis_accumulated(), accumulated - 25.0, "§5.6 psychosis goes on with the run")
	await finish()
	# Never below zero.
	await _start(1908, FAST.merged({&"psychosis/start_accumulated": 10.0}))
	await _play(Door.KIND_REST, 3)
	check_eq(director.room_info()["kind"], &"rest", "control: in the rest room")
	check_near(drum.psychosis_accumulated(), 0.0, "§5.3 accumulated never goes below 0")
	check(has_caption_with(PackedStringArray(["ОТДЫХ", "10"])), "§8.5 the caption on entering says what was really taken (10); the door says 25")
	check_near(player.health.hp, player.health.max_hp, "§1.4 the rest's +30 never goes over the maximum (the hero came in whole)")
	await finish()
	return true


func test_fight_door_leads_to_an_ordinary_fight() -> bool:
	await _start(1909, FAST)
	await _play(Door.KIND_FIGHT, 3)
	var info := director.room_info()
	check_eq(info["room"], 4, "§8.4 behind the fight door: the fourth room")
	check_eq(info["kind"], &"fight", "§8.4 an ordinary fight room")
	await clear_room()
	_check_waves("1·4")
	check_eq(director.get_pickups().size(), 0, "§8.4 with no special reward")
	await finish()
	return true


func test_second_level_heals_25_resets_the_install_and_keeps_the_drum() -> bool:
	await _start(1910, FAST.merged({&"psychosis/start_accumulated": 20.0}))
	drum.install(1, &"ram")
	director.run.install_used = true
	await _play(Door.KIND_FIGHT, 5)
	check_eq(room_label(), "1·6", "control: in 1·6")
	await clear_room()
	player.health.apply_hit(HitInfo.make(80.0, HitInfo.KIND_AREA))
	await game_seconds(0.7)
	var hp := player.health.hp
	var accumulated := drum.psychosis_accumulated()
	check(await walk_through(Door.KIND_NEXT), "control: through the door of 1·6")
	check_eq(room_label(), "2·1", "§8.6 after 1·6 comes the second level")
	check_near(player.health.hp, hp + RULES[&"level/heal"], "§1.4/§8.6 +%s health on entering it (D-038)" % RULES[&"level/heal"])
	check(not director.is_install_used(), "§8.6 the install of the level is free again")
	check_eq(drum.drum.module_at(1), &"ram", "§5.6 the modules live through both levels")
	check_near(drum.psychosis_accumulated(), accumulated, "§5.6 psychosis too")
	await finish()
	return true


func test_run_can_start_on_the_second_level() -> bool:
	await _start(1911, FAST.merged({&"run/start_level": 2.0}))
	check_eq(room_label(), "2·1", "§8.8 run/start_level 2 starts in 2·1")
	check_eq(_waves_seen.get("2·1.1", {}), with_shooters("2·1", WAVES["2·1"][0]), "§8.8 with the waves of 2·1")
	check_near(player.health.hp, player.health.max_hp, "§8.8 with full health")
	await _play(Door.KIND_FIGHT)
	check_eq(director.state, RunDirector.State.VICTORY, "§8.6 six rooms later the run is won")
	check_eq(_rooms_seen.size(), 6, "§8.8 only the second level is played")
	await finish()
	return true


func test_death_ends_the_run_and_a_new_run_starts_with_the_starting_drum() -> bool:
	await _start(1912, FAST.merged({&"psychosis/start_accumulated": 30.0}))
	await _play(Door.KIND_FIGHT, 2)
	drum.install(1, &"rage")
	var ended: Array[Dictionary] = []
	director.run_ended.connect(func(summary: Dictionary) -> void: ended.append(summary))
	var asked: Array[int] = []
	check(director.restart_requested.is_connected(main.restart), "control: a restart of the run is main.restart(), a reload of the scene with the seed asked for")
	director.restart_requested.disconnect(main.restart)
	director.restart_requested.connect(func(run_seed: int) -> void: asked.append(run_seed))
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_AREA))
	await physics_frames(2)
	check_eq(director.state, RunDirector.State.DEAD, "§8.7 death ends the run")
	check_eq(ended.size(), 1, "§8.7 once")
	if ended.size() == 1:
		check(not ended[0]["victory"], "§8.7 as a defeat")
		check_eq(ended[0]["room"], 3, "§8.7 in the room it happened")
	check(not player.control_enabled, "§8.7 the dead hero has no control")
	director.request_restart(false)
	check_eq(asked, [1912] as Array[int], "§8.7 the same run again keeps the seed")
	await finish()
	# The new run: the scene loaded again with that seed, as main.restart() does. That it
	# starts fresh is how a reload works; what this checks is what a fresh scene holds.
	await _start(asked[0] if asked.size() == 1 else 1912)
	check_eq(room_label(), "1·1", "§8.7 a new run starts in the first room of the first level")
	check_eq(drum.drum.module_ids(), [&"wave", &"chain", &"stim"] as Array[StringName], "§8.7 with the starting drum")
	check_near(drum.psychosis_total(), 9.0, "§8.7 and the starting psychosis")
	check_eq(director.run.scrap, 0, "§8.7 scrap starts over")
	await finish()
	return true


func test_death_on_the_second_level_sends_the_new_run_back_to_1_1() -> bool:
	# Rules 8.7 [АВТОР]: on the second level too, a death means 1·1.
	await _start(1922, FAST)
	await _play(Door.KIND_FIGHT, 6)
	check_eq(room_label(), "2·1", "control: on the second level")
	var asked: Array[int] = []
	check(director.restart_requested.is_connected(main.restart), "control: a restart of the run is a reload of the scene (main.restart)")
	director.restart_requested.disconnect(main.restart)
	director.restart_requested.connect(func(run_seed: int) -> void: asked.append(run_seed))
	player.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_AREA))
	await physics_frames(2)
	check_eq(director.state, RunDirector.State.DEAD, "§8.7 the run is over")
	director.request_restart(true)
	check_eq(asked.size(), 1, "§8.7 the end screen asks for a new run")
	check_eq(Tuning.f(&"run/start_level", 1.0), 1.0, "§8.7 nothing of the death moved the start of the next run to the second level")
	await finish()
	# The scene loaded again, as main.restart() does.
	await _start(asked[0] if asked.size() == 1 and asked[0] != 0 else 1923)
	check_eq(room_label(), "1·1", "§8.7 the reloaded run starts in 1·1")
	await finish()
	return true


func test_new_run_with_start_level_2_starts_on_level_2() -> bool:
	# Rules 8.8 (question R-3 of the first pass, decided): while run/start_level
	# is 2 a new run after a death starts in 2·1.
	await _start(1913, FAST.merged({&"run/start_level": 2.0}))
	player.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_AREA))
	await physics_frames(2)
	await finish()
	await _start(1913, FAST.merged({&"run/start_level": 2.0}))
	check_eq(room_label(), "2·1", "§8.8 a new run after a death starts in 2·1 while run/start_level is 2")
	await finish()
	return true


func test_drum_switched_off_means_no_rest_door_and_no_loot() -> bool:
	await _start(1914, FAST.merged({&"drum/enabled": 0.0, &"loot/module_chance": 1.0}))
	await _play(Door.KIND_REST, 3)
	check_eq(room_label(), "1·4", "control: in the fourth room")
	check_eq(director.room_info()["kind"], &"fight", "§3.8 without the drum the fourth room is always a fight")
	await _play(Door.KIND_FIGHT, 1)
	check_eq(room_label(), "1·5", "control: in 1·5, the elite brute's room")
	await clear_room()
	check_eq(director.get_pickups().size(), 0, "§3.8 no modules drop without the drum")
	await finish()
	return true


## Kills `count` elites of `role` in a staged fight and returns the ids dropped, freeing each pickup.
func _drops(role: StringName, count: int, at: Vector3 = Vector3(-3.0, 0.0, 2.0)) -> Array[StringName]:
	var out: Array[StringName] = []
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	for i in count:
		var elite := spawn(role, at, false, true)
		kill(elite)
		for pickup in director.get_pickups():
			out.append(pickup.module_id)
			pickup.free()
		if i % 50 == 49:
			await physics_frames(1)
	await physics_frames(1)
	return out


func test_elite_drops_a_module_60_percent_of_the_time_of_its_role_evenly() -> bool:
	await _start(1915)
	await stage()
	var counts: Dictionary[StringName, int] = {}
	var rolls := 300
	var dropped := await _drops(C, rolls)
	for id in dropped:
		counts[id] = counts.get(id, 0) + 1
	# 180 expected, sigma 8.5.
	check(dropped.size() >= 155 and dropped.size() <= 205, "§8.9 an elite drops a module 60 %% of the time: %d of %d" % [dropped.size(), rolls])
	for id: StringName in counts:
		check(LOOT[C].has(id), "§8.10 a creep drops only arson, heartburst or rage: %s" % id)
	for id: StringName in LOOT[C]:
		var share := float(counts.get(id, 0)) / maxf(dropped.size(), 1.0)
		check(share > 0.22 and share < 0.45, "§8.10 %s drops about a third of the time: %.2f" % [id, share])
	for role: StringName in [B, S]:
		var ids := await _drops(role, 120)
		var first := ids.count(LOOT[role][0])
		check(ids.size() > 50, "control: %s elites dropped %d" % [role, ids.size()])
		for id in ids:
			check(LOOT[role].has(id), "§8.10 a %s drops only %s: %s" % [role, LOOT[role], id])
		check(first > ids.size() * 0.3 and first < ids.size() * 0.7, "§8.10 the %s's two modules come about evenly: %d of %d" % [role, first, ids.size()])
	await finish()
	return true


func test_role_list_full_any_missing_module_drops() -> bool:
	await _start(1916, {&"loot/module_chance": 1.0})
	await stage()
	drum.install(1, &"ram")
	drum.install(3, &"uppercut")
	var ids := await _drops(B, 100)
	var allowed: Array[StringName] = [&"arson", &"heartburst", &"rage", &"casing", &"rewind"]
	var counts: Dictionary[StringName, int] = {}
	for id in ids:
		check(allowed.has(id), "§8.10 the brute's modules both stand: any missing one drops, got %s" % id)
		counts[id] = counts.get(id, 0) + 1
	check_eq(ids.size(), 100, "control: a drop every time at chance 1")
	for id in allowed:
		check(counts.get(id, 0) >= 8, "§8.10 every missing module can drop, evenly: %s %d of 100" % [id, counts.get(id, 0)])
	await finish()
	return true


## Rules 8.10: the module is drawn from those neither in the drum nor lying on the
## floor of this room. Creep elites die one after another and every module stays
## where it fell: the three of the creep come first, each once, then the four
## missing ones of the other roles, each once.
func test_a_module_lying_in_the_room_does_not_drop_again() -> bool:
	for run_seed: int in [1923, 1924]:
		await _start(run_seed, {&"loot/module_chance": 1.0})
		await stage()
		spawn(&"creep", Vector3(10.0, 0.0, 5.0))
		var order: Array[StringName] = []
		for i in 7:
			var elite := spawn(C, Vector3(-4.0 + i, 0.0, 3.0), false, true)
			kill(elite)
			await physics_frames(1)
			var lying: Array[StringName] = []
			for pickup in director.get_pickups():
				lying.append(pickup.module_id)
			check_eq(lying.size(), i + 1, "control: seed %d: %d modules lie in the room" % [run_seed, i + 1])
			for id in lying:
				if not order.has(id):
					order.append(id)
		var label := "seed %d, %s" % [run_seed, order]
		check_eq(order.size(), 7, "§8.10 %s: seven elites, seven different modules: none drops while it lies on the floor" % label)
		var creep_first := order.slice(0, 3)
		creep_first.sort()
		var creep_list: Array = LOOT[C].duplicate()
		creep_list.sort()
		check_eq(creep_first, creep_list, "§8.10 %s: the three of the creep's list come first" % label)
		for id in order:
			check(not drum.drum.module_ids().has(id), "§8.10 %s: nothing the drum holds drops (%s)" % [label, id])
		await finish()
	return true


func test_module_lies_where_the_elite_died_or_at_the_rim_and_vanishes_when_left() -> bool:
	await _start(1917, {&"loot/module_chance": 1.0})
	await stage()
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	var at := Vector3(-4.0, 0.0, 3.0)
	var elite := spawn(C, at, false, true)
	kill(elite)
	var pickups := director.get_pickups()
	check_eq(pickups.size(), 1, "control: one module dropped")
	if pickups.size() == 1:
		check(flat_distance(pickups[0].global_position, at) < 0.05, "§8.9 it lies where the elite died")
		var named := false
		for node in pickups[0].find_children("*", "Label3D", true, false):
			named = named or (node as Label3D).text.contains(TITLES[pickups[0].module_id])
		check(named, "§8.12 the module's name is written over it")
	# An elite thrown down the shaft: its module lies at the rim.
	place_player(Vector3(9.0, 0.0, -0.5))
	aim(Vector3.FORWARD)
	var thrown := spawn(C, Vector3(9.0, 0.0, -2.0), false, true)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	await tap(&"grab")
	await game_seconds(0.5)
	check(fell.has(thrown), "control: the elite fell down the shaft")
	pickups = director.get_pickups()
	check_eq(pickups.size(), 2, "§8.9 an elite that fell still drops its module")
	if pickups.size() == 2:
		var lying := pickups[1].global_position
		var shaft := arena.get_shaft()
		check(not arena.shaft_at(lying), "§8.9 not down the shaft")
		check(shaft.grow(1.5).has_point(Vector2(lying.x, lying.z)), "§8.9 at its rim: %s" % lying)
		check(arena.layout.is_free(Vector2(lying.x, lying.z), 0.4), "§8.9 where the hero can reach it")
	await finish()
	# Left behind: gone, and no scrap. The room's own waves this time, so it can be cleared.
	await _start(1920, FAST.merged({&"loot/module_chance": 1.0, &"creep/damage": 0.0}))
	var dropper := spawn(C, Vector3(-4.0, 0.0, 3.0), false, true)
	kill(dropper)
	await clear_room()
	var scrap := director.run.scrap
	check_eq(director.get_pickups().size(), 1, "§8.3 after the room is cleared the module still lies there")
	check(await walk_through(Door.KIND_NEXT), "control: through the door")
	check_eq(director.get_pickups().size(), 0, "§8.9 the module left behind is gone")
	check(resolved.size() == 1 and resolved[0].ends_with(":leave:-1"), "§8.9 it is left, not scrapped: %s" % [resolved])
	check_eq(director.run.scrap, scrap, "§8.9 and is no scrap")
	await finish()
	return true


func test_pickup_pauses_one_install_a_level_then_scrap_and_scrap_counts() -> bool:
	await _start(1918, {&"loot/module_chance": 1.0})
	await stage()
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	place_player(Vector3(-3.0, 0.0, 2.0))
	var offers: Array[StringName] = []
	director.install_offered.connect(func(id: StringName) -> void: offers.append(id))
	var first := spawn(B, Vector3(-3.0, 0.0, 4.5), false, true)
	kill(first)
	await physics_frames(1)
	await tap(&"interact")
	await physics_frames(1)
	check_eq(director.state, RunDirector.State.FIGHT, "§8.11 E 2.5 m away from the module does nothing")
	place_player(Vector3(-3.0, 0.0, 3.5))
	await physics_frames(1)
	await tap(&"interact")
	await physics_frames(1)
	check_eq(director.state, RunDirector.State.INSTALL, "§8.11 E beside the module opens the install")
	check(tree.paused, "§8.11 the game is paused")
	check_eq(offers.size(), 1, "§8.11 the module is offered")
	var id := director.offered_module()
	check(LOOT[B].has(id), "control: a brute's module")
	# Leave it lying, pick it up again, then put it into an occupied chamber: the old one is scrap.
	check(director.leave(), "§8.11 «ОСТАВИТЬ»")
	check(not tree.paused, "§8.11 the game goes on")
	check_eq(director.get_pickups().size(), 1, "§8.11 the module stays on the floor")
	await tap(&"interact")
	await physics_frames(1)
	check_eq(director.state, RunDirector.State.INSTALL, "§8.11 it can be picked up again")
	check(director.install(0), "§8.11 into an occupied chamber (the wave)")
	check_eq(drum.drum.module_at(0), id, "§8.11 the module is in the drum")
	check_eq(director.run.scrap, 1, "§8.13 the replaced module is +1 scrap")
	check(director.is_install_used(), "§8.12 the install of the level is spent")
	check(overlay.hud.drum_widget.is_install_used(), "§8.12 the drum widget shows it")
	# The next module goes to scrap at once.
	var second := spawn(S, Vector3(-3.0, 0.0, 4.5), false, true)
	kill(second)
	await physics_frames(1)
	var second_id: StringName = director.get_pickups()[0].module_id if director.get_pickups().size() == 1 else &"casing"
	await tap(&"interact")
	await physics_frames(1)
	check_eq(director.state, RunDirector.State.FIGHT, "§8.12 after the install E sends the module to scrap: no pause")
	check(has_caption_with(PackedStringArray(["В ЛОМ", TITLES[second_id], "лимит яруса"])), "§8.12 with «В ЛОМ: %s (лимит яруса)»" % TITLES[second_id])
	check_eq(director.run.scrap, 2, "§8.13 +1 scrap")
	check_eq(director.get_pickups().size(), 0, "§8.12 the module is gone")
	await finish()
	# «В ЛОМ» on the install screen: +1 scrap, the install stays free.
	await _start(1919, {&"loot/module_chance": 1.0})
	await stage()
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	place_player(Vector3(-3.0, 0.0, 3.5))
	var third := spawn(C, Vector3(-3.0, 0.0, 4.5), false, true)
	kill(third)
	await physics_frames(1)
	await tap(&"interact")
	await physics_frames(1)
	check(director.scrap(), "§8.11 «В ЛОМ»")
	check_eq(director.run.scrap, 1, "§8.13 a scrapped module is +1 scrap")
	check(not director.is_install_used(), "§8.12 scrapping does not spend the install")
	await finish()
	return true
