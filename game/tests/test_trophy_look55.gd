## Rules §8яф.6 (task 55; the author: «посередине барабана сделать … отсеки под …
## перка от боссов (вне камор)», «4 слота»): what a trophy's slot is drawn as by
## what DrumController.trophy_slot says of it (closed, empty, held, the plan; no
## waiting one since task 56: no trophy has a pause of its own, task 58), each of the six trophies its icon (tools/art/trophy_icons.py: white lines,
## the colour the engine's), and the slots' colours - the trophies' cold white and
## a dull grey, none of the signal colours (art bible §2: no red, teal, violet) and
## no gold (the three's).
extends TestCase

const TROPHY := preload("res://ui/trophy_slots.gd")


static func _slot(id: StringName, locked: bool = false, ready: float = 1.0, plan: float = -1.0) -> Dictionary:
	return {"id": id, "boss": &"" if locked else &"trio", "locked": locked, "ready": ready, "plan": plan}


func test_a_slot_s_state_by_what_the_controller_says() -> bool:
	check_eq(TROPHY.state_of(_slot(&"", true)), TROPHY.LOCKED, "§8яф.3 no boss of that tier yet: closed")
	check_eq(TROPHY.state_of(_slot(&"")), TROPHY.EMPTY, "the boss is there, no trophy taken: empty")
	check_eq(TROPHY.state_of(_slot(&"thermo_loop")), TROPHY.HELD, "taken, no pause: held")
	check_eq(TROPHY.state_of(_slot(&"ram_drive", false, 1.0)), TROPHY.HELD, "§8яф.17 «Таран-привод»: no pause of its own, held")
	check(not TROPHY.STATES.has(&"waiting"), "§8яф.17 no waiting state left (task 58): %s" % [TROPHY.STATES])
	check_eq(TROPHY.state_of(_slot(&"counter_plan", false, 1.0, 0.0)), TROPHY.PLAN, "«Встречный план»: the plan, from 0 %")
	check_eq(TROPHY.state_of({}), TROPHY.LOCKED, "nothing said: a closed one")
	# What is drawn in it.
	check_eq(TROPHY.icon_of(_slot(&"", true)), &"", "a closed slot: no icon")
	check_eq(TROPHY.icon_of(_slot(&"")), &"", "an empty one: none")
	check_eq(TROPHY.icon_of(_slot(&"coupling")), &"coupling", "«Сцепка» held: its icon")
	check_eq(TROPHY.icon_of(_slot(&"watch_code")), &"watch_code", "a held one: its trophy's")
	check_near(TROPHY.fill_of(_slot(&"coupling")), 1.0, "§8яф.17 a held one: whole")
	check_near(TROPHY.fill_of(_slot(&"counter_plan", false, 1.0, 70.0)), 0.7, "the plan's per cent fills it")
	check_near(TROPHY.fill_of(_slot(&"counter_plan", false, 1.0, 100.0)), 1.0, "a full plan: full")
	check_near(TROPHY.fill_of(_slot(&"counter_plan", false, 1.0, 240.0)), 1.0, "§8яф.14 a plan over 100: full, no more")
	check_near(TROPHY.fill_of(_slot(&"")), 0.0, "an empty one: nothing")
	return true


## The states read apart without the icon: a closed one a grey plate, an empty one
## a dark socket with a faint rim, a held one a whole white rim.
func test_the_states_read_apart() -> bool:
	var locked := TROPHY.rim_of(TROPHY.LOCKED)
	var empty := TROPHY.rim_of(TROPHY.EMPTY)
	var held := TROPHY.rim_of(TROPHY.HELD)
	check(locked.s < 0.15 and locked.a >= 1.0, "§8яф.3 a closed slot: dull grey, solid: %s" % locked)
	check(Palette.luminance(TROPHY.COLOR_LOCKED_PLATE) > Palette.luminance(TROPHY.COLOR_SOCKET) + 0.08, "its plate lighter than an open socket: a blank, not a hole")
	check_eq(Color(held, 1.0), ModuleDb.TROPHY_COLOR, "a held one: the trophies' cold white")
	check(held.a >= 1.0 and empty.a < held.a and empty.a >= 0.5, "the rim: held whole, empty fainter - and seen on the dial's dark: %.2f" % empty.a)
	check(TROPHY.ICON_DIM < 0.6, "a filling plan's icon dim")
	check(TROPHY.FILL_FULL > TROPHY.FILL, "a full plan brighter than a filling one")
	return true


func test_every_trophy_has_its_icon() -> bool:
	# Task 58 (§8яф.18): the bosses' fourth trophies («Рассинхрон», «Горячий цех») drawn as
	# the six before them: every trophy its icon.
	var ids: Array[StringName] = []
	for row: Dictionary in ModuleDb.TROPHY_ROWS:
		ids.append(row["id"])
	check_eq(ids.size(), 12, "control: the twelve trophies (four a boss, §8яф.18; the Kadrovik's, §8яф.22)")
	check(ids.has(&"desync") and ids.has(&"hot_shop"), "control: the fourth ones among them")
	check(ids.has(&"flourish") and ids.has(&"personal_file"), "control: the Kadrovik's among them (task 101)")
	for id in ids:
		for suffix: String in ["", TROPHY.SMALL_SUFFIX, TROPHY.SLOT_SUFFIX]:
			check(TROPHY.texture_of(id, suffix) != null, "task 55: %s's icon «%s»" % [id, suffix])
		check(FileAccess.file_exists(TROPHY.DIR + String(id) + ".svg"), "%s's vector" % id)
		check(not ChamberIcon.has_icon(id), "%s is no chamber's: none among the chambers' icons" % id)
		var texture := TROPHY.texture_of(id, "")
		var image := texture.get_image() if texture != null else null
		if image == null:
			continue
		image = image.duplicate() as Image
		if image.is_compressed():
			image.decompress()
		var lit := 0
		var coloured := 0
		for y in range(0, image.get_height(), 2):
			for x in range(0, image.get_width(), 2):
				var pixel := image.get_pixel(x, y)
				if pixel.a < 0.5:
					continue
				lit += 1
				if minf(pixel.r, minf(pixel.g, pixel.b)) < 0.85:
					coloured += 1
		var total := (image.get_width() / 2) * (image.get_height() / 2)
		check_eq(coloured, 0, "%s white, no colour of its own" % id)
		check(lit > total * 0.02 and lit < total * 0.4, "%s lines, not a blob: %.1f %%" % [id, 100.0 * lit / total])
	check(TROPHY.texture_of(&"wave") == null and TROPHY.texture_of(&"") == null, "no trophy: no icon")
	return true


func test_four_squares_in_a_row() -> bool:
	var rects := TROPHY.row(Vector2(100.0, 20.0), 15.0, 2.0)
	check_eq(rects.size(), Drum.TROPHY_SLOTS, "the author: four slots")
	for index in rects.size():
		check_eq(rects[index].size, Vector2(15.0, 15.0), "slot %d a square of its side" % (index + 1))
		check_near(rects[index].position.y, 20.0, "on one line")
		if index > 0:
			check_near(rects[index].position.x - rects[index - 1].end.x, 2.0, "the gap between %d and %d" % [index, index + 1])
	check_near((rects[0].position.x + rects[3].end.x) * 0.5, 100.0, "the row centred")
	return true


static func _hue(color: Color) -> float:
	return color.h * 360.0


## Art bible §2: red the enemies', teal the hero's, violet the glitch's, gold the
## three's - a slot wears none.
func test_the_slots_wear_no_signal_colour() -> bool:
	var colours: Dictionary[String, Color] = {
		"the trophies' white": TROPHY.COLOR, "a closed rim": TROPHY.COLOR_LOCKED, "a closed plate": TROPHY.COLOR_LOCKED_PLATE,
		"the socket": TROPHY.COLOR_SOCKET, "the flash": TROPHY.COLOR_FLASH,
	}
	for state: StringName in TROPHY.STATES:
		colours["the rim of %s" % state] = TROPHY.rim_of(state)
	for what: String in colours:
		var color := colours[what]
		var signal_like := color.s > 0.3 and (_hue(color) < 15.0 or _hue(color) > 345.0 or (_hue(color) > 160.0 and _hue(color) < 200.0) or (_hue(color) > 250.0 and _hue(color) < 310.0))
		check(not signal_like, "%s: no red, teal or violet: %s" % [what, color])
		var gold := (color.r > 0.6 and color.g > 0.45 and color.b < 0.3) or (color.h > 0.08 and color.h < 0.16 and color.s > 0.45 and color.v > 0.5)
		check(not gold, "%s: no gold, the three's: %s" % [what, color])
		check(color.s < 0.3, "%s: white or grey: saturation %.2f" % [what, color.s])
	return true
