## Rules §8ц: the house remembers - between runs the Housekeeper learns the hero's habits (fork
## paths, the modules' shots, the bosses' fights) and answers in the next run, 1-3 changes, each
## seen. The save keeps counters and flags only (meta.cfg "house"); as a node it counts the run.
class_name HouseMemory
extends Node

const BOSS_MEMORY := preload("res://run/bosses/boss_memory.gd")
const SECTION := "house"
const RUNS_KEY := "runs"
## The answers' kinds (a boss's answer is of its id: BossDef.house_*).
const PATH := &"path"
const GUARD := &"guard"
## §8ц.8: one boss's answer a run - the boss the last run reached (its record's "boss"), last in the order.
const BOSS := &"boss"
## The order answers are taken in past house/max_answers.
const ORDER: Array[StringName] = [PATH, GUARD, PATH, BOSS]
## The answer kinds the game carries out.
## No GUARD (rules §8яяг): a run has one chamber, a guard against it would take the hero's shot away.
const READY: Array[StringName] = [PATH, BOSS]
## The starting module (never counted).
const IMPULSE := &"wave"
## §8ц.3: the modules a guard answers.
const GUARDED: Array[StringName] = [&"stun", &"chain", &"arson", &"lunge", &"heartburst", &"casing"]
const TUNING: Dictionary[StringName, float] = {
	## §8ц.5: 1, the house remembers and answers; 0, off (TestCase).
	&"house/enabled": 1.0,
	&"house/window": 3.0,
	&"house/max_answers": 3.0,
	## §8ц.7: a path answered at this share of the window's choices on its tier
	## (and this many of them at least); a module at this share of the chosen
	## modules' shots and this many.
	&"house/path_share": 0.6,
	&"house/path_min": 2.0,
	&"house/module_share": 0.4,
	&"house/module_min": 10.0,
}

## The run in progress: {"paths": {"1": {path: n}}, "shots": {module: n}}.
var counting: Dictionary = {}
var _counting_on: bool = false


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	# The guard's share is the guard's knob (HouseGuard.TUNING), listed with the house's.
	HouseGuard.register()


static func enabled() -> bool:
	return tuned(&"house/enabled") >= 0.5


# --- the save ------------------------------------------------------------------------

## The window's runs (oldest first), each {"paths": {tier: {path: n}}, "shots": {module: n}}.
static func runs() -> Array:
	return MetaStore.section_value(SECTION, RUNS_KEY, []) as Array


## §8ц.1: a boss's flag of its last fight under its room's key (the Trio's head she fell under, the attack
## that hurt most: the Brigade's formation, the Kadrovik's step, the Conductor's blow); "" none.
static func boss_flag(key: String) -> String:
	return String(MetaStore.section_value(SECTION, key, ""))


## F1 «сбросить память дома».
static func wipe() -> void:
	MetaStore.wipe_section(SECTION)


## A run's counters kept: the window's last `house/window`.
static func keep_run(record: Dictionary) -> void:
	var all := runs()
	all.append(record.duplicate(true))
	var window := maxi(roundi(tuned(&"house/window")), 1)
	while all.size() > window:
		all.pop_front()
	MetaStore.set_section_value(SECTION, RUNS_KEY, all)


static func keep_boss(key: String, flag: String) -> void:
	MetaStore.set_section_value(SECTION, key, flag)


# --- the answers -----------------------------------------------------------------------

## §8ц.7: tier `tier`'s path answered (the window's fork choices on it, its
## share and count); &"" with none.
static func path_answer(tier: int) -> StringName:
	var counts := {}
	var total := 0
	for record: Dictionary in runs():
		var paths: Dictionary = (record.get("paths", {}) as Dictionary).get(str(tier), {})
		for path: String in paths:
			counts[path] = int(counts.get(path, 0)) + int(paths[path])
			total += int(paths[path])
	if total < roundi(tuned(&"house/path_min")):
		return &""
	var best := ""
	for path: String in counts:
		if best == "" or int(counts[path]) > int(counts[best]):
			best = path
	if best == "" or float(counts[best]) < tuned(&"house/path_share") * float(total) - 0.0001:
		return &""
	return StringName(best)


## §8ц.7: the module answered - the most fired of the guarded ones, its share
## of the chosen modules' shots and its count; &"" with none.
static func module_answer() -> StringName:
	var counts := {}
	var total := 0
	for record: Dictionary in runs():
		var shots: Dictionary = record.get("shots", {})
		for module: String in shots:
			if StringName(module) == IMPULSE:
				continue
			counts[module] = int(counts.get(module, 0)) + int(shots[module])
			total += int(shots[module])
	var best := ""
	for module: String in counts:
		if GUARDED.has(StringName(module)) and (best == "" or int(counts[module]) > int(counts[best])):
			best = module
	if best == "" or int(counts[best]) < roundi(tuned(&"house/module_min")) or float(counts[best]) < tuned(&"house/module_share") * float(total) - 0.0001:
		return &""
	return StringName(best)


## §8ц.2: the run's answers - in ORDER, the ready ones, no more than
## house/max_answers: [{kind, tier?, path?, module?, line, ...}].
## `tiers`: the tiers the run may go through; `boss`: the boss the last run reached when the run may meet it
## (TierDef.boss_within; null none) - its answer at the boss's place in the order.
static func answers(tiers: int, boss: BossDef) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not enabled():
		return out
	var most := maxi(roundi(tuned(&"house/max_answers")), 0)
	var path_tier := 0
	for kind in ORDER:
		if out.size() >= most:
			break
		if not READY.has(kind):
			if kind == PATH:
				path_tier += 1
			continue
		match kind:
			PATH:
				path_tier += 1
				if path_tier > tiers:
					continue
				var path := path_answer(path_tier)
				if path != &"":
					out.append({"kind": PATH, "tier": path_tier, "path": path, "line": path_line(path, path_tier)})
			GUARD:
				var module := module_answer()
				if module != &"":
					out.append({"kind": GUARD, "module": module, "line": StringName("HOUSE_GUARD_" + String(module).to_upper())})
			BOSS:
				# §8ц.8: the boss the last run reached.
				var answer := _boss_answer(boss)
				if not answer.is_empty():
					out.append(answer)
	return out


## The answer about `boss`: by the flag the house keeps of it, none without the flag; a boss with no flag of the
## house's - by its last fight (§8ц.9), while the hero won it. {} none.
static func _boss_answer(boss: BossDef) -> Dictionary:
	if boss == null or boss.house_line == &"":
		return {}
	var flag := &""
	if boss.house_key != "":
		flag = StringName(boss_flag(boss.house_key))
		if flag == &"":
			return {}
	else:
		var fight := BOSS_MEMORY.last(boss.id)
		if fight == null or not fight.won:
			return {}
		flag = fight.mark
	return {"kind": boss.id, boss.house_field: flag, "line": boss.house_line}


## What `answer` (answers()) is about - its path, its module, its boss's flag; "" nothing.
static func what_of(answer: Dictionary) -> String:
	for key: String in answer:
		if key not in ["kind", "tier", "line"]:
			return str(answer[key])
	return ""


## The summary's line of tier `tier`'s path `path` (HOUSE_PATH_*).
static func path_line(path: StringName, tier: int) -> StringName:
	return StringName("HOUSE_PATH_" + _path_tail(path, tier))


## §8ц.8: the door's sign of a path closed, short («ЛЕСТНИЦА: НА ПРОФИЛАКТИКЕ», HOUSE_DOOR_*).
## `read` - Strings.of the hint over it, Strings.world its stencil.
static func closed_sign(path: StringName, tier: int, read: Callable = Strings.of) -> String:
	return read.call(StringName("HOUSE_DOOR_" + _path_tail(path, tier)))


## The keys' tail of `path` on `tier` (TierDef.house_paths): tier 1's its own name, tiers 2-3 and the roof
## tier 2's (T2_<record path>), tier 4's T4_<its name> («Партер», «Парадные», «Изнанка»).
static func _path_tail(path: StringName, tier: int) -> String:
	var tails := Tiers.def(tier).house_paths
	return tails[path] if tails.has(path) else String(path).to_upper()


## §8ц.8: the boss the last run in the window reached (the room of a boss it entered says so: reach); tier 1's
## with no run kept.
static func last_boss() -> StringName:
	var all := runs()
	if all.is_empty():
		return Tiers.first_boss()
	return StringName((all[all.size() - 1] as Dictionary).get("boss", String(Tiers.first_boss())))


# --- the run's count ---------------------------------------------------------------------

## The run begins: its counters from nothing.
func begin_run() -> void:
	counting = {"paths": {}, "shots": {}, "boss": String(Tiers.first_boss())}
	_counting_on = true
	if not Events.path_chosen.is_connected(_on_path_chosen):
		Events.path_chosen.connect(_on_path_chosen)
	if not Events.drum_fired.is_connected(_on_drum_fired):
		Events.drum_fired.connect(_on_drum_fired)


## The run ended (won, died, quit): its counters kept (with the house on).
func end_run() -> void:
	if not _counting_on:
		return
	_counting_on = false
	if enabled():
		keep_run(counting)


## §8ц.8: the run reached `boss`'s fight (its room, as it is entered).
func reach(boss: StringName) -> void:
	if _counting_on:
		counting["boss"] = String(boss)


## The tier the path was chosen on (the director's).
var tier_now: int = 1


func _on_path_chosen(path: StringName) -> void:
	if not _counting_on:
		return
	var paths: Dictionary = counting["paths"]
	var on: Dictionary = paths.get(str(tier_now), {})
	on[String(path)] = int(on.get(String(path), 0)) + 1
	paths[str(tier_now)] = on


func _on_drum_fired(result: ShotResult) -> void:
	if not _counting_on:
		return
	var module := result.module
	# A module fired (no misfire, no glitch, no step), not the starting one.
	if module == ModuleDb.NONE or module == IMPULSE or result.outcome != Drum.OUT_MODULE:
		return
	var shots: Dictionary = counting["shots"]
	shots[String(module)] = int(shots.get(String(module), 0)) + 1
