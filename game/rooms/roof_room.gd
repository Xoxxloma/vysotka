## The roof (§8ф.2, §8ф.8): the run's last room, under the night sky. Parapet gaps are a drop for a flung
## enemy (§2.14) and a wall for the hero (Layers.EDGE); the Housekeeper's core and antennas in the north,
## the hatch he came up by in the south; no doors out.
class_name RoofRoom
extends RefCounted

const ID := &"roof"
const SIZE := Vector2(24.0, 18.0)
## The hero in front of the hatch he came up by.
const SPAWN := Vector2(0.0, 6.3)
## The core's middle (its kit's centre) and the antennas' (§8ф.2), room XZ.
const CORE := Vector2(0.0, -8.1)
## The core's own body (HouseCore) in front of its kit.
const CORE_FRONT := Vector2(0.0, -6.9)
const ANTENNAS: Array[Vector2] = [Vector2(-7.0, -3.5), Vector2(7.0, -3.5), Vector2(0.0, 2.5)]
## The hatch (§8х.10: the way down) and the gap into the light (north-east of
## the core, beyond it and the spire).
const HATCH := Vector2(0.0, 8.2)
const LIGHT_GAP := Rect2(6.5, -9.0, 3.0, 1.0)
## Its kits (game/rooms/kits): [name, centre, yaw (degrees, the kit's front from +Z)].
const KITS: Array = [
	["roof_core", CORE, 0.0],
	["roof_booth", Vector2(-10.9, -5.0), 0.0],
	["roof_booth", Vector2(10.9, -5.0), 0.0],
	["roof_vent", Vector2(-5.0, 4.5), 0.0],
	["roof_vent", Vector2(4.5, 5.5), 90.0],
	["roof_tank", Vector2(8.0, 2.0), 0.0],
	["roof_hatch", HATCH, 0.0],
]
## The gaps of the parapet: drops 1 m deep along the walls (§8ф.2).
const GAPS: Array[Rect2] = [
	Rect2(-12.0, -1.5, 1.0, 3.0), Rect2(-12.0, 4.5, 1.0, 3.0),
	Rect2(11.0, -1.5, 1.0, 3.0), Rect2(11.0, 4.5, 1.0, 3.0),
	Rect2(-8.0, 8.0, 3.0, 1.0), Rect2(5.0, 8.0, 3.0, 1.0),
	LIGHT_GAP,
]
## The hero's wall over a gap stands this much over it each way.
const WALL_OVER := 0.02
## The ways in (EntryPoint kinds): the stair housings' doors, the side walls' hatches.
const WAYS: Array = [
	[Vector2(-9.8, -5.0), RoomLayout.ENTRY_DOOR],
	[Vector2(9.8, -5.0), RoomLayout.ENTRY_DOOR],
	[Vector2(-12.0, 3.0), RoomLayout.ENTRY_CHUTE],
	[Vector2(12.0, 3.0), RoomLayout.ENTRY_CHUTE],
]
## Where a wave stands when it does not come from the world.
const ENEMY_SPAWNS: Array[Vector2] = [
	Vector2(-8.5, -6.8), Vector2(8.5, -6.8), Vector2(-4.0, -1.0), Vector2(4.0, -1.0),
	Vector2(-9.0, 2.6), Vector2(9.5, 5.5),
]
## The node of the light's gap (an empty Node3D in its middle).
const LIGHT_GAP_NODE := "RoofLightGap"
## The hatch's kit node (its lid the child "Lid").
const HATCH_NODE := "Kit_roof_hatch"
## The roof's tar: the concrete darker.
const FLOOR_TINT := Color(0.58, 0.58, 0.62)


static func make() -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = SIZE
	layout.player_spawn = SPAWN
	layout.enemy_spawns = PackedVector2Array(ENEMY_SPAWNS)
	layout.calm_floor = true
	layout.neon = false
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.floor_tint = FLOOR_TINT
	layout.themes.assign([])
	PlaceKit.add_kits(layout, KITS)
	layout.drops = GAPS.duplicate()
	layout.hero_walls = []
	for gap in GAPS:
		layout.hero_walls.append(gap.grow(WALL_OVER))
	PlaceKit.set_ways(layout, WAYS)
	layout.doors = PackedVector2Array()
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-3.0, 0.5), "size": 2.0, "kind": "puddle", "yaw": 20.0},
		{"at": Vector2(5.5, -1.5), "size": 1.4, "kind": "debris", "yaw": 70.0},
		{"at": Vector2(-8.0, 6.0), "size": 1.6, "kind": "puddle", "yaw": 110.0},
	] as Array[Dictionary]
	return layout


## The roof's own nodes (Arena.build, under its geometry): the light gap's marker.
static func build(geometry: Node3D) -> void:
	var marker := Node3D.new()
	marker.name = LIGHT_GAP_NODE
	marker.position = Vector3(LIGHT_GAP.get_center().x, 0.0, LIGHT_GAP.get_center().y)
	geometry.add_child(marker)


## The roof's two places (§8х.10), world points on its floor: `light` in front of the gap north-east
## of the core, `hatch` in front of the hatch the hero came up by.
static func spots(arena: ArenaFrame) -> Dictionary:
	var light := Vector2(LIGHT_GAP.get_center().x, LIGHT_GAP.end.y + 0.6)
	var hatch := Vector2(HATCH.x, HATCH.y - 1.4)
	return {
		"light": arena.to_global(Vector3(light.x, 0.0, light.y)),
		"hatch": arena.to_global(Vector3(hatch.x, 0.0, hatch.y)),
	}


## The hatch's kit node of `arena` (its lid the child "Lid"); null before its look.
static func hatch_of(arena: ArenaFrame) -> Node3D:
	return arena.find_child(HATCH_NODE, true, false) as Node3D if arena != null else null
