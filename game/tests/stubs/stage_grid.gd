## The floor of a boss's stage as a grid the hero walks: where he can stand, how far he has to go round what is in his
## way. For the tests of what can be walked out of.
extends RefCounted

const CELL := 0.25
## His body from a wall or a stand (m).
const BODY := 0.4
## A cell so little too near to a stand is one he can be in: a way between two things is no narrower for the grid.
const EASE := 0.03
## The steps from a cell and their lengths in tenths of a cell: straight, across and between the two (a way on the grid
## is longer than the hero's own by 3 % at the most).
const STEPS: Dictionary[Vector2i, int] = {
	Vector2i(1, 0): 10, Vector2i(-1, 0): 10, Vector2i(0, 1): 10, Vector2i(0, -1): 10,
	Vector2i(1, 1): 14, Vector2i(-1, 1): 14, Vector2i(1, -1): 14, Vector2i(-1, -1): 14,
	Vector2i(2, 1): 22, Vector2i(-2, 1): 22, Vector2i(2, -1): 22, Vector2i(-2, -1): 22,
	Vector2i(1, 2): 22, Vector2i(-1, 2): 22, Vector2i(1, -2): 22, Vector2i(-1, -2): 22,
}
const TO_METRES := CELL / 10.0
const FAR := 1 << 28
## The ways a dash is tried; how far past its end a body it ended in puts him out (m).
const WAYS_ROUND := 32
const STEP_OUT := 3.0

var _from: Vector2
var _wide: int
var _deep: int
## 1 - he can stand there.
var _floor: PackedByteArray
var _inside: Rect2
var _landings: Dictionary[int, PackedInt32Array] = {}


func _init(stage: Rect2, blocks: Array[Rect2], podium: Vector3, podium_body: float) -> void:
	_from = stage.position
	_wide = roundi(stage.size.x / CELL)
	_deep = roundi(stage.size.y / CELL)
	_floor.resize(_wide * _deep)
	_inside = stage.grow(-BODY)
	for index in _floor.size():
		var at := place(index)
		var spot := Vector2(at.x, at.z)
		var stands := _inside.has_point(spot) and Flat.distance(at, podium) > podium_body + BODY
		for block in blocks:
			stands = stands and not block.grow(BODY - EASE).has_point(spot)
		_floor[index] = int(stands)


func place(index: int) -> Vector3:
	return Vector3(_from.x + (index % _wide + 0.5) * CELL, 0.0, _from.y + (floori(float(index) / _wide) + 0.5) * CELL)


func cell(at: Vector3) -> int:
	return floori((at.z - _from.y) / CELL) * _wide + floori((at.x - _from.x) / CELL)


## The cell he can stand in nearest to `at`, a step past an edge as he is.
func nearest(at: Vector3) -> int:
	var here := cell(at)
	var best := here
	var least := INF
	for step: Vector2i in [Vector2i.ZERO] + STEPS.keys():
		var next := here + step.y * _wide + step.x
		var far := Flat.distance(place(next), at)
		if _floor[next] == 1 and far < least:
			best = next
			least = far
	return best


## The cells he can stand in that `takes` (func(place) -> bool).
func where(takes: Callable) -> PackedInt32Array:
	var out := PackedInt32Array()
	for index in _floor.size():
		if _floor[index] == 1 and takes.call(place(index)):
			out.append(index)
	return out


## The cells from `from` to `to` by the shortest way; none - no way within `most` m.
func path(from: int, to: int, most: float) -> PackedInt32Array:
	var way := _ways(PackedInt32Array([to]), most)
	var out := PackedInt32Array()
	var at := from
	while way[at] != FAR and at != to:
		for step in STEPS:
			var next := at + step.y * _wide + step.x
			if _floor[next] == 1 and way[next] == way[at] - STEPS[step]:
				at = next
				break
		out.append(at)
	return out


## The way in m from `from` to each cell, `most` at the most (INF beyond).
func ways_from(from: int, most: float) -> PackedFloat32Array:
	return ways_to(PackedInt32Array([from]), most)


## The way in m from each cell to the nearest of `to`.
func ways_to(to: PackedInt32Array, most: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for tenths in _ways(to, most):
		out.append(tenths * TO_METRES if tenths != FAR else INF)
	return out


## Places to stand `metres` apart.
func spots(metres: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var every := roundi(metres / CELL)
	for index in where(func(_at: Vector3) -> bool: return true):
		if (index % _wide) % every == 1 and floori(float(index) / _wide) % every == 1:
			out.append(place(index))
	return out


## The cells none of `areas` strikes, no farther than `walk` m from one of `next` (INF - anywhere).
func free_of(areas: Array[BlowArea], next: PackedInt32Array, walk: float) -> PackedInt32Array:
	var way := PackedInt32Array()
	if walk < INF:
		way = _ways(next, walk)
	var out := PackedInt32Array()
	for index in _floor.size():
		if _floor[index] == 0 or (walk < INF and way[index] == FAR):
			continue
		var at := place(index)
		if not areas.any(func(area: BlowArea) -> bool: return area.has(at)):
			out.append(index)
	return out


## (the longest way in m from one of `starts` to the nearest of `free`, the start that is farther than `most`; -1 none).
## `after` above 0: he may dash first and walk so far from where it takes him.
func farthest(free: PackedInt32Array, starts: PackedInt32Array, most: float, after: float = 0.0) -> Vector2:
	var way := _ways(free, most)
	var out := Vector2(0.0, -1.0)
	for start in starts:
		if way[start] != FAR:
			out.x = maxf(out.x, way[start] * TO_METRES)
		elif after <= 0.0 or not Array(landings(start)).any(func(spot: int) -> bool: return way[spot] * TO_METRES <= after):
			return Vector2(most, start)
	return out


## Where a dash from `from` takes him, any way: the whole of its length, through a stand and the Conductor (one it ends
## in - on past it, player_body.gd), to a wall and no farther.
func landings(from: int) -> PackedInt32Array:
	if _landings.has(from):
		return _landings[from]
	var out := PackedInt32Array()
	var whole := Tuning.f(&"player/dash_speed", 17.5) * Tuning.f(&"player/dash_duration", 0.2)
	for turn in WAYS_ROUND:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / WAYS_ROUND)
		var last := from
		var gone := 0.0
		while gone < whole or (gone < whole + STEP_OUT and _floor[last] == 0):
			gone += CELL * 0.5
			var at := place(from) + way * minf(gone, maxf(whole, gone - CELL * 0.5))
			if not _inside.has_point(Vector2(at.x, at.z)):
				break
			last = cell(at)
		if _floor[last] == 1 and not out.has(last):
			out.append(last)
	_landings[from] = out
	return out


## The way in tenths of a cell from each cell to the nearest of `to`, `most` m at the most (FAR beyond): rings of equal
## way, one after another.
func _ways(to: PackedInt32Array, most: float) -> PackedInt32Array:
	var way := PackedInt32Array()
	way.resize(_floor.size())
	way.fill(FAR)
	var last := floori(most / TO_METRES)
	var rings: Array[PackedInt32Array] = []
	rings.resize(last + 1)
	for index in to:
		way[index] = 0
	rings[0] = to.duplicate()
	for ring in last + 1:
		for index in rings[ring]:
			if way[index] != ring:
				continue
			for step in STEPS:
				# The stage's rim is no floor, so no step goes round its edge.
				var next := index + step.y * _wide + step.x
				var long := ring + STEPS[step]
				if long <= last and _floor[next] == 1 and long < way[next]:
					way[next] = long
					rings[long].append(next)
	return way
