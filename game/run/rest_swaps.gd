## «Перемена», a rest room's action (§8л.13): one upgrade taken given up whole for a choice of three,
## the new card a level under (level_after). `rest/swap_per_run` a run, +1 by the teacher's notebook
## (TeacherTasks.swap_bonus); the moonshiner's swap (§8ш.3) apart. No class_name: preload it.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"rest/swap_per_run": 1.0,
}
## The teacher's perk «Перемена» was a card: a save that holds it gets +1 swap.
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
