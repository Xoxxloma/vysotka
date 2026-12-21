## Task 105.4 (the critic's plan .logs/critic/t105/plan.md §1, §3; docs/levels/tier4.md
## §1.0): tier 4's places «t4_<form>» till its own rooms (105.11, 105.14) - a form of
## tier 1's whole (its walls, ways in, passport, assemblies, mounts: RoomTemplates.make
## of the form), its id tier 4's, so the palace's hazards wear their look on it
## (rooms/palace/palace_hazards.gd, 105.3) and its look can find it (105.12, gd3).
## Grey till then: the house's neon off, its lamps an even white (the institution's
## light, PlaceLook's "office"), no haze.
class_name Palace
extends RefCounted

## PlaceLook.LAMP_COLORS' key of the palace's light till its own (105.12).
const LAMP_COLOR := "office"
## Tier 1's wall things the palace has none of.
const WALL_DROPS: Array[String] = ["wall_neon"]


## True when `layout` is a place of tier 4 (its mirrored copy too).
static func on(layout: RoomLayout) -> bool:
	return layout != null and String(layout.id).begins_with(RoomTemplates.T4_PREFIX)


## Tier 4's place `id` (RoomTemplates.T4_PREFIX + a form of tier 1's): the form as
## tier 1 makes it (`picks`, `seed`, `spread` its own), its id tier 4's, set grey.
static func make(id: StringName, mirrored: bool, picks: AssemblyPicks, seed: int, spread: bool = false) -> RoomLayout:
	var layout := RoomTemplates.make(RoomTemplates.form_of(id), mirrored, picks, seed, spread)
	layout.id = StringName(RoomTemplates.T4_PREFIX + String(layout.id))
	redress(layout)
	return layout


## `layout` set grey: no neon, its lamps white, no haze.
static func redress(layout: RoomLayout) -> void:
	var decor: Array[Dictionary] = []
	for item: Dictionary in layout.decor:
		var kind := String(item.get("kind", ""))
		if kind == "kit" and WALL_DROPS.has(String(item.get("kit", ""))):
			continue
		if kind == "lamp":
			item = item.duplicate()
			item["color"] = LAMP_COLOR
		decor.append(item)
	layout.decor = decor
	layout.neon = false
	layout.haze = 0.0
