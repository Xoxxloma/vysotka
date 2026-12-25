## The HUD drum's drawing for DrumWidget (§8як.8, §8б.20, §8яу.6): the hammer's halo, the chambers' panels and
## icons, level notches on each rim, the «до щелчка» ratchet ring and the middle's lines. Every function takes
## the widget `w` it draws on. No class_name: preload("res://ui/drum_dial_look.gd").
extends RefCounted

const PIPS := preload("res://ui/level_pips.gd")
const LEVEL := preload("res://ui/card_level.gd")
const MUTE := preload("res://ui/mute_look.gd")
## A chamber's level notches: each this long round the rim (degrees), the gap
## between two; a held one's width and a dim one's in the dial's pixels (its radius
## DrumWidget.DIAL_UNIT).
const NOTCH_DEG := 26.0
const NOTCH_GAP_DEG := 9.0
const NOTCH_HELD := 3.8
const NOTCH_THIN := 1.6
## The held notches: the dial's light grey-white, not the hero's teal, because a level is no signal; the open
## ones dim; the locked ones dimmer, dotted.
const LEVEL_INK := Color(0.9, 0.92, 0.96)
const OPEN_INK := Color(0.62, 0.68, 0.76, 0.8)
const LOCKED_INK := Color(0.5, 0.54, 0.6, 0.7)


## §8як.8: the halo of the chamber under the hammer, the middle's lines (the
## chambers are their panels, dial_box and draw_chamber), the levels' marks.
static func draw_dial(w: DrumWidget) -> void:
	var r := w._dot * 0.5
	var hammer := w.highlighted_chamber()
	if hammer >= 0 and hammer < mini(w._shown_count(), w._chamber_centers.size()):
		w.draw_arc(w._chamber_centers[hammer], r + 5.0 * r / 15.0, 0.0, TAU, 40, Color(DrumWidget.DIAL_TEAL, 0.45), 2.0, true)
	draw_middle(w)
	w._draw_trophy_slots()


## §8як.8: a chamber's panel style as the mock-up's chamber: an active one a teal
## disc rimmed teal, an empty one a smaller dark disc, the passive one bare (its
## hexagon drawn).
static func dial_box(w: DrumWidget, box: StyleBoxFlat, chamber: int) -> void:
	var r := w._dot * 0.5
	var jammed := w.is_jammed()
	box.set_expand_margin_all(0.0)
	box.set_corner_radius_all(ceili(r))
	match w.dial_kind(chamber):
		&"active":
			box.bg_color = DrumWidget.COLOR_JAMMED if jammed else DrumWidget.DIAL_ACTIVE
			box.border_color = DrumWidget.COLOR_JAMMED_RIM if jammed else DrumWidget.DIAL_TEAL
			box.set_border_width_all(2)
		&"empty":
			box.bg_color = DrumWidget.DIAL_EMPTY
			box.border_color = DrumWidget.DIAL_EMPTY_RIM
			box.set_border_width_all(1)
			box.set_expand_margin_all(-r * 0.14)
			box.set_corner_radius_all(ceili(r * 0.86))
		_:
			box.bg_color = Color.TRANSPARENT
			box.set_border_width_all(0)


## Drawn on a chamber's panel: the dial's passive hexagon and icon (§8як.8); the overclock's edge (§8яу.6) on
## the dial (the rewards' drum draws it round its frame, draw_frames).
static func draw_chamber(w: DrumWidget, chamber: int) -> void:
	if chamber >= w._chambers.size() or (w.is_framed() and not w.dial_look):
		return
	var panel := w._chambers[chamber]
	var at := panel.size * 0.5
	var r := minf(panel.size.x, panel.size.y) * 0.5
	if w.dial_look and w.dial_kind(chamber) == &"passive":
		var jammed := w.is_jammed()
		var points := PackedVector2Array()
		for i in 6:
			var angle := deg_to_rad(60.0 * i + 30.0)
			points.append(at + Vector2(cos(angle), sin(angle)) * r)
		panel.draw_colored_polygon(points, DrumWidget.COLOR_JAMMED if jammed else DrumWidget.DIAL_PASSIVE)
		points.append(points[0])
		panel.draw_polyline(points, DrumWidget.COLOR_JAMMED_RIM if jammed else DrumWidget.DIAL_PASSIVE_RIM, 1.6, true)
	if w.is_overclocked(chamber):
		DrumWidget.OVERCLOCK.draw_edge(panel, at, r)
	if w.dial_look:
		# Its icon over its disc, its nut.
		draw_icon_of(w, panel, chamber, at, r * 2.0, w.dial_kind(chamber) == &"active")
		# Its level's notches on its rim, over its disc.
		draw_level_notches(w, panel, chamber, at, r)


## The icon of `chamber` on `canvas` at `centre`, its chamber `diameter`
## across; false when it wears none. Grey in a fixer's field (§8т.8); a silent one under its felt (§8ш.9).
static func draw_icon_of(w: DrumWidget, canvas: CanvasItem, chamber: int, centre: Vector2, diameter: float, on_teal: bool) -> bool:
	if w.chamber_icon(chamber) == &"":
		return false
	var drum := w._controller.drum
	if MUTE.is_mute(drum, chamber):
		MUTE.draw(canvas, drum.module_at(chamber), centre, diameter * 0.5)
		return true
	var kind := w.dial_kind(chamber)
	var size := diameter * (DrumWidget.ICON_SHARE_SPECIAL if kind == ChamberIcon.EMPTY else DrumWidget.ICON_SHARE)
	if w.is_jammed():
		var texture := ChamberIcon.texture_of(w.chamber_icon(chamber), true)
		ChamberIcon.draw_icon(canvas, texture, centre, size, DrumWidget.COLOR_JAMMED_RIM)
		return texture != null
	var glow := DrumWidget.ICON_GLOW_HAMMER if chamber == w.highlighted_chamber() else DrumWidget.ICON_GLOW
	return ChamberIcon.draw_chamber(canvas, kind, drum.module_at(chamber), centre, size, glow, on_teal)


## The middle as the mock-up's: «дальше» over the next's name (the rewards'
## drum), or the chances (the old drum), or the jam's word.
static func draw_middle(w: DrumWidget) -> void:
	if not is_instance_valid(w._controller):
		return
	var k := w._dot * 0.5 / 14.0
	var font := HudDial.plate_font(false, false)
	var bold := HudDial.plate_font(true, false)
	if w.is_jammed():
		dial_line(w, w.misfire_text(), 0.0, 9.0 * k, font, DrumWidget.DIAL_WORD)
		return
	if w.is_framed():
		var text := w.next_text()
		var parts := text.split(":", true, 1)
		var word := parts[0].strip_edges() if parts.size() > 1 else ""
		var name := (parts[1] if parts.size() > 1 else text).strip_edges().replace("«", "").replace("»", "")
		dial_line(w, word, -17.0 * k, 8.5 * k, font, DrumWidget.DIAL_WORD)
		dial_line(w, name, -3.0 * k, 12.0 * k, bold, DrumWidget.DIAL_NAME)
		return
	var lines := w.misfire_text().split(DrumWidget.FORECAST_SEPARATOR)
	for i in lines.size():
		dial_line(w, lines[i], (12.0 + 11.0 * i) * k - 14.0 * k, 8.0 * k, font, DrumWidget.DIAL_WORD if i == 0 else HudDial.COLOR_PSY_WORD)


## A line of the middle, centred, its baseline `down` from the circle's centre.
static func dial_line(w: DrumWidget, text: String, down: float, font_size: float, font: Font, color: Color) -> void:
	if text.is_empty():
		return
	var px := maxi(roundi(font_size), 6)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	w.draw_string(font, w._center + Vector2(-width * 0.5, down), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## §8б.20: the chambers of the rewards' drum, their frames by the code.
static func draw_frames(w: DrumWidget) -> void:
	var half := w._dot * 0.5
	for chamber in mini(w._shown_count(), w._chamber_centers.size()):
		var at := w._chamber_centers[chamber]
		var frame := w.frame_of(chamber)
		match frame:
			&"empty":
				w.draw_circle(at, half, DrumWidget.COLOR_EMPTY)
				w.draw_arc(at, half - 1.0, 0.0, TAU, 32, DrumWidget.COLOR_RIM, 2.0, true)
			_:
				CardFrame.draw_frame(w, frame, at, half)
		# §8яу.6: a «перепрошитый» one's toothed ring round its frame.
		if w.is_overclocked(chamber):
			DrumWidget.OVERCLOCK.draw_frame_edge(w, at, half)
		# Its icon in its frame.
		draw_icon_of(w, w, chamber, at, half * 2.0, false)
		draw_level_notches(w, w, chamber, at, half)


## The notches of `chamber`'s level (none: no level) - the middle one on
## the rim's point nearest the drum's middle; their angles round the chamber's centre.
static func notch_angles(w: DrumWidget, chamber: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if chamber < 0 or chamber >= w._chamber_centers.size():
		return out
	var inward := (w._center - w._chamber_centers[chamber]).angle()
	for index in PIPS.TOP:
		out.append(inward + deg_to_rad((NOTCH_DEG + NOTCH_GAP_DEG) * (float(index) - float(PIPS.TOP - 1) * 0.5)))
	return out


## On `canvas` round `at` (a chamber of radius `r`) the notches of its level:
## a held one thick and light, an open one thin and dim, a locked one dotted. Grey in
## a fixer's field.
static func draw_level_notches(w: DrumWidget, canvas: CanvasItem, chamber: int, at: Vector2, r: float) -> void:
	var level := w.chamber_level(chamber)
	if level <= 0:
		return
	var unit := w._radius / DrumWidget.DIAL_UNIT
	var marks := PIPS.marks_of(level, level, w.chamber_level_cap(chamber))
	var angles := notch_angles(w, chamber)
	var half := deg_to_rad(NOTCH_DEG) * 0.5
	for index in mini(marks.size(), angles.size()):
		var from := angles[index] - half
		var to := angles[index] + half
		match marks[index]:
			PIPS.Mark.HELD, PIPS.Mark.GAIN:
				var ink := DrumWidget.COLOR_JAMMED_RIM if w.is_jammed() else LEVEL_INK
				canvas.draw_arc(at, r - NOTCH_HELD * unit * 0.5, from, to, 8, Color(0.0, 0.0, 0.0, 0.55), (NOTCH_HELD + 1.2) * unit, true)
				canvas.draw_arc(at, r - NOTCH_HELD * unit * 0.5, from, to, 8, ink, NOTCH_HELD * unit, true)
			PIPS.Mark.OPEN:
				canvas.draw_arc(at, r - NOTCH_THIN * unit * 0.5, from, to, 8, OPEN_INK, NOTCH_THIN * unit, true)
			_:
				for dot in 3:
					var angle := lerpf(from, to, (float(dot) + 0.5) / 3.0)
					canvas.draw_circle(at + Vector2.from_angle(angle) * (r - NOTCH_THIN * unit * 0.5), NOTCH_THIN * unit * 0.6, LOCKED_INK)
