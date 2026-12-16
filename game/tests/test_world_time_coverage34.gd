## Rules §8яо.2 (task 34.2, the lead): «Четвёртое измерение» slows the world
## through WorldTime alone - each ticking thing of the world takes its step
## there. Every _process and _physics_process of the world's scripts (the
## enemies, their shots, beams and hazards; the waves; the rooms' hazards and
## things; the lift, the steam, the workshops' machinery) that steps its own
## time (its delta) does so through WorldTime: a new hazard made without it goes
## red here, not on a playtest. The decrees' tick too (the director's, in the
## fight; the lead after dev1's bot on task-34, seed 32: «Капремонт» cracked at
## x1 under the slow world). The hero's side and the looks are not scanned
## (the hero runs as ever); the few of the world that stay x1 are EXEMPT, each
## with its reason.
extends TestCase

const DIRS: Array[String] = ["res://enemies", "res://waves", "res://rooms", "res://run/decrees"]
## The decrees: their tick (RunDirector's, the fight's step) is a tick of theirs.
const DECREES := "res://run/decrees"
const FILES: Array[String] = ["res://art/freight_lift.gd", "res://art/steam_jet.gd", "res://art/foundry_motion.gd"]
## Scripts of the world left at x1, and why.
const EXEMPT: Dictionary[String, String] = {
	"res://rooms/door.gd": "the hero's way out: its leaves open as the room is cleared",
	"res://rooms/resident.gd": "the shelter's tenants: no fight there",
	"res://enemies/elite_shield.gd": "the answer to the hero's blow (its clank and word)",
}
## One function of a script left at x1 ("<path> <function>"), and why.
const EXEMPT_TICKS: Dictionary[String, String] = {
	"res://run/decrees/flood.gd tick": "the water on the hero: his pace, his dashes (the enemies' by their floor_pace)",
	"res://run/decrees/flood.gd _physics_process": "the water on the hero past the fight (as its tick): his pace, his dashes, his splashes",
	"res://run/decrees/jog.gd tick": "the hero's standstill and the heat he leaves",
}


func test_every_world_tick_takes_the_world_s_step() -> bool:
	var scanned := 0
	var ticks := 0
	var missing: Array[String] = []
	var exempt_seen: Array[String] = []
	var paths: Array[String] = FILES.duplicate()
	for dir in DIRS:
		_gather(dir, paths)
	for path in paths:
		if EXEMPT.has(path):
			continue
		scanned += 1
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for at in lines.size():
			var line := lines[at]
			for tick in _ticks(path):
				if not line.begins_with(tick) or line.substr(tick.length()).begins_with("_"):
					continue
				var named := "%s %s" % [path, tick.trim_prefix("func ").trim_suffix("(")]
				if EXEMPT_TICKS.has(named):
					exempt_seen.append(named)
					continue
				ticks += 1
				if not _body_has(lines, at, "WorldTime."):
					missing.append(named)
	check(missing.is_empty(), "§8яо.2 a tick of the world without WorldTime (%d): %s" % [missing.size(), ", ".join(missing)])
	check(scanned >= 60 and ticks >= 35, "control: %d scripts, %d ticks scanned" % [scanned, ticks])
	for path: String in EXEMPT:
		check(FileAccess.file_exists(path), "an exemption that is there: %s" % path)
	for named: String in EXEMPT_TICKS:
		check(exempt_seen.has(named), "an exempt tick that is there: %s" % named)
	return true


## The ticks of `path` scanned: a decree's tick too.
static func _ticks(path: String) -> Array[String]:
	var names: Array[String] = ["func _process(", "func _physics_process("]
	if path.begins_with(DECREES):
		names.append("func tick(")
	return names


func _gather(dir: String, out: Array[String]) -> void:
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		_gather(dir.path_join(sub), out)


## True when the function at `at` has `text` in its body (to the next member).
static func _body_has(lines: PackedStringArray, at: int, text: String) -> bool:
	for next in range(at + 1, lines.size()):
		var line := lines[next]
		if line.begins_with("func ") or line.begins_with("static func ") or line.begins_with("class ") or line.begins_with("var ") or line.begins_with("const "):
			return false
		if line.contains(text):
			return true
	return false
