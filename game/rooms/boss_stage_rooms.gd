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
## The house's bands stand this far out of a wall's face: none here.
const BANDS_OUT := 0.5


## A box: its opening's middle on the wall's face, its way into the hall, the outer rect of its walls, its seats (its own
## space).
class Box:
	var at: Vector2
	var inward: Vector2
	var room: Rect2
	var seats: Array[Vector3] = []


## The stage's layout (RoomForms' row) with the theatre round it. The whole far wall is the look's: the portal and the
## walls beside it - no board, poster or hologram of the house, nor its cornice on the side walls between the boxes.
static func make(form: StringName, mirrored: bool) -> RoomLayout:
	var layout := PalaceRooms.make_stage(form, mirrored)
	var half := layout.size * 0.5
	var wall := ArenaFrame.WALL_THICKNESS
	layout.alcoves.append(Rect2(-half.x - wall, -half.y - wall, layout.size.x + wall * 2.0, wall + BANDS_OUT))
	for x: float in [-half.x, half.x - BANDS_OUT]:
		layout.alcoves.append(Rect2(x, -half.y, BANDS_OUT, layout.size.y))
	layout.alcoves.append(portal(layout))
	for box in boxes(layout):
		layout.alcoves.append(box.room)
	return layout


## The deep stage's floor, from the far wall's face away from the room.
static func portal(layout: RoomLayout) -> Rect2:
	return Rect2(-PORTAL_WIDE * 0.5, -layout.size.y * 0.5 - PORTAL_DEEP, PORTAL_WIDE, PORTAL_DEEP)


static func boxes(layout: RoomLayout) -> Array[Box]:
	var out: Array[Box] = []
	var half := layout.size.x * 0.5
	var deep := PalaceRooms.BOX_DEEP + PalaceRooms.BOX_WALL
	var long := BOX_WIDE + PalaceRooms.BOX_WALL * 2.0
	for side: float in [-1.0, 1.0]:
		for at in BOXES_AT:
			var box := Box.new()
			box.at = Vector2(side * half, at)
			box.inward = Vector2(-side, 0.0)
			box.room = Rect2(-half - deep if side < 0.0 else half, at - long * 0.5, deep, long)
			for seat in PalaceRooms.BOX_SEATS:
				box.seats.append(Vector3(-side * (BOX_WIDE * 0.5 - seat.x), seat.y, -seat.z))
			out.append(box)
	return out
