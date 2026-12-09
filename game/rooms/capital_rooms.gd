## Rules §8ям.6 (task 31.11, the decree «Капремонт»): its own rooms - two a
## tier (§8ям.6: «шаблоны с секциями - по 2-3 на ярус: ярус 1 - подъезд или
## квартира, ярус 2 - цех»), Godot geometry and ready kits. Their floor is open
## for its sections (decree/capital_cell 4 m: each room's size a multiple of it),
## its things flush on the walls, its columns by the walls - a section under a
## thing or a column, or by a door, never falls. Tier 1: the entrance (a stair
## hall of the house, its mail boxes and benches) and the communal flat (its
## kitchen along the walls); tier 2 (its ids t2_ + form: the workshops' dress,
## Workshops.make): the shop (lathes on its long walls) and the bay (its four
## columns, the store's racks). Mirrored: left for right.
class_name CapitalRooms
extends RefCounted

const ENTRANCE := &"capital_entrance"
const FLAT := &"capital_flat"
const SHOP := &"capital_shop"
const BAY := &"capital_bay"
## The forms made here (tier 2's ids are RoomTemplates.T2_PREFIX + form).
const IDS: Array[StringName] = [ENTRANCE, FLAT, SHOP, BAY]
## The decree's places by tier.
const TIER_1: Array[StringName] = [ENTRANCE, FLAT]
const TIER_2: Array[StringName] = [&"t2_capital_shop", &"t2_capital_bay"]
const COLUMN := 0.9

## Each room: its size, the hero's spawn, its door out (north), its ways in
## [point, kind], its columns' middles, its kits [name, centre, yaw]. Its door,
## its ways in and its columns in its north row of sections (never falling: by
## the door), its things by the walls - the rest of its floor open to fall to
## ~40 %. Each way in's line clear for the widest body 4 m in (31.11c, rules
## 8яи: EntryPoints.walk_clear - a side wall's things south of its way, the
## north wall's off its ways; the soak's creeps came in by the shop's east way
## into the corner its cabinet shut).
const ROOMS: Dictionary = {
	ENTRANCE: {
		"size": Vector2(20.0, 16.0),
		"spawn": Vector2(0.0, 5.8),
		"door": Vector2(0.0, -8.0),
		"ways": [[Vector2(-10.0, -6.5), EntryPoint.KIND_DOOR], [Vector2(10.0, -6.5), EntryPoint.KIND_DOOR], [Vector2(-6.0, -8.0), EntryPoint.KIND_FRONT]],
		"columns": [Vector2(-3.2, -5.6), Vector2(3.2, -5.6)],
		"kits": [
			["hall_mail", Vector2(-9.55, -4.6), 90.0],
			["hall_bench", Vector2(9.6, -3.7), -90.0],
			["flat_coats", Vector2(4.0, -7.6), 0.0],
		],
	},
	FLAT: {
		"size": Vector2(24.0, 16.0),
		"spawn": Vector2(0.0, 5.8),
		"door": Vector2(0.0, -8.0),
		"ways": [[Vector2(-12.0, -6.5), EntryPoint.KIND_DOOR], [Vector2(12.0, -6.5), EntryPoint.KIND_DOOR], [Vector2(7.0, -8.0), EntryPoint.KIND_DOOR]],
		"columns": [],
		"kits": [
			["kitchen_commons", Vector2(-4.5, -7.4), 0.0],
			["kitchen_dinner", Vector2(-11.3, -4.3), 90.0],
			["flat_coats", Vector2(4.5, -7.6), 0.0],
		],
	},
	SHOP: {
		"size": Vector2(24.0, 16.0),
		"spawn": Vector2(0.0, 5.8),
		"door": Vector2(0.0, -8.0),
		"ways": [[Vector2(-12.0, -6.5), EntryPoint.KIND_DOOR], [Vector2(12.0, -6.5), EntryPoint.KIND_DOOR], [Vector2(-9.0, -8.0), EntryPoint.KIND_DOOR]],
		"columns": [],
		"kits": [
			["cnc_lathe", Vector2(-5.0, -7.3), 0.0],
			["cnc_lathe", Vector2(5.0, -7.3), 0.0],
			["shop_bench", Vector2(-11.5, -4.8), 90.0],
			["tech_cabinets", Vector2(11.0, -3.8), -90.0],
		],
	},
	BAY: {
		"size": Vector2(20.0, 20.0),
		"spawn": Vector2(0.0, 7.8),
		"door": Vector2(0.0, -10.0),
		"ways": [[Vector2(-10.0, -8.5), EntryPoint.KIND_DOOR], [Vector2(10.0, -8.5), EntryPoint.KIND_DOOR], [Vector2(3.4, -10.0), EntryPoint.KIND_DOOR]],
		"columns": [Vector2(-6.0, -7.0), Vector2(6.0, -7.0)],
		"kits": [
			["store_rack", Vector2(-3.5, -9.4), 0.0],
			["parts_pallet", Vector2(-9.4, -7.0), 90.0],
			["store_crates", Vector2(9.4, -6.6), -90.0],
		],
	},
}


## The layout of `form` (IDS); `mirrored` left for right.
static func make(form: StringName, mirrored: bool = false) -> RoomLayout:
	var room: Dictionary = ROOMS[form]
	var flip := -1.0 if mirrored else 1.0
	var layout := RoomLayout.new()
	layout.id = StringName(String(form) + (AssemblyPicks.MIRRORED if mirrored else ""))
	layout.size = room["size"]
	layout.player_spawn = _flipped(room["spawn"], flip)
	var spawns := PackedVector2Array()
	for at: Vector2 in [Vector2(-0.3, -0.2), Vector2(0.3, -0.2), Vector2(0.0, -0.35)]:
		spawns.append(Vector2(layout.size.x * at.x * flip, layout.size.y * at.y))
	layout.enemy_spawns = spawns
	var obstacles: Array[Rect2] = []
	var kinds: Array[StringName] = []
	for at: Vector2 in room["columns"]:
		var middle := _flipped(at, flip)
		obstacles.append(Rect2(middle - Vector2(COLUMN, COLUMN) * 0.5, Vector2(COLUMN, COLUMN)))
		kinds.append(RoomTemplates.PILLAR)
	layout.obstacles.assign(obstacles)
	layout.obstacle_kinds.assign(kinds)
	var kits: Array = []
	for kit: Array in room["kits"]:
		kits.append([kit[0], _flipped(kit[1], flip), float(kit[2]) * flip])
	PlaceRooms._kits(layout, kits)
	var ways: Array = []
	for way: Array in room["ways"]:
		ways.append([_flipped(way[0], flip), way[1]])
	PlaceRooms._ways(layout, ways)
	layout.doors = PackedVector2Array([_flipped(room["door"], flip)])
	layout.themes.assign([])
	return layout


static func _flipped(at: Vector2, flip: float) -> Vector2:
	return Vector2(at.x * flip, at.y)
