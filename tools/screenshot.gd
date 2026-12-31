# Renders a scene in a real window for a number of frames and saves a PNG.
# Needs a GPU, so run it WITHOUT --headless:
#   godot --path game --script <abs>/tools/screenshot.gd -- <abs out.png> [frames] [res://scene.tscn]
extends SceneTree

## Its user:// only under .logs (engineering §9.4): the runner's check.
const RUNNER := preload("res://tests/test_runner.gd")


func _initialize() -> void:
	if RUNNER.refuses_user_dir(self):
		return
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: -- <out.png> [frames] [res://scene.tscn]")
		quit(2)
		return
	var out_path := args[0]
	var frame_count := 90
	if args.size() > 1:
		frame_count = maxi(int(args[1]), 1)
	var scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
	# Other arguments (seed=42) are left for the scene to read.
	for argument in args:
		if argument.begins_with("res://"):
			scene_path = argument

	var packed := load(scene_path) as PackedScene
	if packed == null:
		printerr("cannot load scene %s" % scene_path)
		quit(1)
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in frame_count:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var err := image.save_png(out_path)
	if err != OK:
		printerr("cannot save %s: %s" % [out_path, error_string(err)])
		quit(1)
		return
	print("saved %s (%dx%d)" % [out_path, image.get_width(), image.get_height()])
	quit(0)
