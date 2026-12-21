## Rules §8ц with the critic's §8ц.7 (task 21, idea 8; the author's task 9): the
## house remembers. Between runs the Housekeeper learns the hero's habits and
## answers in the next run - 1-3 changes, each seen (the summary at the
## shelter's door, room 1's board). The save keeps counters and flags only, in
## meta.cfg's section "house": the last `house/window` runs' counters (the
## paths chosen at the forks by tier, the shots of the modules chosen - never
## the starting «Импульс») and the last fights' flags (the Trio's head she fell
## under, the Brigade's formation that hurt most). As a node (the director's)
## it counts the run in progress and keeps it when the run ends.
class_name HouseMemory
extends Node

const SECTION := "house"
const RUNS_KEY := "runs"
const TRIO_KEY := "trio_head"
const BRIGADE_KEY := "brigade_form"
## The answers' kinds.
const PATH := &"path"
const GUARD := &"guard"
const TRIO := &"trio"
const BRIGADE := &"brigade"
## §8ц.8 (the critic): one boss's answer a run - the boss the last run reached
## (TRIO or BRIGADE, its record's "boss"), last in the order.
const BOSS := &"boss"
## The order answers are taken in past house/max_answers.
const ORDER: Array[StringName] = [PATH, GUARD, PATH, BOSS]
## The answers carried out so far (the slices of idea 8: A paths, B guards, C bosses).
const READY: Array[StringName] = [PATH, GUARD, BOSS]
## The starting module (never counted, task 9).
const IMPULSE := &"wave"
## §8ц.3: the modules a guard answers.
const GUARDED: Array[StringName] = [&"stun", &"chain", &"arson", &"lunge", &"heartburst", &"casing"]
## The Trio's heads as her persona's and the lines' names.
const HEADS: Dictionary[StringName, String] = {&"cook": "COOK", &"cleaner": "CLEANER", &"concierge": "WARDEN"}
const TUNING: Dictionary[StringName, float] = {
	## §8ц.5: 1, the house remembers and answers; 0, off (TestCase).
	&"house/enabled": 1.0,
	&"house/window": 3.0,
	&"house/max_answers": 3.0,
	&"house/guard_share": 0.3,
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


static func enabled() -> bool:
	return tuned(&"house/enabled") >= 0.5


# --- the save ------------------------------------------------------------------------

## The window's runs (oldest first), each {"paths": {tier: {path: n}}, "shots": {module: n}}.
static func runs() -> Array:
	return MetaStore.house_value(RUNS_KEY, []) as Array


## The Trio's head she fell under in the last fight ("" none); the Brigade's
## formation that hurt most in the last fight with it ("" none).
static func trio_head() -> String:
	return String(MetaStore.house_value(TRIO_KEY, ""))


static func brigade_form() -> String:
	return String(MetaStore.house_value(BRIGADE_KEY, ""))


## F1 «сбросить память дома».
static func wipe() -> void:
	MetaStore.house_wipe()


## A run's counters kept: the window's last `house/window`.
static func keep_run(record: Dictionary) -> void:
	var all := runs()
	all.append(record.duplicate(true))
	var window := maxi(roundi(tuned(&"house/window")), 1)
	while all.size() > window:
		all.pop_front()
	MetaStore.set_house_value(RUNS_KEY, all)


static func keep_trio(head: String) -> void:
	MetaStore.set_house_value(TRIO_KEY, head)


static func keep_brigade(form: String) -> void:
	MetaStore.set_house_value(BRIGADE_KEY, form)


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
## house/max_answers: [{kind, tier?, path?, module?, head?, form?, line}].
## `tiers`: the tiers the run may go through; `brigade`: the run may meet it.
static func answers(tiers: int, brigade: bool) -> Array[Dictionary]:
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
				# §8ц.8: the boss the last run reached - its answer, none without its flag.
				if last_boss() == BRIGADE:
					var form := brigade_form()
					if brigade and form != "":
						out.append({"kind": BRIGADE, "form": StringName(form), "line": &"HOUSE_BOSS2"})
				else:
					var head := trio_head()
					if head != "":
						out.append({"kind": TRIO, "head": StringName(head), "line": &"HOUSE_BOSS1"})
	return out


## Task 105.4 (the scriptwriter's 105.16): tier 4's paths in its keys (HOUSE_PATH_T4_*,
## HOUSE_DOOR_T4_*) - «Театр», «Парадные», «Изнанка». Tier 3 has no keys of its own: tier 2's.
const T4_PATHS: Dictionary[StringName, String] = {&"stairs": "THEATRE", &"flats": "PARADE", &"vent": "BACKSTAGE"}


## The summary's line of tier `tier`'s path `path` (HOUSE_PATH_*).
static func path_line(path: StringName, tier: int) -> StringName:
	return StringName("HOUSE_PATH_" + _path_tail(path, tier))


## §8ц.8: the door's sign of a path closed, short («ЛЕСТНИЦА: НА ПРОФИЛАКТИКЕ», HOUSE_DOOR_*).
static func closed_sign(path: StringName, tier: int) -> String:
	return Strings.of(StringName("HOUSE_DOOR_" + _path_tail(path, tier)))


## The keys' tail of `path` on `tier`: tier 1's own, tiers 2-3 tier 2's (T2_<record path>),
## tier 4's T4_<its name> (the roof's as tier 2's).
static func _path_tail(path: StringName, tier: int) -> String:
	if tier >= 4 and not Tiers.is_roof(tier) and T4_PATHS.has(path):
		return "T4_" + T4_PATHS[path]
	if tier >= 2:
		return "T2_" + Tiers.record_path(path, 2).to_upper()
	return String(path).to_upper()


## §8ц.8: the boss the last run in the window reached (BRIGADE its hall, else
## TRIO: tier 1 or her fight); TRIO with no run kept.
static func last_boss() -> StringName:
	var all := runs()
	if all.is_empty():
		return TRIO
	return StringName((all[all.size() - 1] as Dictionary).get("boss", String(TRIO)))


# --- the run's count ---------------------------------------------------------------------

## The run begins: its counters from nothing.
func begin_run() -> void:
	counting = {"paths": {}, "shots": {}, "boss": String(TRIO)}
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


## §8ц.8: the run reached `boss`'s fight (the director, at the Brigade's hall).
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


func _on_drum_fired(result: Dictionary) -> void:
	if not _counting_on:
		return
	var module := StringName(result.get("module", ModuleDb.NONE))
	# A module fired (no misfire, no glitch, no step), not the starting one.
	if module == ModuleDb.NONE or module == IMPULSE or StringName(result.get("outcome", &"")) != Drum.OUT_MODULE:
		return
	var shots: Dictionary = counting["shots"]
	shots[String(module)] = int(shots.get(String(module), 0)) + 1
