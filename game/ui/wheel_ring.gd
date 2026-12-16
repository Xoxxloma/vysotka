## Task 66.10а (the wheel's probe, `drum/wheel`): the HUD drum's «до щелчка» between
## the chambers and the recharge ring, as long as the wait still left (full right
## after a click, gone at the next), from twelve o'clock clockwise; its last 2 s white.
## Task 67 (rules «Пробник вертушки» п. 53, «вид доделает game-developer-3»; the lead:
## «до читаемого вида»): a ratchet's teeth, not a second smooth arc - the recharge
## ring beside it is smooth, the teeth tell the two apart at a glance (and the click
## is the ratchet's, its sound `drum_skip`). The wait left: its teeth lit steel; the
## wait gone: dim teeth; the leading tooth (where the wait ends now) longer, a pawl.
## The last SOON_SEC: the lit teeth white, pulsing. On a click: every tooth flashes
## white CLICK_FLASH_SEC (the widget's flash). No signal colour: steel and white.
## No class_name: preload("res://ui/wheel_ring.gd").
extends RefCounted

## The teeth's band, shares of the drum's radius: between the chambers' outer edge
## (the dial's 71 of 82) and the recharge ring's inner edge (0.95 less its width).
const INNER_SHARE := 0.862
const OUTER_SHARE := 0.914
## The pawl reaches this far in (over the chambers' edge a little).
const PAWL_SHARE := 0.832
const TEETH := 36
const WIDTH_SHARE := 0.034
const COLOR_BACK := Color(0.6, 0.63, 0.68, 0.22)
const COLOR_LEFT := Color(0.74, 0.78, 0.84, 0.95)
const COLOR_SOON := Color(1.0, 1.0, 1.0, 1.0)
## The last seconds before a click, drawn white; their pulse (Hz) and its least alpha.
const SOON_SEC := 2.0
const SOON_HZ := 4.0
const SOON_LEAST := 0.55
## A click's flash of every tooth (the widget counts it down).
const CLICK_FLASH_SEC := 0.3


## draw() of `controller`'s wheel (none, or the wheel not holding: nothing); `flash`
## 1..0 just after a click.
static func draw_for(canvas: CanvasItem, controller: DrumController, center: Vector2, radius: float, flash: float = 0.0) -> void:
	if is_instance_valid(controller):
		draw(canvas, center, radius, controller.wheel_share(), controller.wheel.left, flash)


## How many teeth are lit for `share` of the wait left (0..TEETH).
static func lit_teeth(share: float) -> int:
	return clampi(ceili(share * TEETH - 0.001), 0, TEETH)


## The colour of the lit teeth with `left` seconds to the click, at `time` s (the pulse).
static func lit_color(left: float, time: float) -> Color:
	if left > SOON_SEC:
		return COLOR_LEFT
	var pulse := SOON_LEAST + (1.0 - SOON_LEAST) * (0.5 + 0.5 * cos(TAU * SOON_HZ * time))
	return Color(COLOR_SOON, pulse)


## On `canvas` round `center` of a drum of `radius`: `share` of the wait left
## (DrumController.wheel_share; < 0 draws nothing), `left` its seconds, `flash` 1..0
## after a click.
static func draw(canvas: CanvasItem, center: Vector2, radius: float, share: float, left: float, flash: float = 0.0) -> void:
	if share < 0.0 or radius <= 0.0:
		return
	var width := maxf(radius * WIDTH_SHARE, 1.4)
	var inner := radius * INNER_SHARE
	var outer := radius * OUTER_SHARE
	var lit := lit_teeth(share)
	var color := lit_color(left, Time.get_ticks_msec() / 1000.0)
	for tooth in TEETH:
		var angle := -PI / 2.0 + TAU * (float(tooth) + 0.5) / float(TEETH)
		var way := Vector2.from_angle(angle)
		var ink := color if tooth < lit else COLOR_BACK
		if flash > 0.0:
			ink = ink.lerp(COLOR_SOON, clampf(flash, 0.0, 1.0))
		var from := inner
		if tooth == lit - 1:
			from = radius * PAWL_SHARE  # The pawl: where the wait ends now.
		canvas.draw_line(center + way * from, center + way * outer, ink, width * (1.5 if tooth == lit - 1 else 1.0), true)
