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


## §8як.8: every place of the drum on one circle, clear of its neighbours, clockwise, two level on top, the middle free.
func _check_circle(widget: DrumWidget, label: String) -> void:
	var bounds := Rect2(Vector2.ZERO, widget.size)
	var center := widget.circle_center()
	var radius := widget.place_radius()
	var count := widget.places().size()
	for index in count:
		var at := widget.place_center(index)
		var next := widget.place_center((index + 1) % count)
		check(bounds.encloses(Rect2(at, Vector2.ZERO).grow(radius)), "%s: place %d is inside the widget" % [label, index + 1])
		check_near(at.distance_to(center), widget.place_center(0).distance_to(center), "%s: place %d is on the circle" % [label, index + 1], 1.0)
		check(at.distance_to(next) >= radius * 2.0, "%s: place %d and its neighbour do not overlap" % [label, index + 1])
		check((at - center).cross(next - center) > 0.0, "%s: place %d and the next go clockwise" % [label, index + 1])
	var first := widget.place_center(0)
	var last := widget.place_center(count - 1)
	check(first.x > center.x and first.y < center.y, "%s: the first right of the top" % label)
	check_near(first.y, last.y, "%s: the last level with it" % label, 1.0)
	check(widget.circle_radius() * 2.0 <= minf(widget.size.x, widget.size.y) + 0.01, "%s: the ring fits the widget" % label)


func test_the_places_on_a_circle_at_any_size() -> bool:
	var controller := _fight()
	var widget := _widget(controller)
	check_eq(widget.places().size(), controller.drum.slots().size(), "a place each")
	for widget_size: Vector2 in [Vector2(300.0, 340.0), Vector2(520.0, 420.0), Vector2(164.0, 164.0)]:
		widget.size = widget_size
		_check_circle(widget, str(widget_size))
	return true


## §8як.8: the shot's cartridge under the run's chamber fills with the recharge and flashes ready.
func test_the_cartridge_fills_towards_ready() -> bool:
	var controller := _fight()
	var chamber := _widget(controller).own
	check_eq([chamber.shots(), chamber.ready_shots()], [1, 1], "a ready drum: its one cartridge full")
	check(not chamber.is_flashing(), "and no flash")
	controller.fire()
	chamber.advance(0.0)
	check_near(chamber.shot_fill(0), 0.0, "empty right after a shot")
	controller.advance(2.5)
	chamber.advance(0.0)
	check_near(chamber.shot_fill(0), 0.25, "a quarter after 2.5 s of 10")
	controller.advance(5.0)
	chamber.advance(0.0)
	check_near(chamber.shot_fill(0), 0.75, "three quarters after 7.5 s")
	check(not chamber.is_flashing(), "no flash before the drum is ready")
	controller.advance(2.6)
	chamber.advance(0.0)
	check_eq(chamber.ready_shots(), 1, "full when ready")
	check(chamber.is_flashing(), "the ready shot flashes")
	chamber.advance(1.0)
	check(not chamber.is_flashing(), "and over within a second")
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
	check_eq(widget.own.module(), &"wave", "§8як.8 the drum is shown: the wave in its round")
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
	var controller := _fight([&"wave", &"nozzle"] as Array[StringName])
	var caption := ShotCaption.new()
	add_node(caption)
	controller.fire()
	check_eq(caption.shown_text(), "Импульс Гарина", "a module shot")
	check_eq(caption.shown_kind(), &"module", "of the module kind")
	controller.advance(COOLDOWN + 0.1)
	# §8яу.51: no firing chamber - F fires the passive one.
	controller.drum.setup_chambers([&"nozzle", Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY] as Array[StringName])
	controller.fire()
	check_eq(caption.shown_kind(), &"misfire", "§8б.1 a passive's chamber: a misfire, and why")
	check(caption.shown_text().begins_with("ОСЕЧКА"), "its words: %s" % caption.shown_text())
	_reset_knobs()
	return true


func test_the_chamber_that_fired_flashes_in_the_colour_of_its_outcome() -> bool:
	# Rules, section 10.5: the chamber that went off flashes for half a second.
	var controller := _fight([&"wave", &"nozzle"] as Array[StringName])
	var chamber := _widget(controller).own
	check_near(chamber.glow(), 0.0, "nothing glows before a shot")
	controller.fire()
	check(chamber.glow() > 0.9, "the wave fired: its round glows")
	check_eq(chamber.glow_color(), ShotCaption.color_of(&"module"), "in the colour of a module going off")
	chamber.advance(0.45)
	check(chamber.glow() > 0.0, "still at 0.45 s")
	chamber.advance(0.1)
	check_near(chamber.glow(), 0.0, "gone after 0.5 s")
	controller.advance(COOLDOWN + 0.1)
	# §8яу.51: no firing chamber - F fires the passive one in the run's place.
	controller.drum.setup_chambers([&"nozzle", Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY, Drum.EMPTY] as Array[StringName])
	controller.fire()
	check(chamber.glow() > 0.9, "a passive there misfired")
	check_eq(chamber.glow_color(), ShotCaption.color_of(&"misfire"), "in the colour of a misfire")
	_reset_knobs()
	return true


func cleanup() -> void:
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
