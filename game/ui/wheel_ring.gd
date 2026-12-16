## Task 66.10а (the wheel's probe, `drum/wheel`): the HUD drum's «до щелчка» - a thin
## steel ring between the chambers and the recharge ring, as long as the wait still
## left (full right after a click, gone at the next), from twelve o'clock clockwise;
## its last 2 s white. The understandable least (the lead); its look is
## game-developer-3's later. No class_name: preload("res://ui/wheel_ring.gd").
extends RefCounted

## Between the chambers' outer edge (the dial's 71 of 82) and the recharge ring (0.95).
const RADIUS_SHARE := 0.895
const WIDTH_SHARE := 0.028
const COLOR_BACK := Color(0.6, 0.63, 0.68, 0.18)
const COLOR_LEFT := Color(0.6, 0.63, 0.68, 0.85)
const COLOR_SOON := Color(1.0, 1.0, 1.0, 0.95)
## The last seconds before a click, drawn white.
const SOON_SEC := 2.0


## draw() of `controller`'s wheel (none, or the wheel not holding: nothing).
static func draw_for(canvas: CanvasItem, controller: DrumController, center: Vector2, radius: float) -> void:
	if is_instance_valid(controller):
		draw(canvas, center, radius, controller.wheel_share(), controller.wheel.left)


## On `canvas` round `center` of a drum of `radius`: `share` of the wait left
## (DrumController.wheel_share; < 0 draws nothing), `left` its seconds.
static func draw(canvas: CanvasItem, center: Vector2, radius: float, share: float, left: float) -> void:
	if share < 0.0 or radius <= 0.0:
		return
	var ring := radius * RADIUS_SHARE
	var width := maxf(radius * WIDTH_SHARE, 1.5)
	canvas.draw_arc(center, ring, 0.0, TAU, 64, COLOR_BACK, width, true)
	if share > 0.0:
		var color := COLOR_SOON if left <= SOON_SEC else COLOR_LEFT
		canvas.draw_arc(center, ring, -PI / 2.0, -PI / 2.0 + TAU * share, 64, color, width, true)
