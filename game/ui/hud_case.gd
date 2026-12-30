## The HUD's panel body (rules §8як.8): one steel case for the drum's dial, the plate of numbers, the run's chamber and
## its cartridges - their four shapes joined, the corners between them rounded; the plate itself; the places the other
## parts stand at, in the panel's space (HudDial.PANEL).
## No class_name: preload("res://ui/hud_case.gd").
extends Control

const PLATE := preload("res://ui/hud_plate.gd")

## The run's chamber: its centre, its round's radius in the case, the plate of its cartridges.
const CHAMBER_AT := Vector2(343.0, 197.0)
const CHAMBER_ROUND := 45.0
const SHOTS := Rect2(301.0, 252.0, 84.0, 58.0)
## The free corner over the plate, between the dial and the chamber: the alarm lamp's.
const LAMP := Rect2(264.0, 206.0, 30.0, 30.0)
## The corners between the shapes are rounded so far; the shapes' own steps are FINE times smaller than a pixel.
const FILLET := 16.0
const FINE := 8.0
const EDGE_WIDTH := 2.0
const ROUND_POINTS := 160
const CORNER_POINTS := 9

var plate := PLATE.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = HudDial.PANEL
	add_child(plate)


func _draw() -> void:
	var body := outline()
	draw_colored_polygon(body, HudDial.COLOR_DISC)
	var line := _widest(Geometry2D.offset_polygon(body, -EDGE_WIDTH * 0.5, Geometry2D.JOIN_ROUND))
	line.append(line[0])
	draw_polyline(line, HudDial.COLOR_EDGE, EDGE_WIDTH, true)


## The case's outline in the panel's space.
static func outline() -> PackedVector2Array:
	# The cartridges' plate as wide as the chamber's round, the round standing on it.
	var foot := SHOTS.expand(Vector2(CHAMBER_AT.x + CHAMBER_ROUND, SHOTS.position.y))
	var base := Rect2(HudDial.PLATE_AT, HudDial.PLATE_SIZE).merge(foot)
	var neck := Rect2(foot.position.x, CHAMBER_AT.y, foot.size.x, foot.get_center().y - CHAMBER_AT.y)
	var fine := Transform2D(0.0, Vector2.ONE * FINE, 0.0, Vector2.ZERO)
	var body := fine * _box(base, HudDial.PLATE_RADIUS)
	for part: PackedVector2Array in [_round(HudDial.CENTRE, HudDial.DISC_RADIUS), _box(neck, 1.0), _round(CHAMBER_AT, CHAMBER_ROUND)]:
		body = _widest(Geometry2D.merge_polygons(body, fine * part))
	for step: float in [FILLET, -FILLET]:
		body = _widest(Geometry2D.offset_polygon(body, step * FINE, Geometry2D.JOIN_ROUND))
	return fine.affine_inverse() * body


static func _round(at: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for index in ROUND_POINTS:
		out.append(at + Vector2.from_angle(TAU * index / ROUND_POINTS) * r)
	return out


static func _box(rect: Rect2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var inner := rect.grow(-r)
	var corners: Array[Vector2] = [inner.end, Vector2(inner.position.x, inner.end.y), inner.position, Vector2(inner.end.x, inner.position.y)]
	for corner in corners.size():
		for index in CORNER_POINTS:
			out.append(corners[corner] + Vector2.from_angle(PI * 0.5 * (corner + index / float(CORNER_POINTS - 1))) * r)
	return out


## The largest of `polygons`: the outline among the crumbs and holes a join leaves.
static func _widest(polygons: Array[PackedVector2Array]) -> PackedVector2Array:
	var best := PackedVector2Array()
	var most := -1.0
	for polygon in polygons:
		var box := Rect2(polygon[0], Vector2.ZERO)
		for point in polygon:
			box = box.expand(point)
		if box.get_area() > most:
			most = box.get_area()
			best = polygon
	return best
