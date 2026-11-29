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
var _folder: String = ""


## What the run director is to the log.
class DirectorStub:
	extends Node

	signal room_started(info: Dictionary)
	signal run_ended(summary: Dictionary)
	signal restart_requested(run_seed: int)
	signal install_offered(module_id: StringName)

	var run: RunState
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


func _stage(mode: float = 1.0, peek: float = 0.0, with_folder: bool = true) -> void:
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
	_log = RunLog.new()
	_folder = ""
	if with_folder:
		_folder = OS.get_temp_dir().path_join("vysotka_run_log_%d" % Time.get_ticks_usec())
		_log.directory = _folder
	add_node(_log)


## Starts the run: the director has its seed, the drum is set up, the log listens.
func _begin(run_seed: int = 777) -> void:
	_director.begin(run_seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed
	_controller.setup(rng)
	_log.setup(_director, _controller, _player)


func _finish() -> void:
	# Out of the tree first: what the log writes on its way out is removed too.
	if is_instance_valid(_log):
		_log.free()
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
	_stage(1.0, 1.0)
	Tuning.set_value(&"drum/cooldown", 8.0)
	RunLog.player_label = "Игрок 3"
	_begin(424242)
	_director.enter(1, 1, &"fight")
	var data := _read()
	var header: Dictionary = data.get("header", {})
	check_near(_number(header.get("format_version")), 1.0, "the version of the format is in the header")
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
	check_near(_number(cooldown.get("default")), 10.0, "and its default")
	for entry: Dictionary in header.get("tuning_changed", []):
		check(entry.get("key") != "drum/start_modules", "a knob at its default is not listed")
	check(_log.file_path().get_file().contains("424242"), "the file name carries the seed: %s" % _log.file_path().get_file())
	check(_log.file_path().begins_with(_folder), "the file is in the folder it was given")
	# The label typed after the start still labels this run.
	RunLog.player_label = "Игрок 4"
	_log.flush()
	header = _read().get("header", {})
	check_eq(header.get("player_label"), "Игрок 4", "a label typed later reaches the file")
	_finish()
	return true


func test_header_of_other_sessions() -> bool:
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
	check_near(_number(room.get("damage_taken")), 33.0, "damage taken: 8 + 25")
	check_near(_number(room.get("hits_taken")), 2.0, "in two hits")
	var next: Dictionary = rooms[1]
	check_eq(next.get("finished"), false, "the new room is not finished")
	check_near(_number(next.get("room")), 3.0, "room 3")
	check_near(_number((next.get("kills", {}) as Dictionary).get("punch")), 0.0, "and starts from zero")
	_finish()
	return true


func test_psychosis_average_and_peak() -> bool:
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
	check_near(_number(room.get("shots")), 3.0, "three shots: a module, a misfire, a glitch")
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
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	# No enemies: Q and R do nothing, the presses are still counted.
	_controller.dry_click()
	_controller.spin()
	_controller.spin()
	_controller.combat_active = true
	_controller.dry_click()
	# During the cooldown: refused, counted as presses in a fight.
	_controller.dry_click()
	_controller.spin()
	_controller.fire()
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
	check_near(_number(room.get("shots")), 0.0, "F during the cooldown is no shot")
	_finish()
	return true


func test_run_events() -> bool:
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
	_stage()
	_begin(31337)
	_director.enter(1, 1, &"fight")
	_log.advance(30.0)
	_director.enter(1, 2, &"fight")
	_log.advance(12.0)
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
		check_near(_number(death.get("room")), 2.0, "in room 2")
	var rooms: Array = data.get("rooms", [])
	check_eq(rooms.size(), 2, "both rooms are in the file")
	if rooms.size() == 2:
		check_eq((rooms[1] as Dictionary).get("finished"), true, "the last one is closed")
		check_near(_number((rooms[1] as Dictionary).get("duration_sec")), 12.0, "after 12 s")
	# Nothing is added to a finished run.
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT))
	_director.restart_requested.emit(0)
	check_eq((_read().get("result", {}) as Dictionary).get("outcome"), "death", "a restart from the end screen does not rewrite the ending")
	_finish()
	return true


func test_victory_restart_and_a_scene_that_goes_away() -> bool:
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
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_log.advance(2.0)
	_log.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check_eq((_read().get("result", {}) as Dictionary).get("outcome"), "quit", "closing the window ends the run as quit")
	_finish()
	return true


func test_file_is_rewritten_after_every_room() -> bool:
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
	_stage()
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
	check_near(_number(room.get("shots")), 0.0, "F in the cleared room is no shot")
	check_eq((room.get("fire_delays_sec", []) as Array).size(), 0, "and no delay")
	check_eq(denied[0], 0, "the keys that are not read make no sound")
	_finish()
	return true


func test_a_value_loaded_for_a_later_key_joins_the_header() -> bool:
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


# --- the real scene ---------------------------------------------------------------

const MAIN_SCENE := preload("res://main.tscn")


func test_log_of_the_real_scene() -> bool:
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	Tuning.set_value(&"drum/mode", 1.0)
	RunLog.player_label = "тест"
	var main_script: GDScript = load("res://main.gd")
	main_script.set(&"pending_seed", 6161)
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
		check_near(_number(room.get("shots")), 1.0, "one shot of the drum")
		check_eq((room.get("fire_delays_sec", []) as Array).size(), 1, "with its delay")
		check_near(_number((room.get("kills", {}) as Dictionary).get("punch")), 1.0, "one kill with a punch")
		check(_number((room.get("damage_dealt", {}) as Dictionary).get("punch")) >= 500.0, "and its damage")
		check(_number(room.get("duration_sec")) > 0.5 and _number(room.get("duration_sec")) < 1.5, "about a second of game time (the hit-stop of the kill slows it): %s" % room.get("duration_sec"))
		check_near(_number(room.get("psychosis_peak")), 9.0, "psychosis 9 all along")
	check_eq((data.get("result", {}) as Dictionary).get("outcome"), "restart", "ended by the restart")
	_finish()
	return true
