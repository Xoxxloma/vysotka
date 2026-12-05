## The shelter, the basement (rules §8з, §8к; tasks 15 and 16, D-051, D-053;
## docs/story.md): where Ryzhy comes to and where the three are - out of the
## house's order, no fight room. No enemies, hazards, ways in, waves or rewards;
## its one way out the heavy door in the north wall, shut till E (§8к.5),
## nothing over it (no eye, board, poster, hologram). The crew's den, half
## everyday life, half the AGI era's wrecks made to work (§8к.1); about 14 x 10 m,
## every corner somebody's place, the middle not empty (§8к.3):
## - the engineer's corner, north-west (game-developer's kits): his bench on the
##   west wall with the manipulator's arm and the oscilloscope, the batteries;
##   the north row from the corner to the car - the generator, crates, fuel, a
##   charging rack;
## - the doctor's: the half car (van_half) against the north wall, turned
##   corner-wise; §8к.10 (the author's «да», 5 December) the doctor's former
##   ambulance - its back welded shut with a hatch in the north-west corner, its
##   cables out of the hatch to the rest of the shelter, its nose with the open
##   battery bay to the middle and the camera, the batteries in it seen from
##   above (§8к.11, the author: the bay without its hood lid, no lid over it);
##   the car's seat and the drip before it brought out to the middle, the
##   medical monitor and the rack of autoinjectors by them;
## - the teacher's corner, south-east: his desk with the screens of the plan
##   (PLAN_SCREENS), the board right behind him; §8к.10 (the author, 5 December:
##   «шкаф должен стоять около его стола а не сзади», «побольше (книжный)»): his
##   cabinet a big bookcase (teacher_cabinet 2.4 m high, 1.46 wide) at the right
##   wall right by the desk's east side, turned 25 degrees from the wall to the
##   room and the camera (its shelves of books and drives seen), his boxes of
##   books behind it; his side table of files by the desk's west side
##   (basement_files); his archive along the right wall from the crates by the
##   door to the board and the bookcase (basement_archive), where the cabinet
##   stood; a pile of sacks in the corner;
## - everyday life's corner, south-west: two cots, the radio with its dish; its
##   hearth brought out south of the middle (the lead: the middle not empty) -
##   the heater made of a server on a rug, stools, the kettle on a crate;
## - the stores along the walls between: the fridge, implant crates, cells on
##   charge, water and sacks on the west wall (game-developer's kit), the
##   crates of implants and boards in the north-east by the lock's panel, water
##   and sacks in a pack by the north wall;
## - the crew's table south of the hearth to the south wall (basement_table);
## - the power cables from the car's batteries over the floor to the bench and
##   the heater, and out of its cut to the teacher's bookcase (past the board's
##   end to its back) - they tie the middle to the corners;
## - the door in the north wall, right of the car: the blast door (door_blast,
##   RoomLayout.EXIT_BLAST).
## Rules §8к.9 (the author): every zone a dense assembly of §8д.1 - its things
## touching and stacked, its wall and floor dressed (kits of game/rooms/kits);
## between things and walls flush (under 0.5 m) or a way (1.6 m and more).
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
## Rules §8н.8 (the author, 82c55c8): where he comes to - the doctor's chair, the
## car seat of basement_seat (its Seat: 0.45 m west of the kit's centre); his
## body on the free floor before it (the kit's block ends at z -0.5), his look
## seated on it. The place of his return, one parameter.
const HERO_SEAT := Vector2(-1.05, -0.95)
const HERO_STAND := Vector2(-1.05, -0.1)
## §8к.10: the desk 1.2 m off the right wall (it stood 0.3 m off it), the bookcase
## between it and the wall; its group's west end (the board's, the table's) kept east of
## x 4.05 for the way 1.6 m wide past the doctor's trolley to the door (QA's 8k.9).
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
## Rules §8и (task 15, D-052): the three at their work - [who, where the figure
## stands or sits, its yaw at work (degrees from +Z), the point its talk's reach
## is measured from]: the engineer before his bench, right before its
## workbench (game-developer: his look on it), his talk point 0.85 m south of
## him on the open floor's side (a hero by him stands there, not in the nook
## behind him); the doctor by the car's seat, her talk point 0.5 m out from it
## (a way 1.6 m wide reaches it, QA's nav); the teacher at the desk, the talk
## from its front under 1.9 m from him (a hero 3.5 m off him is out of its
## reach). The purchases before the climb in a talk (§8и.5): the engineer the
## module, the doctor the health.
const ALLIES: Array = [
	[&"engineer", BENCH + Vector2(1.6, -0.45), -90.0, BENCH + Vector2(1.6, 0.4)],
	[&"doctor", SEAT + Vector2(-1.6, 0.1), 40.0, SEAT + Vector2(-1.3, 1.1)],
	[&"teacher", DESK + Vector2(0.25, -0.93), 0.0, DESK + Vector2(-0.02, 0.92)],
]
## §8к.4: the screens of the plan on the teacher's desk (wall_monitor, PlanScreen:
## the house's frame and the routes, amber on black, no word) - [at, yaw (degrees,
## the screen's face from +Z), the picture's seed, the top it stands on]; on the
## desk's left near corner and right back one (its green lamp in the right near
## one: the teacher's light), turned a little to its middle - the camera sees
## them and his hands between; the third on the archive's boxes by his cabinet.
const PLAN_SCREENS: Array = [
	[DESK + Vector2(-0.48, 0.42), 18.0, 1, DESK_TOP],
	[DESK + Vector2(0.56, -0.08), -24.0, 2, DESK_TOP],
	[ARCHIVE + Vector2(0.05, -1.72), -60.0, 3, ARCHIVE_TABLE],
]
const PLAN_SCREEN_HEIGHT := 0.55
## The lamp of the room: cold in its cage on the right wall over the teacher's
## cabinet. The warm ones are the three's own (AllyFigure's, §8к.6); the car
## takes no warm lamp of its own - its white, grey-blue and rust as they are (the
## author).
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
		layout.decor.append({"kind": "plan_screen", "at": screen[0], "yaw": screen[1], "seed": screen[2], "lift": screen[3], "height": PLAN_SCREEN_HEIGHT})
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(1.6, 4.0), "size": 1.4, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(3.4, -2.9), "size": 1.4, "kind": "debris", "yaw": 30.0},
	] as Array[Dictionary]
	if mirrored:
		RoomTemplates._mirror(layout)
	return layout
