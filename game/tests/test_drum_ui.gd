extends TestCase
## The drum widget, the psychosis bar, the shot caption and the blind overlay
## against docs/features/drum-brawl/design.md, sections 6 and 10.1-10.5.
## Geometry is checked against the controls' own size, never against the screen.

const ROULETTE := 0.0
const REVOLVER := 1.0
const BLACK := 6
const COOLDOWN := 10.0
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0,
	&"drum/spin_cooldown": 3.0,
	&"drum/mode": 0.0,
	&"drum/peek": 0.0,
	&"drum/enabled": 1.0,
	&"drum/start_modules": 3.0,
	&"drum/misfire_per_strong": 0.1,
	&"psychosis/start_accumulated": 0.0,
}


## Rules §8д.21 (task 13): the bonus of psychosis is 0 by default with the loop;
## these tests are about the bonus (0.5, the old presets) - pinned.
func pinned() -> Dictionary:
	# §8яа (task 22): about the old model of psychosis - its base, its rest.
	return {&"psychosis/bonus_max": 0.5}.merged(OLD_PSYCHOSIS)


func _reset_knobs() -> void:
	# The drum as it was before the presets (rules §3а: drum/preset -1): these are its tests.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## A started run with live enemies in the room.
func _fight(mode: float = ROULETTE, peek: bool = false) -> DrumController:
	# The drum as it was before the presets (rules §3а: drum/preset -1): these are its tests.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	_reset_knobs()
	Tuning.set_value(&"drum/mode", mode)
	Tuning.set_value(&"drum/peek", 1.0 if peek else 0.0)
	var controller := DrumController.new()
	add_node(controller)
	controller.setup(_rng(1))
	controller.combat_active = true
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
	for chamber in 7:
		var node := widget.chamber_node(chamber)
		check(bounds.encloses(Rect2(node.position, node.size)), "%s: chamber %d is inside the widget" % [label, chamber + 1])
		check_near(_center(node).distance_to(center), first, "%s: chamber %d is on the circle" % [label, chamber + 1], 0.5)
		check(node.size.x > 0.0 and is_equal_approx(node.size.x, node.size.y), "%s: chamber %d is round" % [label, chamber + 1])
		var next := widget.chamber_node((chamber + 1) % 7)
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
	var mark := widget.get_install_mark()
	check(bounds.encloses(Rect2(mark.position, mark.size)), "%s: the install mark is inside the widget" % label)
	check(mark.position.y >= center.y + widget.circle_radius() - 0.5, "%s: the install mark is under the circle" % label)
	var number := widget.get_misfire_label()
	check(_center(number).distance_to(center) < 1.0, "%s: the misfire number is in the middle" % label)


func test_seven_chambers_on_a_circle_at_any_size() -> bool:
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


func test_chambers_show_letters_and_category_colours() -> bool:
	var controller := _fight()
	var widget := _widget(controller)
	# Starters: wave (impact) in chamber 1, chain (elemental) in 3, stim (body) in 5.
	check_eq(widget.chamber_text(0), "УВ", "the wave's letters")
	check_eq(widget.chamber_text(2), "ЦР", "the chain's letters")
	check_eq(widget.chamber_text(4), "С", "the stim's letter")
	# Art bible, section 2: a loaded chamber is the hero's teal; its category is
	# the colour of its letters and of its rim.
	for chamber: int in [0, 2, 4]:
		check_eq(widget.chamber_color(chamber), DrumWidget.COLOR_LOADED, "loaded chamber %d is teal" % (chamber + 1))
	check_eq(widget.category_color(0), DrumWidget.CATEGORY_COLORS[&"impact"], "the wave is impact-coloured")
	check_eq(widget.category_color(2), DrumWidget.CATEGORY_COLORS[&"elemental"], "the chain is elemental-coloured")
	check_eq(widget.category_color(4), DrumWidget.CATEGORY_COLORS[&"body"], "the stim is body-coloured")
	for chamber: int in [1, 3, 5]:
		check_eq(widget.chamber_text(chamber), "", "empty chamber %d has no letters" % (chamber + 1))
		check_eq(widget.chamber_color(chamber), DrumWidget.COLOR_EMPTY, "empty chamber %d is grey" % (chamber + 1))
	check_eq(widget.chamber_text(BLACK), "", "the black chamber has no letters")
	check_eq(widget.chamber_color(BLACK), DrumWidget.COLOR_BLACK, "the black chamber has its own colour")
	# What is drawn is what the widget says.
	for chamber in 7:
		var node := widget.chamber_node(chamber)
		var box := node.get_theme_stylebox(&"panel") as StyleBoxFlat
		check_eq(box.bg_color, widget.chamber_color(chamber), "chamber %d is painted its colour" % (chamber + 1))
		var letters := node.get_node(^"Letters") as Label
		check_eq(letters.text, widget.chamber_text(chamber), "chamber %d carries its letters" % (chamber + 1))
		if chamber in [0, 2, 4]:
			check_eq(letters.get_theme_color(&"font_color"), widget.category_color(chamber), "chamber %d: letters in the category colour" % (chamber + 1))
			check_eq(box.border_color, widget.category_color(chamber), "chamber %d: a rim in the category colour" % (chamber + 1))
		# The black chamber differs in shape too: square, the others round.
		var round := box.corner_radius_top_left > 0
		check_eq(round, chamber != BLACK, "chamber %d is %s" % [chamber + 1, "round" if chamber != BLACK else "square"])
	controller.install(1, &"heartburst")
	check_eq(widget.chamber_text(1), "ВС", "an installed module shows up at once")
	check_eq(widget.category_color(1), DrumWidget.CATEGORY_COLORS[&"mad"], "in its category colour")
	controller.install(0, &"rewind")
	check_eq(widget.chamber_text(0), "ПМ", "a replaced chamber shows the new module")
	check_eq(widget.category_color(0), DrumWidget.CATEGORY_COLORS[&"rare"], "in the rare colour")
	_reset_knobs()
	return true


func test_every_module_has_its_own_letters_and_every_category_a_colour() -> bool:
	var seen: Array[String] = []
	for id in ModuleDb.ids():
		check(DrumWidget.ICONS.has(id), "`%s` has letters" % id)
		var letters: String = DrumWidget.ICONS.get(id, "")
		check(letters.length() >= 1 and letters.length() <= 2, "`%s`: one or two letters, got `%s`" % [id, letters])
		check(not seen.has(letters), "`%s`: letters `%s` are not used twice" % [id, letters])
		seen.append(letters)
	var colors: Array[Color] = [
		DrumWidget.COLOR_EMPTY, DrumWidget.COLOR_LOADED, DrumWidget.COLOR_BLACK, DrumWidget.COLOR_GLITCH,
	]
	for category in ModuleDb.CATEGORIES:
		check(DrumWidget.CATEGORY_COLORS.has(category), "category `%s` has a colour" % category)
		var color: Color = DrumWidget.CATEGORY_COLORS.get(category, DrumWidget.COLOR_EMPTY)
		for other in colors:
			var distance := Vector3(color.r - other.r, color.g - other.g, color.b - other.b).length()
			check(distance > 0.25, "category `%s` is told apart from the other colours" % category)
		colors.append(color)
	return true


func test_black_chamber_pulses_with_a_glitch() -> bool:
	var controller := _fight()
	var widget := _widget(controller)
	check(not widget.is_black_pulsing(), "an empty black chamber is still")
	widget.advance(0.1)
	check_eq(widget.chamber_color(BLACK), DrumWidget.COLOR_BLACK, "and keeps its colour")
	controller.advance(40.0)
	check(controller.drum.glitch_loaded, "the glitch is loaded")
	check(widget.is_black_pulsing(), "the black chamber pulses")
	var box := widget.chamber_node(BLACK).get_theme_stylebox(&"panel") as StyleBoxFlat
	var seen: Array[Color] = []
	var brightest := 0.0
	for i in 20:
		widget.advance(0.05)
		check_eq(box.bg_color, widget.chamber_color(BLACK), "step %d: the pulse is painted" % i)
		brightest = maxf(brightest, box.bg_color.r)
		if not seen.has(box.bg_color):
			seen.append(box.bg_color)
	check(seen.size() >= 5, "the colour keeps changing: %d different in a second" % seen.size())
	check(brightest > 0.8, "and reaches the glitch colour")
	controller.drum.hammer = BLACK
	Tuning.set_value(&"drum/mode", REVOLVER)
	controller.fire()
	check(not widget.is_black_pulsing(), "the pulse stops when the glitch fires")
	check_eq(box.bg_color, DrumWidget.COLOR_BLACK, "and the chamber is dark again")
	_reset_knobs()
	return true


func test_cooldown_ring_fills_towards_ready() -> bool:
	var controller := _fight(REVOLVER)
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
	# The lock after a spin runs over its own 3 s.
	controller.spin()
	check_near(widget.ring_fill(), 0.0, "the ring is empty after a spin")
	controller.advance(1.5)
	check_near(widget.ring_fill(), 0.5, "half after 1.5 s of 3")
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
	var controller := _fight(REVOLVER, true)
	var widget := _widget(controller)
	check_eq(widget.highlighted_chamber(), 0, "peeking: chamber 1 is under the hammer")
	var first := widget.chamber_node(0).get_theme_stylebox(&"panel") as StyleBoxFlat
	var second := widget.chamber_node(1).get_theme_stylebox(&"panel") as StyleBoxFlat
	check_eq(first.border_color, DrumWidget.COLOR_HAMMER, "it has the hammer rim")
	check(second.border_color != DrumWidget.COLOR_HAMMER, "the next one has not")
	check(first.border_width_left > second.border_width_left, "the hammer rim is thicker")
	controller.fire()
	check_eq(widget.highlighted_chamber(), 1, "after a shot the hammer is on chamber 2")
	check_eq(second.border_color, DrumWidget.COLOR_HAMMER, "and the rim moved with it")
	check(first.border_color != DrumWidget.COLOR_HAMMER, "off chamber 1")
	controller.advance(COOLDOWN + 0.1)
	controller.spin()
	check_eq(widget.highlighted_chamber(), -1, "after a spin the highlight is off")
	for chamber in 7:
		var box := widget.chamber_node(chamber).get_theme_stylebox(&"panel") as StyleBoxFlat
		check(box.border_color != DrumWidget.COLOR_HAMMER, "no hammer rim on chamber %d" % (chamber + 1))
	controller.advance(3.1)
	controller.dry_click()
	check_eq(widget.highlighted_chamber(), controller.drum.hammer, "a dry click brings it back")
	Tuning.set_value(&"drum/peek", 0.0)
	check_eq(widget.highlighted_chamber(), -1, "without peeking the hammer is not shown")
	Tuning.set_value(&"drum/peek", 1.0)
	Tuning.set_value(&"drum/mode", ROULETTE)
	check_eq(widget.highlighted_chamber(), -1, "roulette has no hammer")
	_reset_knobs()
	return true


func test_misfire_number() -> bool:
	var controller := _fight(ROULETTE)
	var widget := _widget(controller)
	var label := widget.get_misfire_label()
	# Rules, section 10.3. 3 empty chambers and the empty black one of 7: 57 %;
	# no glitch is loaded yet.
	check_eq(widget.misfire_text(), "осечка 57 % · сбой 0 %", "roulette with the starting drum")
	check_eq(label.text, "осечка 57 %\nсбой 0 %", "written on the widget in two lines")
	controller.install(1, &"uppercut")
	# 2 empty + black + 4 loaded at 10 %: 3.4 of 7 is 49 %.
	check_eq(widget.misfire_text(), "осечка 49 % · сбой 0 %", "a strong module in an empty chamber")
	controller.advance(40.0)
	# The loaded glitch is not a misfire: 2.4 of 7 is 34 %; a shot into it is 1 of 7.
	check_eq(widget.misfire_text(), "осечка 34 % · сбой 14 %", "with a glitch in the black chamber")
	check_eq(label.text, "осечка 34 %\nсбой 14 %", "both written")
	Tuning.set_value(&"drum/mode", REVOLVER)
	check_eq(widget.misfire_text(), "осечка 34 % · сбой 14 %", "revolver without peeking: the same shares")
	Tuning.set_value(&"drum/peek", 1.0)
	check_eq(label.text, "осечка 10 %", "peeking at a loaded chamber: the tax")
	controller.drum.hammer = 3
	Events.drum_changed.emit()
	check_eq(label.text, "осечка 100 %", "peeking at an empty chamber")
	controller.drum.hammer = BLACK
	Events.drum_changed.emit()
	check_eq(label.text, "СБОЙ", "peeking at the loaded black chamber")
	controller.fire()
	controller.drum.hammer = BLACK
	Events.drum_changed.emit()
	check_eq(label.text, "осечка 100 %", "peeking at the empty black chamber")
	controller.advance(COOLDOWN + 0.1)
	controller.spin()
	check_eq(widget.misfire_text(), "осечка 49 % · сбой 0 %", "after a spin only the shares are known; the glitch went off")
	_reset_knobs()
	return true


func test_install_mark() -> bool:
	var controller := _fight()
	var widget := _widget(controller)
	var mark := widget.get_install_mark()
	check(not widget.is_install_used(), "the install is free at the start")
	check(not mark.visible, "no mark")
	widget.set_install_used(true)
	check(widget.is_install_used(), "the install is spent")
	check(mark.visible, "the mark is shown")
	check(mark.text.to_upper().contains("ПОТРАЧЕНА"), "and says so: %s" % mark.text)
	controller.install(1, &"rage")
	check(mark.visible, "a redraw keeps the mark")
	widget.set_install_used(false)
	check(not mark.visible, "a new level takes the mark off")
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
	widget.set_install_used(true)
	add_node(widget)
	check_eq(widget.chamber_text(0), "УВ", "the drum is shown")
	check_eq(widget.misfire_text(), "осечка 57 % · сбой 0 %", "with its numbers")
	check(widget.get_install_mark().visible, "and the mark set before")
	_reset_knobs()
	return true


func _check_bar(bar: PsychosisBar, total: float, base: float, label: String) -> void:
	var back := bar.get_back()
	var bounds := Rect2(Vector2.ZERO, bar.size)
	check(bounds.encloses(Rect2(back.position, back.size)), "%s: the scale is inside the control" % label)
	check_near(back.size.x, bar.size.x, "%s: the scale takes the whole width" % label, 0.5)
	var fill := bar.get_fill()
	check_near(fill.size.x / back.size.x, total / 100.0, "%s: the fill is %s of 100" % [label, total], 0.005)
	check_near(fill.position.x, back.position.x, "%s: the fill starts at zero" % label, 0.5)
	check_near((_center(bar.get_mid_mark()).x - back.position.x) / back.size.x, 0.4, "%s: a mark at 40" % label, 0.005)
	check_near((_center(bar.get_high_mark()).x - back.position.x) / back.size.x, 0.7, "%s: a mark at 70" % label, 0.005)
	check_near((_center(bar.get_base_mark()).x - back.position.x) / back.size.x, base / 100.0,
		"%s: the base mark at %s" % [label, base], 0.005)
	for mark: ColorRect in [bar.get_mid_mark(), bar.get_high_mark(), bar.get_base_mark()]:
		check(mark.visible and mark.size.x >= 2.0 and mark.size.y >= back.size.y - 0.5,
			"%s: mark %s crosses the scale" % [label, mark.name])
	check(bar.get_base_mark().color != bar.get_mid_mark().color, "%s: the base mark is told apart" % label)
	check(bar.get_base_mark().size.y > bar.get_mid_mark().size.y, "%s: and stands taller" % label)
	check_near(bar.shown_total(), total, "%s: total shown" % label)
	check_near(bar.shown_base(), base, "%s: base shown" % label)


func test_psychosis_bar_scale_and_marks() -> bool:
	var controller := _fight()
	var bar := _bar(controller)
	_check_bar(bar, 9.0, 9.0, "start")
	check_eq(bar.get_bonus_label().text, "урон и защита +4.5 %", "the bonus at psychosis 9, and what it is for")
	check(bar.get_caption_label().text.contains("9"), "the number is written: %s" % bar.get_caption_label().text)
	controller.add_psychosis(41.0)
	_check_bar(bar, 50.0, 9.0, "at 50")
	check_eq(bar.get_bonus_label().text, "урон и защита +25 %", "the bonus at 50")
	controller.install(1, &"heartburst")
	_check_bar(bar, 58.0, 17.0, "after a handmade install")
	check_eq(bar.get_bonus_label().text, "урон и защита +29 %", "the bonus at 58")
	controller.add_psychosis(500.0)
	_check_bar(bar, 100.0, 17.0, "full")
	check_eq(bar.get_bonus_label().text, "урон и защита +50 %", "the bonus at 100")
	controller.relieve_rest()
	_check_bar(bar, 75.0, 17.0, "after a rest")
	bar.size = Vector2(640.0, 90.0)
	_check_bar(bar, 75.0, 17.0, "resized")
	_reset_knobs()
	return true


func test_psychosis_bar_colour_tells_the_glitch_tier() -> bool:
	var controller := _fight()
	var bar := _bar(controller)
	var low := bar.get_fill().color
	controller.add_psychosis(30.0)
	check_eq(bar.get_fill().color, low, "39 is still the calm colour")
	controller.add_psychosis(1.0)
	var mid := bar.get_fill().color
	check(mid != low, "40 changes the colour")
	controller.add_psychosis(29.0)
	check_eq(bar.get_fill().color, mid, "69 is still the middle colour")
	controller.add_psychosis(1.0)
	check(bar.get_fill().color != mid and bar.get_fill().color != low, "70 changes it again")
	_reset_knobs()
	return true


func test_caption_shows_for_one_second() -> bool:
	var caption := ShotCaption.new()
	add_node(caption)
	check(not caption.is_showing(), "nothing is shown at first")
	check(not caption.get_label().visible, "the line is hidden")
	Events.caption_requested.emit("Импульс Гарина", &"module")
	check(caption.is_showing(), "a requested line is shown")
	check(caption.get_label().visible, "the label is on screen")
	check_eq(caption.shown_text(), "Импульс Гарина", "the module's name")
	check(caption.get_label().uppercase, "drawn in capitals")
	check_eq(caption.shown_kind(), &"module", "its kind")
	caption.advance(0.9)
	check(caption.is_showing(), "still there at 0.9 s")
	caption.advance(0.2)
	check(not caption.is_showing(), "gone after 1 s")
	check(not caption.get_label().visible, "the label is hidden")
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
	# Art bible, section 2: a module in the hero's teal, a glitch violet, a misfire
	# and a skip grey, the elite red (rules §7, D-043: no gold any more), a note of the run white.
	var wanted: Dictionary[StringName, Color] = {
		&"module": Palette.HERO, &"misfire": Palette.GREY, &"glitch": Palette.GLITCH, &"skip": Palette.GREY,
		&"info": Palette.WHITE, &"elite": Palette.DANGER,
	}
	for kind: StringName in texts:
		Events.caption_requested.emit(texts[kind], kind)
		check_eq(caption.shown_text(), texts[kind], "`%s`: the new line replaces the old" % kind)
		var color := caption.get_label().get_theme_color(&"font_color")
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
		var label := caption.get_label()
		check(Rect2(Vector2.ZERO, caption.size).encloses(Rect2(label.position, label.size)),
			"%s: the line is inside the control" % rect_size)
		check_near(_center(label).x, caption.size.x / 2.0, "%s: centred across" % rect_size, 0.5)
		check(_center(label).y < caption.size.y / 2.0, "%s: above the middle, off the hero" % rect_size)
		check(_center(label).y > caption.size.y * 0.1, "%s: but not at the very top" % rect_size)
	check_eq(caption.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the caption takes no clicks")
	_reset_knobs()
	return true


func test_controller_captions_reach_the_screen() -> bool:
	var controller := _fight(REVOLVER)
	var caption := ShotCaption.new()
	add_node(caption)
	controller.fire()
	check_eq(caption.shown_text(), "Импульс Гарина", "a module shot")
	check_eq(caption.shown_kind(), &"module", "of the module kind")
	controller.advance(COOLDOWN + 0.1)
	controller.fire()
	check_eq(caption.shown_text(), "ОСЕЧКА · пусто", "a misfire, and why")
	controller.advance(COOLDOWN + 0.1)
	controller.dry_click()
	check_eq(caption.shown_text(), "ПРОПУСК", "a dry click")
	controller.advance(40.0)
	controller.drum.hammer = BLACK
	controller.fire()
	check_eq(caption.shown_text(), "СБОЙ · слепота", "a glitch, and what it does")
	check_eq(caption.shown_kind(), &"glitch", "of the glitch kind")
	_reset_knobs()
	return true


func test_blind_overlay_darkens_for_the_asked_time() -> bool:
	var overlay := BlindOverlay.new()
	add_node(overlay)
	check(not overlay.visible, "the screen is clear at first")
	check(not overlay.is_blind(), "not blind")
	Events.blind_requested.emit(1.0)
	check(overlay.visible, "the screen goes dark")
	check(overlay.is_blind(), "blind")
	# Rules §8в.16г: 0.85 dark (`glitch/blind_alpha`), no more near black - the hero shows through.
	check(is_equal_approx(overlay.color.a, Tuning.f(BlindOverlay.ALPHA_KEY, 0.85)) and overlay.color.get_luminance() < 0.05, "dark, at glitch/blind_alpha: %s" % overlay.color)
	var viewport_size := overlay.get_viewport_rect().size
	check_near(overlay.size.x, viewport_size.x, "the dark covers the whole width", 1.0)
	check_near(overlay.size.y, viewport_size.y, "and the whole height", 1.0)
	check_eq(overlay.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the overlay takes no clicks")
	overlay.advance(0.9)
	check(overlay.visible, "still dark at 0.9 s")
	overlay.advance(0.2)
	check(not overlay.visible, "clear after 1 s")
	check(not overlay.is_blind(), "not blind any more")
	_reset_knobs()
	return true


func test_blind_overlay_keeps_the_longer_time() -> bool:
	var overlay := BlindOverlay.new()
	add_node(overlay)
	Events.blind_requested.emit(1.0)
	overlay.advance(0.5)
	Events.blind_requested.emit(0.2)
	check_near(overlay.time_left(), 0.5, "a shorter request does not cut the dark")
	Events.blind_requested.emit(2.0)
	check_near(overlay.time_left(), 2.0, "a longer one extends it")
	Events.blind_requested.emit(0.0)
	check(overlay.visible, "a zero request changes nothing")
	overlay.advance(2.1)
	check(not overlay.visible, "clear at the end")
	Events.blind_requested.emit(0.0)
	check(not overlay.visible, "a zero request on a clear screen stays clear")
	_reset_knobs()
	return true


func test_the_chamber_that_fired_flashes_in_the_colour_of_its_outcome() -> bool:
	# Rules, section 10.5: the chamber that went off flashes for half a second.
	var controller := _fight(REVOLVER)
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
	controller.fire()
	check_eq(widget.glowing_chamber(), 1, "chamber 2, empty, misfired")
	check_eq(widget.glow_color(), ShotCaption.color_of(&"misfire"), "in the colour of a misfire")
	controller.advance(COOLDOWN + 0.1)
	controller.dry_click()
	check_eq(widget.glowing_chamber(), 2, "a skipped chamber flashes too")
	check_eq(widget.glow_color(), ShotCaption.color_of(&"skip"), "in the colour of a skip")
	_reset_knobs()
	return true


func test_the_recharge_of_the_black_chamber_is_seen() -> bool:
	var controller := _fight(REVOLVER)
	var widget := _widget(controller)
	var total := controller.recharge_total()
	check(total > 0.0, "the black chamber recharges from the start of the run")
	check_near(widget.recharge_fill(), 0.0, "the arc is empty at the start", 0.001)
	controller.advance(total / 2.0)
	check_near(widget.recharge_fill(), 0.5, "half way", 0.01)
	controller.advance(total)
	check(controller.drum.glitch_loaded, "the glitch is in")
	check_near(widget.recharge_fill(), 1.0, "the arc is closed")
	controller.drum.hammer = BLACK
	controller.fire()
	check_near(widget.recharge_fill(), 0.0, "a glitch that went off starts it over", 0.01)
	_reset_knobs()
	return true


func test_the_marks_of_the_scale_are_signed() -> bool:
	var controller := _fight()
	# Three handmade modules: the base is 9 + 3 x 8 = 33, as close to 40 as it gets.
	controller.install(1, &"heartburst")
	controller.install(3, &"ram")
	controller.install(5, &"arson")
	var bar := _bar(controller, Vector2(360.0, 90.0))
	await frames(1)
	check_eq(bar.get_mid_label().text, "ток", "40 is where the shock begins")
	check_eq(bar.get_high_label().text, "ярость", "70 where the enemies are enraged")
	check_eq(bar.get_base_label().text, "база", "the base mark is signed")
	check_eq(bar.get_bonus_label().text, "урон и защита +%s %%" % str(snappedf(bar.shown_total() * 0.5, 0.1)), "the bonus says what it gives")
	var back := Rect2(bar.get_back().position, bar.get_back().size)
	var signs: Dictionary[String, Array] = {
		"ток": [bar.get_mid_label(), bar.get_mid_mark()],
		"ярость": [bar.get_high_label(), bar.get_high_mark()],
		"база": [bar.get_base_label(), bar.get_base_mark()],
	}
	var rects: Array[Rect2] = []
	for text: String in signs:
		var label: Label = signs[text][0]
		var mark: ColorRect = signs[text][1]
		var rect := Rect2(label.position, label.size)
		rects.append(rect)
		check_near(rect.get_center().x, _center(mark).x, "«%s» stands at its mark" % text, 1.0)
		check(Rect2(Vector2.ZERO, bar.size).grow(0.5).encloses(rect), "«%s» is inside the control" % text)
	check(rects[0].end.y <= back.position.y + 0.5 and rects[1].end.y <= back.position.y + 0.5, "the thresholds are signed above the bar")
	check(rects[2].position.y >= back.end.y - 0.5, "the base under it")
	check(not rects[2].intersects(rects[0]), "the base at 33 does not cover «ток»")
	_reset_knobs()
	return true


func cleanup() -> void:
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
	Tuning.set_value(&"drum/preset", 1.0)
