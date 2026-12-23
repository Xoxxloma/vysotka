## The Brigade's arena (§8у.9): a lathe-assembly hall with its middle open for the formations, machine rows
## flush on the long walls, pilasters in the short ones (§8у.14), no hazards, the door out in the north wall,
## ways in for the breaks' Stakhanovites (§8у.14) and the shift's plan board (ShiftBoard) beside the door.
class_name AssemblyHall
extends RefCounted

const ID := &"brigade_hall"
const SIZE := Vector2(22.0, 16.0)
## The pilasters: in the short walls, by the corners, PILASTER deep.
const PILASTER := 0.5
const COLUMNS: Array[Rect2] = [
	Rect2(-11.0, -5.9, PILASTER, 0.8), Rect2(10.5, -5.9, PILASTER, 0.8),
	Rect2(-11.0, 5.1, PILASTER, 0.8), Rect2(10.5, 5.1, PILASTER, 0.8),
]
const SPAWN := Vector2(0.0, 5.6)
## The Brigade's place (its root; Brigade.spawn_in moves it to the middle).
const BOSS_AT := Vector2(0.0, -2.0)
const DOOR := Vector2(0.0, -8.0)
## §8у.14: the ways in - [a point on a wall, EntryPoint kind]: the north wall's
## door (off the way out), the west wall between its benches, the east wall by
## its cabinets.
const WAYS: Array = [
	[Vector2(-3.5, -8.0), EntryPoint.KIND_DOOR],
	[Vector2(-11.0, 0.0), EntryPoint.KIND_DOOR],
	[Vector2(11.0, -3.5), EntryPoint.KIND_DOOR],
]
## Its kits: [name, centre, yaw (degrees, the kit's front from +Z)].
const KITS: Array = [
	["cnc_lathe", Vector2(-6.5, -7.3), 0.0],
	["cnc_lathe", Vector2(6.5, -7.3), 0.0],
	["cnc_lathe", Vector2(-6.5, 7.3), 180.0],
	["cnc_lathe", Vector2(6.5, 7.3), 180.0],
	["shop_bench", Vector2(-10.5, -2.5), 90.0],
	["shop_bench", Vector2(-10.5, 2.5), 90.0],
	["tech_cabinets", Vector2(10.0, 0.0), -90.0],
	# The shop's sliding gates flush with the north wall between the door out and the north-east lathe: the far
	# wall, drawn above the fight by the camera, never across it; the ways in kept.
	["factory_gates", Vector2(3.15, -7.75), 0.0],
]
const LAMPS: Array[Vector2] = [Vector2(-5.5, -2.0), Vector2(5.5, -2.0), Vector2(-5.5, 2.5), Vector2(5.5, 2.5)]
## §8яв.6а: the loudspeaker on the west wall's north pilaster's face.
const LOUDSPEAKER := Vector2(-10.48, -5.5)
## The shift's board (its middle x, z) and its case's bottom.
const SHIFT_BOARD := Vector2(-3.2, -6.5)
const SHIFT_LOW := 3.4


static func make() -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = SIZE
	layout.obstacles.assign(COLUMNS)
	layout.obstacle_kinds.assign([RoomTemplates.PILLAR, RoomTemplates.PILLAR, RoomTemplates.PILLAR, RoomTemplates.PILLAR])
	layout.player_spawn = SPAWN
	layout.enemy_spawns = PackedVector2Array([BOSS_AT])
	layout.themes.assign([])
	PlaceKit.add_kits(layout, KITS)
	PlaceKit.set_ways(layout, WAYS)
	layout.doors = PackedVector2Array([DOOR])
	# The factory's concrete, as the lathe hall's.
	layout.surface = RoomLayout.SURFACE_FACTORY
	layout.floor_tint = Workshops.FLOOR_TINT
	layout.haze = 1.0
	layout.floor_patches = [] as Array[Dictionary]
	var decor: Array[Dictionary] = []
	for at in LAMPS:
		# The lathe hall's pendant lamps.
		decor.append({"kind": "lamp", "at": at, "height": Workshops.SHADE_HEIGHT, "energy": 5.0 * Workshops.SHADE_LIFT_ENERGY, "angle": 65.0, "color": Workshops.LAMP_COLOR, "shade": true})
	layout.decor = decor
	for line: Array in Workshops.aisle_lines(layout):
		layout.decor.append({"kind": "aisle_line", "from": line[0], "to": line[1], "yellow": true})
	layout.decor.append({"kind": "wainscot"})
	PlaceKit.add_decor(layout, [[&"loudspeaker", LOUDSPEAKER, -90.0]])
	Workshops.overhead(layout)
	# The classic hall's tall windows of the night city on its far wall.
	if ClassicHall.on(layout):
		Workshops.windows(layout)
	layout.mounts = RoomMounts.of(layout)
	return layout
