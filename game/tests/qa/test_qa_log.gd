## Acceptance, second pass, rules 12: the run log (format 2) written by the real
## scene, read back as JSON and held against what was played; the label of the
## player; the settings file. Files go to a folder of the test under user://
## and are removed afterwards; with the environment variable QA_KEEP_LOGS set to
## a folder they are written there and kept (for tools/summarize_runs.py).
extends "res://tests/qa/qa_base.gd"

const LoopDrum := preload("res://tests/stubs/loop_drum.gd")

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


func test_header_rooms_waves_and_knob_events() -> bool:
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
	var changed: Array = header.get("tuning_changed", [])
	var found := false
	for entry: Dictionary in changed:
		if entry.get("key") == "fists/damage":
			found = is_equal_approx(entry.get("value", 0.0), 12.0) and is_equal_approx(entry.get("default", 0.0), 10.0)
	check(found, "§12.2 the knobs that differ from their defaults, with both values: %s" % [changed])
	# The room the tier's run opened, played out: every enemy killed by the punch kind (clear_room's
	# blows), its waves one after another.
	var killed_from := deaths.size()
	var wave_total := waves.wave_count
	await clear_room()
	var killed := deaths.size() - killed_from
	edit_base(&"creep/speed", 6.0)
	await walk_through(next_door())
	var unflushed := _read_file(run_log.file_path())
	check(not _room(unflushed, 0).is_empty() and _room(unflushed, 0).get("finished") == true, "§12.1 the file is written again when a room ends")
	log = _read()
	var room := _room(log, 0)
	check_eq(room.get("level"), 1.0, "§12.3 the level of the room")
	check_eq(room.get("room"), 1.0, "§12.3 its number")
	check_eq(room.get("kind"), "fight", "§12.3 its kind")
	check(room.get("duration_sec", 0.0) > 0.0, "§12.3 its game duration")
	check(room.get("wall_time", -1.0) >= 0.0 and room.get("wall_duration_sec", -1.0) >= 0.0, "§12.2 wall time beside the game time")
	check(killed > 0, "control: the room's enemies killed: %d" % killed)
	check_eq(room.get("kills", {}).get("punch"), float(killed), "§12.3/§12.5 every kill of the punch kind (%d)" % killed)
	var waves_logged: Array = room.get("waves", [])
	check_eq(waves_logged.size(), wave_total, "§12.3 the room's waves (%d)" % wave_total)
	if not waves_logged.is_empty():
		check_eq(waves_logged[0].get("reason"), "start", "§12.3 the first wave came with the room")
		for i in range(1, waves_logged.size()):
			var why: String = waves_logged[i].get("reason", "")
			check(why in ["cleared", "share"], "§12.3 the next one when the one before was dead or thinned to its share (wave/next_at_alive_share): %s" % why)
	var tuning := _events(log, "tuning")
	check(tuning.size() == 1 and tuning[0].get("key") == "creep/speed" and is_equal_approx(tuning[0].get("value", 0.0), 6.0), "§12.4 a knob changed in the middle of the run is an event: %s" % [tuning])
	check(_room(log, 1).get("room") == 2.0 and _room(log, 1).get("finished") == false, "§12.1 the room in progress is in the file")
	await finish()
	# The label was set before the first scene: put back what was there.
	RunLog.player_label = label_before
	_cleanup_dir()
	return true


func test_fight_counters_of_a_room() -> bool:
	# Psychosis 40 (§8яа.1: no base); §8яу.1 (task 50): no glitch, no shock - an overclocked shot +10 (§8яу.4).
	# The game as it comes (qa_base: code_defaults) - the loop's drum (§8в), psychosis with its floor
	# and no base (§8яа.1); the stimulator laid in chamber 5.
	code_defaults = true
	await _start(2403, {&"psychosis/start_accumulated": 40.0, &"brute/hp": 1000.0})
	code_defaults = false
	await stage()
	LoopDrum.lay(drum, [&"wave", LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY, &"stim"])
	# Punches at a brute: 5 presses, all land.
	place_player(HERO)
	aim(Vector3.RIGHT)
	var bag := spawn(&"brute", HERO + Vector3(1.6, 0.0, 0.0))
	await physics_frames(2)
	for i in 5:
		await tap(&"punch")
		await game_seconds(0.35)
	bag.global_position = Vector3(-8.0, 0.0, 5.0)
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
	check_near(room.get("damage_dealt", {}).get("punch", 0.0), snappedf(_sum_kind(HitInfo.KIND_MELEE), 0.01), "§12.3 the damage of the punches", 0.02)
	check_eq(room.get("hits_taken"), 1.0, "§12.3 the hits the hero took from enemies")
	check_near(room.get("damage_taken", 0.0), 8.0, "§12.3 the damage taken (8: §8в.12 no bonus of psychosis)", 0.02)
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


## Rules 12.3 (R-17, decided): «the seconds a ready drum went unused» are the
## readiness with enemies alive that ended without a shot - by the room being
## cleared, say. The tier's first room: the drum stands ready 1.5 s and fires (a delay, not
## unused); ready again, 2 s go by and the room is cleared under it (2 s unused);
## the time after, with nobody left, is not counted.
func test_unused_ready_seconds_are_readiness_that_ended_without_a_shot() -> bool:
	await _start(2411, FAST.merged({&"creep/damage": 0.0}))
	# A4: the first wave steps in from the room's openings - the drum ready with enemies from then.
	var until := clock.now + 4.0
	while not drum.combat_active and clock.now < until:
		await physics_frames(1)
	await game_seconds(1.5)
	await tap(&"drum_fire")
	check_eq(fired.size(), 1, "control: the shot")
	drum.advance(drum.cooldown_left() + 0.001)
	check(drum.is_ready(), "control: ready again")
	# §12.3: the readiness counts while enemies live (none between two waves, as the next comes in by the
	# room's openings, A4). 2 s of it, then the waves die; it ends with the last enemy (the room is called
	# cleared a moment later, with nobody alive: that moment is not counted).
	var unused := 0.0
	for tick in 720:
		if tick >= 120:
			for enemy in waves.get_enemies():
				if is_instance_valid(enemy) and (enemy as Enemy).is_active():
					kill(enemy)
		var was := clock.now
		await physics_frames(1)
		if waves.alive_count() > 0:
			unused += clock.now - was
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
	await _start(2405, {})
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	var weak := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	spawn(&"creep", Vector3(10.0, 0.0, 6.0))
	weak.health.apply_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	LoopDrum.lay(drum, [&"wave", &"rage", &"chain"])
	drum.drum.hammer = 1
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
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


func test_a_restart_ends_its_run() -> bool:
	await _start(2407, FAST)
	catch_restarts()
	var path := run_log.file_path()
	director.request_restart(false)
	check_eq(_read_file(path).get("result", {}).get("outcome"), "restart", "§12.4 a restart ends the run as «restart»")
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
	edit_base(&"drum/enabled", 0.0)
	await press_key(KEY_F1)
	await click(panel.find_child("Save", true, false) as Button)
	check(FileAccess.file_exists(file), "§12.6 «Сохранить» writes the settings file")
	var saved := ConfigFile.new()
	saved.load(file)
	check(is_equal_approx(saved.get_value("tuning", "fists/damage", 0.0), 12.0), "§12.6 a changed knob is saved")
	# ДЕФЕКТ Q-44: §12.6 «Сохранить» does not write drum/enabled; with the session buttons gone,
	# DebugHud.save_settings() writes every changed knob, drum/enabled too. The current behaviour is held
	# here till the fix or the rule's change (docs/qa/acceptance.md, Q-44).
	check(saved.has_section_key("tuning", "drum/enabled"), "ДЕФЕКТ Q-44: «Сохранить» writes drum/enabled (§12.6: it does not)")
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
	await _start(2410, {&"wave/spawn_telegraph": 0.0})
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
	await _start(2412, {&"wave/spawn_telegraph": 0.0})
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
	await _start(2411, {&"brute/damage": 500.0, &"wave/spawn_telegraph": 0.0})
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
