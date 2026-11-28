# Runs the main scene for a number of frames and prints a marker at the end.
# The gate requires the marker, so a scene that quits or crashes early fails.
#   godot --headless --path game --fixed-fps 60 --script <abs>/tools/smoke.gd -- [frames]
extends SceneTree


func _initialize() -> void:
	var frame_count := 300
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		frame_count = maxi(int(args[0]), 1)
	var scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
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
	print("SMOKE DONE frames=%d" % frame_count)
	quit(0)
