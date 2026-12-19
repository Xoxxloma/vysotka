## Task 83.3 (rules §8яяа.3): the Corridor's place - a nod to «Олдбой»: a long narrow
## corridor of a living floor, about 40 x 3 m, of tier 1's things (nothing ordered).
## The hero in by the west end's door, the way on at the east end; the flats' doors
## (ways in, EntryPoint.KIND_DOOR) along the north wall - the wall the side camera looks
## at (run/easter/corridor_view.gd); its notices, radiators, the house's eye, the
## pipes on it; linoleum, a painted wainscot, a lamp every LAMP_STEP m. The south wall
## is the arena's low curb, as every room's: the camera sees over it.
## No class_name: preload("res://rooms/side_corridor.gd").
extends RefCounted

const ID := &"easter_corridor"
const SIZE := Vector2(40.0, 3.0)
## The line the hero walks (z) and where he comes in (x).
const LINE_Z := 0.0
const SPAWN_X := -18.2
## The flats' doors along the north wall (x).
const FLATS: Array[float] = [-14.0, -8.0, -2.0, 4.0, 10.0, 15.5]
const LAMP_STEP := 8.0
## The things on the north wall: [kit, x] - on its face; the pipes' runs by PIPES.
const WALL_KITS: Array = [
	["wall_notice", -16.4],
	["nb_radiator", -11.0],
	["upravdom_eye", -5.0],
	["electrical", 1.0],
	["nb_wall_clock", 7.0],
	["nb_radiator", 12.8],
	["wall_notice", 18.0],
]
const PIPES: Array[float] = [-11.0, 1.0, 12.8]
## The litter of the floor by the wall (decals: off the line's middle).
const DECALS: Array[Dictionary] = [
	{"at": Vector2(-12.5, -0.9), "size": 1.1, "kind": "newspapers", "yaw": 20.0},
	{"at": Vector2(-3.5, 0.8), "size": 1.0, "kind": "debris", "yaw": 70.0},
	{"at": Vector2(5.5, -0.8), "size": 1.2, "kind": "puddle", "yaw": 0.0},
	{"at": Vector2(13.5, 0.9), "size": 1.0, "kind": "debris", "yaw": 140.0},
]


## The corridor: its way on in the east wall (layout.doors[0]), its way in in the west.
static func make() -> RoomLayout:
	var half := SIZE * 0.5
	var spawns: Array[Vector2] = [Vector2(-8.0, LINE_Z), Vector2(8.0, LINE_Z)]
	var layout := PlaceRooms._base(SIZE, Vector2(SPAWN_X, LINE_Z), spawns)
	layout.id = ID
	layout.calm_floor = true
	layout.themes.assign([])
	layout.doors = PackedVector2Array([Vector2(half.x, LINE_Z)])
	var ways: Array = [[Vector2(-half.x, LINE_Z), EntryPoint.KIND_DOOR]]
	for x in FLATS:
		ways.append([Vector2(x, -half.y), EntryPoint.KIND_DOOR])
	PlaceRooms._ways(layout, ways)
	layout.surface = RoomLayout.SURFACE_TILES
	layout.floor_patches = [{"rect": Rect2(-half.x, -half.y, SIZE.x, SIZE.y), "surface": "linoleum"}] as Array[Dictionary]
	layout.neon = false
	layout.exit_look = RoomLayout.EXIT_DOOR
	layout.decor.append({"kind": "wainscot"})
	var walls: Array = []
	for kit: Array in WALL_KITS:
		walls.append([StringName(kit[0]), Vector2(float(kit[1]), -half.y + 0.02), 0.0])
	for x in PIPES:
		walls.append([&"wall_pipes_run", Vector2(x + 2.4, -half.y + 0.02), 0.0])
	PlaceRooms._dress(layout, walls)
	var lamp_x := -half.x + LAMP_STEP * 0.5
	while lamp_x < half.x:
		layout.decor.append({"kind": "lamp", "at": Vector2(lamp_x, LINE_Z), "height": 2.8, "energy": 4.0, "angle": 60.0, "color": "warm", "shade": true})
		lamp_x += LAMP_STEP
	layout.decals = DECALS.duplicate(true)
	PropScale.grow(layout)
	return layout


## The x the hero has won at: `finish` m short of the east end.
static func finish_x(finish: float) -> float:
	return SIZE.x * 0.5 - maxf(finish, 0.0)
