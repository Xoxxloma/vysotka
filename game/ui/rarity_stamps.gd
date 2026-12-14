## Rules §8яу.29 (task 50; the author: «можно значком»; the lead's [РЕШЕНИЕ]): an
## upgrade's rarity as the works' quality stamps, ОТК, by its name - one, two or
## three impressions for the ordinary, the rare and the special one (tier 0, 1, 2),
## white on the card's dark or grey on the poster's cream band. No colour of a
## signal: static is the glitch's, psychosis's and the overclock's, gold the
## three's, red the enemies', teal the hero's. A card with no rarity (§8яу.26):
## tier NONE, nothing drawn, no room taken.
## Each impression: a rounded box with a double rim and «ОТК» in it, stamped a
## little askew, the next one over the last one's edge, the ink worn through in a
## couple of places (the same places every time).
## Not wired here (task 50, part 1): the choice's card and the pause's «Прокачка»
## take it in part 2.
## No class_name: preload("res://ui/rarity_stamps.gd").
extends Control

const NONE := -1
## The tiers: the ordinary, the rare, the special (rules §8яу.25).
const ORDINARY := 0
const RARE := 1
const SPECIAL := 2
## The inks: white for the card's dark, grey for the poster's cream band.
const INK_LIGHT := 0
const INK_DARK := 1
const LIGHT := Color(0.9, 0.91, 0.93, 0.92)
const DARK := Color(0.31, 0.3, 0.29, 0.85)
const WORD := "ОТК"
## One impression's box at the 1600 x 900 base; the next one starts this share of
## a box along (over the last one's edge).
const STAMP := Vector2(40.0, 24.0)
const STEP := 0.92
## Each impression's tilt (degrees), and how far it sits off the line (px).
const TILTS: Array[float] = [-7.0, 5.0, -3.0]
const LIFTS: Array[float] = [1.0, -1.5, 0.5]
## The outer rim, the inner one, the gap between them; the corners' radius.
const RIM := 2.0
const RIM_INNER := 1.0
const RIM_GAP := 2.5
const CORNER := 5.0
## «ОТК»'s size: the box's height times this.
const WORD_SHARE := 0.48
## The worn ink: per impression, the rim's breaks (a start along it, a length;
## both shares of its way round).
const WORN: Array = [[[0.08, 0.05], [0.57, 0.04]], [[0.31, 0.06], [0.83, 0.035]], [[0.2, 0.04], [0.66, 0.05]]]
## Points of a rounded box's way round.
const CORNER_POINTS := 6

## The tier: ORDINARY, RARE, SPECIAL, or NONE.
var tier: int = NONE:
	set(value):
		tier = clampi(value, NONE, SPECIAL)
		update_minimum_size()
		queue_redraw()
## The ink: INK_LIGHT or INK_DARK.
var ink: int = INK_LIGHT:
	set(value):
		ink = value
		queue_redraw()
## The impressions' size against STAMP.
var stamp_scale: float = 1.0:
	set(value):
		stamp_scale = maxf(value, 0.1)
		update_minimum_size()
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## How many impressions it shows: the tier's (one, two, three), none for NONE.
func count() -> int:
	return tier + 1 if tier >= ORDINARY else 0


func ink_color() -> Color:
	return DARK if ink == INK_DARK else LIGHT


## One impression's box.
func stamp_size() -> Vector2:
	return STAMP * stamp_scale


func _get_minimum_size() -> Vector2:
	var n := count()
	if n == 0:
		return Vector2.ZERO
	var box := stamp_size()
	# Room for the tilt: a box turned 7° is a little taller and wider.
	var slack := box.y * 0.25
	return Vector2(box.x * (1.0 + STEP * float(n - 1)) + slack, box.y + slack * 2.0)


## Each impression's middle in its own box, left to right.
func centres() -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := count()
	if n == 0:
		return out
	var box := stamp_size()
	var whole := _get_minimum_size()
	var left := (size.x - whole.x) * 0.5 + (whole.x - box.x * (1.0 + STEP * float(n - 1))) * 0.5
	for index in n:
		out.append(Vector2(left + box.x * (0.5 + STEP * float(index)), size.y * 0.5 + LIFTS[index] * stamp_scale))
	return out


func _draw() -> void:
	var color := ink_color()
	var box := stamp_size()
	var font := HudDial.plate_font(true, false)
	var font_size := maxi(roundi(box.y * WORD_SHARE), 8)
	var at := centres()
	for index in at.size():
		draw_set_transform(at[index], deg_to_rad(TILTS[index]), Vector2.ONE)
		_rim(box, RIM * stamp_scale, color, WORN[index])
		var inner := box - Vector2.ONE * (RIM + RIM_GAP) * 2.0 * stamp_scale
		_rim(inner, RIM_INNER * stamp_scale, color, [])
		var width := font.get_string_size(WORD, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var baseline := (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
		draw_string(font, Vector2(-width * 0.5, baseline), WORD, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## A rounded box `box` big round the origin, its rim `width` wide, broken where
## `worn` says ([start, length] shares of its way round).
func _rim(box: Vector2, width: float, color: Color, worn: Array) -> void:
	var way := _rounded(box, CORNER * stamp_scale * (box.y / stamp_size().y))
	var total := way.size()
	var run := PackedVector2Array()
	for index in total + 1:
		var share := float(index) / float(total)
		var broken := false
		for gap: Array in worn:
			if share >= float(gap[0]) and share <= float(gap[0]) + float(gap[1]):
				broken = true
		if broken:
			if run.size() > 1:
				draw_polyline(run, color, width, true)
			run = PackedVector2Array()
			continue
		run.append(way[index % total])
	if run.size() > 1:
		draw_polyline(run, color, width, true)


## A rounded box's way round, `box` big round the origin, corners `radius`.
static func _rounded(box: Vector2, radius: float) -> PackedVector2Array:
	var half := box * 0.5
	var r := minf(radius, minf(half.x, half.y))
	var points := PackedVector2Array()
	for corner: Array in [[Vector2(half.x - r, -half.y + r), -PI * 0.5], [Vector2(half.x - r, half.y - r), 0.0], [Vector2(-half.x + r, half.y - r), PI * 0.5], [Vector2(-half.x + r, -half.y + r), PI]]:
		var middle: Vector2 = corner[0]
		var from: float = corner[1]
		for step in CORNER_POINTS + 1:
			points.append(middle + Vector2.from_angle(from + PI * 0.5 * float(step) / float(CORNER_POINTS)) * r)
	return points
