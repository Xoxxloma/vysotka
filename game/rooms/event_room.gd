## §8яп.2: a resident's event in a small room of its own (a vestibule, about 6.5 x 5 m) on either tier - in by
## the south wall, the way on by the north door, a fork's second in the east wall; the resident by his thing,
## the walls dressed as the tier's. No hazard; one enemy spot (§8ш.3). Things flush with walls or 2.5 m off.
class_name EventRoom
extends RefCounted

## §8яп.2: the camera's share of its distance in this room - the room in the frame with room to spare
## (CameraRig.near); 1 elsewhere. §8яр.1: its light - RoomLook's centre lamps and the LED board's pool at
## room/event_light of theirs (light_share), its own lamp of room/event_lamp: three hall lamps over so small
## a floor overexpose it.
const TUNING: Dictionary[StringName, float] = {&"room/event_camera_fit": 0.55, &"room/event_light": 0.1, &"room/event_lamp": 1.2}
## Its doors' signs (Door.SIGNS_META), narrow and low so a fork's lines stay off the room line (§10.9): the
## north one out of its doorway, the east one by its own - apart, off the resident's name on the left.
const SIGNS: Array = [[Vector3(0.0, 1.2, 1.0), 2.4, 34], [Vector3(0.0, 0.8, 0.6), 1.8, 34]]

const VESTIBULE := &"event_vestibule"
const CHECKPOINT := &"t2_event_checkpoint"
## The tiers' rooms of no one's own, by their places' prefix (TierDef.prefix): no event, or one whose own room is
## another tier's.
const COMMON: Dictionary[String, StringName] = {
	"": VESTIBULE, "t2_": CHECKPOINT, "t3_": &"t3_event_reception", "t4_": &"t4_event_foyer",
}
const NEIGHBOUR_ROOMS := preload("res://rooms/neighbour_rooms.gd")
## §8яр.1: what the neighbour's room tells his Resident: the point he faces, his thing's spot and yaw
## (Vector2.INF: the room has it), the second thing's, those with him (in the room's flat x, z).
const FACE_META := &"resident_face"
const THING_META := &"thing_spot"
const THING_YAW_META := &"thing_yaw"
const BESIDE_META := &"beside_spot"
const BESIDE_YAW_META := &"beside_yaw"
const COMPANIONS_META := &"companion_spots"
## §8яр.1: the obstacles that are his things (indices), their looks put in THINGS_GROUP as the room is
## entered (mark_things) - what «у стены» is measured on.
const OWN_META := &"neighbour_obstacles"
const THINGS_GROUP := &"neighbour_things"
## His thing's body (Resident draws the thing): a kit that draws nothing.
const THING_BODY := "nb_thing"
## §8яр.1: the way on in the north wall east of its middle (the west half the neighbour's), 2 m off the east
## corner; a fork's second in the east wall, there only when a fork comes after the room (ways_on).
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


## Every event room: the tiers' common ones and each neighbour's own (§8яр.1, NeighbourRooms).
static func ids() -> Array[StringName]:
	var out: Array[StringName] = COMMON.values()
	for id: StringName in NEIGHBOUR_ROOMS.ROOMS:
		if not out.has(id):
			out.append(id)
	return out


## True for a room of this size: a resident's (ids) - its camera, its light, no posters.
static func is_small(id: StringName) -> bool:
	return NEIGHBOUR_ROOMS.ROOMS.has(id) or COMMON.values().has(id)


## The camera's share of its distance in `layout` (this room's knob; 1 in any other).
static func camera_share(layout: RoomLayout) -> float:
	if layout == null or not is_small(layout.id):
		return 1.0
	return Tuning.f(&"room/event_camera_fit", TUNING[&"room/event_camera_fit"])


## §8яр.1: the share of RoomLook's centre lamps and the LED board's pool in `layout` (this room's knob; 1 in
## any other).
static func light_share(layout: RoomLayout) -> float:
	if layout == null or not is_small(layout.id):
		return 1.0
	return Tuning.f(&"room/event_light", TUNING[&"room/event_light"])


## §8яр.1: its own lamp over `at`, of the room's `color`, `share` of its light.
static func _lamp(at: Vector2, color: String, share: float = 1.0) -> Dictionary:
	var energy := Tuning.f(&"room/event_lamp", TUNING[&"room/event_lamp"]) * share
	return {"kind": "lamp", "name": "Lamp_Event", "at": at, "height": 2.6, "energy": energy, "angle": 75.0, "soft": 1.5, "color": color, "bulb": true}


## The event room's template on tier `level`: §8яр.1 its neighbour's own room
## (`event`'s), the tier's common one where it has none.
static func template(level: int, event: StringName = &"") -> StringName:
	var own := room_of(level, event)
	if own != &"":
		return own
	return COMMON.get(Tiers.def(level).prefix, VESTIBULE)


## §8яр.1: the room of `event`'s neighbour on tier `level`; &"" none.
static func room_of(level: int, event: StringName) -> StringName:
	if event == &"":
		return &""
	var id := StringName(Tiers.def(level).prefix + "event_" + String(event))
	return id if NEIGHBOUR_ROOMS.ROOMS.has(id) else &""


## §8яр.1: the fork's second way on only where a fork comes after the room - else one door, none boarded.
static func ways_on(layout: RoomLayout, fork_after: bool) -> void:
	if layout != null and NEIGHBOUR_ROOMS.ROOMS.has(layout.id) and not fork_after and layout.doors.size() > 1:
		layout.doors = PackedVector2Array([layout.doors[0]])


## §8яр.1: his things' looks (OWN_META) into THINGS_GROUP, once its look is built.
static func mark_things(arena: ArenaFrame) -> int:
	var layout: RoomLayout = arena.layout if arena != null else null
	if layout == null or not layout.has_meta(OWN_META):
		return 0
	var look := arena.get_node_or_null(NodePath("Geometry/" + RoomKit.LOOK_NAME))
	if look == null:
		return 0
	var marked := 0
	for index: int in layout.get_meta(OWN_META):
		var holder := look.get_node_or_null(NodePath("Obstacle%d" % index))
		if holder != null:
			holder.add_to_group(THINGS_GROUP)
			marked += 1
	return marked


## A fresh layout of `id` (one of ids()).
static func make(id: StringName) -> RoomLayout:
	if NEIGHBOUR_ROOMS.ROOMS.has(id):
		return _own(id)
	var shop := id == CHECKPOINT
	var layout := PlaceKit.blank(SIZE, SPAWN, [ENEMY_SPAWN] as Array[Vector2])
	layout.id = id
	layout.calm_floor = true
	layout.themes.assign([])
	layout.set_meta(RESIDENT_META, RESIDENT)
	layout.set_meta(Door.SIGNS_META, SIGNS)
	PlaceKit.add_kits(layout, SHOP_KITS if shop else HALL_KITS)
	layout.doors = PackedVector2Array(DOORS)
	PlaceKit.add_decor(layout, SHOP_WALLS if shop else HALL_WALLS)
	# The hero's way in: a door in the south wall east of him (over his spot the
	# door's leaf hid his legs from the camera).
	PlaceKit.set_ways(layout, [[Vector2(ENTRANCE_X, SIZE.y * 0.5), RoomLayout.ENTRY_DOOR]])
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


## §8яр.1: `id`'s neighbour's own room (NeighbourRooms.ROOMS).
static func _own(id: StringName) -> RoomLayout:
	var room: Dictionary = NEIGHBOUR_ROOMS.ROOMS[id]
	var layout := PlaceKit.blank(SIZE, SPAWN, [room.get("enemy", ENEMY_SPAWN)] as Array[Vector2])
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
	PlaceKit.add_kits(layout, room.get("kits", []))
	var own := PackedInt32Array()
	for index in layout.obstacles.size():
		own.append(index)
	layout.set_meta(OWN_META, own)
	PlaceKit.add_kits(layout, room.get("furniture", []))
	# His thing and the one beside it: where the room puts them, a body under each.
	for pair: Array in [["thing", THING_META, THING_YAW_META], ["beside", BESIDE_META, BESIDE_YAW_META]]:
		if room.has(pair[0]):
			var spot: Array = room[pair[0]]
			layout.set_meta(pair[1], spot[0])
			layout.set_meta(pair[2], float(spot[1]))
			_body(layout, spot[0], float(spot[1]), spot[2])
	# His thing among the room's own kits: Resident draws none of his row's.
	if room.has("event") and not room.has("thing"):
		layout.set_meta(THING_META, Vector2.INF)
	if room.has("stray"):
		_body(layout, room["resident"], 0.0, room["stray"])
	layout.doors = PackedVector2Array([EXIT, DOORS[1]])
	# Its way on drawn as its way in (DoorLook._dress_entrance); a tier's own door for both - its ground's (_lay_ground).
	layout.exit_look = RoomLayout.EXIT_ENTRANCE
	PlaceKit.add_decor(layout, room.get("walls", []))
	for words: Array in room.get("stencils", []):
		layout.decor.append({"kind": "stencil", "text": Strings.world(words[0]), "at": words[1], "lift": words[2], "height": words[3]})
	PlaceKit.set_ways(layout, [[Vector2(ENTRANCE_X, SIZE.y * 0.5), RoomLayout.ENTRY_DOOR]])
	var lamp_at: Vector2 = room.get("lamp", Vector2(-1.3, -0.8))
	var light: String = room.get("light", "cold")
	var dim: float = room.get("dim", 1.0)
	layout.decor.append(_lamp(lamp_at, light, dim))
	var covering: String = room.get("floor", "")
	_lay_ground(layout, covering)
	layout.decals = [] as Array[Dictionary]
	layout.neon = false
	PropScale.grow(layout)
	return layout


## Its tier's ground under `layout` (NeighbourRooms.GROUNDS), its covering `wanted` where the room names one.
static func _lay_ground(layout: RoomLayout, wanted: String) -> void:
	var ground: Dictionary = NEIGHBOUR_ROOMS.GROUNDS.get(PlaceKit.prefix_of(layout.id), {})
	layout.surface = ground.get("surface", layout.surface)
	layout.floor_tint = ground.get("tint", layout.floor_tint)
	if ground.has("door"):
		var door: Array = ground["door"]
		layout.exit_look = RoomLayout.EXIT_DOOR
		layout.way_in_door = door[0]
		layout.way_in_size = door[1]
	if ground.has("wainscot"):
		layout.decor.append({"kind": "wainscot"})
	layout.floor_patches = [] as Array[Dictionary]
	var covering: String = wanted if not wanted.is_empty() else ground.get("floor", "")
	if covering.is_empty():
		return
	var patch := {"rect": layout.bounds(), "surface": covering, "whole": true}
	var lifts: Dictionary = ground.get("lifts", {})
	if lifts.has(covering):
		patch["lift"] = lifts[covering]
	layout.floor_patches.append(patch)


## A body of `foot` (x by z at yaw 0) at `at`, turned by `yaw` to the nearest quarter: a thing the Resident
## draws, no one runs through it.
static func _body(layout: RoomLayout, at: Vector2, yaw: float, foot: Vector2) -> void:
	if posmod(roundi(yaw / 90.0), 2) == 1:
		foot = Vector2(foot.y, foot.x)
	PlaceKit.add_things_more(layout, [[Rect2(at - foot * 0.5, foot), StringName(PropScale.KIT_PREFIX + THING_BODY), 0.0]])
