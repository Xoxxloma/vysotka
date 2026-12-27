## Tier 4's own rooms (docs/levels/tier4.md §1.0, §1.1), laid as OfficeRooms lays tier 3's and set as the palace by
## Palace.dress (t4_<form>); the look's points (stage(), curtain(), audience(), boxes()) are read off here, mirrored
## with the room; its hazards' nodes are its things (RoomThings: the footlights, the chandeliers).
class_name PalaceRooms
extends RefCounted

const AUDITORIUM := &"auditorium"
const IDS: Array[StringName] = [AUDITORIUM]
## The Conductor's stage «t4_boss_stage» (tier4.md §1.19): his room only, never in IDS (no fight of the tier's there).
const BOSS_STAGE := &"boss_stage"
## The rooms whose doors stay where they are laid (Palace.dress).
const OWN_WAYS_OUT: Array[StringName] = [AUDITORIUM, BOSS_STAGE]
## His stage's floor, the hero's place by the near wall; the podium (a flat marble round, walked on): its middle and
## its radius, so far out on the stage that the piano behind it is come up to from its front; the chandeliers, hung for
## good, off the middle line.
const BOSS_STAGE_SIZE := Vector2(24.0, 18.0)
const BOSS_STAGE_SPAWN := Vector2(0.0, 7.2)
const PODIUM := Vector2(0.0, 0.0)
const PODIUM_RADIUS := 1.3
## The stands of the Conductor's orchestra by its groups (conductor_phrases.gd): the floor each takes (the room's XZ).
## There is floor all round each - a way behind it by the wall - and none is deeper than a dash and the hero's body
## go: he dashes through it, whichever side he is on.
const ORCHESTRA: Dictionary[StringName, Rect2] = {
	&"strings": Rect2(-9.9, -5.6, 2.4, 5.2),
	&"brass": Rect2(7.5, -5.6, 2.4, 5.2),
	&"drums": Rect2(-3.4, -7.3, 6.8, 2.2),
}
const BOSS_STAGE_CHANDELIERS: Array[Vector2] = [Vector2(-6.5, 1.0), Vector2(6.5, 1.0)]
const BOSS_STAGE_DOORS: Array[Vector2] = [Vector2(-12.0, 4.0), Vector2(12.0, 4.0)]
const SIZE := Vector2(28.0, 20.0)
const SPAWN := Vector2(0.0, 8.6)
## The stage's obstacle (no fight on it; the look's) and its rect: a strip by the far wall.
const STAGE := &"stage"
const STAGE_RECT := Rect2(-9.0, -10.0, 18.0, 2.0)
## The footlights' line along the stage's edge (footlights.gd: 0.5 m deep about it, in
## sections of 2 m counted from the west) and its two live sections (of 9: before the
## open floor between the orchestra's places, not behind them).
const FOOTLIGHTS_FROM := Vector2(-9.0, -7.75)
const FOOTLIGHTS_TO := Vector2(9.0, -7.75)
const FOOTLIGHTS_DEEP := 0.5
const FOOTLIGHTS_SECTION := 2.0
const FOOTLIGHTS_LIVE: Array[int] = [2, 6]
## The lift's shaft's west edge at the far wall: flush with the stage, a narrow way of 2 m off the east wall
## (1.6 m and more - thrown into from three sides).
const SHAFT_X := 9.0
## The open middle (tier4.md §1.1: 16 x 10, from the orchestra to the chairs) - no thing on it.
const MIDDLE := Rect2(-8.0, -5.5, 16.0, 10.0)
## The chandeliers over the middle in their order: the outer two fall (2 m free round
## their spots), the middle one is held once one of them lies (4.4 m apart: its spot's
## edge within 2 m of the fallen one's).
const CHANDELIERS: Array[Vector2] = [Vector2(-4.4, 0.0), Vector2(4.4, 0.0), Vector2(0.0, 0.0)]
const FALLING := 2
## The boxes' parapets: sections of 3 m (z from, z to) flush with each side wall; each
## of two kits (palace_box_parapet, 2.16 long) brought to 1.5 m, end to end.
const PARAPET_KIT := &"palace_box_parapet"
const PARAPET_SECTION := 3.0
const PARAPETS: Array[Vector2] = [Vector2(-2.5, 0.5), Vector2(3.0, 6.0)]
## The balcony's columns: two pairs by the south wall (2.8 m between a pair, 2.8 m to the wall).
const COLUMN := 1.2
const COLUMNS: Array[Vector2] = [Vector2(-10.6, 6.0), Vector2(-6.6, 6.0), Vector2(5.4, 6.0), Vector2(9.4, 6.0)]
## The evening's furniture by its groups (tier4.md §1.1; more in hall_sets.gd): [kit, centre, yaw, break class (the kit's own when none)].
## No burgundy but at a wall (§1.0): the chairs in the middle of the floor are graphite.
const FURNITURE: Array[Array] = [
	# The musicians before the footlights in three places: the live sections stay open between them, a full way to
	# the prompter's wing, a narrow one to the lift.
	[&"palace_orchestra", Vector2(0.0, -6.995), 0.0],
	[&"palace_music_stands", Vector2(-7.7, -6.995), 8.0],
	[&"palace_music_stands", Vector2(-6.1, -6.995), 4.0],
	[&"palace_music_stands", Vector2(6.1, -6.995), -6.0],
	# The stalls' barrier either side of the middle, an urn at its ends: a cover that breaks across the hall's length.
	[&"palace_floor_urn", Vector2(-8.5, -3.15), 0.0],
	[&"palace_balustrade", Vector2(-8.5, -1.9), 90.0, RoomLayout.BREAK_COVER],
	[&"palace_balustrade", Vector2(-8.5, 0.1), 90.0, RoomLayout.BREAK_COVER],
	[&"palace_floor_urn", Vector2(-8.5, 1.35), 0.0],
	[&"palace_floor_urn", Vector2(8.5, -3.15), 0.0],
	[&"palace_balustrade", Vector2(8.5, -1.9), -90.0, RoomLayout.BREAK_COVER],
	[&"palace_balustrade", Vector2(8.5, 0.1), -90.0, RoomLayout.BREAK_COVER],
	[&"palace_floor_urn", Vector2(8.5, 1.35), 0.0],
	# Sofas under the balcony, their backs on the south wall.
	[&"palace_sofa", Vector2(-4.3, 9.615), 180.0],
	[&"palace_floor_urn", Vector2(-5.6, 9.45), 0.0],
	[&"palace_sofa", Vector2(4.3, 9.615), 180.0],
	[&"palace_floor_urn", Vector2(5.6, 9.45), 0.0],
	# The wings by the prompter's door: the travel cases.
	[&"palace_flight_case", Vector2(-13.675, -8.65), -90.0],
	[&"palace_flight_case", Vector2(-13.675, -9.5), -90.0],
]
## The stalls: rows of chairs facing the stage either side of the aisle, seats and rows set tight.
const CHAIR := &"palace_banquet_chair"
const CHAIR_ROWS: Array[float] = [4.875, 5.675, 6.475]
const CHAIR_SEATS := 3
const CHAIR_STEP := 0.67
const AISLE := 2.5
## The ways out: the side walls by the north, the south-west corner.
const DOORS: Array[Vector2] = [Vector2(-14.0, -4.5), Vector2(14.0, -4.5), Vector2(-14.0, 8.0)]
## A box behind each parapet, past the side wall's face: how deep inside, its walls, its floor over the hall's (one
## sees over the parapet) and its back row's.
const BOX_DEEP := 2.7
const BOX_WALL := 0.2
const BOX_FLOOR := 0.3
const BOX_BACK_FLOOR := 0.65
## Its chairs: how far from its far (north) wall, the floor, how far out of the wall's face. The camera looks from the
## south over a wall: the seats stand by the far one.
const BOX_SEATS: Array[Vector3] = [
	Vector3(0.5, BOX_FLOOR, 1.05), Vector3(1.25, BOX_FLOOR, 1.05), Vector3(2.0, BOX_FLOOR, 1.05),
	Vector3(0.8, BOX_BACK_FLOOR, 2.15), Vector3(1.6, BOX_BACK_FLOOR, 2.15),
]


## True when `layout` is the auditorium (tier 4's, mirrored, or the bare form).
static func is_auditorium(layout: RoomLayout) -> bool:
	return layout != null and String(PlaceKit.form_of(layout.id)).begins_with(AUDITORIUM)


## A fresh layout of `form` (one of IDS); `mirrored` flips it left-right.
static func make(form: StringName, mirrored: bool = false) -> RoomLayout:
	var layout := _auditorium()
	layout.id = form
	layout.calm_floor = true
	layout.shaft = Rect2(Vector2(SHAFT_X, -SIZE.y * 0.5), PlaceKit.SHAFT_SIZE)
	layout.doors = PackedVector2Array(DOORS)
	if mirrored:
		PlaceKit.mirror(layout)
	PropScale.grow(layout)
	for box in boxes(layout):
		layout.alcoves.append(box["room"])
	# Its hazards that are nodes of their own (RoomThings): the footlights, then the chandeliers in their order.
	var lights := footlights(layout)
	layout.add_thing(RoomThings.FOOTLIGHTS, {"from": lights[0], "to": lights[1], "inward": lights[2], "live": lights[3]})
	for spot in chandeliers(layout):
		layout.add_thing(RoomThings.CHANDELIER, {"at": spot["at"], "order": spot["order"]})
	return layout


## A fresh layout of the Conductor's stage (its one form, given by RoomForms): an even marble floor with nothing on
## it, one spawn point - the podium, two ways out in the side walls; no shaft, no pit, no hazard.
static func make_stage(form: StringName, mirrored: bool = false) -> RoomLayout:
	var layout := PlaceKit.blank(BOSS_STAGE_SIZE, BOSS_STAGE_SPAWN, [PODIUM] as Array[Vector2])
	layout.id = form
	layout.calm_floor = true
	layout.stands = [Vector3(PODIUM.x, PODIUM.y, PODIUM_RADIUS)] as Array[Vector3]
	layout.doors = PackedVector2Array(BOSS_STAGE_DOORS)
	layout.floor_patches = [{"rect": layout.bounds(), "surface": "palace_marble", "whole": true}] as Array[Dictionary]
	layout.neon = false
	if mirrored:
		PlaceKit.mirror(layout)
	PropScale.grow(layout)
	return layout


## The auditorium (1.1, 28 x 20): the ball floor over the stalls level with the stage. North the stage (a strip
## the camera sees, the curtain over it - no fight there), the footlights along its edge (two live sections), the
## orchestra's stands before them level with the floor, the lift's shaft at the far wall east of the stage; the
## boxes' parapets on the side walls flush with the wall (a flat face for the ballerina to crash into), the
## benoir's doors between them; the open middle (MIDDLE: «Колокол», the piano, the ballerina's run) under three
## chandeliers (two fall); two pairs of the balcony's columns by the south wall as cover. Things stand flush
## with a wall, or leave a narrow way (1.8-2.2 m) or a full way (2.5 m and more) - never a trap-sized gap.
## 1.1: the stage, the parapets, the columns; the ways in, the Housekeeper.
static func _auditorium() -> RoomLayout:
	var layout := PlaceKit.blank(SIZE, SPAWN, [
		Vector2(-5.5, -3.5), Vector2(5.5, -3.5), Vector2(-11.0, 1.75),
		Vector2(11.0, 1.75), Vector2(-3.0, 3.5), Vector2(3.0, 3.5),
	] as Array[Vector2])
	var things: Array = [[STAGE_RECT, STAGE, 0.0]]
	for at in COLUMNS:
		things.append([Rect2(at, Vector2(COLUMN, COLUMN)), PlaceKit.PILLAR, 0.0])
	PlaceKit.add_things(layout, things)
	PlaceKit.add_kits(layout, FURNITURE + _stalls())
	_parapets(layout)
	PlaceKit.add_decor(layout, [
		[&"upravdom_eye", Vector2(-13.98, -8.0), -90.0],
		[&"loudspeaker", Vector2(13.98, 8.0), 90.0],
	])
	PlaceKit.set_ways(layout, [
		# The prompter's door in the west wing by the stage.
		[Vector2(-11.5, -10.0), RoomLayout.ENTRY_DOOR],
		# The benoir's doors between the boxes.
		[Vector2(-14.0, 1.75), RoomLayout.ENTRY_DOOR],
		[Vector2(14.0, 1.75), RoomLayout.ENTRY_DOOR],
		# The south doors, between the balcony's columns.
		[Vector2(-8.0, 10.0), RoomLayout.ENTRY_DOOR],
		[Vector2(8.0, 10.0), RoomLayout.ENTRY_DOOR],
	])
	# The ball floor wall to wall (its look the palace's).
	layout.floor_patches = [{"rect": layout.bounds(), "surface": "parquet", "whole": true}] as Array[Dictionary]
	layout.neon = false
	return layout


## The stalls' chairs as kits (PlaceKit.add_kits).
static func _stalls() -> Array[Array]:
	var out: Array[Array] = []
	for z in CHAIR_ROWS:
		for side: float in [-1.0, 1.0]:
			for seat in CHAIR_SEATS:
				out.append([CHAIR, Vector2(side * (AISLE * 0.5 + CHAIR_STEP * (seat + 0.5)), z), 180.0])
	return out


## The boxes' parapets on both side walls: per section two kits end to end, each
## PARAPET_SECTION / 2 long, its face to the hall; bearing (the ballerina crashes).
static func _parapets(layout: RoomLayout) -> void:
	PlaceKit.pad(layout)
	var block := Kit.block_of(String(PARAPET_KIT))
	var scale := PARAPET_SECTION * 0.5 / block.x
	var deep := block.y * scale
	for side: float in [-1.0, 1.0]:
		for run in PARAPETS:
			for piece in 2:
				var z := run.x + PARAPET_SECTION * 0.5 * piece
				var x := -SIZE.x * 0.5 if side < 0.0 else SIZE.x * 0.5 - deep
				layout.obstacles.append(Rect2(x, z, deep, PARAPET_SECTION * 0.5))
				layout.obstacle_kinds.append(StringName(PropScale.KIT_PREFIX + String(PARAPET_KIT)))
				layout.obstacle_yaws.append(90.0 * side)
				layout.obstacle_breaks.append(RoomLayout.BREAK_BEARING)
				layout.obstacle_scales.append(scale)


## -1 for a mirrored layout (its x flipped), else 1.
static func _flip(layout: RoomLayout) -> float:
	return -1.0 if String(layout.id).ends_with("_mirrored") else 1.0


static func _x(layout: RoomLayout, at: Vector2) -> Vector2:
	return Vector2(at.x * _flip(layout), at.y)


static func _rect_x(layout: RoomLayout, rect: Rect2) -> Rect2:
	return rect if _flip(layout) > 0.0 else Rect2(-rect.end.x, rect.position.y, rect.size.x, rect.size.y)


## The footlights of `layout`: [from, to, inward (to the hall), live sections].
static func footlights(layout: RoomLayout) -> Array:
	var live := PackedInt32Array(FOOTLIGHTS_LIVE)
	if _flip(layout) < 0.0:
		# footlights.gd counts its sections from the west: mirrored, the other end.
		var sections := maxi(roundi(FOOTLIGHTS_FROM.distance_to(FOOTLIGHTS_TO) / FOOTLIGHTS_SECTION), 1)
		live = PackedInt32Array()
		for index in FOOTLIGHTS_LIVE:
			live.append(sections - 1 - index)
		live.sort()
	return [_x(layout, FOOTLIGHTS_FROM), _x(layout, FOOTLIGHTS_TO), Vector2(0.0, 1.0), live]


## The footlights' box in the room's XZ (what its node blocks).
static func footlights_rect(layout: RoomLayout) -> Rect2:
	var lights := footlights(layout)
	var from: Vector2 = lights[0]
	var to: Vector2 = lights[1]
	return Rect2(Vector2(minf(from.x, to.x), from.y - FOOTLIGHTS_DEEP * 0.5), Vector2(absf(to.x - from.x), FOOTLIGHTS_DEEP))


## The chandeliers of `layout` in their order: {at, order, falls (by the layout: the
## first FALLING)}.
static func chandeliers(layout: RoomLayout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for index in CHANDELIERS.size():
		out.append({"at": _x(layout, CHANDELIERS[index]), "order": index, "falls": index < FALLING})
	return out


## The open middle of `layout`.
static func middle(layout: RoomLayout) -> Rect2:
	return _rect_x(layout, MIDDLE)


## --- the look's points --------------------------------------------------------------

## The stage: its strip by the far wall (the obstacle STAGE).
static func stage(layout: RoomLayout) -> Rect2:
	return _rect_x(layout, STAGE_RECT)


## The curtain: on the far wall's inner face over the stage, [from, to] (west to east).
static func curtain(layout: RoomLayout) -> Array[Vector2]:
	var rect := stage(layout)
	return [Vector2(rect.position.x, rect.position.y), Vector2(rect.end.x, rect.position.y)] as Array[Vector2]


## The spectators of each of the boxes(): {at (the opening's middle on the wall's face, the room's XZ), facing (into the
## room), seats (Vector3s in the box's own space: x along the wall as HoloAudience faces +Z, y up, -z out of the hall),
## seed}. Every seat a chair.
static func audience(layout: RoomLayout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for box in boxes(layout):
		var rect: Rect2 = box["rect"]
		var inward: Vector2 = box["inward"]
		# Facing east its own x runs north, facing west - south.
		var north := inward.x
		var seats: Array[Vector3] = []
		for seat in BOX_SEATS:
			seats.append(Vector3(north * (rect.size.y * 0.5 - seat.x), seat.y, -seat.z))
		out.append({
			"at": Vector2(-inward.x * layout.size.x * 0.5, rect.get_center().y),
			"facing": inward,
			"seats": seats,
			"seed": hash([layout.id, rect.position]),
		})
	return out


## The boxes: one a parapet's section, {rect (its parapet, flush with the wall),
## inward (into the room), room (the outer rect of its walls past the wall's face)} - west then east, north to south.
static func boxes(layout: RoomLayout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kind := StringName(PropScale.KIT_PREFIX + String(PARAPET_KIT))
	var sections: Array[Rect2] = []
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) != kind:
			continue
		var rect := layout.obstacles[index]
		var joined := false
		for at in sections.size():
			if absf(sections[at].position.x - rect.position.x) < 0.01 and absf(sections[at].end.y - rect.position.y) < 0.01:
				sections[at] = sections[at].merge(rect)
				joined = true
		if not joined:
			sections.append(rect)
	sections.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x or (is_equal_approx(a.position.x, b.position.x) and a.position.y < b.position.y))
	var half := layout.size.x * 0.5
	var deep := BOX_DEEP + BOX_WALL
	for rect in sections:
		var west := rect.get_center().x < 0.0
		var room := Rect2(-half - deep if west else half, rect.position.y - BOX_WALL, deep, rect.size.y + BOX_WALL * 2.0)
		out.append({"rect": rect, "inward": Vector2(1.0 if west else -1.0, 0.0), "room": room})
	return out


## The PASSPORT of the auditorium (PlaceRooms.PASSPORTS' form): what may be in it - its own, and what the
## palace's dress lays on every tier 4 place (its floor wall to wall, the dado, the far wall's windows where they fit).
const PASSPORT: Dictionary = {
	"themes": [],
	"surfaces": [RoomLayout.SURFACE_TILES], "patches": ["parquet", "palace_parquet", "palace_marble"],
	"exits": RoomLayout.EXIT_DOOR, "ways": [RoomLayout.ENTRY_DOOR],
	"obstacles": [
		STAGE, PlaceKit.PILLAR, &"kit:palace_box_parapet", &"kit:palace_orchestra", &"kit:palace_music_stands",
		&"kit:palace_balustrade",
		&"kit:palace_floor_urn", &"kit:palace_sofa", &"kit:palace_neuro_watch", &"kit:palace_stage_manager",
		&"kit:palace_flight_case", &"kit:palace_banquet_chair",
	],
	"kits": [
		"palace_box_parapet", "palace_orchestra", "palace_music_stands", "palace_balustrade", "palace_floor_urn", "palace_sofa",
		"palace_neuro_watch", "palace_stage_manager", "palace_flight_case", "palace_banquet_chair",
		"upravdom_eye", "loudspeaker",
	],
	"models": [],
	"hazards": [],
	"decor": ["kit", "wainscot", "windows"],
	"decals": [],
}
