## Test helper for the run log (rules §9): a run of the log on a stub scene or the real one, its file
## read back as JSON; test_run_log*.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0,
	&"drum/enabled": 1.0,
	&"psychosis/start_accumulated": 0.0,
}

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


## What the run director is to the log: the live run (RunLive), its run and room_started there.
class DirectorStub:
	extends "res://run/run_live.gd"

	signal run_ended(summary: Dictionary)
	signal restart_requested(run_seed: int)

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


## The module effects as the log reads them: whether the rage acts. No effects of their own (their _ready,
## tick and exit do nothing).
class EffectsStub:
	extends ModuleEffects

	var raging: bool = false

	func _ready() -> void:
		pass

	func _physics_process(_delta: float) -> void:
		pass

	func _exit_tree() -> void:
		pass

	func is_raging() -> bool:
		return raging


## The numbers here are of a hero of 100. KNOBS pinned too: put back after each test (drum/cooldown is
## no default of theirs).
func pinned() -> Dictionary:
	return OLD_HERO.merged(KNOBS)


func _wall_clock() -> float:
	return _wall


func _stage(with_folder: bool = true) -> void:
	# The game's drum, the loop (§8в): its numbers laid anew at the controller's setup.
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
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


func cleanup() -> void:
	super.cleanup()
