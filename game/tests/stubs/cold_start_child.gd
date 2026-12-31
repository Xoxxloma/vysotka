## Child process of test_cold_start (not a test file: the runner skips it): a fresh Godot, the real scene (main.tscn)
## in the shelter, then the time of the first ask of the knobs' tables of this script's own.
##   godot --headless --path game --fixed-fps 60 --script res://tests/stubs/cold_start_child.gd
extends SceneTree

## The start's frames: its deferred calls done.
const START_FRAMES := 10
## BasementExit.GROUP: the class itself, named here, would be compiled before the autoloads it names.
const SHELTER_DOOR := &"basement_exit"


func _initialize() -> void:
	await process_frame
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	for i: int in START_FRAMES:
		await process_frame
	var in_shelter := get_node_count_in_group(SHELTER_DOOR) > 0
	var asked := Time.get_ticks_usec()
	var tables := Knob.tables().size()
	print("COLDSTART shelter=%s tables=%d ms=%.1f" % [in_shelter, tables, (Time.get_ticks_usec() - asked) / 1000.0])
	quit()
