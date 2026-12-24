## The class of civil defence (rules §8яяв): the three practice rooms between the shelter and the hall, a new game's
## first run only. Data only: what stands where; what a room teaches is its lesson's (run/lessons/). North (-Z) is
## the way on, the hero comes in from the south.
class_name ClassRooms
extends RefCounted

const STORE := &"class_store"
const DUMMIES := &"class_dummies"
const ALARM := &"class_alarm"
const IDS: Array[StringName] = [STORE, DUMMIES, ALARM]

## The pit across the store: narrower than a dash (3.5 m), wider than any step.
const STORE_PIT := Rect2(-4.5, -2.5, 9.0, 2.1)
## The junk across the store, wall to wall: kits of one block (1.5 x 1.3), no gap a body fits in.
const STORE_JUNK_Z := 1.4
const STORE_JUNK: Array[String] = ["junk_crates", "store_crates", "flat_bundles", "store_crates", "junk_crates", "store_crates"]
const JUNK_STEP := 1.5
## The partition of the dummies' room: wardrobes heaped in the way between two rows of cabinets.
const PARTITION_Z := -1.1
const PARTITION := Rect2(-1.4, -1.55, 2.8, 0.9)
const PARTITION_THINGS := &"props:wardrobe,wardrobe,wardrobe"

## Each room: its size, the spawn, its doors (the way on first), its kits [name, centre, yaw, break class], its
## decor kits [name, at, yaw, lift] and its lamps' places.
const ROOMS: Dictionary[StringName, Dictionary] = {
	STORE: {
		"size": Vector2(9.0, 8.8), "spawn": Vector2(0.0, 3.3),
		"doors": [Vector2(0.0, -4.4)],
		"kits": [],
		"decor": [
			[&"wall_shelf_high", Vector2(4.48, -3.4), -90.0], [&"wall_cables", Vector2(-3.2, -4.38), 0.0],
			[&"wall_notice", Vector2(4.48, 3.1), -90.0], [&"wall_stand", Vector2(-4.48, 2.9), 90.0],
		],
		"lamps": [Vector2(0.0, 3.0), Vector2(0.0, -3.4)],
	},
	DUMMIES: {
		"size": Vector2(10.8, 8.6), "spawn": Vector2(0.8, 3.1),
		"doors": [Vector2(0.0, -4.3)],
		"kits": [
			["office_cabinets", Vector2(-2.4, PARTITION_Z), 0.0, RoomLayout.BREAK_BEARING],
			["office_cabinets", Vector2(-4.4, PARTITION_Z), 0.0, RoomLayout.BREAK_BEARING],
			["office_cabinets", Vector2(2.4, PARTITION_Z), 0.0, RoomLayout.BREAK_BEARING],
			["office_cabinets", Vector2(4.4, PARTITION_Z), 0.0, RoomLayout.BREAK_BEARING],
		],
		"decor": [
			[&"wall_stand", Vector2(5.38, 1.4), -90.0], [&"wall_notice", Vector2(-3.6, -4.28), 0.0],
			[&"wall_stand", Vector2(3.4, -4.28), 0.0],
		],
		"lamps": [Vector2(0.0, 1.8)],
	},
	ALARM: {
		"size": Vector2(12.0, 8.8), "spawn": Vector2(0.0, 0.9),
		"doors": [Vector2(0.0, -4.4)],
		"kits": [],
		"decor": [
			[&"loudspeaker", Vector2(-4.4, -4.38), 0.0], [&"wall_stand", Vector2(3.6, -4.38), 0.0],
			[&"wall_notice", Vector2(-2.6, -4.38), 0.0], [&"wall_stand", Vector2(5.98, 0.0), -90.0],
		],
		"lamps": [Vector2(0.0, 0.0)],
	},
}
## Where the dummies stand, by the west wall: a strong strike sends them into that wall.
const STANDS: Array[Vector2] = [Vector2(-3.7, 0.6), Vector2(-3.7, 1.75), Vector2(-3.7, 2.9)]


static func make(id: StringName) -> RoomLayout:
	var data := ROOMS[id]
	var layout := RoomLayout.new()
	layout.id = id
	layout.size = data["size"]
	layout.player_spawn = data["spawn"]
	layout.enemy_spawns = PackedVector2Array()
	layout.calm_floor = true
	layout.themes.assign([])
	layout.dress_seed = hash(id)
	var kits: Array = data["kits"]
	var decor: Array = data["decor"]
	var doors: Array[Vector2] = []
	doors.assign(data["doors"] as Array)
	PlaceKit.add_kits(layout, kits)
	if id == DUMMIES:
		layout.obstacles.append(PARTITION)
		layout.obstacle_kinds.append(PARTITION_THINGS)
		layout.obstacle_yaws.append(0.0)
		layout.obstacle_breaks.append(RoomLayout.BREAK_COVER)
	if id == STORE:
		PlaceKit.add_kits(layout, _store_junk())
		layout.drops = [STORE_PIT] as Array[Rect2]
	layout.doors = PackedVector2Array(doors)
	PlaceKit.add_decor(layout, decor)
	for at: Vector2 in data["lamps"]:
		layout.decor.append({"kind": "lamp", "name": "Lamp_Class", "at": at, "height": 2.6, "energy": 3.0, "angle": 80.0, "soft": 1.6, "color": "cold", "bulb": true})
	return layout


static func _store_junk() -> Array:
	var out: Array = []
	for index in STORE_JUNK.size():
		out.append([STORE_JUNK[index], Vector2((float(index) - float(STORE_JUNK.size() - 1) * 0.5) * JUNK_STEP, STORE_JUNK_Z), 0.0, RoomLayout.BREAK_COVER])
	return out
