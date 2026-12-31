## The way a pool of fire creeps after the hero (rules §8яяг, «Керогаз»'s FOLLOW): along the floor by the room's nav -
## round its walls, its things and its pits, never over one; no way to him - it stays. Leaves scorched floor behind.
## Kept by the pool's owner. No class_name: preload("res://drum/pool_creep.gd").
extends RefCounted

## His place is asked anew this often, s.
const REPATH_SEC := 0.2
## The scorch: one a TRAIL_STEP of the pool's radius on, TRAIL_SIZE of it wide, fading in TRAIL_SEC.
const TRAIL_STEP := 0.45
const TRAIL_SIZE := 0.85
const TRAIL_SEC := 3.0
const TRAIL_NAME := "FxFireTrail"
## The scorch's picture: full this share of its radius out, gone at its rim.
const TRAIL_FULL := 0.6
const TRAIL_PIXELS := 64
const TRAIL_COLOR := Color(ChamberFx.OIL, 0.9)

static var _picture: ImageTexture

var _way: PackedVector3Array = []
var _asked_left: float = 0.0
var _scorched_at: Vector3 = Vector3.INF


## Where a pool at `at` is after `delta` s at `speed` m/s on its way to `goal` (flat points); `nav` null - straight.
func step(at: Vector3, goal: Vector3, nav: RoomNav, speed: float, delta: float) -> Vector3:
	_asked_left -= delta
	if _asked_left <= 0.0:
		_asked_left = REPATH_SEC
		_way = nav.find_path(at, goal) if nav != null else PackedVector3Array([goal])
	var left := speed * delta
	while left > 0.0 and not _way.is_empty():
		var next := _way[0]
		var far := at.distance_to(next)
		if far > left:
			return at.move_toward(next, left)
		at = next
		left -= far
		_way.remove_at(0)
	return at


## The floor scorched under a pool of `radius` at `at` as it goes, under `parent`.
func scorch(parent: Node, at: Vector3, radius: float) -> void:
	if not _scorched_at.is_finite():
		_scorched_at = at
	if at.distance_to(_scorched_at) < radius * TRAIL_STEP:
		return
	ChamberFx.floor_mark(parent, _scorched_at, radius * TRAIL_SIZE, TRAIL_SEC, TRAIL_NAME, _trail_picture())
	_scorched_at = at


## Once a process: a dark burn even over its middle - the blasts' scorch, dark in the middle alone, reads as spots in a
## row (ChamberFx.scorch_texture).
static func _trail_picture() -> ImageTexture:
	if _picture == null:
		var image := Image.create(TRAIL_PIXELS, TRAIL_PIXELS, false, Image.FORMAT_RGBA8)
		var middle := Vector2.ONE * TRAIL_PIXELS * 0.5
		for y in TRAIL_PIXELS:
			for x in TRAIL_PIXELS:
				var off := Vector2(x + 0.5, y + 0.5).distance_to(middle) / middle.x
				var alpha := TRAIL_COLOR.a * (1.0 - smoothstep(TRAIL_FULL, 1.0, off))
				image.set_pixel(x, y, Color(TRAIL_COLOR, alpha))
		_picture = ImageTexture.create_from_image(image)
	return _picture
