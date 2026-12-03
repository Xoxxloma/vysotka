## The basement (rules §8з, task 15, D-051; docs/story.md): where Ryzhy comes
## to and where the three will be - out of the house's order, no fight room. No
## enemies, hazards, ways in, waves or rewards; its one way out a steel door in
## the north wall, nothing over it (no eye, board, poster, hologram). After the
## author's concept (assets/props/tier1_workers/_rooms/basement/concept_a_1.png,
## «спокойный, чего и требуется от убежища»):
## - in the middle the doctor's old ambulance (van_clinic) against the far wall,
##   a warm light at its side; before it the car's seat and the drip stand;
## - on the left the engineer's bench and batteries, the generator and the server
##   cabinet; on the right the teacher's desk with its green lamp and the board
##   with the plan of the house;
## - tyres, crates, puddles; the pipes and cables on the walls (the vaulted
##   ceiling is out of the camera's frame).
## Light: calm - warm from the ambulance, green by the teacher's desk, the rest
## a cold dusk; no red at all. The places of the three are empty for now.
class_name Basement
extends RefCounted

const ID := &"basement"
const SIZE := Vector2(16.0, 12.0)
const SPAWN := Vector2(0.0, 3.6)
## The way out: the steel door, the north wall, right of the ambulance.
const DOOR := Vector2(4.6, -6.0)
## Its kits (game/rooms/kits): [name, centre, yaw (degrees, the kit's front from +Z)].
const KITS: Array = [
	["basement_clinic", Vector2(-1.2, -4.85), 0.0],
	["basement_seat", Vector2(-1.4, -2.45), 0.0],
	["basement_bench", Vector2(-7.3, -0.4), 90.0],
	["basement_power", Vector2(-7.3, -4.2), 90.0],
	["basement_desk", Vector2(5.0, 2.7), 0.0],
	["basement_board", Vector2(7.7, -1.2), -90.0],
	["junk_tyres", Vector2(6.9, -4.75), 0.0],
	["junk_crates", Vector2(6.9, 5.0), 180.0],
]
## Where the hero buys before the climb (§8з.3, §8в.16в): by the engineer's bench
## the module, by the doctor's seat the health.
const STALL_MODULE := Vector2(-5.7, -0.4)
const STALL_HP := Vector2(-1.4, -1.45)
## The lamps: warm at the ambulance's side, green over the teacher's desk.
const LAMP_CLINIC := Vector2(-1.2, -3.3)
const LAMP_DESK := Vector2(4.6, 2.5)


static func make(mirrored: bool = false) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = SIZE
	layout.player_spawn = SPAWN
	layout.enemy_spawns = PackedVector2Array()
	layout.calm_floor = true
	# Its floor bare concrete, its light a cold dusk (RoomLook.BASEMENT_THEME).
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.themes.assign([&"basement"])
	PlaceRooms._kits(layout, KITS)
	layout.doors = PackedVector2Array([DOOR])
	# The pipes and the cables along the walls; the door's wall clear round it.
	PlaceRooms._dress(layout, [
		[&"wall_pipes", Vector2(-5.5, -5.98), 0.0],
		[&"wall_cables", Vector2(1.8, -5.98), 0.0],
		[&"wall_pipes", Vector2(-7.98, 3.4), 90.0],
		[&"wall_cables", Vector2(7.98, 2.6), -90.0],
	])
	layout.decor.append_array([
		{"kind": "lamp", "name": "Lamp_Clinic", "at": LAMP_CLINIC, "height": 1.8, "energy": 4.5, "angle": 70.0, "color": "warm"},
		{"kind": "lamp", "name": "Lamp_Desk", "at": LAMP_DESK, "height": 1.5, "energy": 3.0, "angle": 65.0, "color": "green"},
	] as Array[Dictionary])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-3.4, 1.2), "size": 2.4, "kind": "puddle", "yaw": 20.0},
		{"at": Vector2(1.8, -1.0), "size": 1.6, "kind": "puddle", "yaw": 0.0},
		{"at": Vector2(3.4, 4.6), "size": 1.4, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(6.2, -3.4), "size": 1.6, "kind": "debris", "yaw": 30.0},
	] as Array[Dictionary]
	if mirrored:
		RoomTemplates._mirror(layout)
	return layout
