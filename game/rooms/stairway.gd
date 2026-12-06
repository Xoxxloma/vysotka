## Rules §8с.2 (task 21, idea 3): the stairs between the tiers - room 0 of tier
## 2 after the Trio's fall. No fight: no enemies, hazards, ways in or waves; a
## rest as the one in the middle of a tier (RunDirector). About 12 x 10 m of the
## house's own kits: the landing's scaffolding and slab in the north-west corner,
## the far flight up along the east wall, the way up - a door as the shelter's,
## shut, E at it (BasementExit) - in the middle of the north wall, the
## Housekeeper's eye beside it; crates by the west wall, wrecks in the
## south-east corner, the hero in at the south. Between things and walls flush
## (under 0.5 m) or a way (1.6 m and more): the soak bot's.
class_name Stairway
extends RefCounted

const ID := &"stairway"
const SIZE := Vector2(12.0, 10.0)
const SPAWN := Vector2(-1.5, 3.6)
## The way up to tier 2's room 1, the north wall's middle.
const DOOR := Vector2(0.0, -5.0)
## Its kits (game/rooms/kits): [name, centre, yaw (degrees, the kit's front from +Z)].
const KITS: Array = [
	["hall_landing", Vector2(-3.85, -3.475), 0.0],
	["stair_flight", Vector2(4.7, -3.2), 0.0],
	["junk_crates", Vector2(-5.25, 1.6), 90.0],
	["junk_wrecks", Vector2(4.7, 3.6), 180.0],
]
## The Housekeeper's eye on the north wall east of the door.
const EYE := Vector2(2.1, -4.98)


static func make() -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = SIZE
	layout.player_spawn = SPAWN
	layout.enemy_spawns = PackedVector2Array()
	layout.calm_floor = true
	layout.themes.assign([])
	PlaceRooms._kits(layout, KITS)
	layout.doors = PackedVector2Array([DOOR])
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", EYE, 0.0],
		[&"wall_pipes", Vector2(-5.98, -0.6), 90.0],
	])
	layout.decor.append_array([
		{"kind": "lamp", "name": "Lamp_Stairs", "at": Vector2(0.0, -1.0), "height": 2.7, "energy": 3.5, "angle": 80.0, "soft": 1.6, "color": "cold", "bulb": true},
		{"kind": "lamp", "name": "Lamp_Flight", "at": Vector2(4.7, -3.0), "height": 2.9, "energy": 2.0, "angle": 60.0, "soft": 1.4, "color": "cold", "bulb": true},
	] as Array[Dictionary])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(1.6, 0.4), "size": 1.6, "kind": "debris", "yaw": 30.0},
		{"at": Vector2(-1.2, -2.4), "size": 1.2, "kind": "puddle", "yaw": 70.0},
	] as Array[Dictionary]
	return layout
