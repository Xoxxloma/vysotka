## Task 72 (design.md §8яэ.4; the scriptwriter's KADR_* lines, 23718976, his
## report .logs/scriptwriter/t72): what the Kadrovik says, and his reading of the
## hero's file - the save's real fields only:
## - KADR_READ_RUNS - the runs (MetaStore.count("runs"));
## - KADR_READ_PATH_<PATH> - the path chosen most in the house's window
##   (HouseMemory.runs()[*].paths, every tier), from house/path_min choices;
## - KADR_READ_BOSSES - the wins of tiers 1 and 2 (both 1 at least);
## - KADR_READ_RETURNS - MetaStore.story_returns(); KADR_READ_STREAK - the last
##   run's deaths in one place in a row (2 at least); KADR_READ_PASSES - the roof's wins;
## - «Опечатать» names the favourite module (the lead, 17.12): the one fired most in
##   this run (the house's `counting`), else in the window (HouseMemory.runs()[*].shots,
##   «Импульс» not counted) - no module_answer()'s threshold, the line is to be seen
##   often; none - KADR_SEAL_1/2.
## The paths count this run too (the critic, t72: the window never sees it).
## One file line a section, drawn among those its section has (never the same twice a fight).
extends RefCounted

const CARD_LEVELS := preload("res://run/card_levels.gd")

const READ_BY_SECTION: Array = [
	[&"runs", &"path"],
	[&"bosses"],
	[&"streak", &"returns"],
	[&"passes"],
]


## A random one of the lines `pattern` % 1, 2... (`rng`'s); "" with none.
static func one(pattern: String, rng: RandomNumberGenerator) -> String:
	var keys := LedBoard.numbered(pattern)
	if keys.is_empty():
		return ""
	return Strings.of(keys[rng.randi_range(0, keys.size() - 1)])


## The key's text, "" when the table has none.
static func of(key: StringName) -> String:
	var text := Strings.of(key)
	return "" if text == String(key) else text


## The file's line of `section` (0..3) not yet in `told` (its kinds), drawn by
## `rng` among the section's that have their data; "" none. `told` gets the kind
## read. `now` - the run in progress (HouseMemory.counting; {} none).
static func read(section: int, told: Array, rng: RandomNumberGenerator, now: Dictionary = {}) -> String:
	var lines: Array[String] = []
	var kinds: Array[StringName] = []
	for kind: StringName in READ_BY_SECTION[clampi(section, 0, READ_BY_SECTION.size() - 1)]:
		if told.has(kind):
			continue
		var line := _read_one(kind, now)
		if line != "":
			lines.append(line)
			kinds.append(kind)
	if lines.is_empty():
		return ""
	var pick := rng.randi_range(0, lines.size() - 1)
	told.append(kinds[pick])
	return lines[pick]


static func _read_one(kind: StringName, now: Dictionary) -> String:
	match kind:
		&"runs":
			var runs := MetaStore.count(CARD_LEVELS.RUNS)
			return of(&"KADR_READ_RUNS") % runs if runs >= 1 and of(&"KADR_READ_RUNS") != "" else ""
		&"path":
			var best := favourite_path(now)
			if best.is_empty():
				return ""
			var line := of(StringName("KADR_READ_PATH_%s" % String(best["path"]).to_upper()))
			return line % int(best["count"]) if line != "" else ""
		&"bosses":
			var trio := MetaStore.count("wins_t1")
			var brigade := MetaStore.count("wins_t2")
			var line := of(&"KADR_READ_BOSSES")
			return line % [trio, brigade] if trio >= 1 and brigade >= 1 and line != "" else ""
		&"streak":
			var streak := int(MetaStore.last_run().get("streak", 0))
			var line := of(&"KADR_READ_STREAK")
			return line % streak if streak >= 2 and line != "" else ""
		&"returns":
			var returns := MetaStore.story_returns()
			var line := of(&"KADR_READ_RETURNS")
			return line % returns if returns >= 1 and line != "" else ""
		&"passes":
			var passes := MetaStore.passes()
			var line := of(&"KADR_READ_PASSES")
			return line % passes if passes >= 1 and line != "" else ""
	return ""


## The path chosen most in the house's window and this run (`now`), every tier:
## {path, count}; {} under house/path_min.
static func favourite_path(now: Dictionary = {}) -> Dictionary:
	var counts := {}
	for record: Dictionary in HouseMemory.runs() + ([now] if not now.is_empty() else []):
		var tiers: Dictionary = record.get("paths", {})
		for tier: String in tiers:
			var paths: Dictionary = tiers[tier]
			for path: String in paths:
				counts[path] = int(counts.get(path, 0)) + int(paths[path])
	var best := ""
	for path: String in counts:
		if best == "" or int(counts[path]) > int(counts[best]):
			best = path
	if best == "" or int(counts[best]) < roundi(HouseMemory.tuned(&"house/path_min")):
		return {}
	return {"path": best, "count": int(counts[best])}


## The module fired most in this run (`now`), else in the house's window
## («Импульс» not counted); &"" none.
static func favourite_module(now: Dictionary = {}) -> StringName:
	var mine := _most_shots([now] if not now.is_empty() else [])
	return mine if mine != &"" else _most_shots(HouseMemory.runs())


static func _most_shots(records: Array) -> StringName:
	var counts := {}
	for record: Dictionary in records:
		var shots: Dictionary = record.get("shots", {})
		for module: String in shots:
			if StringName(module) == HouseMemory.IMPULSE:
				continue
			counts[module] = int(counts.get(module, 0)) + int(shots[module])
	var best := ""
	for module: String in counts:
		if int(counts[module]) > 0 and (best == "" or int(counts[module]) > int(counts[best])):
			best = module
	return StringName(best)


## The run in progress as the house counts it (the director's HouseMemory); {} none.
static func now_of(node: Node) -> Dictionary:
	if node == null or not node.is_inside_tree():
		return {}
	var director := node.get_tree().get_first_node_in_group(Groups.RUN_DIRECTOR)
	var house: Variant = director.get(&"_house") if director != null else null
	return (house as HouseMemory).counting if house is HouseMemory else {}


## «Опечатать»'s line: the favourite module named, else one of KADR_SEAL_1/2.
static func seal_line(rng: RandomNumberGenerator, now: Dictionary = {}) -> String:
	var module := favourite_module(now)
	var line := of(&"KADR_SEAL_MODULE")
	if module != &"" and ModuleDb.has(module) and line != "":
		var def := ModuleDb.get_def(module)
		if def != null and def.title != "":
			return line % def.title
	return one("KADR_SEAL_%d", rng)
