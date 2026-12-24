## The facing gaps of a room (R-55): between its things, and from them to its walls. A gap a third thing fills but for
## slits narrower than FLUSH is none: nobody walks into it. No class_name: preload it.
extends RefCounted

## A gap narrower than this is flush.
const FLUSH := 0.5
## Sides overlapping by more than this face each other.
const FACING := 0.01


## The gaps of `rects` in a room of `size`.
static func of(rects: Array[Rect2], size: Vector2) -> Array[float]:
	var room := Rect2(-size * 0.5, size)
	var out: Array[float] = []
	for i in rects.size():
		var a := rects[i]
		for x: Vector2 in [Vector2(room.position.x, a.position.x), Vector2(a.end.x, room.end.x)]:
			if x.y - x.x > 0.001 and not _filled(Rect2(x.x, a.position.y, x.y - x.x, a.size.y), Vector2.RIGHT, rects, [i]):
				out.append(x.y - x.x)
		for z: Vector2 in [Vector2(room.position.y, a.position.y), Vector2(a.end.y, room.end.y)]:
			if z.y - z.x > 0.001 and not _filled(Rect2(a.position.x, z.x, a.size.x, z.y - z.x), Vector2.DOWN, rects, [i]):
				out.append(z.y - z.x)
		for j in range(i + 1, rects.size()):
			var b := rects[j]
			var over_x := minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x)
			var over_z := minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y)
			var strip := Rect2()
			if over_x > FACING and over_z < 0.0:
				strip = Rect2(maxf(a.position.x, b.position.x), minf(a.end.y, b.end.y), over_x, -over_z)
			elif over_z > FACING and over_x < 0.0:
				strip = Rect2(minf(a.end.x, b.end.x), maxf(a.position.y, b.position.y), -over_x, over_z)
			else:
				continue
			if not _filled(strip, Vector2.DOWN if over_x > FACING else Vector2.RIGHT, rects, [i, j]):
				out.append(-over_z if over_x > FACING else -over_x)
	return out


## True when the things of `rects` but those of `skip` fill the gap `full` (`along` its way across), slits
## narrower than FLUSH aside - between them and at the gap's ends.
static func _filled(full: Rect2, along: Vector2, rects: Array[Rect2], skip: Array[int]) -> bool:
	var end := minf(FLUSH * 0.5, full.size.dot(along) * 0.25)
	var strip := Rect2(full.position + along * end, full.size - along * end * 2.0)
	var near: Array[Rect2] = []
	var xs: Array[float] = [strip.position.x, strip.end.x]
	var zs: Array[float] = [strip.position.y, strip.end.y]
	for index in rects.size():
		var wide := rects[index].grow(FLUSH * 0.5)
		if skip.has(index) or not wide.intersects(strip):
			continue
		near.append(wide)
		for x: float in [wide.position.x, wide.end.x]:
			if x > strip.position.x and x < strip.end.x:
				xs.append(x)
		for z: float in [wide.position.y, wide.end.y]:
			if z > strip.position.y and z < strip.end.y:
				zs.append(z)
	xs.sort()
	zs.sort()
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var cell := Vector2(xs[i] + xs[i + 1], zs[j] + zs[j + 1]) * 0.5
			if not near.any(func(rect: Rect2) -> bool: return rect.has_point(cell)):
				return false
	return true
