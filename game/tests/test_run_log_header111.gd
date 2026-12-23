## Rules §12 (the run log's header): a knob whose value was loaded before its key was read is a
## setting from the start of the run - in the header's tuning_changed, also when the header's own
## build reads it first (the cards' stage, the house's answers), with no error on the way.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const Contracts := preload("res://tests/stubs/contracts.gd")

var _dir: String = ""
var _log: RunLog


## The director as the log reads it (the shared stand-in: no run, its _ready registers nothing);
## its house's answers read `knob` first.
class HeaderDirector:
	extends "res://tests/stubs/director_stub.gd"

	var knob: StringName = &""

	func house_answers() -> Array[String]:
		Tuning.f(knob, 3.0)
		return []


func cleanup() -> void:
	if is_instance_valid(_log):
		_log.free()
	if _dir != "" and DirAccess.dir_exists_absolute(_dir):
		for file in DirAccess.get_files_at(_dir):
			DirAccess.remove_absolute(_dir.path_join(file))
		DirAccess.remove_absolute(_dir)
	super()


func test_a_knob_first_read_by_the_header_joins_it() -> bool:
	var key := StringName("logtest/header_%d" % Time.get_ticks_usec())
	Tuning.set_value(key, 7.0)
	_dir = ProjectSettings.globalize_path("user://test_run_log_header111_%d" % Time.get_ticks_usec())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var director := HeaderDirector.new()
	director.knob = key
	add_node(director)
	_log = RunLog.new()
	_log.directory = _dir
	add_node(_log)
	_log.setup(director, null, player)
	director.room_started.emit(Contracts.room({"level": 1, "room": 1, "rooms": 6, "levels": 2, "fight": true, "kind": &"fight",
		"choice": false, "layout": &"open", "waves": 2}))
	_log.flush()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_log.file_path()))
	var header: Dictionary = (parsed as Dictionary).get("header", {}) if parsed is Dictionary else {}
	var found := {}
	for entry: Dictionary in header.get("tuning_changed", []):
		if entry.get("key") == String(key):
			found = entry
	check_eq(found, {"key": String(key), "value": 7.0, "default": 3.0},
		"listed though its key was first read by the header's own build: the loaded value, the reader's default")
	Tuning.set_value(key, 3.0)
	return true
