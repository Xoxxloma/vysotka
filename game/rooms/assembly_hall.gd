## Rules §8у.9 (task 21, idea 5): the Brigade's arena - an assembly hall of 22 x
## 16 m: its middle open for the formations (the line across the long way, the
## ring of 6 m, the star of 5 m at the middle), four columns off its corners
## (1.6 m), machine rows flush on the long walls, benches and cabinets on the
## short ones, the plan's board over the north door (LedBoard.dress: over the
## door of the north wall), amber lamps, concrete, haze - tier 2's workshops. No
## hazards (§8у.9: the formation is the danger) and no ways in (the Brigade is
## placed at its spawn); the door in the middle of the north wall (out after the
## victory); the hero in at the south. Things and walls flush (under 0.5 m) or a
## way (1.6 m and more): the soak bot's.
class_name AssemblyHall
extends RefCounted

const ID := &"brigade_hall"
const SIZE := Vector2(22.0, 16.0)
const COLUMNS: Array[Rect2] = [
	Rect2(-6.8, -4.8, 1.6, 1.6), Rect2(5.2, -4.8, 1.6, 1.6),
	Rect2(-6.8, 3.2, 1.6, 1.6), Rect2(5.2, 3.2, 1.6, 1.6),
]
const SPAWN := Vector2(0.0, 5.6)
## The Brigade's place (its root; Brigade.spawn_in moves it to the middle).
const BOSS_AT := Vector2(0.0, -2.0)
const DOOR := Vector2(0.0, -8.0)
## Its kits: [name, centre, yaw (degrees, the kit's front from +Z)].
const KITS: Array = [
	["shop_machine_row", Vector2(-6.5, -7.3), 0.0],
	["shop_machine_row", Vector2(6.5, -7.3), 0.0],
	["shop_machine_row", Vector2(-6.5, 7.3), 180.0],
	["shop_machine_row", Vector2(6.5, 7.3), 180.0],
	["shop_bench", Vector2(-10.5, -2.5), 90.0],
	["shop_bench", Vector2(-10.5, 2.5), 90.0],
	["tech_cabinets", Vector2(10.0, 0.0), -90.0],
]
const LAMPS: Array[Vector2] = [Vector2(-5.5, -2.0), Vector2(5.5, -2.0), Vector2(-5.5, 2.5), Vector2(5.5, 2.5)]


static func make() -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = SIZE
	layout.obstacles.assign(COLUMNS)
	layout.obstacle_kinds.assign([RoomTemplates.PILLAR, RoomTemplates.PILLAR, RoomTemplates.PILLAR, RoomTemplates.PILLAR])
	layout.player_spawn = SPAWN
	layout.enemy_spawns = PackedVector2Array([BOSS_AT])
	layout.themes.assign([])
	PlaceRooms._kits(layout, KITS)
	layout.doors = PackedVector2Array([DOOR])
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.floor_tint = Workshops.FLOOR_TINT
	layout.haze = 1.0
	layout.floor_patches = [] as Array[Dictionary]
	var decor: Array[Dictionary] = []
	for at in LAMPS:
		decor.append({"kind": "lamp", "at": at, "height": 3.0, "energy": 5.0, "angle": 65.0, "color": "amber"})
	layout.decor = decor
	for line: Array in Workshops.aisle_lines(layout):
		layout.decor.append({"kind": "aisle_line", "from": line[0], "to": line[1]})
	layout.mounts = RoomMounts.of(layout)
	return layout
