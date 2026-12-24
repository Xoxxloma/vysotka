## Where on the screen a mark over a body out of sight stands: pressed to the screen's edge toward him, off the HUD's
## panels (Groups.KEEP_CLEAR: each joins it where it is built) and the room's boards. It knows no mark and no rule:
## its owner draws what stands there (art/duty_look.gd). No class_name: preload it.
extends RefCounted

## A point behind the camera is this far (px) toward its side of the screen.
const BEHIND := 100000.0
const NOWHERE := Vector2.INF

## Where the point itself is on the screen (px, past its edges when out of sight), after place().
var aim := Vector2.ZERO

var _panels: GroupList
var _boards: GroupList


func _init(tree: SceneTree) -> void:
	_panels = GroupList.new(tree, Groups.KEEP_CLEAR)
	_boards = GroupList.new(tree, LedBoard.GROUP)


## The screen's spot (px) for a mark of `half` px round `point`; NOWHERE while the mark is whole on the screen where it
## is, so its owner leaves it there.
func place(camera: Camera3D, point: Vector3, half: float) -> Vector2:
	var screen := camera.get_viewport().get_visible_rect()
	aim = _on_screen(camera, point, screen)
	if screen.grow(-half).has_point(aim):
		return NOWHERE
	return spot(aim, screen.grow(-half), half, _taken(camera))


## The free spot of `track` nearest `to`: outside every rect of `taken` by `half`. None free: the nearest of the track.
static func spot(to: Vector2, track: Rect2, half: float, taken: Array[Rect2]) -> Vector2:
	var near := to.clamp(track.position, track.end)
	var shut: Array[Rect2] = []
	for rect in taken:
		if rect.has_area() and rect.grow(half).intersects(track):
			shut.append(rect.grow(half))
	if _is_free(near, shut):
		return near
	# The nearest free spot lies on a side of a shut rect: its own row or column, or where two sides cross.
	var columns: Array[float] = [near.x]
	var rows: Array[float] = [near.y]
	for rect in shut:
		columns.append_array([rect.position.x, rect.end.x])
		rows.append_array([rect.position.y, rect.end.y])
	var best := near
	var least := INF
	for x in columns:
		for y in rows:
			var at := Vector2(x, y)
			var away := at.distance_squared_to(near)
			if away < least and at == at.clamp(track.position, track.end) and _is_free(at, shut):
				least = away
				best = at
	return best


static func _is_free(at: Vector2, shut: Array[Rect2]) -> bool:
	for rect in shut:
		if at.x > rect.position.x and at.x < rect.end.x and at.y > rect.position.y and at.y < rect.end.y:
			return false
	return true


static func _on_screen(camera: Camera3D, point: Vector3, screen: Rect2) -> Vector2:
	if not camera.is_position_behind(point):
		return camera.unproject_position(point)
	var local := camera.global_transform.affine_inverse() * point
	return screen.get_center() + Vector2(local.x, -local.y).normalized() * BEHIND


## The rects of the screen the pointer keeps off now.
func _taken(camera: Camera3D) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for node in _panels.nodes():
		var panel := node as Control
		if panel != null and panel.is_visible_in_tree():
			out.append(panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, panel.size))
	for node in _boards.nodes():
		var board := node as LedBoard
		var rect := Rect2()
		for corner in board.corners():
			if camera.is_position_behind(corner):
				rect = Rect2()
				break
			var at := camera.unproject_position(corner)
			rect = rect.expand(at) if rect != Rect2() else Rect2(at, Vector2.ONE)
		out.append(rect)
	return out
