## Rules §8н.7 (task 19): the hall - the entrance hall of the stairwell between
## the shelter and the tier's first room, in a new game's first run only. No
## fight: no enemies, hazards, ways in, waves or rewards. About 10 x 8 m of the
## tier's own kits and models, nothing new: the mailboxes on the west wall,
## crates in its north-west corner, coats by the south-west one; a bench along
## the east wall, the rubbish chute in the north-east corner. Its way on, a door
## as a fight room's, in the middle of the north wall; over it the Housekeeper's
## LED board (HallBoard, PlaceLook), his eye beside it; the pipes and the cables
## along the walls. The hero comes in at the south. Between things and walls
## flush (under 0.5 m) or a way (1.6 m and more): the soak bot's.
class_name Lobby
extends RefCounted

const ID := &"lobby"
const SIZE := Vector2(10.0, 8.0)
const SPAWN := Vector2(0.0, 2.8)
## The way to room 1, the north wall's middle.
const DOOR := Vector2(0.0, -4.0)
## Its kits (game/rooms/kits): [name, centre, yaw (degrees, the kit's front from +Z)].
const KITS: Array = [
	["junk_crates", Vector2(-4.25, -3.35), 0.0],
	["hall_mail", Vector2(-4.65, -1.8), 90.0],
	["flat_coats", Vector2(-4.35, 3.6), 180.0],
	["hall_bench", Vector2(4.2, 0.5), -90.0],
	["hall_chute", Vector2(4.25, -3.5), 0.0],
]
## The Housekeeper's eye on the north wall east of the door (§8н.7).
const EYE := Vector2(2.4, -3.98)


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
		[&"wall_cables", Vector2(-2.4, -3.98), 0.0],
		[&"wall_pipes", Vector2(-4.98, 1.4), 90.0],
		[&"wall_pipes", Vector2(1.6, 3.98), 180.0],
		[&"wall_notice", Vector2(4.98, -2.4), -90.0],
	])
	layout.decor.append_array([
		{"kind": "lamp", "name": "Lamp_Hall", "at": Vector2(0.0, 0.0), "height": 2.6, "energy": 3.0, "angle": 80.0, "soft": 1.6, "color": "cold", "bulb": true},
	] as Array[Dictionary])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-1.4, 1.2), "size": 1.4, "kind": "debris", "yaw": 30.0},
		{"at": Vector2(1.8, -1.6), "size": 1.2, "kind": "puddle", "yaw": 70.0},
	] as Array[Dictionary]
	return layout
