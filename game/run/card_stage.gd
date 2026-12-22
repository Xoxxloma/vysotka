## Rules §8яь.5, §8яю.2: the opening's stage 0-4 - how high the cards and the drum's modules
## may grow (stage()) and how strong the house is (house_stage()), from the save's wins and runs.
## A model under the drum: its modules' ceiling reads it here (module_cap). No class_name: preload.
##
## The cards' stage (§8яь.5), the higher of the wins and the runs:
##   0: the first run; 1: a win over the Trio; 2: over the Brigade, or the run `meta/unlock_runs_2`;
##   3: over tier 3's boss, or the run `meta/unlock_runs_3`; 4: over tier 4's, or `meta/unlock_runs_4`.
## The house's (§8яю.2): the wins alone (wins_stage()). Both are fixed at the shelter's door
## (begin_run: RunState.unlock_stage, house_stage); a run of one style takes STYLE_RUN_STAGE
## (§8яс.24). `meta/unlock_stage` (F1): -1 the save's, 0-4 that stage over both.
## The counters live in user://meta.cfg ([meta], §8л.7: MetaStore.count).
extends RefCounted

const STAGE_TOP := 4
const STAGE_KEY := &"meta/unlock_stage"
const STAGE_TUNING: Dictionary[StringName, float] = {
	## -1 the save's stage; 0-4 that one (a playtest's).
	STAGE_KEY: -1.0,
	## The runs that open stages 2, 3, 4 with no boss won.
	&"meta/unlock_runs_2": 10.0,
	&"meta/unlock_runs_3": 15.0,
	&"meta/unlock_runs_4": 20.0,
}
## The stage a run of one style takes (§8яс.24: its purchases «средняя»).
const STYLE_RUN_STAGE := 2
## [meta]'s counters (MetaStore.count): the runs begun, the wins over a tier's boss.
const RUNS := "runs"
const WINS := "wins_t%d"
const WINS_ROOF := "wins_roof"

## The style marks: a module with none is neutral (its ceiling 3 a stage earlier).
const MARKS := preload("res://run/card_marks.gd")
## A module's top level.
const MODULE_TOP := 3

## The run whose stage is fixed now (begin_run); none - the save's.
static var _run: WeakRef = null


static func _stage_knob(key: StringName) -> float:
	return Tuning.f(key, STAGE_TUNING[key])


static func register_stage() -> void:
	for key: StringName in STAGE_TUNING:
		_stage_knob(key)


## The cards' stage now: `meta/unlock_stage` when set (0-4), else the run's fixed at its
## door, else the save's.
static func stage() -> int:
	var forced := roundi(_stage_knob(STAGE_KEY))
	if forced >= 0:
		return mini(forced, STAGE_TOP)
	var run: RunState = _run.get_ref() if _run != null else null
	if run != null and run.unlock_stage >= 0:
		return run.unlock_stage
	return saved_stage()


## The house's stage now (house_stage.gd): `meta/unlock_stage` when set (0-4), else the
## run's fixed at its door, else the save's wins (wins_stage()).
static func house_stage() -> int:
	var forced := roundi(_stage_knob(STAGE_KEY))
	if forced >= 0:
		return mini(forced, STAGE_TOP)
	var run: RunState = _run.get_ref() if _run != null else null
	if run != null and run.house_stage >= 0:
		return run.house_stage
	return wins_stage()


## R-106 (§8яь.5): a save of before the counters - no `runs`, no wins - counts the bosses
## below the tier it reached as won: tier 2 the Trio (wins_t1 1), tier 3 the Brigade too
## (wins_t2 1). Written once (then the keys are there); the runs from 0. True when it wrote.
static func carry_old_save() -> bool:
	if MetaStore.has_any_count([RUNS, WINS_ROOF, WINS % 1, WINS % 2, WINS % 3, WINS % 4]):
		return false
	var won := {}
	for tier in range(1, mini(MetaStore.tier_reached(), 3)):
		won[WINS % tier] = 1
	if won.is_empty():
		return false
	MetaStore.set_counts(won)
	return true


## The stage the save has opened for the cards: the wins, the runs (the next of the runs
## begun) - the higher of the two.
static func saved_stage(runs: int = -1) -> int:
	var out := wins_stage()
	var count := runs if runs >= 0 else MetaStore.count(RUNS)
	for at in range(2, STAGE_TOP + 1):
		if count >= roundi(_stage_knob(StringName("meta/unlock_runs_%d" % at))):
			out = maxi(out, at)
	return out


## The stage the save's wins alone have opened (the house's, §8яю.2): the highest tier whose
## boss was ever won - the Trio 1, the Brigade 2, the Kadrovik 3, tier 4's 4.
static func wins_stage() -> int:
	carry_old_save()
	var out := 0
	for tier in range(1, STAGE_TOP + 1):
		if MetaStore.count(WINS % tier) > 0:
			out = tier
	return out


## The shelter's door of `run` (once a run): one more run counted, its stage fixed;
## `stages` [cards', house's] in place of the save's - §8яс.24а's preset «15 забегов».
static func begin_run(run: RunState, stages: Array[int] = []) -> void:
	if run == null:
		return
	carry_old_save()
	MetaStore.add_count(RUNS)
	run.unlock_stage = STYLE_RUN_STAGE if run.style_only != &"" else saved_stage()
	run.house_stage = STYLE_RUN_STAGE if run.style_only != &"" else wins_stage()
	if stages.size() == 2:
		run.unlock_stage = stages[0]
		run.house_stage = stages[1]
	_run = weakref(run)


## A boss of tier `tier` down (the roof's core: `roof` true) - kept in the save.
static func note_win(tier: int, roof: bool = false) -> void:
	MetaStore.add_count(WINS_ROOF if roof else WINS % clampi(tier, 1, 9))


## The run's summary (UnlockNote): the stage `run` began at and the one the next run begins
## at - what it opened between them (a run of one style none: its stage was the preset's).
static func summary(run: RunState) -> Dictionary:
	var to := saved_stage(MetaStore.count(RUNS) + 1)
	var from := run.unlock_stage if run != null and run.unlock_stage >= 0 and run.style_only == &"" else to
	return {"unlock_from": mini(from, to), "unlock_to": to}


## §8яу.56-58: how high module `id` may grow at `at` (the stage; -1 now) - the cards' curve:
## 1 at 0 (no module is a verb), 2 at 1-2, 3 at 3 for a neutral one (no style's mark), 3 at 4.
static func module_cap(id: StringName, at: int = -1) -> int:
	var now := stage() if at < 0 else at
	match now:
		0:
			return 1
		1, 2:
			return 2
		3:
			return MODULE_TOP if MARKS.style_of(id) == &"" else 2
	return MODULE_TOP
