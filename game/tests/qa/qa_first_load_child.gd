## Child process of test_qa_load_order46 (not a test file: the runner skips it). A fresh Godot whose first
## load is an enemy's scene (the path after `--`), then the real scene (main.tscn) taken into the tier's
## first fighting room: prints what came. No class name anywhere here, every call by string - a class
## named here would load its scripts (and the director's) before the enemy's scene, the order under test.
##   godot --headless --path game --fixed-fps 60 --script res://tests/qa/qa_first_load_child.gd -- <scene>
extends SceneTree

const SOURCE := &"qa_first_load"
## Tuning.Op.SET.
const OP_SET := 2
## The screens before a room off, as the tests pin them; no decree, no soft start, no spawn telegraph.
const KNOBS := {
	&"run/basement": 0.0, &"story/intro": 0.0, &"story/comics": 0.0, &"boss/intro": 0.0, &"run/tiers": 1.0,
	&"room/fade": 0.0, &"meta/shop": 0.0, &"decree/enabled": 0.0, &"tier/soft_rooms": 0.0,
	&"wave/spawn_telegraph": 0.0,
}
## Frames (at 60) the room's waves are given to come in.
const WAIT_FRAMES := 240


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var first_path: String = args[0] if not args.is_empty() else "res://enemies/creep.tscn"
	var director_before := ResourceLoader.has_cached("res://run/run_director.gd")
	var first := load(first_path) as PackedScene
	print("FIRSTLOAD first=%s nodes=%d director_loaded_before=%s" % [first_path, first.get_state().get_node_count() if first != null else -1, director_before])
	await process_frame
	var tuning := root.get_node_or_null(^"Tuning")
	if tuning == null:
		print("FIRSTLOAD FAIL no Tuning")
		quit(1)
		return
	for key: StringName in KNOBS:
		tuning.call(&"add_modifier", SOURCE, key, OP_SET, float(KNOBS[key]))
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	for i in 10:
		await physics_frame
	var director: Object = main.get(&"director")
	var waves: Object = main.get(&"waves")
	var run: Object = director.get(&"run")
	var tier: Object = run.get(&"tier")
	var fighting: Array = (load("res://run/decree.gd") as Script).get_script_constant_map().get(&"ROOM_TYPES", [])
	var room := -1
	var type: StringName = &""
	for index in int(tier.call(&"size")):
		type = tier.call(&"type_of", index + 1)
		if fighting.has(type):
			room = index + 1
			break
	if room < 0:
		print("FIRSTLOAD FAIL no fighting room in the tier")
		quit(1)
		return
	run.set(&"room", room)
	director.call(&"_start_tier_room")
	var scenes := {}
	for i in WAIT_FRAMES:
		await physics_frame
		for enemy: Node in waves.call(&"get_enemies"):
			if enemy.has_meta(&"qa_seen"):
				continue
			enemy.set_meta(&"qa_seen", true)
			var scene: Variant = enemy.get_meta(&"wave_scene", null)
			var path := (scene as PackedScene).resource_path if scene is PackedScene else enemy.scene_file_path
			scenes[path] = int(scenes.get(path, 0)) + 1
	var listed: Array = scenes.keys()
	listed.sort()
	print("FIRSTLOAD room=%d type=%s enemies=%d scenes=%s" % [room, type, scenes.values().reduce(func(a: int, b: int) -> int: return a + b, 0), listed])
	main.queue_free()
	for i in 4:
		await process_frame
	tuning.call(&"remove_modifiers", SOURCE)
	quit(0)
