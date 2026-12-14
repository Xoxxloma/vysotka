## Rules §8яу.29 and §8яу.6 (task 50), the interface's two new marks before they are
## wired (part 2). The rarity: the works' quality stamps, ОТК - one, two or three
## impressions by the card's name for the ordinary, the rare and the special one,
## white or grey, of no signal's colour (the author: «можно значком»; the lead's
## [РЕШЕНИЕ]). The overclock: the glitch's static in a white contour (task 57; was
## violet, the author's «да» of task 50), on the chamber's edge on the
## widget and on the choice's card - and a shape of its own besides the colour
## (art bible §2.6).
extends TestCase

const STAMPS := preload("res://ui/rarity_stamps.gd")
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


func _stamps(tier: int, ink: int) -> Control:
	var stamps := STAMPS.new() as Control
	stamps.set(&"ink", ink)
	stamps.set(&"tier", tier)
	return stamps


## §8яу.29: one, two, three impressions for the ordinary, the rare, the special card;
## a card with no rarity (§8яу.26) shows none and takes no room.
func test_the_stamps_count_the_rarity() -> bool:
	var widths: Array[float] = []
	for row: Array in [[STAMPS.ORDINARY, 1], [STAMPS.RARE, 2], [STAMPS.SPECIAL, 3]]:
		var stamps := _stamps(int(row[0]), STAMPS.INK_LIGHT)
		add_node(stamps)
		check_eq(int(stamps.call(&"count")), int(row[1]), "tier %d: its impressions" % int(row[0]))
		check_eq((stamps.call(&"centres") as PackedVector2Array).size(), int(row[1]), "tier %d: each impression drawn" % int(row[0]))
		widths.append(stamps.get_combined_minimum_size().x)
	check(widths[0] < widths[1] and widths[1] < widths[2], "each impression more takes more room: %s" % [widths])
	var none := _stamps(STAMPS.NONE, STAMPS.INK_LIGHT)
	add_node(none)
	check_eq(int(none.call(&"count")), 0, "no rarity: no impression")
	check_eq(none.get_combined_minimum_size(), Vector2.ZERO, "no rarity: no room taken")
	return true


## §8яу.29: white or grey - no static (the glitch's, the overclock's), no violet, gold (the
## three's), red (the enemies') or teal (the hero's); white reads on the card's dark,
## grey on the poster's cream band.
func test_the_stamps_are_white_or_grey() -> bool:
	for ink: int in [STAMPS.INK_LIGHT, STAMPS.INK_DARK]:
		var stamps := _stamps(STAMPS.SPECIAL, ink)
		add_node(stamps)
		var color: Color = stamps.call(&"ink_color")
		check_eq(_signal(color), &"", "ink %d wears no signal: %s" % [ink, color])
		check(color.s < 0.12, "ink %d is white or grey, no hue: %s" % [ink, color])
	var light: Color = add_node(_stamps(STAMPS.RARE, STAMPS.INK_LIGHT)).call(&"ink_color")
	var dark: Color = add_node(_stamps(STAMPS.RARE, STAMPS.INK_DARK)).call(&"ink_color")
	var cream := Color(0.98, 0.93, 0.84)
	check(Palette.luminance(light) - Palette.luminance(UiStyle.COLOR_PANEL) > 0.6, "white reads on the card's dark: %.2f" % Palette.luminance(light))
	check(Palette.luminance(cream) - Palette.luminance(dark) > 0.5, "grey reads on the poster's cream: %.2f" % Palette.luminance(dark))
	return true


## §8яу.29 at 1600 x 900: three impressions fit by the name on a card of the choice -
## on a poster's band (half its width at most, its height) and by a frame card's name.
func test_three_stamps_fit_by_the_name_on_a_card() -> bool:
	var stamps := _stamps(STAMPS.SPECIAL, STAMPS.INK_DARK)
	add_node(stamps)
	var room := stamps.get_combined_minimum_size()
	check(room.x <= CardChoiceScreen.POSTER_SIZE.x * 0.5, "three fit in half the poster's width: %.0f px of %.0f" % [room.x, CardChoiceScreen.POSTER_SIZE.x])
	check(room.y <= CardChoiceScreen.POSTER_SIZE.y * CardChoiceScreen.POSTER_BAND, "and in the poster's band's height: %.0f px" % room.y)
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
