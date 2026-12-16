## Rules §8яу.6 (task 50) and task 67, the interface's marks. The level (task 67, in
## place of the rarity's OTK stamps of §8яу.29, gone with the copies): three marks by
## the card's name - held, brought, still to grow, locked over this run's ceiling -
## of no signal's colour. The overclock: the glitch's static in a white contour (task
## 57; was violet, the author's «да» of task 50), on the chamber's edge on the
## widget and on the choice's card - and a shape of its own besides the colour
## (art bible §2.6).
extends TestCase

const PIPS := preload("res://ui/level_pips.gd")
const OVERCLOCK := preload("res://ui/overclock_look.gd")
const COLOURS := "res://tests/qa/test_qa_colors.gd"
const STATIC := preload("res://art/static_look.gd")
const BASE := Vector2i(1600, 900)

var _was_size: Vector2i = Vector2i.ZERO


func pin() -> void:
	super()
	_was_size = tree.root.size
	tree.root.size = BASE


func cleanup() -> void:
	if _was_size != Vector2i.ZERO:
		tree.root.size = _was_size
	super()


func _signal(color: Color) -> StringName:
	return (load(COLOURS) as GDScript).call(&"signal_of", color)


func _pips(held: int, level: int, cap: int) -> Control:
	var pips := PIPS.new() as Control
	pips.set(&"held", held)
	pips.set(&"level", level)
	pips.set(&"cap", cap)
	return pips


## Task 67 (the cards' levels in place of the rarity's stamps): three marks for every
## card - held, brought, open, locked over this run's ceiling - the same room whatever
## the level.
func test_three_marks_tell_the_level() -> bool:
	var widths: Array[float] = []
	for row: Array in [[0, 1, 3, "●○○"], [1, 2, 3, "●●○"], [2, 3, 3, "●●●"], [0, 1, 1, "●◌◌"], [1, 2, 2, "●●◌"]]:
		var pips := add_node(_pips(int(row[0]), int(row[1]), int(row[2]))) as Control
		var marks: Array[int] = pips.call(&"marks")
		check_eq(marks.size(), 3, "%s: three marks" % row[3])
		check_eq(PIPS.glyphs(marks), String(row[3]), "held %d, at %d, ceiling %d" % [row[0], row[1], row[2]])
		widths.append(pips.get_combined_minimum_size().x)
	check(widths.min() == widths.max(), "the same room whatever the level: %s" % [widths])
	var rise := PIPS.marks_of(1, 2, 3)
	check_eq(rise, [PIPS.Mark.HELD, PIPS.Mark.GAIN, PIPS.Mark.OPEN] as Array[int], "a rise: the held one, the one it brings, one to grow")
	return true


## Task 67, art-bible §2: the marks wear no signal - no static, no violet, no red, no
## teal, no gold (the three's): held steel, brought in our UI's ochre (UI_HEAD), the
## rest grey; the held ones read on the card's dark.
func test_the_marks_wear_no_signal() -> bool:
	for color: Color in [PIPS.STEEL, PIPS.GAIN_INK, PIPS.OPEN_INK, PIPS.LOCKED_INK]:
		check_eq(_signal(color), &"", "no signal: %s" % color)
	check_eq(PIPS.GAIN_INK, Palette.UI_HEAD, "the brought level in the UI's ochre, not the three's gold")
	check(PIPS.STEEL.s < 0.12 and PIPS.OPEN_INK.s < 0.25 and PIPS.LOCKED_INK.s < 0.25, "the others white or grey")
	check(Palette.luminance(PIPS.STEEL) - Palette.luminance(UiStyle.COLOR_PANEL) > 0.6, "held reads on the card's dark: %.2f" % Palette.luminance(PIPS.STEEL))
	return true


## Task 67 at 1600 x 900: the three marks fit by a card's name - under a poster (half
## its width at most) and by a frame card's name.
func test_three_marks_fit_by_the_name_on_a_card() -> bool:
	var pips := add_node(_pips(1, 2, 2)) as Control
	var room := pips.get_combined_minimum_size()
	check(room.x <= CardChoiceScreen.POSTER_SIZE.x * 0.5, "three fit in half the poster's width: %.0f px of %.0f" % [room.x, CardChoiceScreen.POSTER_SIZE.x])
	check(room.y <= CardChoiceScreen.POSTER_SIZE.y * CardChoiceScreen.POSTER_BAND, "and a line's height: %.0f px" % room.y)
	check(room.x <= CardChoiceScreen.NAME_WIDTH, "and in a frame card's name's width: %.0f px of %.0f" % [room.x, CardChoiceScreen.NAME_WIDTH])
	return true


## §8яу.6, task 57: the overclock wears the glitch's and psychosis' look - static in a
## steady white contour, its words a cold white.
func test_the_overclock_is_static() -> bool:
	check_eq(OVERCLOCK.COLOR, STATIC.KEY, "the overclock's edge is static")
	for color: Color in [OVERCLOCK.COLOR_PALE, OVERCLOCK.NOTE_COLOR]:
		check_eq(color, Palette.GLITCH_PALE, "its words and thin lines the static's cold white: %s" % color)
		check_eq(_signal(color), &"", "no signal's hue: %s" % color)
	var box := OVERCLOCK.card_box(null) as StyleBoxFlat
	check_eq(box.border_color, STATIC.KEY, "the overclocked card's rim is static")
	check(box.border_width_left >= 2, "a rim to read: %d px" % box.border_width_left)
	var button := Button.new()
	add_node(button)
	OVERCLOCK.style_card(button)
	check(STATIC.wears(button), "the card's canvas turns its key into static")
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var rim := button.get_theme_stylebox(state) as StyleBoxFlat
		check(rim != null and rim.border_color == STATIC.KEY, "the card rimmed with static when %s" % state)
	return true


## The art bible §2.6 (a signal never by its colour alone): the overclock's edge is
## toothed - not a plain ring like a chamber's own rim - on the dial and on the card.
func test_the_overclock_edge_has_teeth() -> bool:
	var centre := Vector2(100.0, 100.0)
	for row: Array in [[OVERCLOCK.DIAL_RADIUS * (1.0 + OVERCLOCK.EDGE_IN / OVERCLOCK.DIAL_RADIUS), OVERCLOCK.DIAL_RADIUS * (1.0 + OVERCLOCK.EDGE_OUT / OVERCLOCK.DIAL_RADIUS), OVERCLOCK.EDGE_TEETH], [100.0 * (1.0 + OVERCLOCK.FRAME_IN), 100.0 * (1.0 + OVERCLOCK.FRAME_OUT), OVERCLOCK.FRAME_TEETH]]:
		var points := OVERCLOCK.teeth_points(centre, float(row[0]), float(row[1]), int(row[2]))
		var near := INF
		var far := 0.0
		for point in points:
			near = minf(near, point.distance_to(centre))
			far = maxf(far, point.distance_to(centre))
		check(far - near >= 2.0, "its teeth stand out of the ring: %.1f px" % (far - near))
		check_eq(points.size(), int(row[2]) * 2 + 1, "a closed line of %d teeth" % int(row[2]))
	return true
