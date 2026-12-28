## What a choice of augmentations brings (rules §8яяг): the run is played with one chamber, so no choice has another one
## that fires. A place of it is the chamber's own - a passive of its own or its next level; the others are the common
## passives, the ones held a level up among them. Every choice draws here: an elite's, the storekeeper's, the radio's, the
## one after the run's first fight.
class_name AugmentDraw
extends RefCounted

const LEVELS := preload("res://drum/module_levels.gd")
const OVERCLOCK := preload("res://drum/overclock.gd")
const MARKS := preload("res://run/card_marks.gd")
const SHUFFLE := preload("res://core/shuffle.gd")
const TUNING: Dictionary[StringName, float] = {
	## The places of a choice that are the chamber's own.
	&"aug/own_places": 1.0,
	## The chance such a place brings one of the chamber's own passives; else the chamber's next level. Where one of
	## the two has nothing to bring, the other.
	&"aug/own_passive": 0.65,
	## With this many of the chamber's own passives in the drum no choice brings one more, the early one (own()) apart.
	&"aug/own_most": 3.0,
}
## The common passives no choice brings: the prick's and the phantoms' two, the thorns, the overclock's break.
const SHELVED: Array[StringName] = [Augments.VENT, Augments.WHISPER, Augments.THORNS, Augments.NEVEROV_BREAK]


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The `count` augments of a choice for `drum`, different ones, from `rng`; fewer when there are no more.
## `leading` (Styles.leading): `slots` places of the common ones go to that style while it has any (&"" none).
## `overclock_chance`: the chamber's next level comes overclocked too with it, its id then in `overclocked`.
## `only` (Styles.modules_only): a run of one style - no common one of another. `raises` false: nothing the drum
## holds comes a level up (an exchange, a tier that raises nothing).
static func offer(drum: Drum, rng: RandomNumberGenerator, count: int = 3, leading: StringName = &"", slots: int = 1, overclock_chance: float = 0.0, overclocked: Array[StringName] = [], only: StringName = &"", raises: bool = true) -> Array[StringName]:
	var chamber := chamber_of(drum)
	var out: Array[StringName] = []
	for place in mini(roundi(tuned(&"aug/own_places")), count):
		var mine := _own_card(drum, chamber, out, raises, rng)
		if mine != ModuleDb.NONE:
			out.append(mine)
	var rest: Array[StringName] = []
	for id in commons(only):
		if not drum.module_ids().has(id) or (raises and LEVELS.can_raise(drum, id)):
			rest.append(id)
	for slot in mini(slots, count - out.size()):
		var lead := MARKS.draw_one(rest, leading, rng, ModuleDb.style_of)
		if lead != &"":
			out.append(lead)
	while out.size() < count and not rest.is_empty():
		out.append(rest.pop_at(rng.randi_range(0, rest.size() - 1)))
	# The common ones are few: their places left empty are the chamber's own too.
	while out.size() < count:
		var more := _own_card(drum, chamber, out, raises, rng)
		if more == ModuleDb.NONE:
			break
		out.append(more)
	# The order of the cards: not always the chamber's own first.
	SHUFFLE.in_place(out, rng)
	if overclock_chance > 0.0 and out.has(chamber) and not drum.is_overclocked(chamber):
		overclocked.append_array(OVERCLOCK.roll([chamber] as Array[StringName], overclock_chance, rng))
	return out


## The `count` own passives of `drum`'s chamber the drum has not got (the choice after the run's first fight).
static func own(drum: Drum, rng: RandomNumberGenerator, count: int = 3) -> Array[StringName]:
	var out := _own_left(drum, chamber_of(drum))
	SHUFFLE.in_place(out, rng)
	return out.slice(0, count)


## Every augment a choice of `drum` may bring that it has not got: its chamber's own ones (none past the most), then the
## common ones.
static func fresh(drum: Drum, only: StringName = &"") -> Array[StringName]:
	var chamber := chamber_of(drum)
	var held := drum.module_ids()
	return _own_open(drum, chamber) + commons(only).filter(func(id: StringName) -> bool: return not held.has(id))


## The chamber the run is played with: the drum's first module that fires; NONE for a drum with none.
static func chamber_of(drum: Drum) -> StringName:
	for id in drum.module_ids():
		if not ModuleDb.is_passive(id):
			return id
	return ModuleDb.NONE


## The common passives a choice may bring; in a run of style `only` (&"" any) that style's and
## the neutral ones.
static func commons(only: StringName = &"") -> Array[StringName]:
	return ModuleDb.passive_ids().filter(func(id: StringName) -> bool:
		return not SHELVED.has(id) and (only == &"" or ModuleDb.style_of(id) in [&"", only]))


## The chambers of `drum` holding what the storekeeper takes (§8ш.3): an augmentation, never the one chamber that fires.
static func chambers_held(drum: Drum) -> Array[int]:
	var out: Array[int] = []
	for chamber in drum.chamber_count():
		if drum.can_exchange(chamber, Drum.EMPTY):
			out.append(chamber)
	return out


## What an own place brings: one of `chamber`'s passives left, each as likely as another, or the chamber's next level;
## NONE when it has neither (a common one comes then). `drawn` - the cards already in the choice.
static func _own_card(drum: Drum, chamber: StringName, drawn: Array[StringName], raises: bool, rng: RandomNumberGenerator) -> StringName:
	var left := _own_open(drum, chamber).filter(func(id: StringName) -> bool: return not drawn.has(id))
	var level := raises and not drawn.has(chamber) and LEVELS.can_raise(drum, chamber)
	var passive := rng.randf() < tuned(&"aug/own_passive")
	if left.is_empty() or (level and not passive):
		return chamber if level else ModuleDb.NONE
	return left[rng.randi_range(0, left.size() - 1)]


## The own passives of `chamber` a choice may bring now: the ones left, none with `aug/own_most` of them held.
static func _own_open(drum: Drum, chamber: StringName) -> Array[StringName]:
	var held := drum.module_ids()
	var taken := ModuleDb.own_passives(chamber).filter(held.has).size() if chamber != ModuleDb.NONE else 0
	return _own_left(drum, chamber) if taken < roundi(tuned(&"aug/own_most")) else [] as Array[StringName]


static func _own_left(drum: Drum, chamber: StringName) -> Array[StringName]:
	if chamber == ModuleDb.NONE:
		return [] as Array[StringName]
	var held := drum.module_ids()
	return ModuleDb.own_passives(chamber).filter(func(id: StringName) -> bool: return not held.has(id))
