extends TestCase
## The run log against docs/features/drum-brawl/design.md, section 12: a
## scenario is played with events, the file is read back and its numbers are
## compared with what happened. The director is a stand-in with the signals and
## the summary the log uses; the drum controller and the player are real.

const PLAYER_SCENE := preload("res://player/player.tscn")
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0,
	&"drum/spin_cooldown": 3.0,
	&"drum/mode": 0.0,
	&"drum/peek": 0.0,
	&"drum/enabled": 1.0,
	&"drum/start_modules": 3.0,
	&"drum/misfire_per_strong": 0.1,
	&"psychosis/start_accumulated": 0.0,
}
const BLACK := 6

var _director: DirectorStub
var _controller: DrumController
var _player: Player
var _log: RunLog
var _waves: WavesStub
var _effects: EffectsStub
var _folder: String = ""
## The wall clock the log reads in these tests, in seconds.
var _wall: float = 1000.0
## Enemies made as the sources of hits (_enemy), outside the tree.
var _sources: Array[Enemy] = []


## What the run director is to the log.
class DirectorStub:
	extends Node

	signal room_started(info: Dictionary)
	signal run_ended(summary: Dictionary)
	signal restart_requested(run_seed: int)
	signal install_offered(module_id: StringName)
	signal state_changed(state: int)

	var run: RunState
	## What elites_ahead() answers.
	var elites: int = 0
	var info: Dictionary = {}
	var kills: int = 0
	var scrap: int = 0
	var rests: int = 0
	var fight_time: float = 0.0

	func begin(run_seed: int) -> void:
		run = RunState.start(run_seed)

	func enter(level: int, room: int, kind: StringName, choice: bool = false) -> void:
		run.level = level
		run.room = room
		info = {
			"level": level, "room": room, "rooms": 6, "levels": 2, "fight": kind == &"fight",
			"kind": kind, "choice": choice, "layout": &"open", "waves": 2,
		}
		room_started.emit(info.duplicate())

	func room_info() -> Dictionary:
		return info.duplicate()

	func elites_ahead() -> int:
		return elites

	## The install screen opens and closes: state_changed follows the offer.
	func offer(module_id: StringName) -> void:
		install_offered.emit(module_id)

	func close_screen() -> void:
		state_changed.emit(0)

	func summary() -> Dictionary:
		return {
			"victory": false, "level": run.level, "room": run.room, "rooms": 6, "seed": run.run_seed,
			"killer": "", "time_sec": fight_time, "kills": kills, "scrap": scrap, "rest_taken": rests,
		}

	func end(victory: bool, killer: String) -> void:
		var result := summary()
		result["victory"] = victory
		result["killer"] = killer
		run_ended.emit(result)


## A module lying on the floor, as Events.module_dropped carries it.
class PickupStub:
	extends Node3D

	var module_id: StringName = &""


## The wave director as the log reads it: why the wave began.
class WavesStub:
	extends Node

	var last_start_reason: StringName = &""


## The module effects as the log reads them: whether the rage acts.
class EffectsStub:
	extends Node

	var raging: bool = false

	func is_raging() -> bool:
		return raging


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	# §8яа (task 22): psychosis's old model too; task 32 (T1): a hero of 100.
	return OLD_PRESETS.merged(OLD_PSYCHOSIS).merged(OLD_HERO)


func _wall_clock() -> float:
	return _wall


func _stage(mode: float = 1.0, peek: float = 0.0, with_folder: bool = true) -> void:
	# The drum as it was before the presets (rules §3а: drum/preset -1): these are its tests.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	Tuning.set_value(&"drum/mode", mode)
	Tuning.set_value(&"drum/peek", peek)
	RunLog.player_label = ""
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_controller = DrumController.new()
	add_node(_controller)
	_director = DirectorStub.new()
	add_node(_director)
	_waves = WavesStub.new()
	add_node(_waves)
	_effects = EffectsStub.new()
	add_node(_effects)
	_log = RunLog.new()
	_wall = 1000.0
	_log.wall_clock = _wall_clock
	_folder = ""
	if with_folder:
		_folder = OS.get_temp_dir().path_join("vysotka_run_log_%d" % Time.get_ticks_usec())
		_log.directory = _folder
	add_node(_log)


## Starts the run: the director has its seed, the drum is set up, the log listens.
func _begin(run_seed: int = 777) -> void:
	_old_levels()
	_director.begin(run_seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed
	_controller.setup(rng)
	_log.setup(_director, _controller, _player, _waves, _effects)


func _finish() -> void:
	# Out of the tree first: what the log writes on its way out is removed too.
	if is_instance_valid(_log):
		_log.free()
	for source in _sources:
		if is_instance_valid(source):
			source.free()
	_sources.clear()
	if not _folder.is_empty() and DirAccess.dir_exists_absolute(_folder):
		for file in DirAccess.get_files_at(_folder):
			DirAccess.remove_absolute(_folder.path_join(file))
		DirAccess.remove_absolute(_folder)
	RunLog.player_label = ""
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])


## The file of the run, read back.
func _read() -> Dictionary:
	var path := _log.file_path()
	check(not path.is_empty() and FileAccess.file_exists(path), "the log file exists: %s" % path)
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(parsed is Dictionary, "the file is a JSON object")
	return parsed if parsed is Dictionary else {}


func _hit(amount: float, kind: StringName, tag: StringName = &"") -> HitInfo:
	return HitInfo.make(amount, kind, _player, Vector3.FORWARD, 0.0, tag)


## An enemy of `role` as the source of a hit; freed with the test.
func _enemy(role: StringName) -> Enemy:
	var enemy := Enemy.new()
	enemy.role = role
	_sources.append(enemy)
	return enemy


func _number(value: Variant) -> float:
	return float(value) if value is float or value is int else NAN


## A module of `id` falls in the room.
func _drop(id: StringName) -> void:
	var pickup := PickupStub.new()
	pickup.module_id = id
	add_node(pickup)
	Events.module_dropped.emit(pickup)


## Presses an input action as the player does. Pressed right after a physics
## tick, it is seen on the next one; pressed from wherever the runner resumed the
## test, it may fall between ticks and never be seen as "just pressed".
func _press(action: StringName) -> void:
	await physics_frames(1)
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(1)


func test_header() -> bool:
	_legacy_set()
	_stage(1.0, 1.0)
	Tuning.set_value(&"drum/cooldown", 8.0)
	RunLog.player_label = "Игрок 3"
	_begin(424242)
	_director.enter(1, 1, &"fight")
	var data := _read()
	var header: Dictionary = data.get("header", {})
	check_near(_number(header.get("format_version")), 2.0, "the version of the format is in the header")
	check_near(_number(header.get("seed")), 424242.0, "the seed")
	check_eq(header.get("player_label"), "Игрок 3", "the label of the player")
	check_eq(header.get("drum_mode"), "revolver", "the drum mode")
	check_eq(header.get("peek"), true, "peeking")
	check_eq(header.get("drum_enabled"), true, "the drum is on")
	var started: String = header.get("started_at", "")
	check(started.length() == 19 and started[10] == "T", "the start time is written as date and time: %s" % started)
	var cooldown := {}
	for entry: Dictionary in header.get("tuning_changed", []):
		if entry.get("key") == "drum/cooldown":
			cooldown = entry
	check(not cooldown.is_empty(), "the changed knob is in the header")
	check_near(_number(cooldown.get("value")), 8.0, "with its value")
	check_near(_number(cooldown.get("default")), 10.0, "and its default (Q-15: the presets put 6 on it)")
	for entry: Dictionary in header.get("tuning_changed", []):
		check(entry.get("key") != "drum/start_modules", "a knob at its default is not listed")
	check(_log.file_path().get_file().contains("424242"), "the file name carries the seed: %s" % _log.file_path().get_file())
	check(_log.file_path().begins_with(_folder), "the file is in the folder it was given")
	# The host types the label of the next player while this run still goes on
	# (then presses a session button): this run keeps its own label.
	RunLog.player_label = "Игрок 4"
	_director.enter(1, 2, &"fight")
	_log.end_for_session()
	header = _read().get("header", {})
	check_eq(header.get("player_label"), "Игрок 3", "the label is fixed when the run starts")
	_finish()
	return true


## Rules §8н.15б (task 19): the player's accessibility settings and the device
## last touched are in the header (their modifiers are not in tuning_changed).
func test_the_header_has_the_players_settings() -> bool:
	_legacy_set()
	_stage()
	Settings.set_shake(40)
	Settings.set_glitches(Settings.GLITCH_OFF)
	Settings.set_flicker(false)
	Settings.set_hit_stop(false)
	Settings.last_device = &"gamepad"
	_begin()
	_director.enter(1, 1, &"fight")
	var header: Dictionary = _read().get("header", {})
	var settings: Dictionary = header.get("settings", {})
	check_near(_number(settings.get("shake")), 40.0, "§8н.15б the shake")
	check_eq(settings.get("glitches"), "off", "§8н.15б the glitches")
	check_eq(settings.get("flicker"), false, "§8н.15б the flicker")
	check_eq(settings.get("hit_stop"), false, "§8н.15б the hit-stop")
	check_eq(header.get("input_device"), "gamepad", "§8н.15б the device")
	for entry: Dictionary in header.get("tuning_changed", []):
		check(not String(entry.get("key", "")).begins_with("camera/shake"), "the settings' modifier is not a changed knob")
	Settings.last_device = &"keyboard"
	_finish()
	return true


func test_a_run_started_without_a_label_takes_the_first_one_typed() -> bool:
	_legacy_set()
	_stage()
	RunLog.player_label = ""
	_begin()
	_director.enter(1, 1, &"fight")
	check_eq((_read().get("header", {}) as Dictionary).get("player_label"), "", "no label at the start")
	RunLog.player_label = "P3-1203"
	_director.enter(1, 2, &"fight")
	check_eq((_read().get("header", {}) as Dictionary).get("player_label"), "P3-1203", "an empty label is filled")
	RunLog.player_label = "P4-1203"
	_director.enter(1, 3, &"fight")
	check_eq((_read().get("header", {}) as Dictionary).get("player_label"), "P3-1203", "and then it is fixed")
	_finish()
	return true


func test_header_of_other_sessions() -> bool:
	_legacy_set()
	_stage(0.0, 0.0)
	_begin()
	_director.enter(1, 1, &"fight")
	var header: Dictionary = _read().get("header", {})
	check_eq(header.get("drum_mode"), "roulette", "roulette")
	check_eq(header.get("peek"), false, "no peeking")
	_finish()
	_stage(0.0, 0.0)
	Tuning.set_value(&"drum/enabled", 0.0)
	_begin()
	_director.enter(1, 1, &"fight")
	header = _read().get("header", {})
	check_eq(header.get("drum_enabled"), false, "the session without the drum")
	_finish()
	return true


func test_kills_and_damage_by_source() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 2, &"fight")
	var enemy := Node3D.new()
	add_node(enemy)
	# Fists: two punches, the finisher kills.
	Events.enemy_hit.emit(enemy, _hit(10.0, HitInfo.KIND_MELEE))
	Events.enemy_hit.emit(enemy, _hit(10.0, HitInfo.KIND_MELEE))
	Events.enemy_hit.emit(enemy, _hit(15.0, HitInfo.KIND_MELEE, &"finisher"))
	Events.enemy_died.emit(enemy, _hit(15.0, HitInfo.KIND_MELEE, &"finisher"))
	# A punch that sent an enemy down the shaft.
	Events.enemy_hit.emit(enemy, _hit(999.0, HitInfo.KIND_MELEE, &"shaft"))
	Events.enemy_died.emit(enemy, _hit(999.0, HitInfo.KIND_MELEE, &"shaft"))
	# The grab and the throw: the thrown one takes 25 and hits another for 25; one falls.
	Events.grab_started.emit(enemy)
	Events.grab_started.emit(enemy)
	# Two strikes out of a dash (D-038): one hit three, one missed.
	Events.player_dash_struck.emit(3)
	Events.player_dash_struck.emit(0)
	Events.enemy_thrown.emit(enemy)
	Events.throw_hit.emit(enemy, enemy)
	Events.enemy_hit.emit(enemy, _hit(25.0, HitInfo.KIND_THROW))
	Events.enemy_hit.emit(enemy, _hit(25.0, HitInfo.KIND_THROW))
	Events.enemy_died.emit(enemy, _hit(25.0, HitInfo.KIND_THROW))
	Events.enemy_died.emit(enemy, _hit(999.0, HitInfo.KIND_THROW, &"shaft"))
	# The drum: a wave, four ticks of fire, a kill, a fall.
	Events.enemy_hit.emit(enemy, _hit(20.9, HitInfo.KIND_DRUM, &"wave"))
	for i in 4:
		Events.enemy_hit.emit(enemy, _hit(3.0, HitInfo.KIND_DRUM, &"arson"))
	Events.enemy_died.emit(enemy, _hit(3.0, HitInfo.KIND_DRUM, &"arson"))
	Events.enemy_died.emit(enemy, _hit(999.0, HitInfo.KIND_DRUM, &"shaft"))
	Events.enemy_died.emit(enemy, _hit(999.0, HitInfo.KIND_DRUM, &"shaft"))
	# What the player took.
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT))
	Events.player_hit.emit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	_log.advance(12.5)
	_director.enter(1, 3, &"fight")
	var rooms: Array = _read().get("rooms", [])
	check_eq(rooms.size(), 2, "the finished room and the one that began")
	var room: Dictionary = rooms[0]
	check_near(_number(room.get("level")), 1.0, "level 1")
	check_near(_number(room.get("room")), 2.0, "room 2")
	check_eq(room.get("kind"), "fight", "a fight")
	check_eq(room.get("finished"), true, "finished")
	check_near(_number(room.get("duration_sec")), 12.5, "it took 12.5 s")
	var kills: Dictionary = room.get("kills", {})
	check_near(_number(kills.get("punch")), 2.0, "kills by punch: the finisher and the one in the shaft")
	check_near(_number(kills.get("throw")), 2.0, "kills by throw")
	check_near(_number(kills.get("drum")), 3.0, "kills by the drum")
	var shaft: Dictionary = room.get("shaft_kills", {})
	check_near(_number(shaft.get("punch")), 1.0, "of them in the shaft, by punch")
	check_near(_number(shaft.get("throw")), 1.0, "by throw")
	check_near(_number(shaft.get("drum")), 2.0, "by the drum")
	var dealt: Dictionary = room.get("damage_dealt", {})
	check_near(_number(dealt.get("punch")), 35.0, "damage by punch: 10 + 10 + 15, the fall is not damage")
	check_near(_number(dealt.get("throw")), 50.0, "damage by throw: 25 + 25")
	check_near(_number(dealt.get("drum")), 32.9, "damage by the drum: 20.9 and four ticks of 3")
	check_near(_number(room.get("grabs")), 2.0, "grabs")
	check_near(_number(room.get("throws")), 1.0, "throws")
	check_near(_number(room.get("throw_hits")), 1.0, "hits with a thrown enemy")
	check_near(_number(room.get("dash_strikes")), 2.0, "strikes out of a dash, apart from the punches")
	check_near(_number(room.get("dash_strike_hits")), 3.0, "and the enemies they hit")
	check_near(_number(room.get("damage_taken")), 33.0, "damage taken: 8 + 25")
	for key in ["kills_by_method", "actions", "switches", "punch_only_longest_sec", "grab_fates", "hits_together", "healers", "brutes", "shooters", "flow"]:
		check(room.has(key), "the room has the playtest number `%s` (D-039)" % key)
	var by_method: Dictionary = room.get("kills_by_method", {})
	# A fall down the shaft is its own method, whoever pushed: the punch, the throw, the drum's two.
	check_eq([by_method.get("punch"), by_method.get("shaft"), by_method.get("throw"), by_method.get("drum")], [1.0, 4.0, 1.0, 1.0], "kills by method (JSON numbers)")
	check_near(_number(room.get("hits_taken")), 2.0, "in two hits")
	var next: Dictionary = rooms[1]
	check_eq(next.get("finished"), false, "the new room is not finished")
	check_near(_number(next.get("room")), 3.0, "room 3")
	check_near(_number((next.get("kills", {}) as Dictionary).get("punch")), 0.0, "and starts from zero")
	check_near(_number(next.get("dash_strikes")), 0.0, "its strikes out of a dash too")
	_finish()
	return true


func test_who_hit_the_hero() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 2, &"fight")
	var creep := _enemy(&"creep")
	var brute := _enemy(&"brute")
	var shooter := _enemy(&"shooter")
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, creep))
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, creep))
	Events.player_hit.emit(HitInfo.make(25.0, HitInfo.KIND_AREA, brute))
	Events.player_hit.emit(HitInfo.make(20.0, HitInfo.KIND_AREA, brute, Vector3.FORWARD, 14.0, Brute.PISTON_TAG))
	Events.player_hit.emit(HitInfo.make(20.0, HitInfo.KIND_AREA, brute, Vector3.FORWARD, 10.0, Brute.CHARGE_TAG))
	# The room's hazards and the fall (task 3), whoever set them off.
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, EnvTarget.TAGS[EnvTarget.KIND_PIPE]))
	Events.player_hit.emit(HitInfo.make(40.0, HitInfo.KIND_AREA, creep, Vector3.ZERO, 10.0, EnvTarget.TAGS[EnvTarget.KIND_BARREL]))
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, EnvTarget.TAGS[EnvTarget.KIND_PANEL]))
	Events.player_hit.emit(HitInfo.make(25.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, Player.FALL_TAG))
	# A rivet: whether or not its shooter is still alive (D-039).
	Events.player_hit.emit(HitInfo.make(5.0, HitInfo.KIND_CONTACT, shooter, Vector3.ZERO, 0.0, Rivet.TAG))
	Events.player_hit.emit(HitInfo.make(5.0, HitInfo.KIND_CONTACT, null, Vector3.ZERO, 0.0, Rivet.TAG))
	# Nobody to blame; an attack the log has no name for; the shock of a glitch is apart.
	Events.player_hit.emit(HitInfo.make(5.0, HitInfo.KIND_AREA))
	Events.player_hit.emit(HitInfo.make(4.0, HitInfo.KIND_MELEE, creep, Vector3.ZERO, 0.0, &"spin"))
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_GLITCH, null, Vector3.ZERO, 0.0, &"shock"))
	_director.enter(1, 3, &"fight")
	var rooms: Array = _read().get("rooms", [])
	check_eq(rooms.size(), 2, "the finished room and the new one")
	var room: Dictionary = rooms[0]
	check_eq([room.get("template"), room.get("layout")], ["open", "open"], "task 3: the room's template and layout")
	var damage: Dictionary = room.get("damage_taken_by", {})
	var hits: Dictionary = room.get("hits_taken_by", {})
	var expected := {
		"creep_lunge": [16.0, 2.0], "brute_circle": [25.0, 1.0], "brute_piston": [20.0, 1.0], "brute_charge": [20.0, 1.0],
		"shooter_rivet": [10.0, 2.0], "shooter_bottle": [0.0, 0.0], "shooter_fire": [0.0, 0.0],
		"pipe_jet": [10.0, 1.0], "barrel_blast": [40.0, 1.0], "panel_shock": [10.0, 1.0], "press_blow": [0.0, 0.0], "fall": [25.0, 1.0],
		"shock_lunge": [0.0, 0.0], "fused_arm": [0.0, 0.0], "house_core_beam": [0.0, 0.0], "brigade_chain": [0.0, 0.0], "brigade_billet": [0.0, 0.0],
		"other": [5.0, 1.0], "creep_spin": [4.0, 1.0],
	}
	for attack: String in expected:
		check_near(_number(damage.get(attack)), expected[attack][0], "damage by %s" % attack)
		check_near(_number(hits.get(attack)), expected[attack][1], "hits by %s" % attack)
	check_eq(damage.size(), expected.size(), "nothing else: the shock of a glitch is self_damage: %s" % damage)
	var total := 0.0
	for attack: String in damage:
		total += _number(damage[attack])
	check_near(total, _number(room.get("damage_taken")), "the parts add up to damage_taken")
	var next: Dictionary = rooms[1]
	var next_damage: Dictionary = next.get("damage_taken_by", {})
	for attack in RunLog.ATTACKS:
		check_near(_number(next_damage.get(attack)), 0.0, "a new room starts from zero: %s" % attack)
		check_near(_number((next.get("hits_taken_by", {}) as Dictionary).get(attack)), 0.0, "and its hits")
	_finish()
	return true


func test_psychosis_average_and_peak() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	# 9 for 4 s, then 21 for 6 s: the average over time is 16.2.
	_log.advance(4.0)
	_controller.add_psychosis(12.0)
	_log.advance(6.0)
	_controller.relieve_rest()
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	check_near(_number(room.get("psychosis_avg")), 16.2, "the average over time")
	check_near(_number(room.get("psychosis_peak")), 21.0, "the peak")
	_log.advance(3.0)
	_director.enter(1, 3, &"fight")
	room = (_read().get("rooms", []) as Array)[1]
	check_near(_number(room.get("psychosis_avg")), 9.0, "the next room starts its own average")
	check_near(_number(room.get("psychosis_peak")), 9.0, "and its own peak")
	_finish()
	return true


func test_drum_counters_and_what_was_under_the_hammer() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	# Chamber 1: the wave fires. Chamber 2 is empty: a misfire.
	_controller.fire()
	_controller.advance(10.1)
	_controller.fire()
	_controller.advance(10.1)
	# Chamber 3 (the chain) is skipped with a dry click.
	_controller.dry_click()
	_controller.advance(10.1)
	# A spin from chamber 4 (empty).
	_controller.spin()
	_controller.advance(3.1)
	# By now a glitch is loaded: skip it once, then fire it.
	_controller.drum.hammer = BLACK
	_controller.dry_click()
	_controller.advance(10.1)
	_controller.drum.hammer = BLACK
	_controller.fire()
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	check_eq((room.get("shots", []) as Array).size(), 3, "three shots: a module, a misfire, a glitch")
	check_near(_number(room.get("misfires")), 1.0, "one misfire")
	check_near(_number(room.get("glitches")), 1.0, "one glitch")
	var tiers: Dictionary = room.get("glitches_by_tier", {})
	check_near(_number(tiers.get("low")), 1.0, "of the low tier: psychosis 9 is below 40")
	check_near(_number(tiers.get("mid")) + _number(tiers.get("high")), 0.0, "none of the others")
	check_near(_number(room.get("clicks")), 2.0, "two dry clicks")
	check_near(_number(room.get("spins")), 1.0, "one spin")
	var clicks: Array = room.get("clicks_under_hammer", [])
	check_eq(clicks.size(), 2, "what was under the hammer at each click")
	if clicks.size() == 2:
		var first: Dictionary = clicks[0]
		check_near(_number(first.get("chamber")), 3.0, "the first click skipped chamber 3")
		check_eq(first.get("content"), "module", "a module")
		check_eq(first.get("module"), "chain", "the chain")
		var second: Dictionary = clicks[1]
		check_near(_number(second.get("chamber")), 7.0, "the second skipped the black chamber")
		check_eq(second.get("content"), "glitch", "with a glitch in it")
	var spins: Array = room.get("spins_under_hammer", [])
	check_eq(spins.size(), 1, "what was under the hammer at the spin")
	if spins.size() == 1:
		var spin: Dictionary = spins[0]
		check_near(_number(spin.get("chamber")), 4.0, "the spin left chamber 4")
		check_eq(spin.get("content"), "empty", "which was empty")
	_finish()
	return true


func test_fire_delays_count_only_time_with_enemies() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	# Ready, but nobody to shoot at: the wait does not count.
	_log.advance(5.0)
	_controller.combat_active = true
	_log.advance(2.5)
	_controller.fire()
	# The cooldown: not ready. The log's tick comes first, as the drum was not ready during it.
	_log.advance(10.0)
	_controller.advance(10.0)
	_log.advance(1.0)
	# The enemies are gone for a while.
	_controller.combat_active = false
	_log.advance(7.0)
	_controller.combat_active = true
	_log.advance(0.75)
	_controller.fire()
	_director.enter(1, 2, &"fight")
	var delays: Array = ((_read().get("rooms", []) as Array)[0] as Dictionary).get("fire_delays_sec", [])
	check_eq(delays.size(), 2, "one delay per shot")
	if delays.size() == 2:
		check_near(_number(delays[0]), 2.5, "2.5 s with the drum ready and enemies around")
		check_near(_number(delays[1]), 1.75, "1 s + 0.75 s: the time without enemies is left out")
	_finish()
	return true


func test_q_and_r_presses_with_and_without_enemies() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	# No enemies: Q and R do nothing, the presses are still counted.
	await _press(&"drum_click")
	await _press(&"drum_spin")
	await _press(&"drum_spin")
	_controller.combat_active = true
	await _press(&"drum_click")
	# During the cooldown: refused, counted as presses in a fight.
	await _press(&"drum_click")
	await _press(&"drum_spin")
	await _press(&"drum_fire")
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	var q: Dictionary = room.get("q_presses", {})
	var r: Dictionary = room.get("r_presses", {})
	check_near(_number(q.get("without_enemies")), 1.0, "Q without enemies")
	check_near(_number(q.get("with_enemies")), 2.0, "Q with enemies, obeyed or not")
	check_near(_number(r.get("without_enemies")), 2.0, "R without enemies")
	check_near(_number(r.get("with_enemies")), 1.0, "R with enemies")
	check_near(_number(room.get("clicks")), 1.0, "only one click was a real one")
	check_near(_number(room.get("spins")), 0.0, "and no spin")
	check_eq((room.get("shots", []) as Array).size(), 0, "F during the cooldown is no shot")
	var presses: Dictionary = room.get("presses", {})
	check_near(_number(presses.get("drum_click")), 3.0, "every Q is a press")
	check_near(_number(presses.get("drum_spin")), 3.0, "every R")
	check_near(_number(presses.get("drum_fire")), 1.0, "and the F on cooldown")
	_finish()
	return true


func test_run_events() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 3, &"fight")
	_controller.combat_active = true
	_log.advance(20.0)
	# The order of the real director: the drop, the install screen, the answer.
	# An elite drops the rage; the player installs it into chamber 2.
	_drop(&"rage")
	_director.install_offered.emit(&"rage")
	Events.module_resolved.emit(&"rage", &"install", 1)
	# The install of the level is spent: the next one picked up is scrap at once.
	_drop(&"arson")
	Events.module_resolved.emit(&"arson", &"limit", -1)
	# A third one is never picked up.
	_drop(&"uppercut")
	# A knob is turned in the middle of the room: three steps of the spin box.
	Tuning.set_value(&"drum/cooldown", 9.0)
	Tuning.set_value(&"drum/cooldown", 8.0)
	Tuning.set_value(&"drum/cooldown", 6.0)
	# The door to the rest, at 62 health and psychosis 9 + 30; what lies in the
	# room is gone with it (the director announces the door first).
	var wound := HitInfo.make(38.0, HitInfo.KIND_AREA)
	# Past the psychosis defence, so the number is exact.
	wound.true_damage = true
	_player.health.apply_hit(wound)
	_controller.add_psychosis(30.0)
	Events.door_taken.emit(&"rest")
	Events.module_resolved.emit(&"uppercut", &"leave", -1)
	_director.enter(1, 4, &"rest", true)
	_log.advance(4.0)
	# A plain door is no choice.
	Events.door_taken.emit(&"next")
	_director.enter(1, 5, &"fight")
	# A new level counts its modules anew. ОСТАВИТЬ once, then to scrap.
	_director.enter(2, 1, &"fight")
	_drop(&"rewind")
	_director.install_offered.emit(&"rewind")
	_director.install_offered.emit(&"rewind")
	Events.module_resolved.emit(&"rewind", &"scrap", -1)
	# The file is written at the door of every room: what happened since is asked for.
	_log.flush()
	var data := _read()
	var events: Array = data.get("events", [])
	var types: Array[String] = []
	for event: Dictionary in events:
		types.append(event.get("type", ""))
	var expected: Array[String] = [
		"module_dropped", "module", "module_dropped", "module", "module_dropped", "tuning", "door", "module",
		"module_dropped", "module",
	]
	check_eq(types, expected, "the events of the run, in order")
	if types != expected:
		_finish()
		return true
	var dropped: Dictionary = events[0]
	check_eq(dropped.get("module"), "rage", "the rage fell")
	check_near(_number(dropped.get("number_on_level")), 1.0, "the first module of the level")
	check_near(_number(dropped.get("level")), 1.0, "on level 1")
	check_near(_number(dropped.get("room")), 3.0, "in room 3")
	check_near(_number(dropped.get("time_sec")), 20.0, "20 s into the run")
	var installed: Dictionary = events[1]
	check_eq(installed.get("action"), "install", "it was installed")
	check_near(_number(installed.get("chamber")), 2.0, "into chamber 2")
	check_near(_number(installed.get("number_on_level")), 1.0, "the first module of the level")
	check_near(_number(installed.get("offers")), 1.0, "after one look at the install screen")
	var limit: Dictionary = events[3]
	check_eq(limit.get("module"), "arson", "the arson")
	check_eq(limit.get("action"), "limit", "hit the limit of the level")
	check_near(_number(limit.get("chamber")), 0.0, "in no chamber")
	check_near(_number(limit.get("number_on_level")), 2.0, "the second module of the level")
	check_near(_number(limit.get("offers")), 0.0, "no install screen for it")
	var knob: Dictionary = events[5]
	check_eq(knob.get("key"), "drum/cooldown", "the knob that was turned")
	check_near(_number(knob.get("value")), 6.0, "its last value: one event for the three steps")
	check_near(_number(knob.get("room")), 3.0, "in room 3")
	var door: Dictionary = events[6]
	check_eq(door.get("choice"), "rest", "the door to the rest was chosen")
	check_near(_number(door.get("hp")), 62.0, "at 62 health")
	check_near(_number(door.get("psychosis")), 39.0, "and psychosis 39")
	var left: Dictionary = events[7]
	check_eq(left.get("module"), "uppercut", "the uppercut")
	check_eq(left.get("action"), "leave", "was left in the room")
	check_near(_number(left.get("number_on_level")), 3.0, "the third module of the level")
	var scrapped: Dictionary = events[9]
	check_eq(scrapped.get("action"), "scrap", "the rewind went to scrap")
	check_near(_number(scrapped.get("number_on_level")), 1.0, "the first module of level 2")
	check_near(_number(scrapped.get("level")), 2.0, "on level 2")
	check_near(_number(scrapped.get("offers")), 2.0, "after ОСТАВИТЬ once: two looks")
	var rooms: Array = data.get("rooms", [])
	check_eq(rooms.size(), 4, "four rooms so far")
	if rooms.size() == 4:
		var rest: Dictionary = rooms[1]
		check_eq(rest.get("kind"), "rest", "the fourth room was a rest")
		check_eq(rest.get("choice"), true, "behind the two doors")
		check_near(_number(rest.get("duration_sec")), 4.0, "of 4 s")
	_finish()
	return true


func test_death_ends_the_log() -> bool:
	_legacy_set()
	_stage()
	_begin(31337)
	_director.enter(1, 1, &"fight")
	_log.advance(30.0)
	_director.enter(1, 2, &"fight")
	_log.advance(12.0)
	var brute := _enemy(&"brute")
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, _enemy(&"creep")))
	Events.player_hit.emit(HitInfo.make(20.0, HitInfo.KIND_AREA, brute, Vector3.FORWARD, 14.0, Brute.PISTON_TAG))
	_director.kills = 9
	_director.scrap = 1
	_director.fight_time = 40.5
	_director.end(false, "Громила")
	var data := _read()
	var result: Dictionary = data.get("result", {})
	check_eq(result.get("outcome"), "death", "the run ended in death")
	check_eq(result.get("killer"), "Громила", "by the brute")
	check_near(_number(result.get("level")), 1.0, "on level 1")
	check_near(_number(result.get("room")), 2.0, "in room 2")
	check_near(_number(result.get("kills")), 9.0, "kills")
	check_near(_number(result.get("scrap")), 1.0, "scrap")
	check_near(_number(result.get("run_time_sec")), 42.0, "42 s of the run")
	check_near(_number(result.get("fight_time_sec")), 40.5, "40.5 s of fighting")
	var events: Array = data.get("events", [])
	check_eq(events.size(), 1, "one event")
	if events.size() == 1:
		var death: Dictionary = events[0]
		check_eq(death.get("type"), "death", "the death")
		check_eq(death.get("killer"), "Громила", "and who did it")
		check_eq(death.get("attack"), "brute_piston", "with what: the last hit the hero took")
		check(death.has("enemies_within_3m") and death.has("hp_lost_3s"), "the death says how crowded it was and how fast (D-039 metrics)")
		check_near(_number(death.get("enemies_within_3m")), 0.0, "how many enemies stood within 3 m")
		check_near(_number(death.get("hp_lost_3s")), 28.0, "and the health lost in the last 3 s: 8 + 20")
		check_near(_number(death.get("room")), 2.0, "in room 2")
	check(result.get("first_use_sec") is Dictionary, "the result says when each verb was first used")
	check_eq(result.get("restarted"), false, "no restart yet")
	var rooms: Array = data.get("rooms", [])
	check_eq(rooms.size(), 2, "both rooms are in the file")
	if rooms.size() == 2:
		check_eq((rooms[1] as Dictionary).get("finished"), true, "the last one is closed")
		check_near(_number((rooms[1] as Dictionary).get("duration_sec")), 12.0, "after 12 s")
	# Nothing is added to a finished run.
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT))
	_wall += 4.5
	_director.restart_requested.emit(0)
	var after: Dictionary = _read().get("result", {})
	check_eq(after.get("outcome"), "death", "a restart from the end screen does not rewrite the ending")
	check_eq(after.get("restarted"), true, "but says the player went again")
	check_near(_number(after.get("restart_after_sec")), 4.5, "4.5 s after the death")
	_wall += 3.0
	_director.restart_requested.emit(0)
	check_near(_number((_read().get("result", {}) as Dictionary).get("restart_after_sec")), 4.5, "a second press changes nothing")
	_finish()
	return true


func test_victory_restart_and_a_scene_that_goes_away() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(2, 6, &"fight")
	_director.end(true, "")
	var result: Dictionary = _read().get("result", {})
	check_eq(result.get("outcome"), "victory", "a won run")
	check(not result.has("killer"), "with no killer")
	check_eq((_read().get("events", []) as Array).size(), 0, "and no death event")
	_finish()

	_stage()
	_begin()
	_director.enter(1, 2, &"fight")
	_log.advance(5.0)
	_director.restart_requested.emit(0)
	result = _read().get("result", {})
	check_eq(result.get("outcome"), "restart", "a restart in the middle of a run")
	check_near(_number(result.get("room")), 2.0, "from room 2")
	check_eq((_read().get("rooms", []) as Array).size(), 1, "with the room that was going on")
	_finish()

	_stage()
	_begin()
	_director.enter(1, 4, &"rest", true)
	var path := _log.file_path()
	_log.advance(3.0)
	check_eq((_read().get("result", {}) as Dictionary).get("outcome"), "running", "while the run goes on the file says so")
	_log.free()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(parsed is Dictionary, "the file is whole after the scene went away")
	if parsed is Dictionary:
		var gone: Dictionary = (parsed as Dictionary).get("result", {})
		check_eq(gone.get("outcome"), "quit", "a run nobody ended is closed as the game was quit")
		check_near(_number(gone.get("run_time_sec")), 3.0, "with its time")
	_finish()
	return true


func test_window_close_ends_the_log() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_log.advance(2.0)
	_log.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check_eq((_read().get("result", {}) as Dictionary).get("outcome"), "quit", "closing the window ends the run as quit")
	_finish()
	return true


func test_file_is_rewritten_after_every_room() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	check_eq((_read().get("rooms", []) as Array).size(), 1, "the file is there from the first room")
	var path := _log.file_path()
	for room in range(2, 5):
		_log.advance(10.0)
		_director.enter(1, room, &"fight")
		check_eq((_read().get("rooms", []) as Array).size(), room, "%d rooms after entering room %d" % [room, room])
		check_eq(_log.file_path(), path, "the same file all along")
	check_eq(DirAccess.get_files_at(_folder).size(), 1, "one file per run")
	_finish()
	return true


func test_two_runs_never_share_a_file() -> bool:
	_legacy_set()
	_stage()
	_begin(555)
	_director.enter(1, 1, &"fight")
	var first := _log.file_path()
	var folder := _folder
	# The same seed again within the same second, as R on the end screen does.
	var again := RunLog.new()
	again.directory = folder
	add_node(again)
	again.setup(_director, _controller, _player)
	check(again.file_path() != first, "a second run gets its own file: %s" % again.file_path().get_file())
	check(again.file_path().get_file().contains("555"), "with the same seed in its name")
	check_eq(DirAccess.get_files_at(folder).size(), 2, "two files")
	again.free()
	_finish()
	return true


func test_log_set_up_after_the_run_began() -> bool:
	_legacy_set()
	_stage()
	_old_levels()
	_director.begin(888)
	_director.enter(1, 1, &"fight")
	var rng := RandomNumberGenerator.new()
	rng.seed = 888
	_controller.setup(rng)
	_log.setup(_director, _controller, _player)
	var data := _read()
	check_near(_number((data.get("header", {}) as Dictionary).get("seed")), 888.0, "the run in progress is picked up")
	check_eq((data.get("rooms", []) as Array).size(), 1, "with its room")
	_finish()
	return true


func test_headless_without_a_folder_writes_nothing() -> bool:
	_legacy_set()
	_stage(1.0, 0.0, false)
	_begin()
	_director.enter(1, 1, &"fight")
	_log.advance(5.0)
	_director.end(false, "Крип")
	check_eq(_log.file_path(), "", "no file in a headless run")
	var data := _log.snapshot()
	check_eq((data.get("result", {}) as Dictionary).get("outcome"), "death", "the log itself is kept all the same")
	check_eq((data.get("rooms", []) as Array).size(), 1, "with its room")
	check(RunLog.default_dir().replace("\\", "/").ends_with(".logs/runs"), "from the sources the default folder is .logs/runs: %s" % RunLog.default_dir())
	_finish()
	return true


func test_numbers_are_plain_json_numbers() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	_log.advance(1.0 / 3.0)
	_controller.fire()
	Events.enemy_hit.emit(_player, _hit(20.9, HitInfo.KIND_DRUM, &"wave"))
	_director.enter(1, 2, &"fight")
	var text := FileAccess.get_file_as_string(_log.file_path())
	check(not text.contains("&\""), "no engine notation of names in the file")
	check(not text.contains(": inf") and not text.contains(": -inf") and not text.contains(": nan"), "no inf or nan")
	check(text.contains("\"duration_sec\": 0.33"), "seconds are rounded to hundredths")
	check(text.contains("\"fire_delays_sec\""), "keys are snake_case words")
	for line in text.split("\n"):
		var key_end := line.find("\":")
		if key_end > 0:
			var key := line.substr(line.find("\"") + 1, key_end - line.find("\"") - 1)
			check(key == key.to_lower() and not key.contains(" "), "key `%s` is lower snake_case" % key)
	_finish()
	return true


func test_glitches_are_filed_by_tier() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	# Rules, section 6: below 40, 40-69, 70 and above. 9 + 35 = 44 is the middle.
	_controller.add_psychosis(35.0)
	_controller.advance(60.0)
	_controller.drum.hammer = BLACK
	_controller.fire()
	# The glitch adds 12: 56. Then 14 more: 70, the high tier.
	_controller.add_psychosis(14.0)
	_controller.advance(60.0)
	_controller.drum.hammer = BLACK
	_controller.fire()
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	check_near(_number(room.get("glitches")), 2.0, "two glitches")
	var tiers: Dictionary = room.get("glitches_by_tier", {})
	check_near(_number(tiers.get("low")), 0.0, "none below 40")
	check_near(_number(tiers.get("mid")), 1.0, "one at 44")
	check_near(_number(tiers.get("high")), 1.0, "one at 70")
	_finish()
	return true


func test_keys_the_drum_does_not_read_are_counted() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	# The room is cleared: the director stops the drum keys. They do nothing,
	# make no sound, and the log still counts Q and R.
	var denied: Array[int] = [0]
	var on_denied := func() -> void: denied[0] += 1
	Events.drum_denied.connect(on_denied)
	_controller.combat_active = false
	_controller.input_enabled = false
	await _press(&"drum_spin")
	await _press(&"drum_click")
	await _press(&"drum_click")
	await _press(&"drum_fire")
	# The fight again: a real spin with the keys read.
	_controller.input_enabled = true
	_controller.combat_active = true
	await _press(&"drum_spin")
	Events.drum_denied.disconnect(on_denied)
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	var q: Dictionary = room.get("q_presses", {})
	var r: Dictionary = room.get("r_presses", {})
	check_near(_number(q.get("without_enemies")), 2.0, "Q twice in the cleared room")
	check_near(_number(r.get("without_enemies")), 1.0, "R once in the cleared room")
	check_near(_number(r.get("with_enemies")), 1.0, "R once in the fight")
	check_near(_number(room.get("clicks")), 0.0, "no click happened")
	check_near(_number(room.get("spins")), 1.0, "only the spin in the fight")
	check_eq((room.get("shots", []) as Array).size(), 0, "F in the cleared room is no shot")
	check_eq((room.get("fire_delays_sec", []) as Array).size(), 0, "and no delay")
	check_eq(denied[0], 0, "the keys that are not read make no sound")
	_finish()
	return true


func test_a_value_loaded_for_a_later_key_joins_the_header() -> bool:
	_legacy_set()
	# A value from tuning.cfg whose key nobody has read yet (an enemy's, before
	# the first enemy appears) was the setting from the start of the run.
	var key := StringName("logtest/late_%d" % Time.get_ticks_usec())
	Tuning.set_value(key, 7.0)
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	var keys: Array[String] = []
	for entry: Dictionary in (_read().get("header", {}) as Dictionary).get("tuning_changed", []):
		keys.append(entry.get("key", ""))
	check(not keys.has(String(key)), "not listed while its key is unknown")
	Tuning.f(key, 3.0)
	_log.flush()
	var found := {}
	for entry: Dictionary in (_read().get("header", {}) as Dictionary).get("tuning_changed", []):
		if entry.get("key") == String(key):
			found = entry
	check(not found.is_empty(), "listed once its key is read")
	check_near(_number(found.get("value")), 7.0, "with the loaded value")
	check_near(_number(found.get("default")), 3.0, "and the reader's default")
	var events: Array = _read().get("events", [])
	check_eq(events.size(), 0, "it is a setting, not a change in the middle of the run")
	Tuning.set_value(key, 3.0)
	_finish()
	return true


func test_a_folder_given_after_the_start_gets_the_whole_run() -> bool:
	_legacy_set()
	_stage(1.0, 0.0, false)
	_begin(4321)
	_director.enter(1, 1, &"fight")
	_log.advance(5.0)
	_director.enter(1, 2, &"fight")
	check_eq(_log.file_path(), "", "no folder, no file")
	_folder = OS.get_temp_dir().path_join("vysotka_run_log_%d" % Time.get_ticks_usec())
	_log.directory = _folder
	check(_log.file_path().begins_with(_folder), "the file is started in the folder")
	var data := _read()
	check_near(_number((data.get("header", {}) as Dictionary).get("seed")), 4321.0, "with the header of the run")
	check_eq((data.get("rooms", []) as Array).size(), 2, "and both rooms")
	_finish()
	return true


func test_every_press_is_counted() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	# F without enemies does nothing; with them it fires; again, on cooldown, nothing.
	await _press(&"drum_fire")
	_controller.combat_active = true
	await _press(&"drum_fire")
	await _press(&"drum_fire")
	await _press(&"punch")
	await physics_frames(40)
	await _press(&"punch")
	await physics_frames(40)
	await _press(&"grab")
	await physics_frames(40)
	await _press(&"dash")
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	var presses: Dictionary = room.get("presses", {})
	check_near(_number(presses.get("drum_fire")), 3.0, "every F: without enemies, the shot, on cooldown")
	check_near(_number(presses.get("punch")), 2.0, "two punches")
	check_near(_number(presses.get("grab")), 1.0, "one grab")
	check_near(_number(presses.get("dash")), 1.0, "one dash")
	check_near(_number(presses.get("drum_click")) + _number(presses.get("drum_spin")), 0.0, "no Q, no R")
	check_eq((room.get("shots", []) as Array).size(), 1, "of the three F one was a shot")
	check_near(_number(room.get("grab_misses")), 1.0, "the grab took nobody: a miss")
	_finish()
	return true


func test_presses_count_without_a_drum_too() -> bool:
	_legacy_set()
	_stage()
	Tuning.set_value(&"drum/enabled", 0.0)
	_begin()
	_director.enter(1, 1, &"fight")
	await _press(&"drum_fire")
	await _press(&"drum_spin")
	_director.enter(1, 2, &"fight")
	var presses: Dictionary = ((_read().get("rooms", []) as Array)[0] as Dictionary).get("presses", {})
	check_near(_number(presses.get("drum_fire")), 1.0, "F of the session without a drum")
	check_near(_number(presses.get("drum_spin")), 1.0, "and R")
	_finish()
	return true


func test_grab_misses_and_refusals() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	var grab: Grab = _player.get_node(^"WeaponMount/Grab")
	await physics_frames(2)
	check(grab.try_grab(), "a grab with nobody in reach goes off")
	await physics_frames(2)
	# Past the miss cooldown: a brute refuses the next one.
	await physics_frames(40)
	check(grab.try_grab(), "the next grab goes off")
	Events.grab_refused.emit(_player)
	await physics_frames(2)
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	check_near(_number(room.get("grab_misses")), 1.0, "one miss")
	check_near(_number(room.get("grab_refused")), 1.0, "one refusal, which is no miss")
	check_near(_number(room.get("grabs")), 0.0, "nobody was taken")
	_finish()
	return true


func test_shots_record_what_each_did() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	_controller.drum.glitch_loaded = false
	_log.advance(2.0)
	_wall = 1003.5
	# 1. Chamber 1, the wave: two enemies hit, one killed, the other knocked down the shaft.
	_controller.fire()
	var first := Node3D.new()
	var second := Node3D.new()
	add_node(first)
	add_node(second)
	Events.enemy_hit.emit(first, _hit(31.35, HitInfo.KIND_DRUM, &"wave"))
	Events.enemy_hit.emit(second, _hit(31.35, HitInfo.KIND_DRUM, &"wave"))
	Events.enemy_died.emit(first, _hit(31.35, HitInfo.KIND_DRUM, &"wave"))
	Events.enemy_died.emit(second, _hit(999.0, HitInfo.KIND_DRUM, &"shaft"))
	_controller.advance(10.1)
	# 2. Chamber 2 is empty.
	_controller.fire()
	_controller.advance(10.1)
	# 3. Chamber 3, the chain, with nobody in reach.
	_controller.fire()
	_controller.advance(10.1)
	# 4. Chamber 4 holds a strong module under a tax of 100 %.
	_controller.install(3, &"rage")
	Tuning.set_value(&"drum/misfire_per_strong", 1.0)
	_controller.fire()
	_controller.advance(10.1)
	Tuning.set_value(&"drum/misfire_per_strong", 0.0)
	# 5. Chamber 5, the stim, at full health.
	_controller.fire()
	_controller.advance(10.1)
	# 6. The black chamber with no glitch; 7. with one.
	_controller.drum.hammer = BLACK
	_controller.drum.glitch_loaded = false
	_controller.fire()
	_controller.advance(10.1)
	_controller.drum.hammer = BLACK
	_controller.drum.glitch_loaded = true
	_controller.fire()
	_director.enter(1, 2, &"fight")
	var shots: Array = ((_read().get("rooms", []) as Array)[0] as Dictionary).get("shots", [])
	check_eq(shots.size(), 7, "seven shots")
	if shots.size() != 7:
		_finish()
		return true
	var wave: Dictionary = shots[0]
	check_near(_number(wave.get("t")), 2.0, "the wave at 2 s of game time")
	check_near(_number(wave.get("wall_time")), 3.5, "and 3.5 s of wall time")
	check_near(_number(wave.get("chamber")), 1.0, "from chamber 1")
	check_eq(wave.get("module"), "wave", "the wave")
	check_eq(wave.get("outcome"), "module", "went off")
	check_eq(wave.get("misfire_reason"), "", "no misfire")
	check_near(_number(wave.get("targets")), 2.0, "it touched two enemies")
	check_near(_number(wave.get("damage")), 62.7, "for 62.7")
	check_near(_number(wave.get("kills")), 2.0, "and killed both, the fall down the shaft included")
	check_eq(wave.get("wasted"), false, "not wasted")
	var empty: Dictionary = shots[1]
	check_eq(empty.get("outcome"), "misfire", "chamber 2 misfired")
	check_eq(empty.get("misfire_reason"), "empty", "because it was empty")
	check_eq(empty.get("module"), "", "with no module")
	var chain: Dictionary = shots[2]
	check_eq(chain.get("module"), "chain", "the chain")
	check_near(_number(chain.get("targets")), 0.0, "touched nobody")
	check_eq(chain.get("wasted"), true, "a module without a target is wasted")
	var taxed: Dictionary = shots[3]
	check_eq(taxed.get("outcome"), "misfire", "the rage misfired")
	check_eq(taxed.get("misfire_reason"), "tax", "by the tax of the strong ones")
	check_eq(taxed.get("module"), "rage", "the module is named")
	check_eq(taxed.get("wasted"), false, "a misfire is not a wasted module")
	var stim: Dictionary = shots[4]
	check_eq(stim.get("module"), "stim", "the stim")
	check_eq(stim.get("wasted"), true, "at full health it is wasted")
	var black: Dictionary = shots[5]
	check_near(_number(black.get("chamber")), 7.0, "the black chamber is 7")
	check_eq(black.get("misfire_reason"), "black_empty", "with no glitch in it")
	var glitch: Dictionary = shots[6]
	check_eq(glitch.get("outcome"), "glitch", "then a glitch")
	check_eq(glitch.get("misfire_reason"), "", "which is no misfire")
	_finish()
	return true


func test_arson_and_rage_count_over_their_time() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	Tuning.set_value(&"drum/misfire_per_strong", 0.0)
	_controller.install(1, &"arson")
	_controller.install(3, &"rage")
	var burnt := Node3D.new()
	var singed := Node3D.new()
	var punched := Node3D.new()
	var hit_once := Node3D.new()
	var fallen := Node3D.new()
	for node: Node3D in [burnt, singed, punched, hit_once, fallen]:
		add_node(node)
	# The arson: its ticks over three seconds are the shot's.
	_controller.drum.hammer = 1
	_controller.fire()
	for i in 4:
		_log.advance(0.25)
		Events.enemy_hit.emit(burnt, _hit(3.0, HitInfo.KIND_DRUM, &"arson"))
	Events.enemy_hit.emit(singed, _hit(3.0, HitInfo.KIND_DRUM, &"arson"))
	Events.enemy_died.emit(burnt, _hit(3.0, HitInfo.KIND_DRUM, &"arson"))
	_controller.advance(10.1)
	# The rage: the fists under it are the shot's.
	_controller.drum.hammer = 3
	_controller.fire()
	_effects.raging = true
	Events.enemy_hit.emit(punched, _hit(20.0, HitInfo.KIND_MELEE))
	Events.enemy_hit.emit(punched, _hit(30.0, HitInfo.KIND_MELEE, &"finisher"))
	Events.enemy_died.emit(punched, _hit(30.0, HitInfo.KIND_MELEE, &"finisher"))
	Events.enemy_hit.emit(hit_once, _hit(20.0, HitInfo.KIND_MELEE))
	Events.enemy_died.emit(fallen, _hit(999.0, HitInfo.KIND_MELEE, &"shaft"))
	_effects.raging = false
	# The rage is over: a punch kill is no longer its.
	Events.enemy_died.emit(hit_once, _hit(10.0, HitInfo.KIND_MELEE))
	_controller.advance(10.1)
	# A rage under which the fists hit nobody is wasted.
	_controller.drum.hammer = 3
	_controller.fire()
	_effects.raging = true
	_log.advance(5.0)
	_effects.raging = false
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	var shots: Array = room.get("shots", [])
	check_eq(shots.size(), 3, "three shots")
	if shots.size() == 3:
		var arson: Dictionary = shots[0]
		check_eq(arson.get("module"), "arson", "the arson")
		check_near(_number(arson.get("targets")), 2.0, "touched two enemies over its time")
		check_near(_number(arson.get("damage")), 15.0, "five ticks of 3")
		check_near(_number(arson.get("kills")), 1.0, "and killed one")
		var rage: Dictionary = shots[1]
		check_eq(rage.get("module"), "rage", "the rage")
		check_near(_number(rage.get("targets")), 2.0, "the fists under it touched two")
		check_near(_number(rage.get("damage")), 70.0, "for 20 + 30 + 20")
		check_near(_number(rage.get("kills")), 2.0, "two punch kills under it, the shaft included")
		check_eq(rage.get("wasted"), false, "not wasted")
		check_eq((shots[2] as Dictionary).get("wasted"), true, "a rage with no hit under it is wasted")
	check_near(_number(room.get("kills_under_rage")), 2.0, "two kills under the rage in the room")
	check_near(_number((room.get("kills", {}) as Dictionary).get("punch")), 3.0, "of three punch kills")
	_finish()
	return true


func test_the_shock_of_a_glitch_is_self_damage() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_GLITCH, null, Vector3.ZERO, 0.0, &"shock"))
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT))
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	check_near(_number(room.get("self_damage")), 10.0, "the shock is self damage")
	check_near(_number(room.get("damage_taken")), 8.0, "only the creep's blow is damage taken")
	check_near(_number(room.get("hits_taken")), 1.0, "in one hit")
	_finish()
	return true


func test_ready_time_with_no_shot_is_unused() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	# 2.5 s ready with enemies, then F: a delay, nothing unused.
	_log.advance(2.5)
	_controller.fire()
	_log.advance(10.0)
	_controller.advance(10.0)
	# 1 s ready, then R: no shot came of it.
	_log.advance(1.0)
	_controller.spin()
	_controller.advance(3.0)
	# Enemies gone for 4 s: that time is nobody's.
	_controller.combat_active = false
	_log.advance(4.0)
	_controller.combat_active = true
	# 0.5 s ready until the room ends.
	_log.advance(0.5)
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	var delays: Array = room.get("fire_delays_sec", [])
	check_eq(delays.size(), 1, "one shot")
	if delays.size() == 1:
		check_near(_number(delays[0]), 2.5, "after 2.5 s")
	check_near(_number(room.get("drum_ready_unused_sec")), 1.5, "1 s before the spin and the 0.5 s tail are unused")
	_finish()
	return true


func test_waves_and_why_they_came() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_wall = 1001.0
	_waves.last_start_reason = &"start"
	Events.wave_started.emit(0, 3)
	_log.advance(12.0)
	_wall = 1014.0
	_waves.last_start_reason = &"cleared"
	Events.wave_started.emit(1, 3)
	_log.advance(45.0)
	_waves.last_start_reason = &"timeout"
	Events.wave_started.emit(2, 3)
	_director.enter(1, 2, &"fight")
	var waves: Array = ((_read().get("rooms", []) as Array)[0] as Dictionary).get("waves", [])
	check_eq(waves.size(), 3, "three waves")
	if waves.size() == 3:
		check_near(_number((waves[0] as Dictionary).get("index")), 1.0, "numbered from 1")
		check_eq((waves[0] as Dictionary).get("reason"), "start", "the first came with the room")
		check_near(_number((waves[1] as Dictionary).get("t")), 12.0, "the second at 12 s")
		check_near(_number((waves[1] as Dictionary).get("wall_time")), 14.0, "14 s on the wall")
		check_eq((waves[1] as Dictionary).get("reason"), "cleared", "when the first was dead")
		check_eq((waves[2] as Dictionary).get("reason"), "timeout", "the third by the clock")
	_finish()
	return true


func test_a_wave_director_without_a_reason_leaves_it_empty() -> bool:
	_legacy_set()
	_stage()
	_old_levels()
	_director.begin(777)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	_controller.setup(rng)
	_log.setup(_director, _controller, _player)
	_director.enter(1, 1, &"fight")
	Events.wave_started.emit(0, 2)
	_director.enter(1, 2, &"fight")
	var waves: Array = ((_read().get("rooms", []) as Array)[0] as Dictionary).get("waves", [])
	check_eq(waves.size(), 1, "the wave is there")
	if waves.size() == 1:
		check_eq((waves[0] as Dictionary).get("reason"), "", "with no reason")
	_finish()
	return true


func test_module_decisions_have_screen_time_and_elites_ahead() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 2, &"fight")
	_director.elites = 2
	_drop(&"rage")
	# The screen opens at 10 s, ОСТАВИТЬ at 14; again at 20, installed at 21.5.
	_wall = 1010.0
	_director.offer(&"rage")
	_wall = 1014.0
	_director.close_screen()
	_wall = 1020.0
	_director.offer(&"rage")
	_wall = 1021.5
	_director.close_screen()
	Events.module_resolved.emit(&"rage", &"install", 1)
	# The limit: no screen and no decision.
	_drop(&"arson")
	Events.module_resolved.emit(&"arson", &"limit", -1)
	# Left on the floor when the player walked out; one elite ahead by then.
	_director.elites = 1
	_drop(&"uppercut")
	Events.door_taken.emit(&"next")
	Events.module_resolved.emit(&"uppercut", &"leave", -1)
	_log.flush()
	var modules: Array[Dictionary] = []
	for event: Dictionary in _read().get("events", []):
		if event.get("type") == "module":
			modules.append(event)
	check_eq(modules.size(), 3, "three module events")
	if modules.size() == 3:
		check_near(_number(modules[0].get("screen_sec")), 5.5, "the screen stood open 4 + 1.5 s for the rage")
		check_near(_number(modules[0].get("offers")), 2.0, "in two looks")
		check_near(_number(modules[0].get("elites_ahead")), 2.0, "two elites ahead when it was installed")
		check_near(_number(modules[1].get("screen_sec")), 0.0, "no screen for the limit")
		check(not modules[1].has("elites_ahead"), "and no decision to weigh")
		check_near(_number(modules[2].get("elites_ahead")), 1.0, "one elite ahead when the uppercut was left")
	_finish()
	return true


func test_choice_only_behind_a_chosen_door() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 3, &"fight")
	Events.door_taken.emit(&"rest")
	_director.enter(1, 4, &"rest", true)
	Events.door_taken.emit(&"next")
	_director.enter(1, 5, &"fight")
	# Without a drum there is one door: the fourth room is no choice.
	_director.enter(2, 3, &"fight")
	Events.door_taken.emit(&"next")
	_director.enter(2, 4, &"fight", true)
	_director.enter(2, 5, &"fight")
	var rooms: Array = _read().get("rooms", [])
	check_eq(rooms.size(), 6, "six rooms")
	if rooms.size() == 6:
		check_eq((rooms[1] as Dictionary).get("choice"), true, "the rest behind the chosen door")
		check_eq((rooms[2] as Dictionary).get("choice"), false, "the next room is none")
		check_eq((rooms[4] as Dictionary).get("choice"), false, "the fourth room behind the only door is none")
	_finish()
	return true


func test_wall_time_beside_game_time() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	# The hit-stop slows the game: 5 game seconds take 7 on the wall.
	_log.advance(5.0)
	_wall = 1007.0
	Events.door_taken.emit(&"fight")
	_director.enter(1, 2, &"fight")
	_wall = 1009.0
	_director.end(false, "Крип")
	var data := _read()
	var rooms: Array = data.get("rooms", [])
	check_eq(rooms.size(), 2, "two rooms")
	if rooms.size() == 2:
		var first: Dictionary = rooms[0]
		check_near(_number(first.get("duration_sec")), 5.0, "5 s of game")
		check_near(_number(first.get("wall_duration_sec")), 7.0, "7 s on the wall")
		var second: Dictionary = rooms[1]
		check_near(_number(second.get("time_sec")), 5.0, "the second room began at 5 s of game")
		check_near(_number(second.get("wall_time")), 7.0, "and 7 s on the wall")
	var door: Dictionary = (data.get("events", []) as Array)[0]
	check_near(_number(door.get("time_sec")), 5.0, "the door at 5 s of game")
	check_near(_number(door.get("wall_time")), 7.0, "7 s on the wall")
	check_near(_number((data.get("result", {}) as Dictionary).get("wall_time")), 9.0, "the run took 9 s on the wall")
	_finish()
	return true


func test_a_session_switch_ends_the_run_as_session() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 2, &"fight")
	_log.end_for_session()
	# The knobs change after, and the restart comes: neither changes the ending.
	Tuning.set_value(&"drum/mode", 0.0)
	_director.restart_requested.emit(0)
	var data := _read()
	check_eq((data.get("result", {}) as Dictionary).get("outcome"), "session", "the run ended by a session switch")
	check_eq((data.get("events", []) as Array).size(), 0, "the knob turned after it is not in this run")
	_finish()
	return true


# --- the real scene ---------------------------------------------------------------

const MAIN_SCENE := preload("res://main.tscn")


func test_log_of_the_real_scene() -> bool:
	# The drum as it was before the presets (drum/preset -1): a test of it.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	_legacy_set()
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	Tuning.set_value(&"drum/mode", 1.0)
	RunLog.player_label = "тест"
	var main_script: GDScript = load("res://main.gd")
	main_script.set(&"pending_seed", 6161)
	_old_levels()
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	var director: RunDirector = scene.get(&"director")
	var drum: DrumController = scene.get(&"drum")
	var player: Player = scene.get(&"player")
	var waves: WaveDirector = scene.get(&"waves")
	# The scene's own log. Headless it writes nothing until it is given a folder.
	_log = scene.get(&"run_log")
	check(_log != null, "main.gd puts a run log into the scene")
	if _log == null:
		_finish()
		return true
	check_eq(_log.file_path(), "", "headless, no file without a folder")
	_folder = OS.get_temp_dir().path_join("vysotka_run_log_%d" % Time.get_ticks_usec())
	_log.directory = _folder
	# Past the spawn marks; then the wave from chamber 1 and a kill with a punch.
	await physics_frames(50)
	check(drum.fire(), "the drum fires in the fight")
	var enemies := waves.get_enemies()
	check(not enemies.is_empty(), "there are enemies")
	if not enemies.is_empty():
		var victim := enemies[0] as Enemy
		victim.hurtbox.take_hit(PlayerDamage.hit(500.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 0.0))
	await physics_frames(10)
	# A restart in the middle of the run; the scene is kept for the test.
	director.restart_requested.disconnect(scene.restart)
	director.request_restart(false)
	var data := _read()
	var header: Dictionary = data.get("header", {})
	check_near(_number(header.get("seed")), 6161.0, "the seed of the run")
	check_eq(header.get("drum_mode"), "revolver", "the mode of the session")
	check_eq(header.get("player_label"), "тест", "the label")
	var rooms: Array = data.get("rooms", [])
	check_eq(rooms.size(), 1, "one room")
	if rooms.size() == 1:
		var room: Dictionary = rooms[0]
		check_near(_number(room.get("level")), 1.0, "level 1")
		check_near(_number(room.get("room")), 1.0, "room 1")
		check_eq(room.get("kind"), "fight", "a fight")
		check_eq((room.get("shots", []) as Array).size(), 1, "one shot of the drum")
		check_eq((room.get("fire_delays_sec", []) as Array).size(), 1, "with its delay")
		check_near(_number((room.get("kills", {}) as Dictionary).get("punch")), 1.0, "one kill with a punch")
		check(_number((room.get("damage_dealt", {}) as Dictionary).get("punch")) >= 500.0, "and its damage")
		check(_number(room.get("duration_sec")) > 0.5 and _number(room.get("duration_sec")) < 1.5, "about a second of game time (the hit-stop of the kill slows it): %s" % room.get("duration_sec"))
		check_near(_number(room.get("psychosis_peak")), 9.0, "psychosis 9 all along")
		var logged_waves: Array = room.get("waves", [])
		check(not logged_waves.is_empty(), "the first wave is in the log")
		if not logged_waves.is_empty():
			check_eq((logged_waves[0] as Dictionary).get("reason"), "start", "it came with the room")
	check_eq((data.get("result", {}) as Dictionary).get("outcome"), "restart", "ended by the restart")
	_finish()
	return true


func test_a_session_button_in_the_real_scene_ends_its_log_as_session() -> bool:
	_legacy_set()
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	var main_script: GDScript = load("res://main.gd")
	main_script.set(&"pending_seed", 6262)
	_old_levels()
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	var director: RunDirector = scene.get(&"director")
	var overlay: RunOverlay = scene.get(&"overlay")
	_log = scene.get(&"run_log")
	_folder = OS.get_temp_dir().path_join("vysotka_run_log_%d" % Time.get_ticks_usec())
	_log.directory = _folder
	await physics_frames(5)
	# The scene is kept for the test: the reload is not wanted.
	director.restart_requested.disconnect(scene.restart)
	overlay.apply_session(RunOverlay.SESSION_REVOLVER)
	var data := _read()
	check_eq((data.get("result", {}) as Dictionary).get("outcome"), "session", "the button ended the run as a session switch")
	check_eq((data.get("header", {}) as Dictionary).get("drum_mode"), "roulette", "the run was a roulette one")
	for event: Dictionary in data.get("events", []):
		check(event.get("type") != "tuning", "the knobs of the new session are not in the old run: %s" % event)
	check_eq(RunOverlay.pending_session_caption, "СЕССИЯ: НАГАН", "the next run opens with the caption of the session")
	RunOverlay.pending_session_caption = ""
	_finish()
	return true


## Task 3: a room's template is its layout without "_mirrored".
func test_the_template_of_a_room() -> bool:
	_legacy_set()
	check_eq(RunLog.template_of({"layout": &"corridor_mirrored"}), "corridor", "a mirrored corridor is a corridor")
	check_eq(RunLog.template_of({"layout": &"kitchen"}), "kitchen", "the kitchen")
	check_eq(RunLog.template_of({}), "", "none said: none")
	return true


## The wave set is 3 by default since task 4; the tests here were written for
## set 1 (the default of D-038) and pin it for themselves. A test that sets
## another set adds its own SET later: the last SET wins.
const LEGACY_SET := &"legacy_waves_set"


func _legacy_set() -> void:
	Tuning.add_modifier(LEGACY_SET, &"level/waves_set", Tuning.Op.SET, 1.0)


func cleanup() -> void:
	Tuning.remove_modifiers(OLD_LEVELS)
	Tuning.remove_modifiers(LEGACY_SET)
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
	Tuning.set_value(&"drum/preset", 1.0)

## These tests are of the two levels of rules §8: `run/structure` 0 (task 6 made
## the tier the default), for this test only (cleanup takes it off).
const OLD_LEVELS := &"old_levels"


func _old_levels() -> void:
	Tuning.add_modifier(OLD_LEVELS, &"run/structure", Tuning.Op.SET, 0.0)


## §8яд.4 (task 25): the room's record for the author's report - the strong
## strike's blows (charged among them), windups broken off by reason, presses
## refused in its pause; the misfires by reason, the shots by module.
func test_the_strong_strike_and_the_shots_summed_for_the_report() -> bool:
	_legacy_set()
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	_controller.drum.glitch_loaded = false
	_log.advance(1.0)
	Events.strike_struck.emit(true)
	Events.strike_struck.emit(false)
	Events.strike_broken.emit(Strike.BREAK_HIT)
	Events.strike_broken.emit(Strike.BREAK_HIT)
	Events.strike_broken.emit(Strike.BREAK_STUN)
	Events.strike_refused.emit(Strike.REFUSE_PAUSE)
	# A shot of chamber 1 (the wave), then an empty one's misfire.
	_controller.fire()
	_controller.advance(10.1)
	_controller.fire()
	_controller.advance(10.1)
	var rooms: Array = _log.snapshot().get("rooms", [])
	check(not rooms.is_empty(), "control: the room's record")
	if rooms.is_empty():
		return true
	var room: Dictionary = rooms[-1]
	var strike: Dictionary = room.get("strike", {})
	check_eq(int(strike.get("blows", 0)), 2, "§8яд.4 blows that came out")
	check_eq(int(strike.get("charged", 0)), 1, "one charged")
	check_eq((strike.get("broken", {}) as Dictionary).get("hit", 0), 2, "broken by a blow")
	check_eq((strike.get("broken", {}) as Dictionary).get("stun", 0), 1, "by a stun")
	check_eq(int(strike.get("refused", 0)), 1, "refused in the pause")
	var by_module: Dictionary = room.get("shots_by_module", {})
	check_eq(int(by_module.get("wave", 0)), 1, "§8яд.4 the shots by module: the wave once")
	var by_reason: Dictionary = room.get("misfires_by_reason", {})
	check(int(by_reason.get("empty", 0)) >= 1, "§8яд.4 the misfires by reason: an empty chamber's: %s" % [by_reason])
	_finish()
	return true
