## Task 49.P3 (the author: «между ярусами предлагаю добавить комнату, назвать «Схрон» —
## там аптечка на 50 хп + лишняя карта улучшений»; «референс комнаты можешь склеить из
## того, что мы брали для комнаты соседей»): the stash between the tiers - a
## neighbour's room's size (EventRoom.SIZE) of the props of the neighbours' rooms
## (NeighbourRooms): the storekeeper's shelves along the north wall, the storeroom's
## boxes along the west one, a parts bin in the south-west corner, a warm lamp over
## them. The hero in by the south wall (EventRoom's way in), the way on in the north
## wall (EventRoom.EXIT); no enemy, no hazard. Always after a tier's boss, so of the
## workshops' look (concrete, the wainscot). The medkit and the card where MEDKIT and
## CARD say, over 3 m apart: E by one never takes the other (both poll E).
class_name StashRoom
extends RefCounted

const ID := &"t2_stash"
const IDS: Array[StringName] = [ID]
## The room line's name («Схрон»), the medkit's title.
const NAME_KEY := &"STASH_NAME"
const MEDKIT_KEY := &"STASH_MEDKIT"
## The things laid there (the room's flat x, z): the card before the shelves
## (RewardsPart.upgrade_spot nearest it), the medkit in the south-east under the east
## lamp - both off the way on's sign and its floor arrow (the first frames: the card
## by the door, «ДАЛЬШЕ» under its E; north of it upgrade_spot finds no free sight).
const MEDKIT := Vector2(2.3, 0.6)
const CARD := Vector2(-1.4, -0.9)
## [kit, centre, yaw] (yaw: the front from +Z; -90 faces east).
const KITS: Array = [
	["nb_store_shelves", Vector2(-2.05, -2.25), 0.0],
	["nb_storeroom", Vector2(-2.95, 0.4), -90.0],
	["parts_bin", Vector2(-2.7, 1.95), 0.0],
]
const WALLS: Array = [
	[&"loudspeaker", Vector2(3.23, -2.1), 90.0],
	[&"upravdom_eye", Vector2(3.23, 1.6), 90.0],
]
const LAMP := Vector2(-1.4, -0.7)


## A fresh layout of `id` (one of IDS).
static func make(id: StringName = ID) -> RoomLayout:
	var layout := PlaceRooms._base(EventRoom.SIZE, EventRoom.SPAWN, [EventRoom.ENEMY_SPAWN] as Array[Vector2])
	layout.id = id
	layout.calm_floor = true
	layout.themes.assign([])
	layout.set_meta(Door.SIGNS_META, EventRoom.OWN_SIGNS)
	PlaceRooms._kits(layout, KITS)
	layout.doors = PackedVector2Array([EventRoom.EXIT])
	layout.exit_look = RoomLayout.EXIT_ENTRANCE
	PlaceRooms._dress(layout, WALLS)
	PlaceRooms._ways(layout, [[Vector2(EventRoom.ENTRANCE_X, EventRoom.SIZE.y * 0.5), EntryPoint.KIND_DOOR]])
	layout.decor.append(EventRoom._lamp(LAMP, "warm"))
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.floor_tint = Workshops.FLOOR_TINT
	layout.decor.append({"kind": "wainscot"})
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(0.9, 1.0), "size": 1.0, "kind": "debris", "yaw": 30.0},
	] as Array[Dictionary]
	layout.neon = false
	PropScale.grow(layout)
	return layout
