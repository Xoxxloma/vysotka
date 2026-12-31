# The knobs' snapshot the tools read instead of copying the game's numbers (engineering §14 П9; tools/balance_model.py):
#   godot --headless --path game --script <abs>/tools/knob_snapshot.gd -- <out.json>
# Every knob's default (F1's scan, DebugHud.register_every_knob) and each card of the run (StyleCards): its row and its
# own knobs' game numbers at levels 1-3 on the default upgrade/power. The dump is knob_snapshot_dump.gd, loaded after
# the autoloads (no class names here).
extends SceneTree

var _frames := 0


func _initialize() -> void:
	create_timer(120.0, true, false, true).timeout.connect(quit.bind(3))


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 3:
		var args := OS.get_cmdline_user_args()
		var dump: GDScript = load(get_script().resource_path.get_base_dir().path_join("knob_snapshot_dump.gd"))
		var text: String = dump.call(&"dump")
		var file := FileAccess.open(args[0], FileAccess.WRITE)
		if file == null:
			printerr("FAIL knob_snapshot: cannot write %s" % args[0])
			quit(1)
			return false
		file.store_string(text)
		file.close()
		print("KNOB SNAPSHOT %s" % args[0])
		quit(0)
	return false
