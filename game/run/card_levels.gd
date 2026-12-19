## Task 67 (docs/tasks/67_card_levels.md; design «Уровни карт (задание 67)»; the
## critic's table .logs/critic/t67/levels.csv): the cards' levels in place of the
## copies and the rarity. A card of the upgrades (the old ones, the styles' and the
## neutral ones) has levels 1-3: a choice brings it new at 1 or a held one a level
## up; taking it raises its level and takes no new place. Its numbers by level are
## its knobs' (`<knob>_l2`, `<knob>_l3`; the knob itself is level 1 - Upgrades.leveled).
## No levels: a rung, a crossing, a teacher's perk (taken once).
## How high a card may grow is opened between the runs (the author's stretched curve,
## the journal of task 67, 16.12): the stage 0-4 (stage()) -
##   0: the first run - every card to 1, a style's verb (VERBS) to 2;
##   1: the first win over the Trio - every card to 2;
##   2: the first win over the Brigade, or the 10th run - the styles' rungs;
##   3: the boss of tier 3 (§8яэ.2: its stub till the author's choice), or the 15th run - the verbs and the neutral to 3;
##   4: the boss of tier 4 (none yet), or the 20th run - the crossings, every card to 3.
## The wins and the runs live in user://meta.cfg ([meta], §8л.7: MetaStore.count);
## the runs counted from task 67 on (no counter before it). `meta/unlock_stage`
## (F1, tuning.cfg): -1 the save's, 0-4 that stage. A run's stage is fixed at the
## shelter's door (begin_run: RunState.unlock_stage); §8яс.24 a run of one style
## (its «средняя» preset) - stage 2.
## Task 80.4 (the author: «дом не должен крепнуть только из за забегов»): the house's
## growth (house_stage.gd) has its own stage, the wins' alone - house_stage(): the
## Trio 1, the Brigade 2, the Kadrovik 3, tier 4's boss 4 (wins_stage()); the 10th /
## 15th / 20th run opens the cards, never the house. Fixed at the same door
## (RunState.house_stage); a run of one style 2 as the cards'; `meta/unlock_stage`
## over both (F1's «play as stage N» - a player who has won that many bosses).
## No class_name: preload("res://run/card_levels.gd") (Upgrades.LEVELS).
extends RefCounted

## The top level of every card.
const TOP := 3
const STAGE_TOP := 4
const STAGE_KEY := &"meta/unlock_stage"
const TUNING: Dictionary[StringName, float] = {
	## -1 the save's stage; 0-4 that one (the author's playtest).
	STAGE_KEY: -1.0,
	## The runs that open stages 2, 3, 4 with no boss won (the 10th, 15th, 20th).
	&"meta/unlock_runs_2": 10.0,
	&"meta/unlock_runs_3": 15.0,
	&"meta/unlock_runs_4": 20.0,
	## The rarity's guarantees become a level (the critic's 67.1): a choice in a risky
	## room (the flats' extra elite, a decree's room) and on the stairs after a boss
	## brings its cards this many levels higher (a held card +2, a new one at 2).
	&"level/risk_step": 1.0,
	## «Допуск» (the teacher's, §8л): a card of a choice a level higher by this chance a step.
	&"level/blat_step": 0.05,
	## The critic's table («Карепин»: «весь урон кулака от карт ≤ +70%»): the fists' damage
	## the cards add for good - «Карепин» and «Неваляшка»'s stand together - at most this
	## share (the game's, the power in it). The psychosis' own is psy/fists_max.
	&"upgrade/fists_max": 0.7,
}
## The verb of each style (the critic's table, «глагол»): open to 2 from the first run.
const VERBS: Array[StringName] = [
	&"torsion", &"hammer", &"keen_eye", &"opening", &"clip", &"tsiatim", &"overload", &"nobrakes",
]
## The stage a run of one style takes (§8яс.24: its purchases «средняя»).
const STYLE_RUN_STAGE := 2
## [meta]'s counters (MetaStore.count): the runs begun, the wins over a tier's boss.
const RUNS := "runs"
const WINS := "wins_t%d"
const WINS_ROOF := "wins_roof"

## The run whose stage is fixed now (begin_run); none - the save's.
static var _run: WeakRef = null


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The most the cards add to the fists' damage (`upgrade/fists_max`, a share).
static func fists_max() -> float:
	return maxf(tuned(&"upgrade/fists_max"), 0.0)


## The room `upgrade/fists_max` leaves a card's fists `share` with «Карепин» at
## `karepin` (its level) taken first: «Неваляшка»'s stand gives no more than that.
static func fists_left(share: float, karepin: int) -> float:
	return clampf(share, 0.0, maxf(fists_max() - Upgrades.punch(karepin), 0.0))


## True for a card with levels: an upgrade of the run (Upgrades.ALL, StyleCards'
## offered ones); a rung, a crossing, a teacher's perk none.
static func has_levels(id: StringName) -> bool:
	if TeacherTasks.is_perk(id) or StyleCards.is_rung(id) or StyleCards.crossings().has(id):
		return false
	return Upgrades.ALL.has(id) or StyleCards.has(id)


## The stage now: `meta/unlock_stage` when set (0-4), else the run's fixed at its
## door, else the save's.
static func stage() -> int:
	var forced := roundi(tuned(STAGE_KEY))
	if forced >= 0:
		return mini(forced, STAGE_TOP)
	var run: RunState = _run.get_ref() if _run != null else null
	if run != null and run.unlock_stage >= 0:
		return run.unlock_stage
	return saved_stage()


## Task 80.4: the house's stage now (house_stage.gd) - `meta/unlock_stage` when set
## (0-4), else the run's fixed at its door, else the save's wins (wins_stage()).
static func house_stage() -> int:
	var forced := roundi(tuned(STAGE_KEY))
	if forced >= 0:
		return mini(forced, STAGE_TOP)
	var run: RunState = _run.get_ref() if _run != null else null
	if run != null and run.house_stage >= 0:
		return run.house_stage
	return wins_stage()


## R-106 (§8яь.5, the lead's (а)): a save of before the counters - no `runs`, no
## wins - counts the bosses below the tier it reached as won: tier 2 the Trio
## (wins_t1 1), tier 3 the Brigade too (wins_t2 1). Written once (then the keys are
## there); the runs from 0. True when it wrote.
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


## The stage the save has opened for the cards: the wins, the runs (the next of
## the runs begun) - the higher of the two.
static func saved_stage(runs: int = -1) -> int:
	var out := wins_stage()
	var count := runs if runs >= 0 else MetaStore.count(RUNS)
	for at in range(2, STAGE_TOP + 1):
		if count >= roundi(tuned(StringName("meta/unlock_runs_%d" % at))):
			out = maxi(out, at)
	return out


## Task 80.4: the stage the save's wins alone have opened (the house's): the highest
## tier whose boss was ever won - the Trio 1, the Brigade 2, the Kadrovik 3, tier 4's 4.
static func wins_stage() -> int:
	carry_old_save()
	var out := 0
	for tier in range(1, STAGE_TOP + 1):
		if MetaStore.count(WINS % tier) > 0:
			out = tier
	return out


## The shelter's door of `run` (once a run): one more run counted, its stage fixed.
static func begin_run(run: RunState) -> void:
	if run == null:
		return
	carry_old_save()
	MetaStore.add_count(RUNS)
	run.unlock_stage = STYLE_RUN_STAGE if run.style_only != &"" else saved_stage()
	run.house_stage = STYLE_RUN_STAGE if run.style_only != &"" else wins_stage()
	_run = weakref(run)


## A boss of tier `tier` down (the roof's core: `roof` true) - kept in the save.
static func note_win(tier: int, roof: bool = false) -> void:
	MetaStore.add_count(WINS_ROOF if roof else WINS % clampi(tier, 1, 9))


## How high card `id` may grow at `at` (the stage; -1 now): 1 for one with no levels.
static func cap(id: StringName, at: int = -1) -> int:
	if not has_levels(id):
		return 1
	var now := stage() if at < 0 else at
	var verb := VERBS.has(id)
	match now:
		0:
			return 2 if verb else 1
		1, 2:
			return 2
		3:
			return TOP if verb or Styles.style_of(id) == &"" else 2
	return TOP


## Task 67.3б (the drum's modules grow by levels, §8яу.56-58): how high module `id`
## may grow at `at` (the stage; -1 now) - the cards' curve: 1 at 0 (no module is a
## verb), 2 at 1-2, 3 at 3 for a neutral one (no style's mark), 3 at 4.
static func module_cap(id: StringName, at: int = -1) -> int:
	var now := stage() if at < 0 else at
	match now:
		0:
			return 1
		1, 2:
			return 2
		3:
			return TOP if Styles.style_of(id) == &"" else 2
	return TOP


## The styles' rungs come (stage 2 on).
static func rungs_open(at: int = -1) -> bool:
	return (stage() if at < 0 else at) >= 2


## The crossings come into the choices (stage 4).
static func crossings_open(at: int = -1) -> bool:
	return (stage() if at < 0 else at) >= STAGE_TOP


## The run's summary (game-developer-3's UnlockNote): the stage `run` began at and the
## one the next run begins at - what it opened between them (a run of one style none:
## its stage was the preset's).
static func summary(run: RunState) -> Dictionary:
	var to := saved_stage(MetaStore.count(RUNS) + 1)
	var from := run.unlock_stage if run != null and run.unlock_stage >= 0 and run.style_only == &"" else to
	return {"unlock_from": mini(from, to), "unlock_to": to}


## The level card `id` held at `held` (0 new) comes at in a choice - one up and
## `step` more, never past its cap; a card with no levels 1.
static func offer_level(id: StringName, held: int, step: int = 0) -> int:
	if not has_levels(id):
		return 1
	return clampi(held + 1 + maxi(step, 0), 1, maxi(cap(id), held + 1))
