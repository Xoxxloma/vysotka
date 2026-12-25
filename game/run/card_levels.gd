## Rules §8яь: the cards' levels 1-3 - a choice brings a card new at 1 or a held one a level up;
## its numbers by level are its knobs' (`<knob>_l2`, `<knob>_l3`; Upgrades.leveled).
## No class_name: preload("res://run/card_levels.gd") (Upgrades.LEVELS).
extends "res://run/card_stage.gd"

## The top level of every card.
const TOP := 3
const TUNING: Dictionary[StringName, float] = {
	## The rarity's guarantees become a level: a choice in a risky
	## room (the flats' extra elite, a decree's room) and on the stairs after a boss
	## brings its cards this many levels higher (a held card +2, a new one at 2).
	&"level/risk_step": 1.0,
	## The first tier's choices bring no card higher (TierDef.card_cap): a taken one comes no more, nothing raises it.
	&"level/tier1_cap": 1.0,
	## The cards more a risky room's choice has there: no level to give (TierDef.risk_cards).
	&"level/tier1_risk_cards": 1.0,
	## The fists' damage the cards add for good («Карепин»; «Неваляшка»'s stand adds none) -
	## at most this share (the game's, the power in it). The psychosis' own is psy/fists_max.
	&"upgrade/fists_max": 0.7,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	register_stage()


## The most the cards add to the fists' damage (`upgrade/fists_max`, a share).
static func fists_max() -> float:
	return maxf(tuned(&"upgrade/fists_max"), 0.0)


## True for a card with levels: an upgrade of the run (StyleCards'); a rung, a crossing, a teacher's perk none.
static func has_levels(id: StringName) -> bool:
	if TeacherTasks.is_perk(id) or StyleCards.is_rung(id) or StyleCards.crossings().has(id):
		return false
	return StyleCards.has(id)


## How high card `id` may grow at `at` (the stage; -1 now): 1 for one with no levels
## (a rung, a crossing, a teacher's perk). §8яь.5 by stage: 0 every card to 1, a style's verb
## (its row's "verb", StyleCards.is_verb) to 2; 1-2 every card to 2, the rungs from 2; 3 the verbs and the neutral to 3;
## 4 the crossings, every card to 3.
static func cap(id: StringName, at: int = -1) -> int:
	if not has_levels(id):
		return 1
	var now := stage() if at < 0 else at
	var verb := StyleCards.is_verb(id)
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


## §8яь.3: the level the choices of `run`'s tier bring a card to at most (its TierDef.card_cap; TOP where it has none).
## A run the debug start lays on a later tier is read as there already.
static func tier_cap(run: RunState) -> int:
	if run == null:
		return TOP
	var knob := _tier(run).card_cap
	return clampi(roundi(tuned(knob)), 1, TOP) if knob != &"" else TOP


## §8яь.3: the cards more a risky room's choice has in `run`'s tier (its TierDef.risk_cards; 0 where it has none).
static func risk_cards(run: RunState) -> int:
	if run == null:
		return 0
	var knob := _tier(run).risk_cards
	return maxi(roundi(tuned(knob)), 0) if knob != &"" else 0


static func _tier(run: RunState) -> TierDef:
	return Tiers.def(maxi(run.level, Tiers.start_tier()))


## The level card `id` held at `held` (0 new) comes at in a choice - one up and
## `step` more, never past its cap nor `most` (the tier's, tier_cap); a card with no levels 1.
static func offer_level(id: StringName, held: int, step: int = 0, most: int = TOP) -> int:
	if not has_levels(id):
		return 1
	return clampi(held + 1 + maxi(step, 0), 1, maxi(mini(cap(id), most), held + 1))
