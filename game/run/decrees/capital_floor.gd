## Rules §8ям.6 (31.11c, rules b5fcb23; the critic's soak 31.19 on tier 2,
## t2_capital_shop: a back corner behind a lathe cut off by falls the sections'
## shared sides called joined): «Капремонт»'s floor as it is walked - a grid of
## FLOOR_STEP cells, each its room to stand (its distance to the walls and to every
## thing unbroken, the shaft, a hatch, a pit or a block not the decree's own, as
## RoomLayout.is_free grows them); per walker (a body's radius) the cells it reached
## from the doors as the room began. joined(): with some sections down, every such
## cell reached still but those under them and by their edges.
## Task 33.11 (the author on seed 691527, room 7: «резкая просадка фпс»): the open
## cells of a fall state laid once (each line's test copies them), the walk from
## the doors with no array made a cell.
extends RefCounted

const FLOOR_STEP := 0.5
## A door's or a way's open cell looked for this far off it.
const DOOR_REACH := 3.0

var _layout: RoomLayout
## The grid's corner, its cells across and down (0: not laid), each cell's room.
var _from: Vector2 = Vector2.ZERO
var _w: int = 0
var _h: int = 0
var _clearance := PackedFloat32Array()
## The walkers' radii and, per walker, the cells it reached as the room began.
var _walkers: Array[float] = []
var _reached_at_start: Array[PackedByteArray] = []
## Per walker its open cells with the sections of the state _open_key down.
var _open_now: Array[PackedByteArray] = []
var _open_key: int = -1


## Laid (lay()).
func is_laid() -> bool:
	return _w > 0


## The grid of `layout`'s floor (`sections` are the decree's own: no thing), walked
## by `walkers` (radii, m).
func lay(layout: RoomLayout, sections: Array[Rect2], walkers: Array[float]) -> void:
	_layout = layout
	_open_key = -1
	var room := layout.bounds()
	_from = room.position
	_w = maxi(ceili(room.size.x / FLOOR_STEP), 1)
	_h = maxi(ceili(room.size.y / FLOOR_STEP), 1)
	var solids: Array[Rect2] = []
	for index in layout.obstacles.size():
		if not layout.is_broken(index):
			solids.append(layout.obstacles[index])
	if layout.has_shaft():
		solids.append(layout.shaft)
	solids.append_array(layout.hatches)
	for rect in layout.drops + layout.blocks:
		if not sections.has(rect):
			solids.append(rect)
	_clearance.resize(_w * _h)
	for y in _h:
		for x in _w:
			var at := _cell_at(x + y * _w)
			var room_left := minf(minf(at.x - room.position.x, room.end.x - at.x), minf(at.y - room.position.y, room.end.y - at.y))
			for solid in solids:
				room_left = minf(room_left, apart(at, solid))
			_clearance[x + y * _w] = room_left
	_walkers = walkers.duplicate()
	_reached_at_start.clear()
	for radius in _walkers:
		_reached_at_start.append(_from_doors(_open_for(radius)))


## With the sections `down` (their state `down_key`: their open cells laid once for
## it) and `more` down too, every cell a walker reached from the doors as the room
## began - the ways in among them - it reaches still, but those under them and
## within its radius of their edges.
func joined(down: Array[Rect2], down_key: int, more: Array[Rect2]) -> bool:
	if down_key != _open_key or _open_now.size() != _walkers.size():
		_open_key = down_key
		_open_now.clear()
		for radius in _walkers:
			var open := _open_for(radius)
			for rect in down:
				_close_near(open, rect, radius)
			_open_now.append(open)
	for walker in _walkers.size():
		var open := _open_now[walker].duplicate()
		for rect in more:
			_close_near(open, rect, _walkers[walker])
		var reached := _from_doors(open)
		var at_start := _reached_at_start[walker]
		for cell in open.size():
			if at_start[cell] == 1 and open[cell] == 1 and reached[cell] == 0:
				return false
	return true


## The cells a body of `radius` stands in on the floor as laid.
func _open_for(radius: float) -> PackedByteArray:
	var open := PackedByteArray()
	open.resize(_clearance.size())
	for cell in _clearance.size():
		open[cell] = 1 if _clearance[cell] >= radius else 0
	return open


## The cells of `open` within `radius` of `rect` closed.
func _close_near(open: PackedByteArray, rect: Rect2, radius: float) -> void:
	var near := rect.grow(radius)
	var first := Vector2i(floori((near.position.x - _from.x) / FLOOR_STEP), floori((near.position.y - _from.y) / FLOOR_STEP))
	var last := Vector2i(ceili((near.end.x - _from.x) / FLOOR_STEP), ceili((near.end.y - _from.y) / FLOOR_STEP))
	for y in range(maxi(first.y, 0), mini(last.y + 1, _h)):
		for x in range(maxi(first.x, 0), mini(last.x + 1, _w)):
			if apart(_cell_at(x + y * _w), rect) < radius:
				open[x + y * _w] = 0


## The open cells walked to from the doors (each door's nearest open cell, up to
## DOOR_REACH from it), side by side: 1 reached. One array of the cells' states
## (1 open, 2 reached) as it goes, no array made a cell (33.11).
func _from_doors(open: PackedByteArray) -> PackedByteArray:
	var state := open.duplicate()
	var queue := PackedInt32Array()
	for door in _layout.doors:
		var start := _nearest_open(open, door)
		if start >= 0 and state[start] == 1:
			state[start] = 2
			queue.append(start)
	var head := 0
	var size := state.size()
	while head < queue.size():
		var cell := queue[head]
		head += 1
		var x := cell % _w
		if x > 0 and state[cell - 1] == 1:
			state[cell - 1] = 2
			queue.append(cell - 1)
		if x < _w - 1 and state[cell + 1] == 1:
			state[cell + 1] = 2
			queue.append(cell + 1)
		if cell >= _w and state[cell - _w] == 1:
			state[cell - _w] = 2
			queue.append(cell - _w)
		if cell + _w < size and state[cell + _w] == 1:
			state[cell + _w] = 2
			queue.append(cell + _w)
	var reached := PackedByteArray()
	reached.resize(size)
	for cell in queue:
		reached[cell] = 1
	return reached


func _nearest_open(open: PackedByteArray, point: Vector2) -> int:
	var best := -1
	var best_distance := DOOR_REACH
	var reach := ceili(DOOR_REACH / FLOOR_STEP)
	var cx := floori((point.x - _from.x) / FLOOR_STEP)
	var cy := floori((point.y - _from.y) / FLOOR_STEP)
	for y in range(maxi(cy - reach, 0), mini(cy + reach + 1, _h)):
		for x in range(maxi(cx - reach, 0), mini(cx + reach + 1, _w)):
			var cell := x + y * _w
			var distance := _cell_at(cell).distance_to(point)
			if open[cell] == 1 and distance < best_distance:
				best_distance = distance
				best = cell
	return best


func _cell_at(cell: int) -> Vector2:
	@warning_ignore("integer_division")
	var y := cell / _w
	return _from + Vector2((float(cell % _w) + 0.5) * FLOOR_STEP, (float(y) + 0.5) * FLOOR_STEP)


## How far `at` is out of `rect` the way RoomLayout.is_free grows it (the larger
## of its two sides' gaps; below 0 inside).
static func apart(at: Vector2, rect: Rect2) -> float:
	return maxf(maxf(rect.position.x - at.x, at.x - rect.end.x), maxf(rect.position.y - at.y, at.y - rect.end.y))
