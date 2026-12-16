## Task 67 (the cards' levels, docs/tasks/67_card_levels.md; the lead's item 1): a
## card's level as three marks in a row, ●●○ - in place of the rarity's OTK stamps
## (the rarity went with the copies: a level is a card taken again). Each mark:
## - HELD: a level the card has - filled in the held ink (cold steel white on a
##   card's dark, the pause's cream on its paper);
## - GAIN: a level this card brings (the choice, the exchange) - filled in our UI's
##   ochre (Palette.UI_HEAD: the doors' and the UI's; gold is the three's alone),
##   a thin ochre ring round it;
## - OPEN: a level still to grow on this run - a hollow ring, dim;
## - LOCKED: a level over this run's ceiling («ур. 3 откроется позже») - a dim
##   hollow square with a bar across, the shape alone telling it from OPEN.
## No signal colour (art-bible §2): no red, no teal, no static, no violet; gold never.
## draw_marks() serves any CanvasItem (the drum widget's chambers, task 67.3).
## No class_name: preload("res://ui/level_pips.gd").
extends Control

enum Mark { HELD, GAIN, OPEN, LOCKED }

## The top of every card (task 67: three levels, the neutral ones too).
const TOP := 3
const STEEL := Color(0.86, 0.89, 0.94)
const GAIN_INK := Palette.UI_HEAD
const OPEN_INK := Color(0.58, 0.66, 0.76, 0.75)
const LOCKED_INK := Color(0.46, 0.5, 0.56, 0.7)
## A mark's radius at the 1600 x 900 base, the gap between two marks (a share of
## the radius), a ring's width (a share of it).
const RADIUS := 6.0
const GAP_SHARE := 1.0
const RING_SHARE := 0.28
const POINTS := 24

## The level held (0: a new card), the level shown as reached (the held one, or
## the one a card brings), this run's ceiling and the card's top.
var held: int = 0:
	set(value):
		held = value
		queue_redraw()
var level: int = 1:
	set(value):
		level = value
		queue_redraw()
var cap: int = TOP:
	set(value):
		cap = value
		queue_redraw()
var top: int = TOP:
	set(value):
		top = maxi(value, 1)
		update_minimum_size()
		queue_redraw()
## The held marks' ink (STEEL on dark; the pause's PAPER on its paper).
var ink: Color = STEEL:
	set(value):
		ink = value
		queue_redraw()
var radius: float = RADIUS:
	set(value):
		radius = maxf(value, 1.0)
		update_minimum_size()
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## The marks in order, left to right: each a Mark.
func marks() -> Array[int]:
	return marks_of(held, level, cap, top)


## The marks of a card holding `held`, shown at `level`, under ceiling `cap` of `top`.
static func marks_of(held_level: int, shown: int, ceiling: int, most: int = TOP) -> Array[int]:
	var out: Array[int] = []
	for index in range(1, most + 1):
		if index <= held_level:
			out.append(Mark.HELD)
		elif index <= shown:
			out.append(Mark.GAIN)
		elif index <= ceiling:
			out.append(Mark.OPEN)
		else:
			out.append(Mark.LOCKED)
	return out


## The row's text as the lead wrote it (●●○; a locked one ◌): for the tests' words.
static func glyphs(marks_list: Array[int]) -> String:
	var out := ""
	for mark in marks_list:
		out += "●" if mark == Mark.HELD or mark == Mark.GAIN else ("○" if mark == Mark.OPEN else "◌")
	return out


func _get_minimum_size() -> Vector2:
	return Vector2(width_of(top, radius) + 2.0, radius * 2.0 + 2.0)


## The row's width: `count` marks of `r`.
static func width_of(count: int, r: float) -> float:
	return r * 2.0 * count + r * GAP_SHARE * maxi(count - 1, 0)


func _draw() -> void:
	var at := Vector2((size.x - width_of(top, radius)) * 0.5 + radius, size.y * 0.5)
	draw_marks(self, at, radius, marks(), ink)


## On `canvas` the marks from `first` (the first's centre) rightwards, each `r`;
## the held ones in `held_ink`. `step` the way to the next one (default: along x).
static func draw_marks(canvas: CanvasItem, first: Vector2, r: float, marks_list: Array[int], held_ink: Color = STEEL, step: Vector2 = Vector2.ZERO) -> void:
	var way := step if step != Vector2.ZERO else Vector2(r * (2.0 + GAP_SHARE), 0.0)
	for index in marks_list.size():
		draw_mark(canvas, first + way * float(index), r, marks_list[index], held_ink)


## One mark `mark` at `at`, `r` across half.
static func draw_mark(canvas: CanvasItem, at: Vector2, r: float, mark: int, held_ink: Color = STEEL) -> void:
	var ring := maxf(r * RING_SHARE, 1.0)
	match mark:
		Mark.HELD:
			canvas.draw_circle(at, r, held_ink)
		Mark.GAIN:
			canvas.draw_circle(at, r * 0.86, GAIN_INK)
			canvas.draw_arc(at, r + ring * 0.6, 0.0, TAU, POINTS, GAIN_INK, ring, true)
		Mark.OPEN:
			canvas.draw_arc(at, r - ring * 0.5, 0.0, TAU, POINTS, OPEN_INK, ring, true)
		_:
			var half := r * 0.8
			var box := Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0)
			canvas.draw_rect(box, LOCKED_INK, false, ring)
			canvas.draw_line(at + Vector2(-half, half), at + Vector2(half, -half), LOCKED_INK, ring, true)
