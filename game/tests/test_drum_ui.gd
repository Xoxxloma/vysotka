extends TestCase
## The drum widget, the psychosis bar and the shot caption (rules sections 6, 10.1-10.5; §8яу.1: no black
## chamber, no blind overlay) on the game's drum. Geometry against the controls' own size, never the screen.

const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const EMPTY := LoopDrum.EMPTY
## Section 3.3: the cooldown these tests set (the loop's own scale 1: the seconds as set).
const COOLDOWN := 10.0
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": COOLDOWN,
	&"drum/cooldown_scale": 1.0,
	&"drum/enabled": 1.0,
	&"psychosis/start_accumulated": 0.0,
}


## KNOBS pinned: put back after each test (drum/cooldown is no default of theirs).
func pinned() -> Dictionary:
	return KNOBS


## The chambers of these tests: the wave in 1, the chain in 3, the stim in 5.
const THREE: Array[StringName] = [&"wave", EMPTY, &"chain", EMPTY, &"stim", EMPTY]


func _reset_knobs() -> void:
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])


## A started run of the game's drum holding `ids`, with live enemies in the room.
func _fight(ids: Array[StringName] = THREE) -> DrumController:
	var controller := DrumController.new()
	add_node(controller)
	LoopDrum.start(controller, 1, ids)
	_reset_knobs()
	return controller


func _widget(controller: DrumController, widget_size: Vector2 = Vector2(300.0, 340.0)) -> DrumWidget:
	var widget := DrumWidget.new()
	add_node(widget)
	widget.position = Vector2(40.0, 60.0)
	widget.size = widget_size
	widget.bind(controller)
	return widget


func _bar(controller: DrumController, bar_size: Vector2 = Vector2(400.0, 60.0)) -> PsychosisBar:
	var bar := PsychosisBar.new()
	add_node(bar)
	bar.position = Vector2(40.0, 500.0)
	bar.size = bar_size
	bar.bind(controller)
	return bar


## Centre of a child control in its parent's coordinates.
func _center(node: Control) -> Vector2:
	return node.position + node.size / 2.0


func _check_circle(widget: DrumWidget, label: String) -> void:
	var bounds := Rect2(Vector2.ZERO, widget.size)
	var center := widget.circle_center()
	var first := _center(widget.chamber_node(0)).distance_to(center)
	check(first > widget.chamber_node(0).size.x, "%s: chambers stand away from the middle" % label)
	for chamber in Drum.CHAMBERS:
		var node := widget.chamber_node(chamber)
		check(bounds.encloses(Rect2(node.position, node.size)), "%s: chamber %d is inside the widget" % [label, chamber + 1])
		check_near(_center(node).distance_to(center), first, "%s: chamber %d is on the circle" % [label, chamber + 1], 0.5)
		check(node.size.x > 0.0 and is_equal_approx(node.size.x, node.size.y), "%s: chamber %d is round" % [label, chamber + 1])
		var next := widget.chamber_node((chamber + 1) % Drum.CHAMBERS)
		check(_center(node).distance_to(_center(next)) >= node.size.x, "%s: chambers %d and its neighbour do not overlap"
			% [label, chamber + 1])
	check(bounds.has_point(center), "%s: the circle centre is inside the widget" % label)
	check(widget.circle_radius() * 2.0 <= minf(widget.size.x, widget.size.y) + 0.01, "%s: the ring fits the widget" % label)
	# Chamber 1 on top, the rest clockwise: chamber 2 is to the right of it and lower.
	var top := _center(widget.chamber_node(0))
	check_near(top.x, center.x, "%s: chamber 1 is at twelve o'clock" % label, 0.5)
	check(top.y < center.y, "%s: chamber 1 is above the centre" % label)
	var second := _center(widget.chamber_node(1))
	check(second.x > top.x and second.y > top.y, "%s: chamber 2 comes clockwise" % label)


func test_six_chambers_on_a_circle_at_any_size() -> bool:
	var controller := _fight()
	var widget := _widget(controller)
	_check_circle(widget, "300 x 340")
	widget.size = Vector2(520.0, 420.0)
	_check_circle(widget, "520 x 420")
	widget.size = Vector2(240.0, 272.0)
	_check_circle(widget, "240 x 272")
	check(widget.custom_minimum_size.x > 0.0 and widget.custom_minimum_size.y > 0.0, "the widget has a minimum size")
	_reset_knobs()
	return true


func test_cooldown_ring_fills_towards_ready() -> bool:
	var controller := _fight()
	var widget := _widget(controller)
	check_near(widget.ring_fill(), 1.0, "a ready drum has a full ring")
	check(not widget.is_flashing(), "and does not flash")
	controller.fire()
	check_near(widget.ring_fill(), 0.0, "the ring is empty right after a shot")
	controller.advance(2.5)
	check_near(widget.ring_fill(), 0.25, "a quarter after 2.5 s of 10")
	controller.advance(5.0)
	check_near(widget.ring_fill(), 0.75, "three quarters after 7.5 s")
	check(not widget.is_flashing(), "no flash before the drum is ready")
	controller.advance(2.6)
	check_near(widget.ring_fill(), 1.0, "full when ready")
	check(widget.is_flashing(), "the ready drum flashes")
	widget.advance(0.1)
	check(widget.is_flashing(), "the flash is short but seen")
	widget.advance(1.0)
	check(not widget.is_flashing(), "and over within a second")
	_reset_knobs()
	return true


func test_widget_is_dimmed_without_enemies() -> bool:
	var controller := _fight()
	var widget := _widget(controller)
	check(not widget.is_dimmed(), "with enemies the widget is lit")
	check_near(widget.modulate.a, 1.0, "at full opacity")
	controller.combat_active = false
	check(widget.is_dimmed(), "without enemies it is dimmed")
	check(widget.modulate.a < 0.6, "the dimming is seen: alpha %s" % widget.modulate.a)
	check(widget.visible, "but it stays on screen")
	controller.combat_active = true
	check_near(widget.modulate.a, 1.0, "enemies light it up again")
	_reset_knobs()
	return true


func test_hammer_highlight() -> bool:
	var controller := _fight([&"wave", &"lunge", &"chain"] as Array[StringName])
	var widget := _widget(controller)
	check_eq(widget.highlighted_chamber(), 0, "§8б.5 chamber 1 is under the hammer, always seen")
	var first := widget.chamber_node(0).get_theme_stylebox(&"panel") as StyleBoxFlat
	var second := widget.chamber_node(1).get_theme_stylebox(&"panel") as StyleBoxFlat
	check_eq(first.border_color, DrumWidget.COLOR_HAMMER, "it has the hammer rim")
	check(second.border_color != DrumWidget.COLOR_HAMMER, "the next one has not")
	check(first.border_width_left > second.border_width_left, "the hammer rim is thicker")
	# §8яу.49: the wheel's click on (its first wait drawn at its first tick).
	controller.advance(0.01)
	controller.advance(controller.wheel_left() + 0.01)
	check_eq(widget.highlighted_chamber(), 1, "after the wheel's click the hammer is on chamber 2")
	check_eq(second.border_color, DrumWidget.COLOR_HAMMER, "and the rim moved with it")
	check(first.border_color != DrumWidget.COLOR_HAMMER, "off chamber 1")
	_reset_knobs()
	return true


func test_widget_and_bar_are_hidden_with_the_drum_off() -> bool:
	var controller := _fight()
	var widget := _widget(controller)
	var bar := _bar(controller)
	check(widget.visible, "the widget is shown with the drum on")
	check(bar.visible, "the bar is shown with the drum on")
	Tuning.set_value(&"drum/enabled", 0.0)
	check(not widget.visible, "the widget is hidden with the drum off")
	check(not bar.visible, "the psychosis bar is hidden with the drum off")
	Tuning.set_value(&"drum/enabled", 1.0)
	check(widget.visible, "the widget is back")
	check(bar.visible, "the bar is back")
	_reset_knobs()
	return true


func test_widget_bound_before_it_enters_the_tree() -> bool:
	var controller := _fight()
	var widget := DrumWidget.new()
	widget.bind(controller)
	add_node(widget)
	check_eq(widget.chamber_text(0), "ИМП", "§8б.20 the drum is shown: the wave's short name")
	_reset_knobs()
	return true


## The glitch tier is told by the static's grain (harsher and faster as psychosis grows), its fill the
## static at every height.
func test_psychosis_bar_static_tells_the_glitch_tier() -> bool:
	var static_look := preload("res://art/static_look.gd")
	var controller := _fight()
	var bar := _bar(controller)
	controller.add_psychosis(39.0 - controller.psychosis_total())
	var low: float = static_look.power()
	check_eq(bar.get_fill().color, static_look.KEY, "39: the static")
	controller.add_psychosis(1.0)
	var mid: float = static_look.power()
	check(mid > low, "40 makes the grain harsher: %.2f > %.2f" % [mid, low])
	controller.add_psychosis(30.0)
	check(static_look.power() > mid, "70 harsher again")
	check_eq(bar.get_fill().color, static_look.KEY, "70: still the static, no colour of its own")
	_reset_knobs()
	return true


func test_caption_shows_for_one_second() -> bool:
	var caption := ShotCaption.new()
	add_node(caption)
	check(not caption.is_showing(), "nothing is shown at first")
	check(not (caption.get_node(^"Line") as Label).visible, "the line is hidden")
	Events.caption_requested.emit("Импульс Гарина", &"module")
	check(caption.is_showing(), "a requested line is shown")
	check((caption.get_node(^"Line") as Label).visible, "the label is on screen")
	check_eq(caption.shown_text(), "Импульс Гарина", "the module's name")
	check((caption.get_node(^"Line") as Label).uppercase, "drawn in capitals")
	check_eq(caption.shown_kind(), &"module", "its kind")
	caption.advance(0.9)
	check(caption.is_showing(), "still there at 0.9 s")
	caption.advance(0.2)
	check(not caption.is_showing(), "gone after 1 s")
	check(not (caption.get_node(^"Line") as Label).visible, "the label is hidden")
	check_eq(caption.shown_text(), "", "nothing is shown")
	_reset_knobs()
	return true


func test_caption_is_replaced_and_coloured_by_kind() -> bool:
	var caption := ShotCaption.new()
	add_node(caption)
	var texts: Dictionary[StringName, String] = {
		&"module": "Таран", &"misfire": "ОСЕЧКА", &"glitch": "СБОЙ", &"skip": "ПРОПУСК",
		&"info": "В ЛОМ: лимит яруса", &"elite": "ЭЛИТА",
	}
	# Art bible, section 2: a module in the hero's teal, a glitch in the glitch's colour, a misfire and a
	# skip grey, the elite red (rules §7, D-043), a note of the run white.
	var wanted: Dictionary[StringName, Color] = {
		&"module": Palette.HERO, &"misfire": Palette.GREY, &"glitch": Palette.GLITCH, &"skip": Palette.GREY,
		&"info": Palette.WHITE, &"elite": Palette.DANGER,
	}
	for kind: StringName in texts:
		Events.caption_requested.emit(texts[kind], kind)
		check_eq(caption.shown_text(), texts[kind], "`%s`: the new line replaces the old" % kind)
		var color := (caption.get_node(^"Line") as Label).get_theme_color(&"font_color")
		check_eq(color, ShotCaption.color_of(kind), "`%s`: drawn in its colour" % kind)
		check_eq(color, wanted[kind], "`%s`: the colour the art bible gives it" % kind)
		caption.advance(0.6)
	# Each request restarts the second.
	check(caption.is_showing(), "0.6 s after the last request the line is still there")
	check_near(caption.time_left(), 0.4, "0.4 s left")
	_reset_knobs()
	return true


func test_caption_sits_in_the_upper_middle_of_its_rect() -> bool:
	var caption := ShotCaption.new()
	add_node(caption)
	for rect_size: Vector2 in [Vector2(1600.0, 900.0), Vector2(1000.0, 1000.0)]:
		caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		caption.size = rect_size
		var label := caption.get_node(^"Line") as Label
		check(Rect2(Vector2.ZERO, caption.size).encloses(Rect2(label.position, label.size)),
			"%s: the line is inside the control" % rect_size)
		check_near(_center(label).x, caption.size.x / 2.0, "%s: centred across" % rect_size, 0.5)
		check(_center(label).y < caption.size.y / 2.0, "%s: above the middle, off the hero" % rect_size)
		check(_center(label).y > caption.size.y * 0.1, "%s: but not at the very top" % rect_size)
	check_eq(caption.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the caption takes no clicks")
	_reset_knobs()
	return true


func test_controller_captions_reach_the_screen() -> bool:
	var controller := _fight([&"wave", &"kinetic"] as Array[StringName])
	var caption := ShotCaption.new()
	add_node(caption)
	controller.fire()
	check_eq(caption.shown_text(), "Импульс Гарина", "a module shot")
	check_eq(caption.shown_kind(), &"module", "of the module kind")
	controller.advance(COOLDOWN + 0.1)
	# §8яу.51: no firing chamber - F fires the passive one.
	controller.drum.setup_chambers([&"kinetic", Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY] as Array[StringName])
	controller.fire()
	check_eq(caption.shown_kind(), &"misfire", "§8б.1 a passive's chamber: a misfire, and why")
	check(caption.shown_text().begins_with("ОСЕЧКА"), "its words: %s" % caption.shown_text())
	_reset_knobs()
	return true


func test_the_chamber_that_fired_flashes_in_the_colour_of_its_outcome() -> bool:
	# Rules, section 10.5: the chamber that went off flashes for half a second.
	var controller := _fight([&"wave", &"kinetic"] as Array[StringName])
	var widget := _widget(controller)
	check_eq(widget.glowing_chamber(), -1, "nothing glows before a shot")
	controller.fire()
	check_eq(widget.glowing_chamber(), 0, "chamber 1 fired the wave and glows")
	check_eq(widget.glow_color(), ShotCaption.color_of(&"module"), "in the colour of a module going off")
	widget.advance(0.45)
	check_eq(widget.glowing_chamber(), 0, "still at 0.45 s")
	widget.advance(0.1)
	check_eq(widget.glowing_chamber(), -1, "gone after 0.5 s")
	controller.advance(COOLDOWN + 0.1)
	# §8яу.51: no firing chamber - F fires the passive one (chamber 1).
	controller.drum.setup_chambers([&"kinetic", Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY] as Array[StringName])
	controller.fire()
	check_eq(widget.glowing_chamber(), 0, "chamber 1, a passive's, misfired")
	check_eq(widget.glow_color(), ShotCaption.color_of(&"misfire"), "in the colour of a misfire")
	_reset_knobs()
	return true


func cleanup() -> void:
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
