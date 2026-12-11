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
## §8яр.1 (task 40.1, the author on the second tour: «все без исключения комнаты
## пересвечены, из-за них видна часть грехов»): its light - RoomLook's three centre
## lamps (a hall's, 25 m across; here all three over 6.5 x 5 m: 70 % of the
## floor's light) and the LED board's pool over its way on (LedBoard.pool_share,
## a seventh of it) at room/event_light of theirs (light_share), its own lamp
## (Lamp_Event) of room/event_lamp. The floor as drawn round the hero 0.32-0.45
## (the probe's median luminance; 0.69-0.87 before), a fighting room's 0.24-0.35.
const TUNING: Dictionary[StringName, float] = {&"room/event_camera_fit": 0.55, &"room/event_light": 0.1, &"room/event_lamp": 1.2}
## Its doors' signs (Door.SIGNS_META), narrow and low (a fork's three lines high
## met the room line at the top of the screen and faded, §10.9): the north one 1 m
## out of its doorway, the room's middle, the east one by its own, on the right -
## apart, off the resident's name on the left.
const SIGNS: Array = [[Vector3(0.0, 1.2, 1.0), 2.4, 34], [Vector3(0.0, 0.8, 0.6), 1.8, 34]]

const VESTIBULE := &"event_vestibule"
const CHECKPOINT := &"t2_event_checkpoint"
## §8яр.1 (task 39.6): each neighbour's own room (NeighbourRooms), the two above
## where the room has no event (every one met).
const IDS: Array[StringName] = [VESTIBULE, CHECKPOINT,
	&"event_moonshine", &"event_queue", &"event_snitch", &"event_radio", &"event_granny", &"event_stray_thing",
	&"t2_event_foreman", &"t2_event_storekeeper", &"t2_event_red_corner", &"t2_event_off_shift", &"t2_event_stray_thing"]
const NEIGHBOUR_ROOMS := preload("res://rooms/neighbour_rooms.gd")
## §8яр.1: what the neighbour's room tells his Resident (dev2's, task 39): the
## point he faces, his thing's spot and yaw (Vector2.INF: the room has it),
## the second thing's, those with him (in the room's flat x, z).
const FACE_META := &"resident_face"
const THING_META := &"thing_spot"
const THING_YAW_META := &"thing_yaw"
const BESIDE_META := &"beside_spot"
const BESIDE_YAW_META := &"beside_yaw"
const COMPANIONS_META := &"companion_spots"
## §8яр.1 (39.4): the obstacles that are his things (indices), their looks put in
## THINGS_GROUP as the room is entered (mark_things) - QA's measure of «у стены».
const OWN_META := &"neighbour_obstacles"
const THINGS_GROUP := &"neighbour_things"
## His thing's body (Resident draws the thing): a kit that draws nothing.
const THING_BODY := "nb_thing"
## §8яр.1 (39.5): the way on in the north wall east of its middle (the west half
## the neighbour's), 2 m off the east corner; a fork's second in the east wall,
## there only when a fork comes after the room (ways_on).
const EXIT := Vector2(1.25, -2.5)
const OWN_SIGNS: Array = [[Vector3(0.0, 1.2, 1.0), 2.4, 34], [Vector3(0.0, 0.8, 0.6), 1.8, 34]]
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


## True for a room of this size: a resident's (IDS), the stash between the tiers
## (task 49.P3, StashRoom) - its camera, its light, no posters.
static func is_small(id: StringName) -> bool:
	return IDS.has(id) or StashRoom.IDS.has(id)


## The camera's share of its distance in `layout` (this room's knob; 1 in any other).
static func camera_share(layout: RoomLayout) -> float:
	if layout == null or not is_small(layout.id):
		return 1.0
	return Tuning.f(&"room/event_camera_fit", TUNING[&"room/event_camera_fit"])


## §8яр.1 (40.1): the share of RoomLook's centre lamps and the LED board's pool in
## `layout` (this room's knob; 1 in any other).
static func light_share(layout: RoomLayout) -> float:
	if layout == null or not is_small(layout.id):
		return 1.0
	return Tuning.f(&"room/event_light", TUNING[&"room/event_light"])


## §8яр.1 (40.1): its own lamp over `at`, of the room's `color`.
static func _lamp(at: Vector2, color: String) -> Dictionary:
	var energy := Tuning.f(&"room/event_lamp", TUNING[&"room/event_lamp"])
	return {"kind": "lamp", "name": "Lamp_Event", "at": at, "height": 2.6, "energy": energy, "angle": 75.0, "soft": 1.5, "color": color, "bulb": true}


## The event room's template on tier `level`: §8яр.1 its neighbour's own room
## (`event`'s), the tier's old one where it has none.
static func template(level: int, event: StringName = &"") -> StringName:
	var own := room_of(level, event)
	if own != &"":
		return own
	return CHECKPOINT if level >= 2 else VESTIBULE


## §8яр.1: the room of `event`'s neighbour on tier `level`; &"" none.
static func room_of(level: int, event: StringName) -> StringName:
	if event == &"":
		return &""
	var id := StringName(("t2_event_" if level >= 2 else "event_") + String(event))
	return id if NEIGHBOUR_ROOMS.ROOMS.has(id) else &""


## §8яр.1 (39.5): the fork's second way on only where a fork comes after the
## room - else one door, no third one boarded (the author's notes).
static func ways_on(layout: RoomLayout, fork_after: bool) -> void:
	if layout != null and NEIGHBOUR_ROOMS.ROOMS.has(layout.id) and not fork_after and layout.doors.size() > 1:
		layout.doors = PackedVector2Array([layout.doors[0]])


## §8яр.1 (39.4): his things' looks (OWN_META) into THINGS_GROUP, once its look is built.
static func mark_things(arena: Node) -> int:
	var layout: RoomLayout = arena.get(&"layout") if arena != null else null
	if layout == null or not layout.has_meta(OWN_META):
		return 0
	var look := arena.get_node_or_null(NodePath("Geometry/" + RoomLook.LOOK_NAME))
	if look == null:
		return 0
	var marked := 0
	for index: int in layout.get_meta(OWN_META):
		var holder := look.get_node_or_null(NodePath("Obstacle%d" % index))
		if holder != null:
			holder.add_to_group(THINGS_GROUP)
			marked += 1
	return marked


## A fresh layout of `id` (one of IDS).
static func make(id: StringName) -> RoomLayout:
	if NEIGHBOUR_ROOMS.ROOMS.has(id):
		return _own(id)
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
	layout.decor.append(_lamp(Vector2(0.0, -0.4), "cold"))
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


## §8яр.1 (task 39.6): `id`'s neighbour's own room (NeighbourRooms.ROOMS).
static func _own(id: StringName) -> RoomLayout:
	var room: Dictionary = NEIGHBOUR_ROOMS.ROOMS[id]
	var shop := String(id).begins_with(RoomTemplates.T2_PREFIX)
	var layout := PlaceRooms._base(SIZE, SPAWN, [room.get("enemy", ENEMY_SPAWN)] as Array[Vector2])
	layout.id = id
	layout.calm_floor = true
	layout.themes.assign([])
	layout.set_meta(RESIDENT_META, room["resident"])
	if room.has("face"):
		layout.set_meta(FACE_META, room["face"])
	if room.has("companions"):
		layout.set_meta(COMPANIONS_META, (room["companions"] as Array).duplicate())
	for key: StringName in room.get("meta", {}):
		layout.set_meta(key, room["meta"][key])
	layout.set_meta(Door.SIGNS_META, OWN_SIGNS)
	PlaceRooms._kits(layout, room.get("kits", []))
	var own := PackedInt32Array()
	for index in layout.obstacles.size():
		own.append(index)
	layout.set_meta(OWN_META, own)
	PlaceRooms._kits(layout, room.get("furniture", []))
	# His thing and the one beside it: where the room puts them, a body under each.
	for pair: Array in [["thing", THING_META, THING_YAW_META], ["beside", BESIDE_META, BESIDE_YAW_META]]:
		if room.has(pair[0]):
			var spot: Array = room[pair[0]]
			layout.set_meta(pair[1], spot[0])
			layout.set_meta(pair[2], float(spot[1]))
			_body(layout, spot[0], float(spot[1]), spot[2])
	if room.has("stray"):
		_body(layout, room["resident"], 0.0, room["stray"])
	layout.doors = PackedVector2Array([EXIT, DOORS[1]])
	# 39.5: its way on drawn as its way in (DoorLook._dress_entrance).
	layout.exit_look = RoomLayout.EXIT_ENTRANCE
	PlaceRooms._dress(layout, room.get("walls", []))
	for words: Array in room.get("stencils", []):
		layout.decor.append({"kind": "stencil", "text": Strings.of(words[0]), "at": words[1], "lift": words[2], "height": words[3]})
	PlaceRooms._ways(layout, [[Vector2(ENTRANCE_X, SIZE.y * 0.5), EntryPoint.KIND_DOOR]])
	layout.decor.append(_lamp(room.get("lamp", Vector2(-1.3, -0.8)), room.get("light", "cold")))
	layout.floor_patches = [] as Array[Dictionary]
	if shop:
		layout.surface = RoomLayout.SURFACE_CONCRETE
		layout.floor_tint = Workshops.FLOOR_TINT
		layout.decor.append({"kind": "wainscot"})
	elif String(room.get("floor", "")) != "":
		layout.floor_patches = [{"rect": Rect2(-SIZE * 0.5, SIZE), "surface": room["floor"], "whole": true}] as Array[Dictionary]
	layout.decals = [] as Array[Dictionary]
	layout.neon = false
	PropScale.grow(layout)
	return layout


## A body of `foot` (x by z at yaw 0) at `at`, turned by `yaw` to the nearest
## quarter: a thing the Resident draws, no one runs through it (39.4).
static func _body(layout: RoomLayout, at: Vector2, yaw: float, foot: Vector2) -> void:
	if posmod(roundi(yaw / 90.0), 2) == 1:
		foot = Vector2(foot.y, foot.x)
	PlaceRooms._things_more(layout, [[Rect2(at - foot * 0.5, foot), StringName(PlaceRooms.KIT_PREFIX + THING_BODY), 0.0]])
