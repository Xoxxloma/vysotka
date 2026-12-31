## The house shown between the tiers (docs/tasks/139_tower_between_tiers.md): the run's call for it and the ways up the
## player has seen - whole the first time, short after. Kept apart from MetaStore.tier_reached(): that one marks a tier
## as its boss falls, before the door to it. No class_name: preload("res://run/tier_show.gd").
extends RefCounted

const STAGE_CUE := preload("res://core/stage_cue.gd")
## The level the shelter counts as: under the first tier.
const SHELTER := 0
## The save's own section; a key a level, the way up to it. A save without it has seen none.
const SECTION := "tower"
const SEEN_KEY := "seen_%d"


## The call for the way from level `from` up to `to`, whole if the player has not seen it yet.
static func cue(from: int, to: int) -> STAGE_CUE:
	var out := STAGE_CUE.tower(from, to)
	out.full = not is_seen(to)
	return out


static func is_seen(to: int) -> bool:
	return MetaStore.section_value(SECTION, SEEN_KEY % to, false) == true


static func mark_seen(to: int) -> void:
	if not is_seen(to):
		MetaStore.set_section_value(SECTION, SEEN_KEY % to, true)
