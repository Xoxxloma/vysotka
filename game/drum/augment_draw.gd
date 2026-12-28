## What a choice of augmentations brings (rules §8яяг): the run is played with one chamber, and every card is a passive of
## that chamber's own - a new one, or one the drum holds a level up. Every choice draws here: an elite's, the one after a
## tier's first fight, the residents'.
class_name AugmentDraw
extends RefCounted

const LEVELS := preload("res://drum/module_levels.gd")
const SHUFFLE := preload("res://core/shuffle.gd")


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


## The own passives of `drum`'s chamber the drum has not got, but one that does nothing beside one it has.
static func fresh(drum: Drum) -> Array[StringName]:
	var chamber := chamber_of(drum)
	if chamber == ModuleDb.NONE:
		return [] as Array[StringName]
	var held := drum.module_ids()
	return ModuleDb.own_passives(chamber).filter(func(id: StringName) -> bool:
		return not held.has(id) and not held.any(func(other: StringName) -> bool: return _apart(id, other)))


## One of the two names the other as what it is not offered with (ModuleDef.not_with).
static func _apart(one: StringName, other: StringName) -> bool:
	return ModuleDb.get_def(one).not_with.has(other) or ModuleDb.get_def(other).not_with.has(one)


## The chamber the run is played with: the drum's first module that fires; NONE for a drum with none.
static func chamber_of(drum: Drum) -> StringName:
	for id in drum.module_ids():
		if not ModuleDb.is_passive(id):
			return id
	return ModuleDb.NONE


## The chambers of `drum` holding what the storekeeper takes (§8ш.3): an augmentation, never the one chamber that fires.
static func chambers_held(drum: Drum) -> Array[int]:
	var out: Array[int] = []
	for chamber in drum.chamber_count():
		if drum.can_exchange(chamber, Drum.EMPTY):
			out.append(chamber)
	return out
