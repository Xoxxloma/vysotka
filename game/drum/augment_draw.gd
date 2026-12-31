## What a choice of augmentations brings (rules §8яяг): the run is played with one chamber, and every card is a passive of
## that chamber's own - a new one, or one the drum holds a level up. Every choice draws here: an elite's, the one after a
## tier's first fight, the residents'.
class_name AugmentDraw
extends RefCounted

const LEVELS := preload("res://drum/module_levels.gd")
const SHUFFLE := preload("res://core/shuffle.gd")

const TUNING: Dictionary[StringName, float] = {
	## Each card of a choice of augmentations comes flashed (Drum.flash) with this chance; one of them is always clean.
	&"aug/flash_chance": 0.5,
}


## The `count` cards of a choice for `drum`, different ones, from `rng`: with an empty chamber one new, one a level up and
## the third either as likely; a full drum's one new and the others a level up. What a kind lacks the other brings, so on
## the first tier, where nothing grows, all are new.
static func offer(drum: Drum, rng: RandomNumberGenerator, count: int = 3) -> Array[StringName]:
	var fresh_ones := fresh(drum)
	var raises := drum.module_ids().filter(func(id: StringName) -> bool: return LEVELS.can_raise(drum, id))
	SHUFFLE.in_place(fresh_ones, rng)
	SHUFFLE.in_place(raises, rng)
	var most := 1 + (rng.randi_range(0, 1) if drum.has_empty() else 0)
	var out := fresh_ones.slice(0, maxi(most, count - raises.size()))
	out.append_array(raises.slice(0, count - out.size()))
	# The order of the cards tells nothing of their kind.
	SHUFFLE.in_place(out, rng)
	return out


## The `count` cards of a choice with no level in it (an exchange, the radio's wave): new ones, different, from `rng`.
static func offer_new(drum: Drum, rng: RandomNumberGenerator, count: int) -> Array[StringName]:
	var out := fresh(drum)
	SHUFFLE.in_place(out, rng)
	return out.slice(0, count)


## Which cards of the choice `ids` come flashed: each with `aug/flash_chance` from `rng`; all of them - one, any of them
## alike, is clean after all, so a single card always is. A boss's trophy never is.
static func flashed(ids: Array[StringName], rng: RandomNumberGenerator) -> Array[StringName]:
	var chance := Tuning.f(&"aug/flash_chance", TUNING[&"aug/flash_chance"])
	var out := ids.filter(func(id: StringName) -> bool: return not ModuleDb.is_trophy(id) and rng.randf() < chance)
	if not out.is_empty() and out.size() == ids.size():
		out.remove_at(rng.randi_range(0, out.size() - 1))
	return out


## The own passives of `drum`'s chamber the drum has not got, but one that does nothing beside one it has.
static func fresh(drum: Drum) -> Array[StringName]:
	var chamber := drum.own_chamber()
	if chamber == ModuleDb.NONE:
		return [] as Array[StringName]
	var held := drum.module_ids()
	return ModuleDb.own_passives(chamber).filter(func(id: StringName) -> bool:
		return not held.has(id) and not held.any(func(other: StringName) -> bool: return _apart(id, other)))


## One of the two names the other as what it is not offered with (ModuleDef.not_with).
static func _apart(one: StringName, other: StringName) -> bool:
	return ModuleDb.get_def(one).not_with.has(other) or ModuleDb.get_def(other).not_with.has(one)


## The chambers of `drum` holding what the storekeeper takes (§8ш.3): an augmentation, never the run's own chamber.
static func chambers_held(drum: Drum) -> Array[int]:
	var out: Array[int] = []
	for slot in drum.slots():
		if drum.can_exchange(slot.place, Drum.EMPTY):
			out.append(slot.place)
	return out
