## QA's find of 11 Dec (the lead's guard): a preload of a scene that leads back to its
## script - RunDirector's enemies (creep.tscn -> enemy.gd -> ... -> run_director.gd),
## its pickup, the arena's door - is an empty placeholder (path "", 0 nodes) for the
## whole process when that scene loads first: the creeps silently never come. The
## game's tree is checked by tools/scene_cycles.py (the graph: preloads, class_names,
## ext_resources); a planted tree proves the tool still finds such a cycle.
extends TestCase

const DIR := "user://test_scene_cycles47"


func cleanup() -> void:
	_remove(DIR)
	super.cleanup()


func test_no_preload_closes_a_load_cycle() -> bool:
	var root := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var run := _cycles(root)
	check_eq(run[0], 0, "the game's code: no preload of a scene on a load cycle - path and load(): %s" % run[1])
	check(String(run[1]).contains("SCENE CYCLES 0"), "the tool's last line: %s" % run[1])
	return true


func test_the_tool_finds_a_planted_cycle() -> bool:
	# a.gd preloads s.tscn, whose b.gd uses a.gd's class: the director's case in small.
	var game := DIR.path_join("game")
	_plant(game, "a.gd", "class_name ZzCycleA\nextends Node\n\n# preload(\"res://c.tscn\") - a comment loads nothing\nconst S := preload(\"res://s.tscn\")\n")
	_plant(game, "b.gd", "extends Node\n\nvar owner_class := ZzCycleA\n")
	_plant(game, "c.tscn", "[gd_scene format=3]\n\n[ext_resource type=\"Script\" path=\"res://b.gd\" id=\"1\"]\n\n[node name=\"C\" type=\"Node\"]\nscript = ExtResource(\"1\")\n")
	_plant(game, "s.tscn", "[gd_scene format=3]\n\n[ext_resource type=\"Script\" path=\"res://b.gd\" id=\"1\"]\n\n[node name=\"S\" type=\"Node\"]\nscript = ExtResource(\"1\")\n")
	var run := _cycles(ProjectSettings.globalize_path(DIR))
	check_eq(run[0], 1, "a cycle: the tool fails")
	check(String(run[1]).contains("CYCLE a.gd preloads s.tscn -> b.gd -> a.gd"), "its way: %s" % run[1])
	check(not String(run[1]).contains("c.tscn"), "a commented preload is no edge: %s" % run[1])
	check(String(run[1]).contains("SCENE CYCLES 1"), "one: %s" % run[1])
	# The fix: the path and load() at run time.
	_plant(game, "a.gd", "class_name ZzCycleA\nextends Node\n\nconst S_PATH := \"res://s.tscn\"\n\n\nfunc scene() -> PackedScene:\n\treturn load(S_PATH)\n")
	run = _cycles(ProjectSettings.globalize_path(DIR))
	check_eq(run[0], 0, "by path: no cycle - %s" % run[1])
	return true


## [exit code, output] of tools/scene_cycles.py on a project folder.
func _cycles(root: String) -> Array:
	var tool := ProjectSettings.globalize_path("res://").path_join("../tools/scene_cycles.py").simplify_path()
	var output: Array = []
	var code := OS.execute("python", ["-I", tool, "--root", root], output, true)
	return [code, "\n".join(output).strip_edges()]


func _plant(folder: String, file_name: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join(file_name), FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _remove(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	for name: String in DirAccess.get_directories_at(folder):
		_remove(folder.path_join(name))
	DirAccess.remove_absolute(folder)
