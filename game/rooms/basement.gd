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
## a cold dusk; no red at all. The three at their work (§8и, BasementAlly).
class_name Basement
extends RefCounted

const ID := &"basement"
## The lead's density pass: a tight lived-in den, the things fill it - the free
## floor a way from the door to the places and a patch in the middle.
const SIZE := Vector2(12.0, 9.0)
const SPAWN := Vector2(0.4, 3.3)
## The way out: the steel door, the north wall, right of the ambulance.
const DOOR := Vector2(2.8, -4.5)
## Its kits (game/rooms/kits): [name, centre, yaw (degrees, the kit's front from +Z)].
const KITS: Array = [
	["basement_clinic", Vector2(-1.2, -3.375), 0.0],
	["basement_seat", Vector2(-0.9, -1.2), 0.0],
	["basement_trolley", Vector2(-4.55, -3.7), 0.0],
	["basement_bench", Vector2(-5.35, -0.4), 90.0],
	["basement_generator", Vector2(-3.0, 1.9), 15.0],
	["basement_cabinet", Vector2(5.35, -1.2), -90.0],
	["junk_tyres", Vector2(5.1, -3.65), 0.0],
	["basement_board", Vector2(3.5, 0.55), 0.0],
	["basement_desk", Vector2(3.7, 2.4), 180.0],
	["junk_crates", Vector2(-5.1, 3.6), 180.0],
]
## Rules §8и (task 15, D-052): the three at their work - [who, where the figure
## stands or sits, its yaw at work (degrees from +Z), the point its talk's reach
## is measured from]: the engineer before his bench, the doctor by the
## ambulance's seat, the teacher at the desk (the talk from the desk's front).
## The purchases before the climb in a talk (§8и.5): the engineer the module,
## the doctor the health.
const ALLIES: Array = [
	[&"engineer", Vector2(-3.75, 0.05), -90.0, Vector2(-3.5, 0.05)],
	[&"doctor", Vector2(-2.5, -1.1), 40.0, Vector2(-2.2, -0.6)],
	[&"teacher", Vector2(3.95, 1.47), 0.0, Vector2(3.8, 3.5)],
]
## The lamps: warm out of the ambulance's side door onto its mat and the seat,
## green over the teacher's desk (soft), cold in its cage on the right wall.
const LAMP_CLINIC := Vector2(-0.8, -1.7)
const LAMP_DESK := Vector2(3.4, 2.3)
const LAMP_CAGE := Vector2(5.9, 0.6)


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
	# The pipes and the cables along the walls, the door's place clear.
	PlaceRooms._dress(layout, [
		[&"wall_pipes", Vector2(-3.8, -4.48), 0.0],
		[&"wall_cables", Vector2(0.4, -4.48), 0.0],
		[&"wall_pipes", Vector2(-5.98, 2.6), 90.0],
		[&"wall_cables", Vector2(5.98, 2.4), -90.0],
	])
	layout.decor.append_array([
		{"kind": "lamp", "name": "Lamp_Clinic", "at": LAMP_CLINIC, "height": 2.1, "energy": 6.5, "angle": 70.0, "soft": 2.2, "color": "warm"},
		{"kind": "lamp", "name": "Lamp_Desk", "at": LAMP_DESK, "height": 1.5, "energy": 1.4, "angle": 75.0, "soft": 2.5, "color": "green"},
		{"kind": "lamp", "name": "Lamp_Cage", "at": LAMP_CAGE, "height": 2.3, "energy": 3.5, "angle": 75.0, "soft": 1.6, "color": "cold", "bulb": true},
		# The generator's cables snake over the floor to the ambulance, the bench and the cabinet.
		{"kind": "floor_cable", "points": PackedVector2Array([Vector2(-2.7, 1.5), Vector2(-2.2, 0.4), Vector2(-2.8, -0.7), Vector2(-2.2, -2.3)])},
		{"kind": "floor_cable", "points": PackedVector2Array([Vector2(-3.5, 1.6), Vector2(-4.1, 1.1), Vector2(-4.6, 0.5)])},
		{"kind": "floor_cable", "points": PackedVector2Array([Vector2(-2.4, 2.1), Vector2(-0.6, 1.7), Vector2(1.2, 0.6), Vector2(2.6, -0.4), Vector2(4.7, -1.1)])},
		{"kind": "floor_cable", "points": PackedVector2Array([Vector2(-3.7, -3.3), Vector2(-3.2, -2.6), Vector2(-2.5, -2.4)])},
		# The puddles that take the warm light, as in the concept.
		{"kind": "wet", "at": Vector2(0.2, -0.6), "size": 1.7, "yaw": 15.0},
		{"kind": "wet", "at": Vector2(1.6, 1.1), "size": 1.2, "yaw": 70.0},
		{"kind": "wet", "at": Vector2(-1.9, 3.0), "size": 1.4, "yaw": 130.0},
		{"kind": "model", "model": "crate_scrap", "at": Vector2(5.2, 0.5), "height": 0.5, "yaw": 8.0},
	] as Array[Dictionary])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(2.2, 3.4), "size": 1.4, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(4.2, -2.3), "size": 1.4, "kind": "debris", "yaw": 30.0},
	] as Array[Dictionary]
	if mirrored:
		RoomTemplates._mirror(layout)
	return layout
