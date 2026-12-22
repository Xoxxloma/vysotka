## Tier 4's places «t4_<form>» (docs/levels/tier4.md §1.0): a tier 1 form set as the palace
## (palace/palace_dress.gd) or a room of its own (PalaceRooms); the palace's hazards and look find it by its id.
class_name Palace
extends RefCounted

const DRESS := preload("res://rooms/palace/palace_dress.gd")


## True when `layout` is a place of tier 4 (its mirrored copy too).
static func on(layout: RoomLayout) -> bool:
	return layout != null and String(layout.id).begins_with(RoomTemplates.T4_PREFIX)


## Tier 4's place `id` (RoomTemplates.T4_PREFIX + a tier 1 form or a room of its own) set as the
## palace, its places filled by `seed`. (`picks` unused: no tier 1 assemblies here.)
static func make(id: StringName, mirrored: bool, _picks: AssemblyPicks, seed: int, spread: bool = false) -> RoomLayout:
	var layout := RoomTemplates._made(RoomTemplates.form_of(id), mirrored)
	layout.id = StringName(RoomTemplates.T4_PREFIX + String(layout.id))
	# A room of its own lays its own things and floor; its floor's picture and dado are the palace's.
	var form := DRESS.on_form(layout)
	if form:
		DRESS.redress(layout)
	else:
		DRESS.redress_own(layout)
	RoomTemplates.spread_doors(layout, spread)
	if form:
		DRESS.fill_places(layout, seed)
	layout.mounts = RoomMounts.of(layout)
	return layout
