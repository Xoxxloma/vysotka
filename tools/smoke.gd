# Runs the main scene for a number of frames and prints a marker at the end.
# The gate requires the marker, so a scene that quits or crashes early fails.
#   godot --headless --path game --fixed-fps 60 --script <abs>/tools/smoke.gd -- [frames]
extends SceneTree

## Its user:// only under .logs (engineering §9.4): the runner's check.
const RUNNER := preload("res://tests/test_runner.gd")


func _initialize() -> void:
	if RUNNER.refuses_user_dir(self):
		return
	var frame_count := 300
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		frame_count = maxi(int(args[0]), 1)
	# The game itself, not the project's main scene: since task 19 (rules 8n.1)
	# that is boot.tscn - the flash warning and the menu before the game.
	var scene_path := "res://main.tscn"
	var packed := load(scene_path) as PackedScene
	if packed == null:
		printerr("FAIL smoke: cannot load %s" % scene_path)
		quit(1)
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in frame_count:
		await process_frame
	if not is_instance_valid(current_scene) or not current_scene.is_inside_tree():
		printerr("FAIL smoke: the main scene left the tree before frame %d" % frame_count)
		quit(1)
		return
	# Free the scene and let the audio server drop its voices before the process ends:
	# a sound still playing at quit is reported as leaked objects and would hide a real leak.
	scene.queue_free()
	for i in 4:
		await process_frame
	print("SMOKE DONE frames=%d" % frame_count)
	quit(0)
