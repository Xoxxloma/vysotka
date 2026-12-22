## Rules §8яь (the cards' levels): a card of the upgrades (the old ones, the styles' and the
## neutral ones) has levels 1-3, a choice brings it new at 1 or a held one a level up; its
## numbers by level are its knobs' (`<knob>_l2`, `<knob>_l3`; Upgrades.leveled). No levels: a
## rung, a crossing, a teacher's perk. How high a card may grow at each stage of the opening
## (card_stage.gd, its model under the drum; §8яь.5):
##   0: every card to 1, a style's verb (VERBS) to 2; 1-2: every card to 2, the rungs from 2;
##   3: the verbs and the neutral to 3; 4: the crossings, every card to 3.
## No class_name: preload("res://run/card_levels.gd") (Upgrades.LEVELS).
extends "res://run/card_stage.gd"

## The top level of every card.
const TOP := 3
const TUNING: Dictionary[StringName, float] = {
	## The rarity's guarantees become a level (the critic's 67.1): a choice in a risky
	## room (the flats' extra elite, a decree's room) and on the stairs after a boss
	## brings its cards this many levels higher (a held card +2, a new one at 2).
	&"level/risk_step": 1.0,
	## «Допуск» (the teacher's, §8л): a card of a choice a level higher by this chance a step.
	&"level/blat_step": 0.05,
	## The critic's table («Карепин»: «весь урон кулака от карт ≤ +70%»): the fists' damage
	## the cards add for good - «Карепин» (task 81.3: «Неваляшка»'s stand adds none now) - at
	## most this share (the game's, the power in it). The psychosis' own is psy/fists_max.
	&"upgrade/fists_max": 0.7,
}
## The verb of each style (the critic's table, «глагол»): open to 2 from the first run.
const VERBS: Array[StringName] = [
	&"torsion", &"hammer", &"keen_eye", &"opening", &"clip", &"tsiatim", &"overload", &"nobrakes",
]


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	register_stage()


## The most the cards add to the fists' damage (`upgrade/fists_max`, a share).
static func fists_max() -> float:
	return maxf(tuned(&"upgrade/fists_max"), 0.0)


## True for a card with levels: an upgrade of the run (Upgrades.ALL, StyleCards'
## offered ones); a rung, a crossing, a teacher's perk none.
static func has_levels(id: StringName) -> bool:
	if TeacherTasks.is_perk(id) or StyleCards.is_rung(id) or StyleCards.crossings().has(id):
		return false
	return Upgrades.ALL.has(id) or StyleCards.has(id)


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


## The styles' rungs come (stage 2 on).
static func rungs_open(at: int = -1) -> bool:
	return (stage() if at < 0 else at) >= 2


## The crossings come into the choices (stage 4).
static func crossings_open(at: int = -1) -> bool:
	return (stage() if at < 0 else at) >= STAGE_TOP


## The level card `id` held at `held` (0 new) comes at in a choice - one up and
## `step` more, never past its cap; a card with no levels 1.
static func offer_level(id: StringName, held: int, step: int = 0) -> int:
	if not has_levels(id):
		return 1
	return clampi(held + 1 + maxi(step, 0), 1, maxi(cap(id), held + 1))
