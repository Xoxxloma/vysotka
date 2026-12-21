## Tier 4's places «t4_<form>» (docs/levels/tier4.md §1.0): a form of tier 1's set as
## the palace (palace/palace_dress.gd; its look art/palace_look.gd) or a room of its own
## (PalaceRooms), its id tier 4's - the palace's hazards and look find it by it.
class_name Palace
extends RefCounted

const DRESS := preload("res://rooms/palace/palace_dress.gd")


## True when `layout` is a place of tier 4 (its mirrored copy too).
static func on(layout: RoomLayout) -> bool:
	return layout != null and String(layout.id).begins_with(RoomTemplates.T4_PREFIX)


## Tier 4's place `id` (RoomTemplates.T4_PREFIX + a form of tier 1's or a room of its
## own): a form set as the palace, its places filled by `seed`; its mounts. (`picks`
## unused: no assemblies of tier 1 here.)
static func make(id: StringName, mirrored: bool, _picks: AssemblyPicks, seed: int, spread: bool = false) -> RoomLayout:
	var layout := RoomTemplates._made(RoomTemplates.form_of(id), mirrored)
	layout.id = StringName(RoomTemplates.T4_PREFIX + String(layout.id))
	# A room of its own lays its own things and floor: its floor's picture and its dado
	# the palace's.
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
