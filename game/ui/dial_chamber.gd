## Rules §8як.8 (task 43; the author: «когда поднимаешь новую камору и ставишь в
## ячейку - там рисуется старый барабан со старым виженом»; the lead's [РЕШЕНИЕ]):
## a chamber of the drum drawn as the HUD's dial draws it (DrumWidget.dial_look) on
## the screens that show the drum large - the choice of a chamber
## (ChamberChoiceScreen) and the reorder (ChamberReorderScreen). An active one a
## teal disc rimmed teal, a passive one a hexagon, an empty one a smaller dark disc,
## the cursed one a rounded violet square (a lock when sealed), its icon over it (a
## trophy its letters); the one under the hammer its halo. Its colours DrumWidget's
## DIAL_*, its rims and halo scaled from the dial's chamber of DIAL_RADIUS. The
## category is its card's (§8як.8), not the drum's.
## No class_name: preload("res://ui/dial_chamber.gd").
extends RefCounted

## The dial's chamber's radius its rims and halo are measured on (hud_B4's 15 px).
const DIAL_RADIUS := 15.0
## The ring's share of the dial's pale (the screens' chambers' names cross it).
const RING_ALPHA := 0.45


## What `chamber` of `drum` is drawn as - DrumWidget.dial_kind's names: &"active",
## &"passive", &"empty", &"cursed" or &"sealed".
static func kind_of(drum: Drum, chamber: int) -> StringName:
	if chamber == drum.black_chamber():
		return &"sealed" if drum.sealed else &"cursed"
	if drum.module_at(chamber) == ModuleDb.NONE:
		return &"empty"
	if drum.is_passive_chamber(chamber):
		return &"passive"
	return &"active"


## The dial's ring at rest (its recharge done: whole, pale #D3F4EF) round `middle`,
## `radius` - the screen's own place and width, RING_ALPHA of it (the dial's band,
## 0.06 of its side and whole, hid the chambers' names).
static func draw_ring(canvas: CanvasItem, middle: Vector2, radius: float, width: float = 4.0) -> void:
	canvas.draw_arc(middle, radius, 0.0, TAU, 96, Color(DrumWidget.COLOR_RING, RING_ALPHA), width, true)


## Draws `chamber` of `drum` on `canvas` at `centre`, `r` its radius; `hammer`: the
## one under the hammer (its halo, its icon's glow up).
static func draw(canvas: CanvasItem, drum: Drum, chamber: int, centre: Vector2, r: float, hammer: bool) -> void:
	var s := r / DIAL_RADIUS
	var kind := kind_of(drum, chamber)
	if hammer:
		canvas.draw_arc(centre, r + 5.0 * s, 0.0, TAU, 48, Color(DrumWidget.DIAL_TEAL, 0.45), 2.0 * s, true)
	match kind:
		&"active":
			_disc(canvas, centre, r, DrumWidget.DIAL_ACTIVE, DrumWidget.DIAL_TEAL, 2.0 * s)
		&"empty":
			_disc(canvas, centre, r * 0.86, DrumWidget.DIAL_EMPTY, DrumWidget.DIAL_EMPTY_RIM, s)
		&"passive":
			var points := PackedVector2Array()
			for i in 6:
				var angle := deg_to_rad(60.0 * i + 30.0)
				points.append(centre + Vector2(cos(angle), sin(angle)) * r)
			canvas.draw_colored_polygon(points, DrumWidget.DIAL_PASSIVE)
			points.append(points[0])
			canvas.draw_polyline(points, DrumWidget.DIAL_PASSIVE_RIM, 1.6 * s, true)
		_:
			var box := StyleBoxFlat.new()
			box.bg_color = DrumWidget.DIAL_CURSED
			box.border_color = DrumWidget.DIAL_CURSED_RIM
			box.set_border_width_all(maxi(roundi(2.0 * s), 1))
			box.set_corner_radius_all(maxi(roundi(3.0 * s), 1))
			box.anti_aliasing = true
			canvas.draw_style_box(box, Rect2(centre - Vector2.ONE * r * 0.9, Vector2.ONE * r * 1.8))
	var module := drum.module_at(chamber)
	if ModuleDb.is_trophy(module):
		_letters(canvas, module, centre, r, kind == &"passive")
		return
	var special := kind == &"empty" or kind == &"sealed"
	var size := 2.0 * r * (DrumWidget.ICON_SHARE_SPECIAL if special else DrumWidget.ICON_SHARE)
	var glow := DrumWidget.ICON_GLOW_HAMMER if hammer else DrumWidget.ICON_GLOW
	if not ChamberIcon.draw_chamber(canvas, kind, module, centre, size, 0.0, glow, kind == &"active") and kind == &"sealed":
		_lock(canvas, centre + Vector2(0.0, s), r / 9.0)


## A disc of `fill` rimmed `rim` `width` inside its edge (a panel's border).
static func _disc(canvas: CanvasItem, centre: Vector2, r: float, fill: Color, rim: Color, width: float) -> void:
	canvas.draw_circle(centre, r, rim, true, -1.0, true)
	canvas.draw_circle(centre, maxf(r - width, 0.0), fill, true, -1.0, true)


## A trophy's chamber (no icon, §8щ.4): its short name's letters, as the dial's.
static func _letters(canvas: CanvasItem, module: StringName, centre: Vector2, r: float, passive: bool) -> void:
	var def := ModuleDb.get_def(module)
	var text := def.short.left(DrumWidget.SHORT_LETTERS).to_upper() if def != null else "?"
	var font := HudDial.plate_font(true, false)
	var font_size := maxi(roundi(r * (0.62 if passive else 0.72)), 6)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := centre + Vector2(-width * 0.5, (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, DrumWidget.DIAL_PASSIVE_TEXT if passive else DrumWidget.DIAL_TEXT)


## The dial's lock (DrumWidget's): a body 8 x 6 and its shackle, pale violet.
static func _lock(canvas: CanvasItem, at: Vector2, s: float) -> void:
	var body := StyleBoxFlat.new()
	body.bg_color = DrumWidget.DIAL_CURSED_RIM
	body.set_corner_radius_all(maxi(roundi(s), 1))
	canvas.draw_style_box(body, Rect2(at + Vector2(-4.0, -1.0) * s, Vector2(8.0, 6.0) * s))
	canvas.draw_arc(at + Vector2(0.0, -3.0) * s, 2.6 * s, PI, TAU, 16, DrumWidget.DIAL_CURSED_RIM, 1.4 * s, true)
	for x: float in [-2.6, 2.6]:
		canvas.draw_line(at + Vector2(x, -3.0) * s, at + Vector2(x, -1.0) * s, DrumWidget.DIAL_CURSED_RIM, 1.4 * s, true)
