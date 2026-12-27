## The ways of the Kadrovik's ride from one desk to another (§8яэ.4): straight, or thrown back by the hall's four sides - by the
## law of reflection, off the wall itself or off the flat face of a thing standing at it.
## No class_name: preload("res://enemies/kadr_route.gd").
extends RefCounted

const CHAIR := preload("res://enemies/chair_leg.gd")
## The hall's sides: (the axis it is across: 0 - x, 1 - z; its end of the hall: -1, 1).
const SIDES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, -1), Vector2i(1, 1)]
## A leg no shorter than this (m): a shorter one is not read as a leg.
const LEG_MIN := 2.5
## The chair turns this short of a face (m), so its next cast does not begin in it.
const SKIN := 0.05
## A face met this near where the bounce was meant is the one meant (m).
const NEAR := 0.15
## The way is laid again off what it met this many times at most.
const TRIES := 6
## A cast looks this far past the end meant (m).
const PAST := 1.0

var _space: PhysicsDirectSpaceState3D
## Where the middle of the chair may be: the hall less its half-width.
var _room: Rect2
var _radius: float
## func(from: Vector3, to: Vector3) -> bool: the leg goes over none of his desks.
var _clear: Callable


func _init(space: PhysicsDirectSpaceState3D, hall: Rect2, radius: float, clear: Callable) -> void:
	_space = space
	_room = hall.grow(-radius - SKIN)
	_radius = radius
	_clear = clear


## A way by `rng` with `bounces` bounces, or the most below it that there is, from one of `starts` to one of `ends`: its
## points, both ends among them; empty when not even a straight one is clear.
func draw(starts: Array[Vector3], ends: Array[Vector3], bounces: int, rng: RandomNumberGenerator) -> PackedVector3Array:
	for count in range(bounces, -1, -1):
		var tries: Array[Array] = []
		for from in starts:
			for to in ends:
				for order: Array in _orders(count):
					tries.append([from, to, order])
		while not tries.is_empty():
			var index := rng.randi_range(0, tries.size() - 1)
			var next: Array = tries[index]
			tries[index] = tries[-1]
			tries.pop_back()
			var from: Vector3 = next[0]
			var to: Vector3 = next[1]
			var order: Array[Vector2i] = []
			var sides: Array = next[2]
			order.assign(sides)
			var way := _way(from, to, order)
			if not way.is_empty():
				return way
	return PackedVector3Array()


## The sides met one after another, none twice running.
static func _orders(count: int) -> Array[Array]:
	var out: Array[Array] = [[]]
	for i in count:
		var longer: Array[Array] = []
		for order: Array in out:
			for side in SIDES:
				if order.is_empty() or order[-1] != side:
					longer.append(order + [side])
		out = longer
	return out


## The way off `order`'s sides; empty when there is none. A side's plane is its wall's till a cast meets a thing's face
## before it: then the thing's.
func _way(from: Vector3, to: Vector3, order: Array[Vector2i]) -> PackedVector3Array:
	var planes := PackedFloat32Array()
	for side in order:
		planes.append(_room.end[side.x] if side.y > 0 else _room.position[side.x])
	for i in TRIES:
		var points := _unfold(from, to, order, planes)
		if points.is_empty():
			return points
		var off := _first_off(points, order, planes)
		if off == points.size():
			return points
		if off < 0:
			break
	return PackedVector3Array()


## Casts `points` leg by leg: points.size() - all as meant; else the leg whose plane was moved to the face met; -1 - no way.
func _first_off(points: PackedVector3Array, order: Array[Vector2i], planes: PackedFloat32Array) -> int:
	for i in points.size() - 1:
		var along := points[i + 1] - points[i]
		var length := along.length()
		var last := i == points.size() - 2
		var clear: bool = _clear.call(points[i], points[i + 1])
		if length < LEG_MIN or not clear:
			return -1
		var leg := CHAIR.cast(_space, points[i], along / length, _radius, length if last else length + PAST)
		if last:
			return points.size() if leg.length >= length - NEAR else -1
		var side := order[i]
		var face := Vector2(leg.normal.x, leg.normal.z)
		if leg.body == null or face[side.x] * side.y > -0.99:
			return -1
		var met := points[i] + along / length * leg.length
		var plane := Vector2(met.x, met.z)[side.x] - SKIN * side.y
		if absf(plane - planes[i]) > NEAR:
			planes[i] = plane
			return i
	return -1


## The points of the way off the planes: each leg looks at the end mirrored in the planes to come.
static func _unfold(from: Vector3, to: Vector3, order: Array[Vector2i], planes: PackedFloat32Array) -> PackedVector3Array:
	var images: Array[Vector2] = [Vector2(to.x, to.z)]
	for i in range(order.size() - 1, -1, -1):
		var axis := order[i].x
		var image := images[0]
		image[axis] = 2.0 * planes[i] - image[axis]
		images.push_front(image)
	var at := Vector2(from.x, from.z)
	var points := PackedVector3Array([from])
	for i in order.size():
		var axis := order[i].x
		var way := images[i] - at
		var share := (planes[i] - at[axis]) / way[axis] if absf(way[axis]) > 0.001 else -1.0
		if share <= 0.0 or share >= 1.0:
			return PackedVector3Array()
		at += way * share
		points.append(Vector3(at.x, 0.0, at.y))
	points.append(to)
	return points
