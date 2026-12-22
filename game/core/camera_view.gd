## The game's camera view (docs/engineering.md §1.1): its lens' defaults (CameraRig's knobs camera/pitch_deg and
## camera/distance) and where its focus may travel in a room. The scenes' roots, the camera and the rooms' mounts
## (which signs the camera sees) read it here, below them all. No class_name: preload("res://core/camera_view.gd").
extends RefCounted

const PITCH_DEG := 55.0
const DISTANCE := 24.0
## Metres of floor the default lens shows around the focus (its pitch, its distance, camera/fov 38).
const MARGIN_X := 9.0
const MARGIN_NORTH := 6.5
const MARGIN_SOUTH := 7.0


## Where the camera focus may travel so the view never shows the void outside the
## room: the room shrunk by what the lens already sees around the focus. A room
## smaller than the view pins the camera to one point.
static func bounds(room: Rect2) -> Rect2:
	var left := room.position.x + MARGIN_X
	var right := room.end.x - MARGIN_X
	var top := room.position.y + MARGIN_NORTH
	var bottom := room.end.y - MARGIN_SOUTH
	if left > right:
		left = (left + right) * 0.5
		right = left
	if top > bottom:
		top = (top + bottom) * 0.5
		bottom = top
	return Rect2(left, top, right - left, bottom - top)
