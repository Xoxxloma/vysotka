## Tier 4's places «t4_<form>» (docs/levels/tier4.md §1.0): a tier 1 form set as the palace
## (palace/palace_dress.gd) or a room of its own (PalaceRooms); the palace's hazards and look find it by its tier's dress.
class_name Palace
extends RefCounted

const DRESS := preload("res://rooms/palace/palace_dress.gd")
## The rooms' groups of things, the fork's side doors (no class_name of their own).
const HALL_SETS := preload("res://rooms/hall_sets.gd")
const DOOR_SPREAD := preload("res://rooms/door_spread.gd")


## True when `layout` is a place of tier 4 (its mirrored copy too): its tier's dress the palace's.
static func on(layout: RoomLayout) -> bool:
	return layout != null and TierDef.dress_of_place(layout.id) == TierDef.PALACE_DRESS


## Sets tier 4's place `layout` (its form `form` - a tier 1 form or a room of its own - laid, its id the place's:
## RoomTemplates.make) as the palace, its places filled by `seed`. (`picks` and `fight` unused: no tier 1
## assemblies here.)
static func dress(layout: RoomLayout, form: StringName, _picks: AssemblyPicks, seed: int, spread: bool, _fight: bool) -> void:
	# A room of its own lays its own things and floor; its floor's picture and dado are the palace's.
	var on_form := DRESS.on_form(layout)
	if on_form:
		DRESS.redress(layout)
	else:
		DRESS.redress_own(layout)
	HALL_SETS.lay(layout)
	# The palace's own rooms keep their own ways out (no door on the far wall: the auditorium's stage, the backdrop).
	if not PalaceRooms.OWN_WAYS_OUT.has(form):
		DOOR_SPREAD.spread_doors(layout, spread)
	if on_form:
		DRESS.fill_places(layout, seed)
		# Last: a window stands where the doors and the tall things left its wall free.
		DRESS.windows(layout)
	layout.mounts = RoomMounts.of(layout)
