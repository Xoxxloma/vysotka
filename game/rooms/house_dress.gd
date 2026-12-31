## Tier 1's places (§8д): a form dressed as the house's own - its passport's themes (§8д.5), its places set with
## assemblies by the run's picks and the room's seed (§8д.3-4), its walls fuller and its tiled floor worn, the mounts
## of its walls for the neon and the hologram (RoomMounts, §8д.12, §8д.17). No class_name: RoomTemplates' dress of
## the places of no tier's prefix.
extends RefCounted

## The wall kits along the walls the camera sees, the tiled floor's patches and litter, the fork's side doors.
const WALL_DRESS := preload("res://rooms/wall_dress.gd")
const FLOOR_WEAR := preload("res://rooms/floor_wear.gd")
const DOOR_SPREAD := preload("res://rooms/door_spread.gd")


## Sets tier 1's place `layout` of form `form` (RoomTemplates.make; `fight`: a fighting room's musts) as the house.
static func dress(layout: RoomLayout, form: StringName, picks: AssemblyPicks, room_seed: int, spread: bool, fight: bool) -> void:
	var themes: Array = PlaceRooms.passport(form).get("themes", [])
	layout.themes.assign(themes)
	DOOR_SPREAD.spread_doors(layout, spread)
	Assemblies.dress(layout, layout.id, picks, room_seed, fight)
	# Tier 1's walls fuller, its tiled floor worn.
	WALL_DRESS.dress(layout, form, room_seed)
	FLOOR_WEAR.lay(layout, form, room_seed)
	layout.mounts = RoomMounts.of(layout)
