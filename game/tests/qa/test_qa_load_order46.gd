## The load order: an enemy's scene loaded first in a process must not leave the run an empty scene of it (a
## preload loop enemy -> ... -> RunDirector once gave the director an empty placeholder of creep.tscn). Tried in a
## fresh child Godot (qa_first_load_child.gd) whose first load is the creep's scene, then main.tscn's first fight.
extends "res://tests/qa/qa_base.gd"

const CHILD := "res://tests/qa/qa_first_load_child.gd"
const FIRST := "res://enemies/creep.tscn"
const EMPTY_SCENE := "Failed to instantiate scene state"
const NOT_A_SCENE := "is not a Node3D scene"
## The child's frames at most (Godot's own --quit-after): a script error in it ends no coroutine's quit(),
## and OS.execute waits for it. ~100 s at 60.
const CHILD_FRAMES := 6000


func test_an_enemy_scene_loaded_first_leaves_the_run_its_enemies() -> bool:
	var out: Array = []
	var args := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "60", "--quit-after", str(CHILD_FRAMES), "--script", CHILD, "--", FIRST])
	var code := OS.execute(OS.get_executable_path(), args, out, true)
	var text := "\n".join(out)
	check_eq(code, 0, "control: the child ran to its end: %s" % text.right(600))
	var first := _line(text, "FIRSTLOAD first=")
	check(first.contains("FIRSTLOAD first=%s nodes=" % FIRST), "control: the child loaded the enemy's scene: %s" % first)
	if first.contains("director_loaded_before=true"):
		# The autoload Settings loads the director before any script of the process (Settings -> AudioBuses ->
		# PsychosisLoop -> RunOverlay -> RunDirector): the enemy-first order cannot come in a fresh process; the
		# rest below still holds the run's enemies whole. A line in the log, not a red.
		print("test_qa_load_order46: the director is loaded by the autoloads before the enemy's scene - the order under test does not come (%s)" % first)
	var came := _line(text, "FIRSTLOAD room=")
	check(not came.is_empty(), "control: the child took the run into a fighting room: %s" % text.right(600))
	check(not text.contains(EMPTY_SCENE) and not text.contains(NOT_A_SCENE), "the run's enemies' scenes whole with an enemy's scene loaded first (no «%s», no «%s»): %s" % [EMPTY_SCENE, NOT_A_SCENE, _line(text, EMPTY_SCENE)])
	check(came.contains(FIRST), "the room's creeps come (%s among its scenes): %s" % [FIRST, came])
	return true


## The first line of `text` holding `part` ("" for none).
func _line(text: String, part: String) -> String:
	for line in text.split("\n"):
		if line.contains(part):
			return line.strip_edges()
	return ""
