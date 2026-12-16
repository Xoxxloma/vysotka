## The load order (the lead after dev3's find, 11 Dec): an enemy's scene loaded first in a process must not
## leave the run an empty scene of it. On c315c1f7 the enemies' scenes and the director closed a loop -
## creep.tscn -> creep.gd -> Enemy -> Strike -> DrumController -> TierPlan -> RunDirector (and Enemy ->
## Phantom -> PsychosisLoop -> RunOverlay -> RunDirector), whose DEFAULT_SCENES preloaded creep.tscn while it
## was still loading: Godot gave the director an empty placeholder (no path, no nodes) for the rest of the
## process, and every room's creeps failed («Failed to instantiate scene state of "", node count is 0»,
## «WaveDirector: is not a Node3D scene»). The game started by boot.gd reached the director first; the test
## runner (no boot) by its files' order - test_capital31 red after test_attack_tokens.
##
## The runner's own process has long had its scripts loaded, so the order is tried in a child: a fresh Godot
## (qa_first_load_child.gd) whose first load is the creep's scene, then main.tscn taken into the tier's first
## fighting room. What the room brought and every line the child wrote are read here.
extends "res://tests/qa/qa_base.gd"

const CHILD := "res://tests/qa/qa_first_load_child.gd"
const FIRST := "res://enemies/creep.tscn"
const EMPTY_SCENE := "Failed to instantiate scene state"
const NOT_A_SCENE := "is not a Node3D scene"
## The child's frames at most (Godot's own --quit-after): a script error in it ends no coroutine's quit(),
## and OS.execute waits for it - the first draft held a gate's tests step 4500 s. ~100 s at 60.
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
		# Since 294484ac (task 58) the autoload Settings loads the director before any script of the process: Settings ->
		# AudioBuses -> PsychosisLoop (its level_of) -> RunOverlay -> RunDirector. The order this test was written for
		# (an enemy's scene before the director) cannot come in a fresh process while that chain stands; the rest
		# below still holds the run's enemies whole. A line in the log, not a red (red triage, 16 Dec).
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
