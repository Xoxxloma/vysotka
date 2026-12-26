## The Conductor's stage past its walls (docs/levels/tier4.md §1.19): the deep stage behind its curtain in the far wall,
## the boxes in the side ones. The stage's own floor (PalaceRooms.make_stage) stays whole: these are its look's rooms
## (RoomLayout.alcoves), one walks into none of them. No class_name: preload("res://rooms/boss_stage_rooms.gd").
extends RefCounted

## The curtain's opening: its width, how deep the stage goes past the wall's face.
const PORTAL_WIDE := 14.0
const PORTAL_DEEP := 3.2
## Four boxes a side, their middles along the wall, off the doors (PalaceRooms.BOSS_STAGE_DOORS); a box's opening.
const BOXES_AT: Array[float] = [-7.1, -3.6, -0.1, 7.1]
const BOX_WIDE := 3.0
## The wall's bands stand this far out of its face: none on the far wall.
const BANDS_OUT := 0.5


## The stage's layout (RoomForms' row) with the theatre round it. The whole far wall is the look's: the portal and the
## walls beside it - no board, poster or hologram of the house.
static func make(form: StringName, mirrored: bool) -> RoomLayout:
	var layout := PalaceRooms.make_stage(form, mirrored)
	var half := layout.size * 0.5
	var wall := ArenaFrame.WALL_THICKNESS
	layout.alcoves.append(Rect2(-half.x - wall, -half.y - wall, layout.size.x + wall * 2.0, wall + BANDS_OUT))
	layout.alcoves.append(portal(layout))
	for box in boxes(layout):
		layout.alcoves.append(box["room"])
	return layout


## The deep stage's floor, from the far wall's face away from the room.
static func portal(layout: RoomLayout) -> Rect2:
	return Rect2(-PORTAL_WIDE * 0.5, -layout.size.y * 0.5 - PORTAL_DEEP, PORTAL_WIDE, PORTAL_DEEP)


## The boxes, as PalaceRooms.boxes() tells the auditorium's: {at (the opening's middle on the wall's face), inward,
## room (the outer rect of its walls), seats (its own space)}.
static func boxes(layout: RoomLayout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var half := layout.size.x * 0.5
	var deep := PalaceRooms.BOX_DEEP + PalaceRooms.BOX_WALL
	var long := BOX_WIDE + PalaceRooms.BOX_WALL * 2.0
	for side: float in [-1.0, 1.0]:
		for at in BOXES_AT:
			var seats: Array[Vector3] = []
			for seat in PalaceRooms.BOX_SEATS:
				seats.append(Vector3(-side * (BOX_WIDE * 0.5 - seat.x), seat.y, -seat.z))
			out.append({
				"at": Vector2(side * half, at),
				"inward": Vector2(-side, 0.0),
				"room": Rect2(-half - deep if side < 0.0 else half, at - long * 0.5, deep, long),
				"seats": seats,
			})
	return out
