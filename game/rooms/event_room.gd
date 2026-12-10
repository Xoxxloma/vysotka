## Rules §8яп.2, task 35.3 (the author on build task-34: «комната, которая с
## жителем, — нужно сделать её маленькой, типа тамбура: там ничего не происходит, и
## большое помещение выглядит аляповато»; it changes §8ш.1): a resident's event in
## a room of its own, about 6.5 x 5 m, on either tier - not a fight's template. The
## hero in by the south wall (its door: a way in, drawn as a door), the way on by the
## north wall's door, a second one in the east wall (a fork's two places: with one
## the fork would be lost); the resident by his thing (RESIDENT_META: his spot,
## off the hero's), the walls dressed as the tier's: tier 1 a block's entrance
## hall (the mailboxes, the notices, the switchboard, the Housekeeper's eye), tier 2
## a workshop's checkpoint (a row of turnstiles, the punch clock, the locker bench,
## the loudspeaker, the honour board). No hazard; one spot an enemy may stand at
## (the foreman's competition, §8ш.3). Between things and walls flush (under 0.5
## m) or a way (2.5 m and more: R-55).
class_name EventRoom
extends RefCounted

## §8яп.2 (the lead on its first frames: «маленькую, как тамбур», not a tiny box
## in the dark): the camera's share of its distance in this room - the room in the
## frame with room to spare (CameraRig.near); 1 elsewhere.
const TUNING: Dictionary[StringName, float] = {&"room/event_camera_fit": 0.55}
## Its doors' signs (Door.SIGNS_META), narrow and low (a fork's three lines high
## met the room line at the top of the screen and faded, §10.9): the north one 1 m
## out of its doorway, the room's middle, the east one by its own, on the right -
## apart, off the resident's name on the left.
const SIGNS: Array = [[Vector3(0.0, 1.2, 1.0), 2.4, 34], [Vector3(0.0, 0.8, 0.6), 1.8, 34]]

const VESTIBULE := &"event_vestibule"
const CHECKPOINT := &"t2_event_checkpoint"
const IDS: Array[StringName] = [VESTIBULE, CHECKPOINT]
const SIZE := Vector2(6.5, 5.0)
const SPAWN := Vector2(0.4, 1.4)
## Where the resident stands (his thing THING_SIDE east of him): his spot for
## RunDirector's events (_resident_spot), 3 m from the hero's.
const RESIDENT_META := &"resident_spot"
const RESIDENT := Vector2(-1.9, -0.8)
## The way in's door: the south wall, east of the hero's spot.
const ENTRANCE_X := 1.9
## The ways on: the north wall's middle; the east wall's.
const DOORS: Array[Vector2] = [Vector2(0.0, -2.5), Vector2(3.25, -0.4)]
## The foreman's elite (§8ш.3) - in the north-east, by the east door.
const ENEMY_SPAWN := Vector2(1.9, -1.4)
## Tier 1's entrance hall: [kit, centre, yaw] (yaw: the front from +Z; -90 east, 90 west).
## The mailboxes on the south wall's west end, by the way in (PropScale grows
## them as furniture: off the resident's spot).
const HALL_KITS: Array = [
	["hall_mail", Vector2(-2.05, 2.15), 180.0],
]
const HALL_WALLS: Array = [
	[&"wall_notice", Vector2(-2.2, -2.48), 0.0],
	[&"electrical", Vector2(2.2, -2.48), 0.0],
	[&"upravdom_eye", Vector2(-3.23, -1.6), -90.0],
	[&"wall_pipes", Vector2(3.23, 1.6), 90.0],
]
## Tier 2's checkpoint: the turnstiles' row against the west wall's south end,
## across the way in (the way past it 3.4 m), the punch clock by the east wall.
const SHOP_KITS: Array = [
	["turnstiles", Vector2(-1.7, 0.55), 0.0],
	["punch_clock", Vector2(2.95, 1.6), 90.0],
	["locker_bench", Vector2(-2.2, -2.33), 0.0],
]
const SHOP_WALLS: Array = [
	[&"loudspeaker", Vector2(-3.23, -1.0), -90.0],
	[&"honor_empty", Vector2(2.2, -2.48), 0.0],
	[&"upravdom_eye", Vector2(3.23, 1.0), 90.0],
]


## The camera's share of its distance in `layout` (this room's knob; 1 in any other).
static func camera_share(layout: RoomLayout) -> float:
	if layout == null or not IDS.has(layout.id):
		return 1.0
	return Tuning.f(&"room/event_camera_fit", TUNING[&"room/event_camera_fit"])


## The event room's template on tier `level`.
static func template(level: int) -> StringName:
	return CHECKPOINT if level >= 2 else VESTIBULE


## A fresh layout of `id` (one of IDS).
static func make(id: StringName) -> RoomLayout:
	var shop := id == CHECKPOINT
	var layout := PlaceRooms._base(SIZE, SPAWN, [ENEMY_SPAWN] as Array[Vector2])
	layout.id = id
	layout.calm_floor = true
	layout.themes.assign([])
	layout.set_meta(RESIDENT_META, RESIDENT)
	layout.set_meta(Door.SIGNS_META, SIGNS)
	PlaceRooms._kits(layout, SHOP_KITS if shop else HALL_KITS)
	layout.doors = PackedVector2Array(DOORS)
	PlaceRooms._dress(layout, SHOP_WALLS if shop else HALL_WALLS)
	# The hero's way in: a door in the south wall east of him (over his spot the
	# door's leaf hid his legs from the camera).
	PlaceRooms._ways(layout, [[Vector2(ENTRANCE_X, SIZE.y * 0.5), EntryPoint.KIND_DOOR]])
	layout.decor.append_array([
		{"kind": "lamp", "name": "Lamp_Event", "at": Vector2(0.0, -0.4), "height": 2.6, "energy": 3.0, "angle": 75.0, "soft": 1.5, "color": "cold", "bulb": true},
	] as Array[Dictionary])
	if shop:
		layout.surface = RoomLayout.SURFACE_CONCRETE
		layout.floor_tint = Workshops.FLOOR_TINT
		layout.decor.append({"kind": "wainscot"})
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(1.4, 0.6), "size": 1.2, "kind": "debris", "yaw": 30.0},
		{"at": Vector2(-1.8, -1.6), "size": 1.0, "kind": "puddle" if shop else "newspapers", "yaw": 70.0},
	] as Array[Dictionary]
	layout.neon = false
	PropScale.grow(layout)
	return layout
