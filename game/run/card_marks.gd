## Rules §8яс: the style marks of the run's cards (docs/catalog.md's «Стили»; the neutral ones
## and a boss's trophy none, §8яф.5), the styles' step and the cards' power (§8ян.7). A model under the
## drum: its choices read a module's style and the step here; the cards, their caps (TierRewards) and the
## dash's strips read the power. class_name for F1 (register_every_knob: TUNING).
class_name CardMarks
extends RefCounted

## §8яс.14: the step of the styles - 1 the marks and the choices; 2 the new cards, the rungs,
## the crossings, step 2's augments (ModuleDb.passive_ids), no caps (TierRewards).
const STEP_KEY := &"upgrade/styles_step"
## Rules §8ян.7: each upgrade's gain × this (Upgrades.powered); 1 - the catalog's numbers.
const POWER := &"upgrade/power"
const TUNING: Dictionary[StringName, float] = {STEP_KEY: 2.0, POWER: 1.5}

## The marks («Помеха» the shooter's, «Манекен» the agile's, «Керогаз» the heavyweight's,
## «Панцирь» neutral). Not here: the neutral ones (serum, thrust, nanorem, servo; casing,
## slowtime, screen; dezhurny, peremena). §8яу.17: the psychosis ones Псих's.
const STYLE_OF: Dictionary[StringName, StringName] = {
	# Тяжеловес: upgrades, augmentations, the teacher's perk.
	&"karepin": &"heavy", &"windup": &"heavy", &"hydraulics": &"heavy", &"damper": &"heavy",
	&"wave": &"heavy", &"arson": &"heavy", &"harpoon": &"heavy", &"chapaev": &"heavy", &"utilizer": &"heavy", &"thorns": &"heavy",
	&"shpargalka": &"heavy",
	# Ловкач.
	&"reflex": &"agile", &"synapse": &"agile", &"tupolin": &"agile", &"chronotrail": &"agile", &"hard_landing": &"agile",
	&"lunge": &"agile", &"decoy": &"agile", &"kinetic": &"agile", &"nozzle": &"agile", &"counter": &"agile",
	# Стрелок; §8яс.11 (step 2): its chambers «Дублёр», «Рикошет» too.
	&"tsiatim": &"shooter", &"recuperator": &"shooter",
	&"chain": &"shooter", &"stun": &"shooter", &"rail": &"shooter", &"five_year": &"shooter",
	&"otlichnik": &"shooter",
	&"doubler": &"shooter", &"ricochet": &"shooter",
	# Псих (§8яу.17, 19): the old psychosis cards, its augmentations, the teacher's perk.
	&"nobrakes": &"psych", &"n7": &"psych",
	&"heartburst": &"psych", &"white_noise": &"psych", &"neverov_break": &"psych", &"vent": &"psych", &"whisper": &"psych",
	&"konspekt": &"psych",
}


static func step() -> int:
	return 2 if Tuning.f(STEP_KEY, TUNING[STEP_KEY]) >= 1.5 else 1


## upgrade/power now, never under 0.
static func power() -> float:
	return maxf(Tuning.f(POWER, TUNING[POWER]), 0.0)


## Its knobs in F1 from the first frame (Upgrades.register).
static func register() -> void:
	for key: StringName in TUNING:
		Tuning.f(key, TUNING[key])


## The mark of card `id`, &"" for none.
static func style_of(id: StringName) -> StringName:
	return STYLE_OF.get(id, &"")


## §8яс.4-5: one card of `style` out of `bag` (taken out of it), drawn by `rng`; each card's
## style by `style_of_id` (id -> StringName). &"" - and no draw - with no style or none of it
## in the bag.
static func draw_one(bag: Array[StringName], style: StringName, rng: RandomNumberGenerator, style_of_id: Callable) -> StringName:
	if style == &"":
		return &""
	var of_style: Array[StringName] = []
	for id: StringName in bag:
		if style_of_id.call(id) == style:
			of_style.append(id)
	if of_style.is_empty():
		return &""
	var picked := of_style[rng.randi_range(0, of_style.size() - 1)]
	bag.erase(picked)
	return picked
