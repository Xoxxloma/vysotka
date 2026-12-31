## The shelter, the basement (§8з, §8к): where Ryzhy comes to and the three work; no fight, no enemies, one
## way out (the blast door, shut till E, §8к.5). Every corner somebody's dense place (§8к.9, §8д.1: things flush or a
## 1.6 m way), the middle not empty (§8к.3), cables tying them; cold dusk, the three's own warm lamps, no red.
class_name Basement
extends RefCounted

const ID := &"basement"
## §8к.3: about 14 x 10 m.
const SIZE := Vector2(14.0, 10.0)
const SPAWN := Vector2(0.6, 3.2)
## The way out: the blast door, the north wall, right of the car (§8к.5).
const DOOR := Vector2(3.8, -5.0)
## The places of the three, each laid with its things as one: the furniture (Kit's centre), and the figure
## and its talk's point from it (fits of a seat, a desk's top and a bench).
const BENCH := Vector2(-6.35, -2.9)
const SEAT := Vector2(-0.6, -0.95)
## §8н.8: where he comes to - the doctor's chair, the car seat of basement_seat (its Seat west of the kit's
## centre); his body on the free floor before it, his look seated on it. The place of his return, one parameter.
const HERO_SEAT := Vector2(-1.05, -0.95)
const HERO_STAND := Vector2(-1.05, -0.1)
## §8к.10: the desk off the right wall, the bookcase between it and the wall; its group's west end kept east
## of x 4.05 for a 1.6 m way past the doctor's trolley to the door.
const DESK := Vector2(5.1, 2.0)
## §8к.10: the ambulance's kit (basement_clinic): its block from the north wall
## to 0.1 m short of the seat's, its body 0.17 m off the wall (a cable behind it)
## and 0.17 m off the seat.
const CAR := Vector2(-1.2, -3.225)
## The hearth, everyday life's out in the middle (its kit's centre): the heater,
## the cables' end, the glow of its coils on its front, its rug before it.
const HEATER := Vector2(-1.4, 2.5)
## §8к.9, §8к.10: the teacher's archive on the east wall from the crates by the
## door to his board and bookcase (its kit's centre), the top of its stacks of boxes.
const ARCHIVE := Vector2(6.6, -1.425)
const ARCHIVE_TABLE := 0.8
## §8к.10: the kit of the bookcase by the desk (its centre): the bookcase in its
## south part beside the desk, its boxes of books behind it up to the board's line.
const BOOKCASE := Vector2(6.4, 1.725)
## The height of the desk's top (teacher_desk at the kit's 1.3 m) and of a screen on it.
const DESK_TOP := 0.8
## Its kits (game/rooms/kits): [name, centre, yaw (degrees, the kit's front from +Z)].
const KITS: Array = [
	["basement_clinic", CAR, 0.0],
	["basement_seat", SEAT, 0.0],
	["basement_trolley", Vector2(1.6, -1.05), 0.0],
	["basement_bench", BENCH, 90.0],
	["basement_generator", Vector2(-5.15, -4.525), 0.0],
	["basement_cabinet", BOOKCASE, 0.0],
	["basement_board", DESK + Vector2(0.0, -1.6), 0.0],
	["basement_desk", DESK, 180.0],
	["basement_files", DESK + Vector2(-1.1, -0.125), 0.0],
	["basement_archive", ARCHIVE, 0.0],
	["basement_pile", Vector2(6.8, 4.8), 0.0],
	["basement_crates", Vector2(6.2, -4.25), 0.0],
	["basement_water", Vector2(1.4, -4.6), 0.0],
	["basement_table", HEATER + Vector2(0.0, 1.6), 0.0],
	["basement_stores", Vector2(-6.6, -0.075), -90.0],
	["basement_radio", Vector2(-6.15, 2.4), 0.0],
	["basement_bed", Vector2(-5.6, 4.1), 0.0],
	["basement_heater", HEATER, 0.0],
]
## §8и: the three at their work - [who, where the figure stands or sits, its yaw at work (degrees from +Z), the
## point its talk's reach is measured from]. Each talk point is on open floor a hero can reach by a 1.6 m way,
## and the teacher's is close enough that a hero far off is out of its reach. The purchases before the climb
## in a talk (§8и.5): the engineer the module, the doctor the health.
const ALLIES: Array = [
	[&"engineer", BENCH + Vector2(1.6, -0.45), -90.0, BENCH + Vector2(1.6, 0.4)],
	[&"doctor", SEAT + Vector2(-1.6, 0.1), 40.0, SEAT + Vector2(-1.3, 1.1)],
	[&"teacher", DESK + Vector2(0.25, -0.93), 0.0, DESK + Vector2(-0.02, 0.92)],
]
## §8к.4: the screens of the plan (wall_monitor, PlanScreen: amber on black, no word) - [at, yaw (degrees, the
## screen's face from +Z), the picture's seed, the top it stands on]; two on the teacher's desk turned to its
## middle so the camera sees them and his hands, the third on the archive's boxes by his cabinet.
const PLAN_SCREENS: Array = [
	[DESK + Vector2(-0.48, 0.42), 18.0, 1, DESK_TOP],
	[DESK + Vector2(0.56, -0.08), -24.0, 2, DESK_TOP],
	[ARCHIVE + Vector2(0.05, -1.72), -60.0, 3, ARCHIVE_TABLE],
]
const PLAN_SCREEN_HEIGHT := 0.55
## The lamp of the room: cold in its cage on the right wall over the teacher's cabinet. The warm ones are the
## three's own (AllyFigure's, §8к.6); the car takes no warm lamp of its own.
const LAMP_CAGE := Vector2(6.9, -2.6)
## The power cables (§8к.3, §8к.10): out of the ambulance's hatch (its welded
## back, the north-west end) - on from the ends of its own cables to the bench
## and the heater, and from under the hatch along the north wall behind the car,
## out by its nose and over the floor to the teacher's bookcase (past the
## board's east end, between it and the archive, to the bookcase's back).
const CABLES: Array = [
	[Vector2(-2.6, -3.5), Vector2(-3.6, -3.65), Vector2(-4.8, -3.55), Vector2(-5.6, -3.5)],
	[Vector2(-2.3, -4.45), Vector2(-1.85, -4.85), Vector2(-1.4, -4.9), Vector2(0.2, -4.85), Vector2(0.55, -4.0), Vector2(0.75, -3.0),
		Vector2(2.4, -2.1), Vector2(4.4, -1.3), Vector2(6.1, -0.25), Vector2(6.15, 0.4), Vector2(6.25, 0.95)],
	[Vector2(-2.55, -3.2), Vector2(-3.25, -2.6), Vector2(-3.35, -1.0), Vector2(-3.0, 0.6), Vector2(-2.4, 1.5), Vector2(-1.75, 1.85)],
]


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
	PlaceKit.add_kits(layout, KITS)
	layout.doors = PackedVector2Array([DOOR])
	# §8к.5: the blast door instead of a flat's leaves.
	layout.exit_look = RoomLayout.EXIT_BLAST
	# The pipes and the cables along the walls, the door's place clear.
	PlaceKit.add_decor(layout, [
		[&"wall_pipes", Vector2(-4.6, -4.98), 0.0],
		[&"wall_cables", Vector2(0.6, -4.98), 0.0],
		[&"wall_pipes", Vector2(-6.98, 1.2), 90.0],
		[&"wall_cables", Vector2(6.98, 2.6), -90.0],
	])
	layout.decor.append_array([
		{"kind": "lamp", "name": "Lamp_Cage", "at": LAMP_CAGE, "height": 2.3, "energy": 3.5, "angle": 75.0, "soft": 1.6, "color": "cold", "bulb": true},
		# The puddles that take the warm light, as in the concept.
		{"kind": "wet", "at": Vector2(0.9, 0.6), "size": 1.7, "yaw": 15.0},
		{"kind": "wet", "at": Vector2(2.6, 2.4), "size": 1.2, "yaw": 70.0},
		{"kind": "wet", "at": Vector2(-0.4, 1.0), "size": 1.4, "yaw": 130.0},
	] as Array[Dictionary])
	for points: Array in CABLES:
		layout.decor.append({"kind": "floor_cable", "points": PackedVector2Array(points)})
	for screen: Array in PLAN_SCREENS:
		layout.decor.append({"kind": "plan_screen", "at": screen[0], "yaw": screen[1], "seed": screen[2], "lift": screen[3], "height": PLAN_SCREEN_HEIGHT})
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(1.6, 4.0), "size": 1.4, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(3.4, -2.9), "size": 1.4, "kind": "debris", "yaw": 30.0},
	] as Array[Dictionary]
	if mirrored:
		PlaceKit.mirror_form(layout)
	return layout
