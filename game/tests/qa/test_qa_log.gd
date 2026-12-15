## Acceptance, second pass, rules 12: the run log (format 2) written by the real
## scene, read back as JSON and held against what was played; the label of the
## player; the settings file. Files go to a folder of the test under user://
## and are removed afterwards; with the environment variable QA_KEEP_LOGS set to
## a folder they are written there and kept (for tools/summarize_runs.py).
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const FAST := {&"wave/spawn_telegraph": 0.0}
const ISO := "^\\d{4}-\\d\\d-\\d\\dT\\d\\d:\\d\\d:\\d\\d$"

var run_log: RunLog
var _dir: String = ""


func _log_dir() -> String:
	var keep := OS.get_environment("QA_KEEP_LOGS")
	if not keep.is_empty():
		return keep
	return OS.get_user_data_dir().path_join("qa_logs_%d" % OS.get_process_id())


func _start(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	_bind_log()


func _bind_log() -> void:
	_dir = _log_dir()
	run_log = main.get(&"run_log") as RunLog
	run_log.directory = _dir


## The file of the run as JSON, written now.
func _read(log: RunLog = null) -> Dictionary:
	var source := log if log != null else run_log
	if is_instance_valid(source):
		source.flush()
	return _read_file(source.file_path() if is_instance_valid(source) else "")


static func _read_file(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


func _cleanup_dir() -> void:
	if _dir.is_empty() or not OS.get_environment("QA_KEEP_LOGS").is_empty():
		return
	for file in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(file))
	DirAccess.remove_absolute(_dir)


func _room(log: Dictionary, index: int) -> Dictionary:
	var rooms: Array = log.get("rooms", [])
	return rooms[index] if index < rooms.size() else {}


func _events(log: Dictionary, type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in log.get("events", []):
		if event.get("type", "") == type:
			out.append(event)
	return out


func _sum_kind(kind: StringName) -> float:
	var total := 0.0
	for hit in enemy_hits:
		if hit["kind"] == kind and hit["tag"] != Enemy.SHAFT_TAG:
			total += hit["amount"]
	return total


func _deaths_of(kind: StringName, shaft: bool = false) -> int:
	var count := 0
	for death in deaths:
		if death["kind"] == kind and (not shaft or death["tag"] == Enemy.SHAFT_TAG):
			count += 1
	return count


func test_header_rooms_waves_knob_events_and_the_old_label_after_a_session_switch() -> bool:
	edit_base(&"fists/damage", 12.0)
	var label_before := RunLog.player_label
	RunLog.set_player_label("Иван")
	await _start(2401, FAST)
	catch_restarts()
	var log := _read()
	var header: Dictionary = log.get("header", {})
	check_eq(header.get("format_version"), 2.0, "§12.2 the format version is 2")
	check(RegEx.create_from_string(ISO).search(str(header.get("started_at", ""))) != null, "§12.2 the start time: %s" % header.get("started_at"))
	check_eq(header.get("player_label"), "Иван", "§12.2 the label of the player")
	check_eq(header.get("seed"), 2401.0, "§12.2 the seed")
	check_eq(header.get("drum_enabled"), true, "§12.2 the drum on")
	check_eq(header.get("drum_mode"), "roulette", "§12.2 the mode of the drum")
	check_eq(header.get("peek"), false, "§12.2 peeking")
	var changed: Array = header.get("tuning_changed", [])
	var found := false
	for entry: Dictionary in changed:
		if entry.get("key") == "fists/damage":
			found = is_equal_approx(entry.get("value", 0.0), 12.0) and is_equal_approx(entry.get("default", 0.0), 10.0)
	check(found, "§12.2 the knobs that differ from their defaults, with both values: %s" % [changed])
	# Room 1·1 played out: seven creeps killed by the punch kind, the second wave after the first.
	await clear_room()
	edit_base(&"creep/speed", 6.0)
	await walk_through(Door.KIND_NEXT)
	var unflushed := _read_file(run_log.file_path())
	check(not _room(unflushed, 0).is_empty() and _room(unflushed, 0).get("finished") == true, "§12.1 the file is written again when a room ends")
	log = _read()
	var room := _room(log, 0)
	check_eq(room.get("level"), 1.0, "§12.3 the level of the room")
	check_eq(room.get("room"), 1.0, "§12.3 its number")
	check_eq(room.get("kind"), "fight", "§12.3 its kind")
	check(room.get("duration_sec", 0.0) > 0.0, "§12.3 its game duration")
	check(room.get("wall_time", -1.0) >= 0.0 and room.get("wall_duration_sec", -1.0) >= 0.0, "§12.2 wall time beside the game time")
	check_eq(room.get("kills", {}).get("punch"), 7.0, "§12.3/§12.5 seven kills of the punch kind (3 + 4 creeps)")
	var waves_logged: Array = room.get("waves", [])
	check_eq(waves_logged.size(), 2, "§12.3 two waves")
	if waves_logged.size() == 2:
		check_eq(waves_logged[0].get("reason"), "start", "§12.3 the first wave came with the room")
		check_eq(waves_logged[1].get("reason"), "cleared", "§12.3 the second when the first was dead")
	var tuning := _events(log, "tuning")
	check(tuning.size() == 1 and tuning[0].get("key") == "creep/speed" and is_equal_approx(tuning[0].get("value", 0.0), 6.0), "§12.4 a knob changed in the middle of the run is an event: %s" % [tuning])
	check(_room(log, 1).get("room") == 2.0 and _room(log, 1).get("finished") == false, "§12.1 the room in progress is in the file")
	# The label changed for the next player, then the session: this run keeps the old label.
	(main.get(&"hud") as DebugHud).set_player_label("Пётр")
	var old_log := run_log
	var old_path := run_log.file_path()
	await press_key(KEY_F3)
	var ended := _read_file(old_path)
	check_eq(ended.get("result", {}).get("outcome"), "session", "§12.4 a run cut by a session switch ends as «session»")
	check_eq(ended.get("header", {}).get("player_label"), "Иван", "§12.2 it keeps the label it started with")
	check_eq(restarts, [0] as Array[int], "control: the switch asked for a new run")
	await reload(2402)
	_bind_log()
	var fresh := _read()
	check_eq(fresh.get("header", {}).get("player_label"), "Пётр", "§12.2 the next run has the new label")
	check_eq(fresh.get("header", {}).get("drum_mode"), "revolver", "§12.2 and the new session")
	check(run_log.file_path() != old_path, "§12.1 one file per run")
	check(not is_instance_valid(old_log) or old_log != run_log, "control: a new log")
	await finish()
	# The label was set before the first scene: put back what was there.
	RunLog.player_label = label_before
	_cleanup_dir()
	return true


func test_fight_counters_of_a_room() -> bool:
	# Psychosis 9 + 31 = 40; §8яу.1 (task 50): no glitch, no shock - an overclocked shot +10 (§8яу.4).
	# grab/cooldown 0: two grabs and two throws in a row (the recharge is the grab suite's).
	await _start(2403, {&"drum/mode": 1.0, &"psychosis/start_accumulated": 31.0, &"brute/hp": 1000.0, &"grab/cooldown": 0.0})
	await stage()
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	# Punches at a brute: 5 presses, all land.
	place_player(HERO)
	aim(Vector3.RIGHT)
	var bag := spawn(&"brute", HERO + Vector3(1.6, 0.0, 0.0))
	await physics_frames(2)
	for i in 5:
		await tap(&"punch")
		await game_seconds(0.35)
	# A grab of the brute is refused; a grab of nobody is a miss.
	await tap(&"grab")
	await game_seconds(0.5)
	aim(Vector3.LEFT)
	await tap(&"grab")
	await game_seconds(0.5)
	# A creep grabbed and thrown down the shaft (room 1·1: the shaft is x 7.5..10.5, z -7..-4).
	bag.global_position = Vector3(-8.0, 0.0, 5.0)
	place_player(Vector3(9.0, 0.0, -0.5))
	aim(Vector3.FORWARD)
	var thrown := spawn(&"creep", Vector3(9.0, 0.0, -2.0))
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	await tap(&"grab")
	await game_seconds(0.5)
	# A thrown creep that hits another one.
	place_player(HERO)
	aim(Vector3.RIGHT)
	var second := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	spawn(&"creep", HERO + Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	await tap(&"grab")
	await game_seconds(0.6)
	# An enemy's blow on the hero, and an overclocked shot.
	var creep := spawn(&"creep", HERO + Vector3(0.0, 0.0, 3.0))
	await physics_frames(1)
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, creep))
	await game_seconds(0.7)
	check(drum.drum.overclock(&"stim"), "control: the stimulator overclocked")
	drum.advance(drum.cooldown_left() + 0.001)
	drum.drum.hammer = 4
	await tap(&"drum_fire")
	await game_seconds(0.7)
	var log := _read()
	var room := _room(log, 0)
	check_eq(room.get("presses", {}).get("punch"), 5.0, "§12.3 the punch presses")
	check_eq(room.get("presses", {}).get("grab"), 6.0, "§12.3 every grab press is counted: refused, missed, two grabs, two throws")
	check_eq(room.get("grab_refused"), 1.0, "§12.3 the refused grab")
	check_eq(room.get("grab_misses"), 1.0, "§12.3 the missed grab")
	check_eq(room.get("grabs"), 2.0, "§12.3 the grabs")
	check_eq(room.get("throws"), 2.0, "§12.3 the throws")
	check_eq(room.get("throw_hits"), float(throw_hits.size()), "§12.3 the hits of thrown enemies (%d)" % throw_hits.size())
	check(throw_hits.size() >= 1, "control: a thrown creep hit another")
	check_eq(room.get("kills", {}).get("throw"), float(_deaths_of(HitInfo.KIND_THROW)), "§12.3/§12.5 kills by throw")
	check_eq(room.get("shaft_kills", {}).get("throw"), 1.0, "§12.3/§12.5 one of them down the shaft, blamed on the throw")
	check(fell.has(thrown), "control: the thrown creep fell")
	check_near(room.get("damage_dealt", {}).get("punch", 0.0), snappedf(_sum_kind(HitInfo.KIND_MELEE), 0.01), "§12.3 the damage of the punches", 0.02)
	check_near(room.get("damage_dealt", {}).get("throw", 0.0), snappedf(_sum_kind(HitInfo.KIND_THROW), 0.01), "§12.3 the damage of the throws", 0.02)
	check_eq(room.get("hits_taken"), 1.0, "§12.3 the hits the hero took from enemies")
	check_near(room.get("damage_taken", 0.0), 8.0 / 1.2, "§12.3 the damage taken (8 at psychosis 40)", 0.02)
	check_near(room.get("self_damage", 0.0), 0.0, "§8яу.1 no glitch's shock: no self-damage")
	check(not room.has("glitches_by_tier") and not room.has("glitches"), "§8яу.1 no glitches in the record: %s" % [room.keys().filter(func(k: String) -> bool: return k.begins_with("glitch"))])
	check_eq(room.get("overclocked_shots"), 1.0, "§8яу.33 the overclocked shot counted")
	var last: Dictionary = (room.get("shots", [{}]) as Array)[-1]
	check(last.get("overclocked") == true and last.get("via") == "f" and last.has("reach"), "§8яу.33 a shot says overclocked, its key and its reach: %s" % [last])
	check_near(room.get("psychosis_peak", 0.0), 50.0, "§12.3, §8яу.4 the peak psychosis (40 + 10 of the overclocked shot)", 0.01)
	var average: float = room.get("psychosis_avg", 0.0)
	check(average >= 40.0 and average <= 50.0, "§12.3 the average psychosis lies between: %.2f" % average)
	await finish()
	_cleanup_dir()
	return true


func test_drum_records_of_a_room() -> bool:
	var knobs := {&"drum/mode": 1.0}
	await _start(2404, knobs)
	await stage()
	place_player(HERO)
	spawn(&"creep", HERO + Vector3(2.0, 0.0, 0.0))
	spawn(&"creep", HERO + Vector3(-2.0, 0.0, 0.0))
	spawn(&"creep", Vector3(10.0, 0.0, -1.0))
	await physics_frames(2)
	# The drum stands ready 1.5 s, then F on chamber 1: the wave on two creeps.
	await game_seconds(1.5)
	await tap(&"drum_fire")
	# F during the cooldown: a press, no shot.
	await tap(&"drum_fire")
	var ready := func() -> void: drum.advance(drum.cooldown_left() + 0.001)
	ready.call()
	await tap(&"drum_fire")  # chamber 2: empty
	ready.call()
	await tap(&"drum_click")  # chamber 3 (the chain) skipped
	ready.call()
	drum.drum.hammer = 5
	await tap(&"drum_fire")  # chamber 6: empty (§8яу.1: no seventh, black one)
	ready.call()
	drum.drum.hammer = 4
	await tap(&"drum_fire")  # chamber 5: the stimulator at full health, wasted
	ready.call()
	drum.install(1, &"rage")
	knob(&"drum/misfire_per_strong", 1.0)
	drum.drum.hammer = 0
	await tap(&"drum_fire")  # chamber 1 misfires by the tax
	unknob(&"drum/misfire_per_strong")
	ready.call()
	await tap(&"drum_spin")  # under the hammer: chamber 2, the rage installed above
	ready.call()
	# Two dashes (rules 12.3: the dash presses are counted too).
	await tap(&"dash")
	await game_seconds(0.8)
	await tap(&"dash")
	await game_seconds(0.2)
	var log := _read()
	var room := _room(log, 0)
	var shots: Array = room.get("shots", [])
	var wanted: Array[Array] = [
		[1, "wave", "module", ""], [2, "", "misfire", "empty"], [6, "", "misfire", "empty"],
		[5, "stim", "module", ""], [1, "wave", "misfire", "tax"],
	]
	check_eq(shots.size(), wanted.size(), "§12.3 every shot is listed (a click and a spin are not shots)")
	for i in mini(shots.size(), wanted.size()):
		var shot: Dictionary = shots[i]
		var label := "§12.3 shot %d" % (i + 1)
		check_eq(shot.get("chamber"), float(wanted[i][0]), label + ": its chamber")
		check_eq(shot.get("module"), wanted[i][1], label + ": its module")
		check_eq(shot.get("outcome"), wanted[i][2], label + ": its outcome")
		check_eq(shot.get("misfire_reason"), wanted[i][3], label + ": why it misfired")
		check(shot.has("t") and shot.has("wall_time"), label + ": its game and wall time")
	if shots.size() == wanted.size():
		check_eq(shots[0].get("targets"), 2.0, "§12.3 the wave touched two enemies")
		check_eq(shots[0].get("kills"), float(_deaths_of(HitInfo.KIND_DRUM)), "§12.3 and the kills it made (%d)" % _deaths_of(HitInfo.KIND_DRUM))
		check_near(shots[0].get("damage", 0.0), snappedf(_sum_kind(HitInfo.KIND_DRUM), 0.01), "§12.3 its damage", 0.05)
		check_eq(shots[0].get("wasted"), false, "§12.3 not wasted")
		check_eq(shots[3].get("wasted"), true, "§12.3 the stimulator at full health is wasted")
	check_eq(room.get("misfires"), 3.0, "§12.3 three misfires")
	check_eq(room.get("clicks"), 1.0, "§12.3 one click")
	var under: Array = room.get("clicks_under_hammer", [])
	check(under.size() == 1 and under[0].get("chamber") == 3.0 and under[0].get("module") == "chain", "§12.3 what was under the hammer at the click: %s" % [under])
	check_eq(room.get("spins"), 1.0, "§12.3 one spin")
	var spun_under: Array = room.get("spins_under_hammer", [])
	check(spun_under.size() == 1 and spun_under[0].get("chamber") == 2.0 and spun_under[0].get("module") == "rage", "§12.3 what was under the hammer at the spin (chamber 2, the rage): %s" % [spun_under])
	check_eq(room.get("presses", {}).get("dash"), 2.0, "§12.3 the dash presses")
	check_eq(room.get("presses", {}).get("drum_fire"), 6.0, "§12.3 every F press, also the one on cooldown (6)")
	check_eq(room.get("q_presses", {}).get("with_enemies"), 1.0, "§12.3 Q presses with enemies")
	check_eq(room.get("r_presses", {}).get("with_enemies"), 1.0, "§12.3 R presses with enemies")
	var delays: Array = room.get("fire_delays_sec", [])
	check(not delays.is_empty() and absf(float(delays[0]) - 1.5) < 0.1, "§12.3 the delay ready -> F of the first shot (1.5 s): %s" % [delays])
	check(room.has("drum_ready_unused_sec"), "§12.3 the seconds a ready drum went unused")
	# Q and R with nobody left.
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(2)
	await tap(&"drum_click")
	await tap(&"drum_spin")
	room = _room(_read(), 0)
	check_eq(room.get("q_presses", {}).get("without_enemies"), 1.0, "§12.3 Q presses without enemies")
	check_eq(room.get("r_presses", {}).get("without_enemies"), 1.0, "§12.3 R presses without enemies")
	await finish()
	_cleanup_dir()
	return true


## Rules 12.3 (R-17, decided): «the seconds a ready drum went unused» are the
## readiness with enemies alive that ended without a shot - by the room being
## cleared, say. Room 1·1: the drum stands ready 1.5 s and fires (a delay, not
## unused); ready again, 2 s go by and the room is cleared under it (2 s unused);
## the time after, with nobody left, is not counted.
func test_unused_ready_seconds_are_readiness_that_ended_without_a_shot() -> bool:
	await _start(2411, FAST.merged({&"creep/damage": 0.0}))
	await game_seconds(1.5)
	await tap(&"drum_fire")
	check_eq(fired.size(), 1, "control: the shot")
	drum.advance(drum.cooldown_left() + 0.001)
	check(drum.is_ready(), "control: ready again")
	var ready_from := clock.now
	await game_seconds(2.0)
	# Both waves die; the readiness ends with the last enemy (the room is called
	# cleared a moment later, with nobody alive: that moment is not counted).
	var unused := -1.0
	for tick in 600:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and (enemy as Enemy).is_active():
				kill(enemy)
		await physics_frames(1)
		if unused < 0.0 and waves.wave_index == waves.wave_count - 1 and waves.alive_count() == 0:
			unused = clock.now - ready_from
		if director.state != RunDirector.State.FIGHT:
			break
	check_eq(director.state, RunDirector.State.CLEARED, "control: the room is cleared while the drum is ready")
	check(drum.is_ready(), "control: no shot was fired since")
	await game_seconds(3.0)
	var room := _room(_read(), 0)
	var delays: Array = room.get("fire_delays_sec", [])
	check(delays.size() == 1 and absf(float(delays[0]) - 1.5) < 0.1, "§12.3 the readiness ended by the shot is a delay of 1.5 s: %s" % [delays])
	check_near(float(room.get("drum_ready_unused_sec", -1.0)), unused, "§12.3 the readiness ended by the clearing is unused: %.2f s, up to the death of the last enemy; nothing after it" % unused, 0.05)
	await finish()
	_cleanup_dir()
	return true


func test_kills_under_rage_and_a_chain_without_a_target() -> bool:
	await _start(2405, {&"drum/mode": 1.0, &"drum/misfire_per_strong": 0.0})
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	var weak := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	spawn(&"creep", Vector3(10.0, 0.0, 6.0))
	weak.health.apply_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	drum.install(1, &"rage")
	drum.drum.hammer = 1
	await tap(&"drum_fire")
	await tap(&"punch")
	await physics_frames(6)
	check(not is_instance_valid(weak) or weak.health.is_dead(), "control: the punch under the rage killed")
	drum.advance(drum.cooldown_left() + 0.001)
	drum.drum.hammer = 2
	await tap(&"drum_fire")
	var room := _room(_read(), 0)
	check_eq(room.get("kills_under_rage"), 1.0, "§12.3 a kill by a punch under the rage")
	var shots: Array = room.get("shots", [])
	check(shots.size() == 2 and shots[1].get("module") == "chain" and shots[1].get("wasted") == true, "§12.3 a chain with nobody in reach is wasted: %s" % [shots])
	await finish()
	_cleanup_dir()
	return true


func test_events_doors_modules_death_and_the_result() -> bool:
	await _start(2406, FAST.merged({&"loot/module_chance": 1.0, &"creep/damage": 0.0, &"psychosis/start_accumulated": 20.0}))
	# 1·1: an elite of ours drops a module; it is left on the floor when the hero walks out.
	var dropper := spawn(&"creep", player.global_position + Vector3(0.0, 0.0, -1.0), false, true)
	kill(dropper)
	await physics_frames(2)
	var left_id := director.get_pickups()[0].module_id
	await tap(&"interact")
	await frames(2)
	await press_key(KEY_ESCAPE)
	await clear_room()
	await walk_through(Door.KIND_NEXT)
	# 1·2: two drops: the first installed into chamber 2, the second goes by the limit.
	var first := spawn(&"brute", player.global_position + Vector3(0.0, 0.0, -1.5), false, true)
	kill(first)
	await physics_frames(2)
	var first_id := director.get_pickups()[0].module_id
	place_player(director.get_pickups()[0].global_position + Vector3(0.0, 0.0, 1.0))
	await physics_frames(1)
	await tap(&"interact")
	await frames(2)
	await press_key(KEY_2)
	var second := spawn(&"support", player.global_position + Vector3(0.0, 0.0, -1.0), false, true)
	kill(second)
	await physics_frames(2)
	var second_id := director.get_pickups()[0].module_id
	await tap(&"interact")
	await frames(2)
	await clear_room()
	await walk_through(Door.KIND_NEXT)
	await clear_room()
	var hp := player.health.hp
	var psychosis := drum.psychosis_total()
	await walk_through(Door.KIND_REST)
	await walk_through(Door.KIND_NEXT)
	# 1·5: death.
	var killer := spawn(&"creep", player.global_position + Vector3(0.0, 0.0, -2.0))
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_CONTACT, killer))
	await frames(2)
	var log := _read()
	# The elites of 1·2 and 1·3 drop their modules too (the chance is 1): they are left lying.
	var dropped := _events(log, "module_dropped")
	check_eq(dropped.size(), resolved.size(), "§12.4 every module that fell (%d)" % resolved.size())
	if not dropped.is_empty():
		check_eq(dropped[0].get("module"), String(left_id), "§12.4 which one fell")
	for i in dropped.size():
		check_eq(dropped[i].get("number_on_level"), float(i + 1), "§12.4 drop %d: which one it was on the level" % (i + 1))
	var modules := _events(log, "module")
	var actions: Array[String] = []
	for event in modules:
		actions.append("%s:%s:%d" % [event.get("module"), event.get("action"), int(event.get("chamber", -1))])
	var played: Array[String] = []
	for entry in resolved:
		var parts := entry.split(":")
		played.append("%s:%s:%d" % [parts[0], parts[1], int(parts[2]) + 1 if int(parts[2]) >= 0 else 0])
	check_eq(actions, played, "§12.4 what the player did with each module, as it happened")
	check(actions.size() >= 3 and actions.slice(0, 3) == (["%s:leave:0" % left_id, "%s:install:2" % first_id, "%s:limit:0" % second_id] as Array[String]), "§12.4 left, installed into chamber 2, scrapped by the limit: %s" % [actions])
	if modules.size() >= 3:
		check(modules[1].has("elites_ahead") and modules[1].has("screen_sec") and modules[1].get("offers") == 1.0, "§12.4 the install has the elites ahead, the seconds the screen stood open and the offers: %s" % modules[1])
		check(modules[0].get("offers") == 1.0, "§12.4 the module left lying was offered once")
	var doors := _events(log, "door")
	check_eq(doors.size(), 1, "§12.4 the choice of a door is an event (the rest, after 1·3)")
	if doors.size() == 1:
		check_eq(doors[0].get("choice"), "rest", "§12.4 what was chosen")
		check_near(doors[0].get("hp", 0.0), snappedf(hp, 0.01), "§12.4 the health at that moment", 0.01)
		check_near(doors[0].get("psychosis", 0.0), snappedf(psychosis, 0.01), "§12.4 the psychosis at that moment", 0.01)
	var rest_room := _room(log, 3)
	check(rest_room.get("kind") == "rest" and rest_room.get("choice") == true, "§12.3 the rest room is of kind rest, entered by a choice")
	var death := _events(log, "death")
	check(death.size() == 1 and death[0].get("killer") == "Крип" and death[0].get("room") == 5.0, "§12.4 the death: the room and who killed: %s" % [death])
	var result: Dictionary = log.get("result", {})
	check_eq(result.get("outcome"), "death", "§12.4 the run ended in a death")
	check_eq(result.get("level"), 1.0, "§12.4 on level 1")
	check_eq(result.get("room"), 5.0, "§12.4 in room 5")
	check_eq(result.get("scrap"), 1.0, "§12.4 with the scrap counted (the limit)")
	check_eq(result.get("kills"), float(director.run.kills), "§12.4 and the kills")
	await finish()
	_cleanup_dir()
	return true


func test_restart_and_victory_end_their_runs() -> bool:
	await _start(2407, FAST)
	catch_restarts()
	var path := run_log.file_path()
	director.request_restart(false)
	check_eq(_read_file(path).get("result", {}).get("outcome"), "restart", "§12.4 a restart ends the run as «restart»")
	await finish()
	await _start(2408, FAST.merged({&"run/start_level": 2.0}))
	for room in 6:
		player.health.heal(1000.0)
		await clear_room()
		if director.state == RunDirector.State.VICTORY:
			break
		await walk_through(Door.KIND_NEXT if door_of(Door.KIND_NEXT) != null else Door.KIND_FIGHT)
	var log := _read()
	check_eq(log.get("result", {}).get("outcome"), "victory", "§12.4 a won run ends as «victory»")
	check_eq((log.get("rooms", []) as Array).size(), 6, "§12.1 with its six rooms")
	await finish()
	_cleanup_dir()
	return true


## Rules 12.2: the label is typed into the field of the F1 panel and kept between
## launches of the game. The next launch is played by what the game does when it
## starts: it reads the label it kept (RunLog.restore_player_label, once a launch).
func test_the_label_is_kept_for_the_next_launch() -> bool:
	_dir = _log_dir()
	DirAccess.make_dir_recursive_absolute(_dir)
	var label_before := RunLog.player_label
	var path_before := RunLog.label_path
	var restored_before: bool = RunLog._label_restored
	RunLog.label_path = _dir.path_join("host_qa.cfg")
	await start_main(2410)
	var panel := main.get(&"hud") as DebugHud
	await press_key(KEY_F1)
	await click(panel.get_label_field())
	for code: Key in [KEY_Q, KEY_A, KEY_2]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.unicode = [0x51, 0x41, 0x32][[KEY_Q, KEY_A, KEY_2].find(code)]
		for pressed: bool in [true, false]:
			event = event.duplicate()
			event.pressed = pressed
			Input.parse_input_event(event)
			await frames(1)
	await press_key(KEY_ENTER)
	check_eq(RunLog.player_label, "QA2", "control: the label typed in the panel")
	await press_key(KEY_F1)
	await finish()
	# The next launch: the game starts with no label in memory and reads the kept one.
	RunLog.player_label = ""
	RunLog._label_restored = false
	RunLog.restore_player_label()
	check_eq(RunLog.player_label, "QA2", "§12.2 the label typed in the panel is there at the next launch")
	RunLog.player_label = label_before
	RunLog.label_path = path_before
	RunLog._label_restored = restored_before
	_cleanup_dir()
	return true


func test_settings_save_without_the_session_and_reset_starts_a_new_run() -> bool:
	_dir = _log_dir()
	DirAccess.make_dir_recursive_absolute(_dir)
	var file := _dir.path_join("tuning_qa.cfg")
	await start_main(2409)
	catch_restarts()
	Tuning.config_path = file
	var panel := main.get(&"hud") as DebugHud
	edit_base(&"fists/damage", 12.0)
	edit_base(&"drum/mode", 1.0)
	edit_base(&"drum/enabled", 0.0)
	edit_base(&"drum/peek", 1.0)
	await press_key(KEY_F1)
	await click(panel.find_child("Save", true, false) as Button)
	check(FileAccess.file_exists(file), "§12.6 «Сохранить» writes the settings file")
	var saved := ConfigFile.new()
	saved.load(file)
	check(is_equal_approx(saved.get_value("tuning", "fists/damage", 0.0), 12.0), "§12.6 a changed knob is saved")
	for key: String in ["drum/enabled", "drum/mode", "drum/peek"]:
		check(not saved.has_section_key("tuning", key), "§12.6 «Сохранить» does not write %s" % key)
	# What the game reads at start: the values come back from the file.
	Tuning.set_value(&"fists/damage", 10.0)
	Tuning.load_config(file)
	check_near(Tuning.base(&"fists/damage", 10.0), 12.0, "§12.6 the settings are read from the file")
	restarts.clear()
	await click(panel.find_child("Reset", true, false) as Button)
	check_near(Tuning.base(&"fists/damage", 10.0), 10.0, "§12.6 «Сбросить» puts the values back")
	check(not FileAccess.file_exists(file), "not in the rules (§12.6 says only that it starts a new run): «Сбросить» removes the file")
	check_eq(restarts, [0] as Array[int], "§12.6 «Сбросить» starts a new run")
	await press_key(KEY_F1)
	await finish()
	_cleanup_dir()
	return true


## Waits until the hero has lost `wanted` health (limit `seconds`); the loss.
func _until_hurt(from_hp: float, wanted: float, seconds: float) -> float:
	var until := clock.now + seconds
	while clock.now < until and from_hp - player.health.hp < wanted - 0.001:
		await physics_frames(1)
	return from_hp - player.health.hp


## D-038, E (b77fe58): §12.3 «урон героя ... полученный урон» by who and with
## what - damage_taken_by / hits_taken_by: creep_lunge, brute_circle,
## brute_piston, shooter_rivet (D-039, instead of the thrower's bottle and
## puddle), other. Each enemy's blow lands once, with the numbers of rules 7. Task 60.9 («Громила
## задания 60.9», p. 3, 5): no piston of the brute's - from 5 m its «Наскок» (20), filed brute_leap.
func test_the_hero_s_damage_by_attack() -> bool:
	await _start(2410, {&"psychosis/bonus_max": 0.0, &"wave/spawn_telegraph": 0.0})
	await stage()
	# [role, distance, the loss to wait for]: the lunge 8, the circle 25, «Наскок» 20.
	for row: Array in [[&"creep", 3.0, 8.0], [&"brute", 2.0, 25.0], [&"brute", 5.0, 20.0]]:
		place_player(HERO)
		var enemy := spawn(row[0], HERO + Vector3(float(row[1]), 0.0, 0.0), true)
		var hp := player.health.hp
		var lost := await _until_hurt(hp, row[2], 4.0)
		check_near(lost, row[2], "control: the %s from %.0f m hit the hero for %.0f" % [row[0], row[1], row[2]], 0.001)
		kill(enemy)
		await game_seconds(0.8)
	# The shooter: one burst of 6 rivets of 5 at a hero standing still; it dies
	# in its reload.
	place_player(HERO)
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	var hp := player.health.hp
	check_near(await _until_hurt(hp, 30.0, 6.0), 30.0, "control: the burst hit the hero 6 times for 5")
	kill(shooter)
	await game_seconds(0.3)
	var room := _room(_read(), 0)
	var by_damage: Dictionary = room.get("damage_taken_by", {})
	var by_hits: Dictionary = room.get("hits_taken_by", {})
	var wanted := {"creep_lunge": [8.0, 1], "brute_circle": [25.0, 1], "brute_leap": [20.0, 1], "shooter_rivet": [30.0, 6]}
	for attack: String in wanted:
		check_near(by_damage.get(attack, -1.0), wanted[attack][0], "§12.3 damage_taken_by.%s" % attack, 0.01)
		check_eq(by_hits.get(attack, -1.0), float(wanted[attack][1]), "§12.3 hits_taken_by.%s" % attack)
	check_eq(by_damage.get("other", -1.0), 0.0, "§12.3 nothing filed as other")
	var total := 0.0
	for attack: String in by_damage:
		total += float(by_damage[attack])
	check_near(total, room.get("damage_taken", -1.0), "§12.3 the split adds up to the damage taken", 0.02)
	check_eq(room.get("hits_taken"), 9.0, "§12.3 the hits taken: 1 + 1 + 1 + 6")
	await finish()
	_cleanup_dir()
	return true


## A rivet in the air when its shooter dies flies on (1ee8508) and is the
## shooter's all the same (the lesson of Q-7).
func test_the_rivet_of_a_dead_shooter_is_still_the_shooter_s() -> bool:
	await _start(2412, {&"psychosis/bonus_max": 0.0, &"wave/spawn_telegraph": 0.0})
	await stage()
	place_player(HERO)
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true)
	var until := clock.now + 6.0
	while clock.now < until and main.get_tree().get_nodes_in_group(Rivet.GROUP).is_empty():
		await physics_frames(1)
	kill(shooter)
	var hp := player.health.hp
	check_near(await _until_hurt(hp, 5.0, 2.0), 5.0, "control: the rivet of the dead shooter hit the hero for 5")
	await game_seconds(0.1)
	var by_damage: Dictionary = _room(_read(), 0).get("damage_taken_by", {})
	check_near(by_damage.get("shooter_rivet", -1.0), 5.0, "§12.3 the rivet of a dead shooter is filed as shooter_rivet", 0.01)
	check_near(by_damage.get("other", -1.0), 0.0, "§12.3 and not as other", 0.01)
	await finish()
	_cleanup_dir()
	return true


## §12.4 «смерть — комната и кто убил»: the death names the attack of the last hit.
func test_the_death_names_the_attack() -> bool:
	await _start(2411, {&"psychosis/bonus_max": 0.0, &"brute/damage": 500.0, &"wave/spawn_telegraph": 0.0})
	await stage()
	place_player(HERO)
	spawn(&"brute", HERO + Vector3(2.0, 0.0, 0.0), true)
	var until := clock.now + 4.0
	while clock.now < until and not player.health.is_dead():
		await physics_frames(1)
	check(player.health.is_dead(), "control: the brute's circle killed the hero")
	await frames(2)
	var death := _events(_read(), "death")
	check(death.size() == 1 and death[0].get("killer") == "Громила" and death[0].get("attack") == "brute_circle", "§12.4 the death: the brute, with its circle: %s" % [death])
	await finish()
	_cleanup_dir()
	return true
