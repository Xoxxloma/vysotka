## The traits of a balance knob (docs/engineering.md §5.5, §14 П9): declared by the knob's owner beside its TUNING
## (KNOB_TRAITS: key -> trait) and read by the systems that treat such knobs alike - a tier scales an enemy's health
## and blows, a card's level grows its numbers, the drum's reach widens a range - with no list of knob names of
## their own. One trait a knob. Only the names live here: how the systems find the owners' KNOB_TRAITS (with F1's
## knobs, no register() call) comes with the first reader.
class_name Knob
extends RefCounted

## None: a knob with no trait.
const NONE := &""
## A tier scales it as an enemy's health / as an enemy's blow (§8с.6, §8ях.2).
const TIER_HP := &"tier_hp"
const TIER_DAMAGE := &"tier_damage"
## A boss's health: the house's stage grows it (§8яю, HouseStage).
const BOSS_HP := &"boss_hp"
## A module's metres - a reach, a range, a radius, a width (no angle): «Дальнобой» lengthens it (ShooterEffects).
const REACH := &"reach"
## A card's level grows it (upgrade/power at 1.5): ADD the number × power; COUNT the same, rounded; WHOLE the same,
## whole ones only; UP a factor's part over 1 × power; DOWN a factor's part under 1 × power; RANGE the reach over the
## fists' base.
const CARD_ADD := &"card_add"
const CARD_COUNT := &"card_count"
const CARD_WHOLE := &"card_whole"
const CARD_UP := &"card_up"
const CARD_DOWN := &"card_down"
const CARD_RANGE := &"card_range"

## Every trait above but NONE, once.
const ALL: Array[StringName] = [
	TIER_HP, TIER_DAMAGE, BOSS_HP, REACH, CARD_ADD, CARD_COUNT, CARD_WHOLE, CARD_UP, CARD_DOWN, CARD_RANGE,
]
