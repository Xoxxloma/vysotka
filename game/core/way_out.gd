## The hero's way out of a room through its doorway: Door hands him the points to run (Door.see_out), he runs them at
## his own pace with no say in it and stays past the last one till he is put in the next room (Hero.teleport). It holds
## the points left alone; the hero moves by it (Player). No class_name: preload it.
extends RefCounted

var _points := PackedVector3Array()
var _on: bool = false


## Out along `points` (the world's, the first one next).
func begin(points: PackedVector3Array) -> void:
	_points = points.duplicate()
	_on = not _points.is_empty()


## In the next room, or never leaving.
func stop() -> void:
	_points.clear()
	_on = false


## True from the door that took him to the next room, past the last point too.
func is_on() -> bool:
	return _on


## The velocity of `delta` seconds from `at` at `pace` m/s, flat, round a point's corner too; none past the last point.
func velocity(at: Vector3, pace: float, delta: float) -> Vector3:
	var to := Vector3(at.x, 0.0, at.z)
	var from := to
	var left := pace * delta
	while left > 0.0 and not _points.is_empty():
		var next := Vector3(_points[0].x, 0.0, _points[0].z)
		var far := to.distance_to(next)
		if far > left:
			to = to.move_toward(next, left)
			break
		to = next
		left -= far
		_points.remove_at(0)
	return (to - from) / delta
