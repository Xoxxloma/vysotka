## The shelter, the basement (rules §8з, §8к; tasks 15 and 16, D-051, D-053;
## docs/story.md): where Ryzhy comes to and where the three are - out of the
## house's order, no fight room. No enemies, hazards, ways in, waves or rewards;
## its one way out the heavy door in the north wall, shut till E (§8к.5),
## nothing over it (no eye, board, poster, hologram). The crew's den, half
## everyday life, half the AGI era's wrecks made to work (§8к.1); about 14 x 10 m,
## every corner somebody's place, the middle not empty (§8к.3):
## - the engineer's corner, north-west: his bench on the west wall with the
##   manipulator's arm and the oscilloscope, the batteries; the generator beside
##   it on the north wall;
## - the doctor's: the half car (van_half) against the north wall, turned
##   corner-wise - its cut, the open back, to the middle, its bay of batteries
##   seen from above past its roof (the author); the car's seat and the drip
##   before it brought out to the middle, the medical monitor and the rack of
##   autoinjectors by them;
## - the teacher's corner, south-east: his desk with the screens of the plan
##   (PLAN_SCREENS), the board behind him, his cabinet on the right wall north
##   of them, turned 25 degrees from the wall to the camera (its shelves of books
##   and drives seen, the author);
## - everyday life's corner, south-west: two cots, the radio with its dish; its
##   hearth brought out south of the middle (the lead: the middle not empty) -
##   the heater made of a server on a rug, two stools by it, the kettle;
## - the stores along the walls between: the fridge with the cans and the sacks
##   on the west wall, the crates of implants and boards in the north-east;
## - the power cables from the car's batteries over the floor to the bench and
##   the heater, and out of its cut to the teacher's cabinet - they tie the
##   middle to the corners;
## - the door in the north wall, right of the car: the blast door (door_blast,
##   RoomLayout.EXIT_BLAST).
## Light: a cold dusk, a cold lamp on the right wall; each of the three in its
## own warm lamp (game-developer's AllyFigure, §8к.6); the heater's coils a dim
## amber, the lock's indicator. No red at all.
class_name Basement
extends RefCounted

const ID := &"basement"
## §8к.3: about 14 x 10 m (12 x 9 in task 15).
const SIZE := Vector2(14.0, 10.0)
const SPAWN := Vector2(0.6, 3.2)
## The way out: the blast door, the north wall, right of the car (§8к.5).
const DOOR := Vector2(3.8, -5.0)
## The places of the three, each laid with its things as one: the furniture
## (Kit's centre), and the figure and its talk's point from it as in task 15
## (game-developer's fits of a seat, a desk's top and a bench hold).
const BENCH := Vector2(-6.35, -2.9)
const SEAT := Vector2(-0.6, -0.95)
const DESK := Vector2(5.25, 2.85)
const CAR := Vector2(-1.2, -3.25)
## The hearth, everyday life's out in the middle (its kit's centre): the heater,
## the cables' end, the glow of its coils on its front, its rug before it.
const HEATER := Vector2(-1.4, 2.4)
## Its kits (game/rooms/kits): [name, centre, yaw (degrees, the kit's front from +Z)].
const KITS: Array = [
	["basement_clinic", CAR, 0.0],
	["basement_seat", SEAT, 0.0],
	["basement_trolley", Vector2(1.6, -1.05), 0.0],
	["basement_bench", BENCH, 90.0],
	["basement_generator", Vector2(-4.95, -4.4), 0.0],
	["basement_cabinet", Vector2(6.45, -1.0), 0.0],
	["basement_board", DESK + Vector2(-0.2, -1.85), 0.0],
	["basement_desk", DESK, 180.0],
	["junk_crates", Vector2(6.15, -4.25), 0.0],
	["basement_stores", Vector2(-6.55, 0.55), 90.0],
	["basement_radio", Vector2(-6.15, 2.4), 0.0],
	["basement_bed", Vector2(-5.6, 4.1), 0.0],
	["basement_heater", HEATER, 0.0],
]
## Rules §8и (task 15, D-052): the three at their work - [who, where the figure
## stands or sits, its yaw at work (degrees from +Z), the point its talk's reach
## is measured from]: the engineer before his bench, the doctor by the car's
## seat, the teacher at the desk (the talk from the desk's front). The purchases
## before the climb in a talk (§8и.5): the engineer the module, the doctor the
## health.
const ALLIES: Array = [
	[&"engineer", BENCH + Vector2(1.6, 0.45), -90.0, BENCH + Vector2(1.85, 0.45)],
	[&"doctor", SEAT + Vector2(-1.6, 0.1), 40.0, SEAT + Vector2(-1.3, 0.6)],
	[&"teacher", DESK + Vector2(0.25, -0.93), 0.0, DESK + Vector2(0.1, 1.1)],
]
## §8к.4: the screens of the plan on the teacher's desk (wall_monitor, PlanScreen:
## the house's frame and the routes, amber on black, no word) - [at, yaw (degrees,
## the screen's face from +Z), the picture's seed]; on the desk's left near
## corner and right back one (its green lamp in the right near one: the
## teacher's light), turned a little to its middle; the camera sees them and his
## hands between.
const PLAN_SCREENS: Array = [
	[DESK + Vector2(-0.48, 0.42), 18.0, 1],
	[DESK + Vector2(0.56, -0.08), -24.0, 2],
]
## The height of the desk's top (teacher_desk at the kit's 1.3 m) and of a screen on it.
const DESK_TOP := 0.8
const PLAN_SCREEN_HEIGHT := 0.55
## The lamp of the room: cold in its cage on the right wall over the teacher's
## cabinet. The warm ones are the three's own (AllyFigure's, §8к.6); the car
## takes no warm lamp of its own - its grey-blue and rust as they are (the
## author).
const LAMP_CAGE := Vector2(6.9, -2.6)
## The power cables (§8к.3): from the car's batteries (its bay, the north-west
## end) to the bench and the heater, and through the car out of its cut to the
## teacher's cabinet.
const CABLES: Array = [
	[Vector2(-2.55, -4.1), Vector2(-3.6, -3.65), Vector2(-4.8, -3.55), Vector2(-5.6, -3.5)],
	[Vector2(0.35, -2.2), Vector2(2.4, -2.1), Vector2(4.4, -1.5), Vector2(5.75, -1.05)],
	[Vector2(-2.6, -3.85), Vector2(-3.25, -2.6), Vector2(-3.35, -1.0), Vector2(-3.0, 0.6), Vector2(-2.4, 1.5), Vector2(-1.75, 1.85)],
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
	PlaceRooms._kits(layout, KITS)
	layout.doors = PackedVector2Array([DOOR])
	# §8к.5: the blast door instead of a flat's leaves.
	layout.exit_look = RoomLayout.EXIT_BLAST
	# The pipes and the cables along the walls, the door's place clear.
	PlaceRooms._dress(layout, [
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
		layout.decor.append({"kind": "plan_screen", "at": screen[0], "yaw": screen[1], "seed": screen[2], "lift": DESK_TOP, "height": PLAN_SCREEN_HEIGHT})
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(1.6, 4.0), "size": 1.4, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(3.4, -2.9), "size": 1.4, "kind": "debris", "yaw": 30.0},
	] as Array[Dictionary]
	if mirrored:
		RoomTemplates._mirror(layout)
	return layout
