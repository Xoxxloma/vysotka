## The first run of a launch: what is made once for the whole launch is made as the run starts, before the hero can
## leave the shelter, so room 1's build does not pay for it. Tried in a fresh child Godot (stubs/cold_start_child.gd):
## in this process the tests before may have made it already.
extends TestCase

const CHILD := "res://tests/stubs/cold_start_child.gd"
## The child's frames at most (Godot's own --quit-after): a script error in it ends no quit(), OS.execute waits for it.
const CHILD_FRAMES := 600
## An ask of the made tables takes far under a millisecond, the walk that makes them over a second.
const MADE_MS := 100.0


func test_the_knobs_tables_are_made_by_the_start_s_end() -> bool:
	var out: Array = []
	var args := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "60", "--quit-after", str(CHILD_FRAMES), "--script", CHILD])
	var code := OS.execute(OS.get_executable_path(), args, out, true)
	var text := "\n".join(out)
	check_eq(code, 0, "control: the child ran to its end: %s" % text.right(600))
	var said := RegEx.create_from_string("COLDSTART shelter=(\\w+) tables=(\\d+) ms=([\\d.]+)").search(text)
	check(said != null, "control: the child told its start: %s" % text.right(600))
	if said == null:
		return true
	check_eq(said.get_string(1), "true", "control: the hero still in the shelter, no room built")
	check(said.get_string(2).to_int() > 0, "control: the owners' tables found")
	var ms := said.get_string(3).to_float()
	check(ms < MADE_MS, "the start has made the knobs' tables, room 1 finds them (%.1f ms for an ask)" % ms)
	return true
