## His way up the stairwell as his light draws it: the flights of a storey and the parts of a line (metres).
extends RefCounted

const HOUSE := preload("res://story/tower/tower_house.gd")

const FLIGHTS := 4
## The landings stand this far inside the shaft's walls; the way starts this far before the first.
const LANDING := 0.55
const START := 1.0


## The way up through `storey`: from its floor by the stairs to the next floor.
static func flights(house: HOUSE, storey: HOUSE.Storey) -> PackedVector2Array:
	var right := house.shaft.y - LANDING
	var left := house.shaft.x + LANDING
	var step := (storey.ceiling + house.slab - storey.floor_at) / FLIGHTS
	var out: PackedVector2Array = [Vector2(right + START, storey.floor_at), Vector2(right, storey.floor_at)]
	for flight in FLIGHTS:
		out.append(Vector2(right if flight % 2 == 1 else left, storey.floor_at + (flight + 1) * step))
	return out


## `line` from its start to `share` (0..1) of its length.
static func up_to(line: PackedVector2Array, share: float) -> PackedVector2Array:
	return _first(line, _length(line) * clampf(share, 0.0, 1.0))


## How far along `line` each of its points lies, a share of its length.
static func turns(line: PackedVector2Array) -> PackedFloat32Array:
	var whole := _length(line)
	var out: PackedFloat32Array = []
	for at in line.size():
		out.append(_length(line.slice(0, at + 1)) / whole)
	return out


## The last `metres` of `line`.
static func tail(line: PackedVector2Array, metres: float) -> PackedVector2Array:
	var back := line.duplicate()
	back.reverse()
	back = _first(back, metres)
	back.reverse()
	return back


static func _first(line: PackedVector2Array, metres: float) -> PackedVector2Array:
	var out: PackedVector2Array = [line[0]]
	var left := metres
	for at in range(1, line.size()):
		var span := line[at - 1].distance_to(line[at])
		if left < span:
			out.append(line[at - 1].lerp(line[at], left / span))
			return out
		out.append(line[at])
		left -= span
	return out


static func _length(line: PackedVector2Array) -> float:
	var metres := 0.0
	for at in range(1, line.size()):
		metres += line[at - 1].distance_to(line[at])
	return metres
