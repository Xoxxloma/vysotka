## Task 67.2 (the author: «карту учителя замена - я бы сделал как просто возможность n
## раз за забег поменять перк в комнате отдыха а не делал бы ее картой»; the critic's
## 67.2): «Перемена» is no card any more - a rest room's action, «E — обменять
## улучшение»: one upgrade taken given up whole, a choice of three in its place
## (§8л.13), the new card a level under the one given up, never under 1 (level_after).
## A run has `rest/swap_per_run` 1 of them, +1 a test of the teacher's notebook that
## gives one (TeacherTasks.swap_bonus: page 2's, page 3's when it is sold). The
## moonshiner's swap (§8ш.3, task 65.13) is his own, once, apart from these.
## RunDirector's purchases part counts them. No class_name: preload("res://run/rest_swaps.gd").
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"rest/swap_per_run": 1.0,
}
## The old teacher's perk's id: a run that holds it (a save of before 67.2) - +1 swap.
const OLD_PERK := &"peremena"


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The swaps a run with the upgrades `taken` has in all: the base, the notebook's,
## the old perk's.
static func per_run(taken: Dictionary) -> int:
	var count := maxi(roundi(tuned(&"rest/swap_per_run")), 0) + TeacherTasks.swap_bonus()
	if int(taken.get(OLD_PERK, 0)) > 0:
		count += 1
	return count


## The level the new card comes at for one given up at `given` (1..3): one under, 1 at least.
static func level_after(given: int) -> int:
	return maxi(given - 1, 1)
