## The HUD's panel (§8як.8): one dial in the bottom-left corner - the drum in the middle, health arc left
## (red at low health, the danger signal), armour plates, dash arcs, psychosis arc - with a plate of numbers
## over its foot. Its parts are controls laid over its square; angles in degrees clockwise from 12 o'clock.
class_name HudDial
extends Control

## The panel: the dial's square at DIAL_AT, the plate at PLATE_AT over the dial's foot, the values' baseline.
const SIDE := 256.0
const PANEL := Vector2(310.0, 318.0)
const DIAL_AT := Vector2(27.0, 7.0)
const PLATE_AT := Vector2(12.0, 252.0)
const PLATE_SIZE := Vector2(286.0, 58.0)
const PLATE_RADIUS := 9
const RIVETS: Array[Vector2] = [Vector2(10.0, 10.0), Vector2(276.0, 10.0)]
const RIVET_RADIUS := 2.4
const VALUES_BASELINE := 290.0
const VALUES_LEFT := 34.0
## The drum in the middle: its ring's radius (DrumWidget's ring is 0.95 of its half side).
const DRUM_SHARE := 78.0 / 0.95 * 2.0 / SIDE

const COLOR_DISC := Color(11.0 / 255.0, 15.0 / 255.0, 21.0 / 255.0, 0.94)
const COLOR_EDGE := Color("#46505f")
const COLOR_RIVET := Color("#8a96a6")
const COLOR_HEALTH := Palette.HERO
const COLOR_HEALTH_BACK := Color("#102226")
const COLOR_HEALTH_MARK := Color(11.0 / 255.0, 20.0 / 255.0, 24.0 / 255.0, 0.7)
## Steel: the armour plates (§8м.2's «grey», lighter).
const COLOR_ARMOR := Color("#c9d2de")
const COLOR_ARMOR_BACK := Color(0.79, 0.82, 0.87, 0.18)
const COLOR_DASH := Color("#7fa9ff")
const COLOR_DASH_BACK := Color(COLOR_DASH, 0.25)
const COLOR_DASH_CHARGING := Color(COLOR_DASH, 0.6)
## The psychosis' track dark and colourless, its marks the static's white over a dark stroke (they read over
## the grain), its words cold white.
const COLOR_PSY_BACK := Color("#1d2026")
const COLOR_PSY_MARK := Palette.GLITCH
const COLOR_PSY_MARK_EDGE := Palette.GLITCH_DEEP
## The drum's recharge ring (DrumWidget.COLOR_RING), the hammer's mark.
const COLOR_RING := Color("#d3f4ef")
const COLOR_HAMMER := Color("#ebedf2")
## The plate's words and numbers: grey, the armour's steel, the psychosis' cold white.
const COLOR_WORD := Color("#99a1ad")
const COLOR_PSY_WORD := Palette.GLITCH_PALE

## Arcs: radius and width in the panel's pixels.
const HEALTH_FROM := 195.0
const HEALTH_TO := 375.0
const HEALTH_RADIUS := 104.0
const HEALTH_WIDTH := 16.0
const HEALTH_MARK_IN := 96.0
const HEALTH_MARK_OUT := 112.0
const ARMOR_RADIUS := 120.0
const ARMOR_WIDTH := 7.0
const ARMOR_PLATES := 4
const DASH_FROM := 24.0
const DASH_STEP := 14.0
const DASH_ARC := 11.0
const DASH_RADIUS := 104.0
const DASH_WIDTH := 12.0
const PSY_FROM := 75.0
const PSY_TO := 168.0
const PSY_RADIUS := 104.0
const PSY_WIDTH := 10.0
const PSY_MARK_IN := 97.0
const PSY_MARK_OUT := 111.0
const RING_RADIUS := 78.0
const DISC_RADIUS := 128.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(SIDE, SIDE)
	resized.connect(queue_redraw)


func _draw() -> void:
	var k := unit(self)
	var center := size * 0.5
	draw_circle(center, DISC_RADIUS * k, COLOR_DISC)
	draw_arc(center, DISC_RADIUS * k - 1.0, 0.0, TAU, 128, COLOR_EDGE, 2.0, true)
	# The hammer: a white mark over the drum's ring at 12 o'clock.
	var tip := at(center, (RING_RADIUS + 9.0) * k, 0.0)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-6.0, -7.0) * k, tip + Vector2(6.0, -7.0) * k, tip + Vector2(0.0, 3.0) * k]), COLOR_HAMMER)


static var _fonts: Dictionary = {}


## The plate's font: the theme's, bold for the values, letter-spaced for the captions.
static func plate_font(bold: bool, caption: bool) -> Font:
	var key := [bold, caption]
	if _fonts.has(key):
		return _fonts[key]
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	if bold:
		font.variation_embolden = 0.8
	if caption:
		font.spacing_glyph = 1
	_fonts[key] = font
	return font


## Puts `label` with its text's baseline at `at` (its parent's space).
static func on_baseline(label: Label, at: Vector2) -> void:
	label.reset_size()
	var font := label.get_theme_font(&"font")
	var font_size := label.get_theme_font_size(&"font_size")
	label.position = Vector2(at.x, at.y - font.get_ascent(font_size))


## Puts `label` right after `before` on its line, `gap` apart.
static func after(label: Label, before: Label, gap: float) -> void:
	label.reset_size()
	before.reset_size()
	var font := before.get_theme_font(&"font")
	var font_size := before.get_theme_font_size(&"font_size")
	var baseline := before.position.y + font.get_ascent(font_size)
	var width := font.get_string_size(before.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	on_baseline(label, Vector2(before.position.x + width + gap, baseline))


## The panel's pixel in this square's (its side SIDE).
static func unit(item: Control) -> float:
	return minf(item.size.x, item.size.y) / SIDE


## An arc of `width` round `radius` from `from` to `to` (degrees).
static func band(item: CanvasItem, center: Vector2, radius: float, width: float, from: float, to: float, color: Color) -> void:
	if to - from < 0.05 or color.a <= 0.0:
		return
	var points := maxi(4, ceili((to - from) / 2.5))
	item.draw_arc(center, radius, deg_to_rad(from - 90.0), deg_to_rad(to - 90.0), points, color, width, true)


## The point at `angle` (degrees), `radius` from `center`.
static func at(center: Vector2, radius: float, angle: float) -> Vector2:
	return center + Vector2.from_angle(deg_to_rad(angle - 90.0)) * radius


## A line across an arc at `angle`: from `inner` to `outer` radius.
static func tick(item: CanvasItem, center: Vector2, inner: float, outer: float, angle: float, color: Color, width: float) -> void:
	item.draw_line(at(center, inner, angle), at(center, outer, angle), color, width, true)


## §8як.8: the health - an arc on the left filled from its foot, marks at every 10 %; colours from its styles
## (red when low; the border red with the inspector's mark, §8яв.3а). §8яф.14 «Перекур»: health owed
## (Trophies.owed()) a pale breathing stretch past it, flaring when given back.
class HealthArc:
	extends ProgressBar

	## The owed stretch's opacity (its fill's colour), its breath (Hz), its fading (s).
	const OWED_ALPHA := 0.52
	const OWED_BREATH := 0.14
	const OWED_HZ := 2.0
	const OWED_FADE := 0.6
	const OWED_FLARE_SEC := 0.5
	const OWED_FLARE := Color(0.92, 1.0, 0.98)

	var fill_box := StyleBoxFlat.new()
	var back_box := StyleBoxFlat.new()
	## «Перекур»: health owed now and the seconds its last hit has left; the stretch
	## given back last ([from, to] in health) and its flare's time left.
	var owed: float = 0.0
	var owed_left: float = 0.0
	var returned := Vector2.ZERO
	var _flare_left: float = 0.0
	var _age: float = 0.0
	var _trophies: Trophies
	## The trophies' node (Trophies.GROUP, kept: engineering §11.2).
	var _trophy_nodes: GroupList

	func _init() -> void:
		show_percentage = false
		step = 0.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(SIDE, SIDE)
		# The styles hold the colours; the bar itself is not drawn as one.
		fill_box.draw_center = false
		fill_box.bg_color = COLOR_HEALTH
		back_box.draw_center = false
		back_box.bg_color = COLOR_HEALTH_BACK
		back_box.border_color = Color(0.0, 0.0, 0.0, 0.0)
		add_theme_stylebox_override(&"fill", fill_box)
		add_theme_stylebox_override(&"background", back_box)
		value_changed.connect(func(_value: float) -> void: queue_redraw())
		changed.connect(queue_redraw)
		resized.connect(queue_redraw)
		Events.trophy_worked.connect(_on_trophy_worked)

	func lit_share() -> float:
		return clampf(value / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0

	## The owed stretch's share of the arc past the health (0 none owed).
	func owed_share() -> float:
		if max_value <= 0.0 or owed <= 0.0:
			return 0.0
		return clampf(owed / max_value, 0.0, 1.0 - lit_share())

	## 1..0 while the stretch given back flares; 0 at rest.
	func flare() -> float:
		return _flare_left / OWED_FLARE_SEC

	func _process(delta: float) -> void:
		_age += delta
		_flare_left = maxf(_flare_left - delta, 0.0)
		if not is_instance_valid(_trophies):
			_trophies = _trophy_list().first() as Trophies if is_inside_tree() else null
		var now := _trophies.owed() if is_instance_valid(_trophies) else 0.0
		var left := _trophies.owed_left() if is_instance_valid(_trophies) else 0.0
		if now > 0.0 or owed > 0.0 or _flare_left > 0.0:
			queue_redraw()
		owed = now
		owed_left = left

	func _trophy_list() -> GroupList:
		if _trophy_nodes == null:
			_trophy_nodes = GroupList.new(get_tree(), Trophies.GROUP, Trophies)
		return _trophy_nodes

	## «Перекур» gave health back: the stretch it filled flares.
	func _on_trophy_worked(id: StringName, what: StringName, amount: float) -> void:
		if id != Trophies.SMOKE_BREAK or what != Trophies.HEALED or amount <= 0.0:
			return
		returned = Vector2(maxf(value - amount, 0.0), value)
		_flare_left = OWED_FLARE_SEC
		queue_redraw()

	func _draw() -> void:
		var k := HudDial.unit(self)
		var center := size * 0.5
		var radius := HEALTH_RADIUS * k
		var width := HEALTH_WIDTH * k
		var span := HEALTH_TO - HEALTH_FROM
		HudDial.band(self, center, radius, width, HEALTH_FROM, HEALTH_TO, back_box.bg_color)
		HudDial.band(self, center, radius, width, HEALTH_FROM, HEALTH_FROM + span * lit_share(), fill_box.bg_color)
		var lit := HEALTH_FROM + span * lit_share()
		if owed_share() > 0.0:
			var fading := clampf(owed_left / OWED_FADE, 0.0, 1.0)
			var alpha := (OWED_ALPHA + OWED_BREATH * sin(_age * TAU * OWED_HZ)) * fading
			HudDial.band(self, center, radius, width, lit, lit + span * owed_share(), Color(fill_box.bg_color, alpha))
		if _flare_left > 0.0 and max_value > 0.0:
			var from := HEALTH_FROM + span * clampf(returned.x / max_value, 0.0, 1.0)
			var to := HEALTH_FROM + span * clampf(returned.y / max_value, 0.0, 1.0)
			HudDial.band(self, center, radius, width * (1.0 + 0.4 * flare()), from, to, Color(OWED_FLARE, 0.9 * flare()))
		for i: int in range(1, 10):
			HudDial.tick(self, center, HEALTH_MARK_IN * k, HEALTH_MARK_OUT * k, HEALTH_FROM + span * i / 10.0, COLOR_HEALTH_MARK, 1.5)
		# §8яв.3а: the inspector's mark - the arc edged red.
		if back_box.border_width_top > 2 and back_box.border_color.a > 0.0:
			for edge in [radius - width * 0.5 - 1.5, radius + width * 0.5 + 1.5]:
				HudDial.band(self, center, edge, 2.0, HEALTH_FROM, HEALTH_TO, back_box.border_color)


## §8як.8: the armour - four steel plates outside the health arc's start, as long as the armour's maximum
## in the health's measure, lit by the share left.
class ArmorArc:
	extends ProgressBar

	var fill_box := StyleBoxFlat.new()
	var back_box := StyleBoxFlat.new()
	## The health's maximum: the plates' run is the armour's in its measure.
	var health_max: float = 100.0

	func _init() -> void:
		show_percentage = false
		step = 0.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(SIDE, SIDE)
		fill_box.draw_center = false
		fill_box.bg_color = COLOR_ARMOR
		back_box.draw_center = false
		back_box.bg_color = COLOR_ARMOR_BACK
		add_theme_stylebox_override(&"fill", fill_box)
		add_theme_stylebox_override(&"background", back_box)
		value_changed.connect(func(_value: float) -> void: queue_redraw())
		changed.connect(queue_redraw)
		resized.connect(queue_redraw)

	## The plates' run, degrees: the armour's maximum in the health's measure (no
	## more than the health arc).
	func run() -> float:
		var span := HEALTH_TO - HEALTH_FROM
		return clampf(span * max_value / maxf(health_max, 1.0), 4.0 * ARMOR_PLATES, span)

	func _draw() -> void:
		var k := HudDial.unit(self)
		var center := size * 0.5
		var span := run()
		var share := clampf(value / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0
		var lit_to := HEALTH_FROM + span * share
		for i: int in ARMOR_PLATES:
			var from := HEALTH_FROM + span * i / ARMOR_PLATES + 1.0
			var to := from + span / ARMOR_PLATES - 2.0
			HudDial.band(self, center, ARMOR_RADIUS * k, ARMOR_WIDTH * k, from, to, back_box.bg_color)
			if lit_to > from:
				HudDial.band(self, center, ARMOR_RADIUS * k, ARMOR_WIDTH * k, from, minf(to, lit_to), fill_box.bg_color)


## Rules §8як.8: the dashes - a short arc each top right, the ready ones whole,
## the one charging filling as it charges (its share), the others faint.
class DashArcs:
	extends Control

	var ready_count: int = 0
	var maximum: int = 0
	var charging: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(SIDE, SIDE)
		resized.connect(queue_redraw)

	func show_charges(current: int, most: int, share: float) -> void:
		if current == ready_count and most == maximum and is_equal_approx(share, charging):
			return
		ready_count = current
		maximum = most
		charging = clampf(share, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var k := HudDial.unit(self)
		var center := size * 0.5
		var radius := DASH_RADIUS * k
		var width := DASH_WIDTH * k
		for i: int in maximum:
			var from := DASH_FROM + i * DASH_STEP
			var to := from + DASH_ARC
			if i < ready_count:
				HudDial.band(self, center, radius, width, from, to, COLOR_DASH)
			else:
				HudDial.band(self, center, radius, width, from, to, COLOR_DASH_BACK)
				if i == ready_count and charging > 0.0:
					HudDial.band(self, center, radius, width, from, from + DASH_ARC * charging, COLOR_DASH_CHARGING)
