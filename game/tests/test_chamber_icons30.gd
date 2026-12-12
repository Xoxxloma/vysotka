## Task 30 (the author's tasks/30_perks.md, «Карточки»; the lead's slice A): the
## drum's chamber icons - every active and passive augment and the cursed, the
## empty and the sealed chamber an icon (tools/art/chamber_icons.py: its SVG,
## its PNG and the small one), white lines the engine colours by type: active
## teal, passive dim white, cursed violet; no red, no violet but the cursed
## one's and the lock's. On the dial's and the rewards' drums instead of the
## letters (a trophy, a module of the old drum keep theirs), on an augment's card.
extends TestCase

const STEP_3 := 3.0
const KNOBS: Dictionary[StringName, float] = {
	&"run/rewards": 1.0,
	&"drum/cooldown": 6.0,
	&"drum/spin_cooldown": 1.5,
	&"drum/enabled": 1.0,
	&"drum/empty_mode": 0.0,
	&"drum/cursed_always": 1.0,
	&"drum/cursed_unseal": 3.0,
	&"drum/passive_skip_cost": 0.5,
	&"drum/misfire_per_strong": 0.0,
	&"psychosis/start_accumulated": 0.0,
	&"psychosis/gain_scale": 1.0,
}
## The old drum's modules and the trophies: no art, their letters.
const LETTERS_ONLY: Array[StringName] = [&"ram", &"uppercut", &"stim", &"rage", &"rewind", &"thermo_loop", &"coupling"]
## Task 50 (§8яу.32): the new chambers' icons are game-developer-3's to draw - their
## letters till then (ChamberIcon's fallback).
const AWAITING_ART: Array[StringName] = [&"rail", &"harpoon"]


func pinned() -> Dictionary:
	return OLD_PSYCHOSIS


static func _ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.append_array(ModuleDb.AUGMENT_ACTIVES)
	out.append_array(ModuleDb.passive_ids())
	out.append_array([ChamberIcon.CURSED_ID, ChamberIcon.EMPTY_ID, ChamberIcon.SEALED_ID])
	return out


## Rules §8яс.11 (task 44.5): step 2's chambers («Дублёр», «Рикошет») no icon till the
## author's art - the dial writes their letters (as the new cards' posters).
func test_step_two_chambers_draw_letters() -> bool:
	for row: Dictionary in ModuleDb.PASSIVE_ROWS:
		if int(row.get("step", 1)) >= 2:
			check(not ModuleDb.passive_ids().has(row["id"]), "control: not at step 1: %s" % row["id"])
			check_eq(ChamberIcon.icon_of(ChamberIcon.PASSIVE, row["id"]), &"", "§8яс.11 %s: the letters till the author's art" % row["id"])
	return true


func test_every_chamber_of_the_drum_has_its_icon() -> bool:
	var ids := _ids()
	check_eq(ids.size(), 11 + 9 + 3, "control: eleven actives (§8яу.32: «Гиперболоид», «Гарпун»), nine passives (§8яо: «Манекен», «Четвёртое измерение», «Колючка»), three specials")
	for id in ids:
		if AWAITING_ART.has(id):
			check(not ChamberIcon.has_icon(id) or ChamberIcon.texture_of(id, false) != null, "%s: its letters till its art" % id)
			continue
		check(ChamberIcon.texture_of(id, false) != null, "task 30: %s's icon" % id)
		check(ChamberIcon.texture_of(id, true) != null, "task 30: %s's small icon (the same vector)" % id)
		check(FileAccess.file_exists(ChamberIcon.DIR + String(id) + ".svg"), "task 30: %s's vector (SVG)" % id)
	for id in LETTERS_ONLY:
		check(not ChamberIcon.has_icon(id), "%s: no art yet, its letters" % id)
	return true


## White lines on transparent, one size: the colour is the engine's.
func test_the_icons_are_white_lines_of_one_size() -> bool:
	for id in _ids():
		var texture := ChamberIcon.texture_of(id, false)
		if texture == null:
			continue
		var image := texture.get_image()
		if image == null:
			continue
		image = image.duplicate() as Image
		if image.is_compressed():
			image.decompress()
		var lit := 0
		var coloured := 0
		var box := Rect2i()
		var first := true
		for y in range(0, image.get_height(), 2):
			for x in range(0, image.get_width(), 2):
				var pixel := image.get_pixel(x, y)
				if pixel.a < 0.5:
					continue
				lit += 1
				if minf(pixel.r, minf(pixel.g, pixel.b)) < 0.85:
					coloured += 1
				var cell := Rect2i(x, y, 1, 1)
				box = cell if first else box.merge(cell)
				first = false
		var total := (image.get_width() / 2) * (image.get_height() / 2)
		check_eq(coloured, 0, "task 30: %s white, no colour of its own" % id)
		check(lit > total * 0.02 and lit < total * 0.4, "task 30: %s lines, not a blob: %.1f %%" % [id, 100.0 * lit / total])
		var longer := float(maxi(box.size.x, box.size.y)) / image.get_width()
		check(longer > 0.74 and longer < 0.9, "task 30: %s fitted to one box: %.2f" % [id, longer])
	return true


func test_the_colours_by_type() -> bool:
	var active := ChamberIcon.color_of(ChamberIcon.ACTIVE)
	check_eq(active, Palette.HERO, "task 30: active - the hero's teal")
	check(absf(ChamberIcon.color_of(ChamberIcon.ACTIVE, true).h - Palette.HERO.h) < 0.06, "on a teal disc a pale teal")
	var passive := ChamberIcon.color_of(ChamberIcon.PASSIVE)
	check(passive.s < 0.1 and passive.v > 0.8 and passive.a < 0.9, "task 30: passive - dim white: %s" % passive)
	var cursed := ChamberIcon.color_of(ChamberIcon.CURSED)
	check(cursed.h > 0.7 and cursed.h < 0.85 and cursed.s > 0.3, "task 30: cursed - violet: %s" % cursed)
	for kind: StringName in [ChamberIcon.ACTIVE, ChamberIcon.PASSIVE, ChamberIcon.EMPTY]:
		for on_teal: bool in [false, true]:
			var color := ChamberIcon.color_of(kind, on_teal)
			var red := (color.h < 0.06 or color.h > 0.94) and color.s > 0.35
			var violet := color.h > 0.7 and color.h < 0.9 and color.s > 0.25
			check(not red and not violet, "task 30: %s no red, no violet: %s" % [kind, color])
		check(ChamberIcon.glow_of(kind) != Palette.GLITCH and ChamberIcon.glow_of(kind) != Palette.DANGER, "%s's glow no violet, no red" % kind)
	check_eq(ChamberIcon.glow_of(ChamberIcon.PASSIVE).a, 0.0, "a passive one no glow")
	for t: float in [0.0, 0.13, 0.4, 1.7]:
		var flicker := ChamberIcon.flicker(t)
		check(flicker >= ChamberIcon.FLICKER_LOW - 0.001 and flicker <= 1.0, "the cursed one's flicker subtle: %.2f" % flicker)
		check(absf(rad_to_deg(ChamberIcon.rock(t))) <= ChamberIcon.ROCK_DEG + 0.001, "its rock a few degrees")
	return true


func _drum() -> DrumController:
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	Tuning.set_value(&"drum/preset", STEP_3)
	var controller := DrumController.new()
	add_node(controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	controller.setup(rng)
	controller.combat_active = true
	return controller


func _after() -> void:
	Tuning.set_value(&"run/rewards", 1.0)
	Tuning.set_value(&"drum/preset", 1.0)


## The HUD's dial (§8як.8) and the rewards' drum: icons instead of the letters.
func test_the_drum_wears_its_icons() -> bool:
	var controller := _drum()
	for dial: bool in [true, false]:
		var widget := DrumWidget.new()
		widget.dial_look = dial
		add_node(widget)
		widget.size = Vector2(164.0, 164.0)
		widget.bind(controller)
		await frames(1)
		var look := "the dial" if dial else "the rewards' drum"
		check(widget.is_framed() or dial, "control: %s" % look)
		check_eq(widget.chamber_icon(0), &"wave", "task 30 %s: «Импульс»'s icon" % look)
		var letters := widget.chamber_node(0).get_node(^"Letters") as Label
		check(letters.text.is_empty(), "%s: no letters under its icon" % look)
		check(not widget.chamber_text(0).is_empty(), "control: its letters still known")
		check_eq(widget.chamber_icon(1), ChamberIcon.EMPTY_ID, "%s: an empty one's dashed circle" % look)
		check_eq(widget.chamber_count(), 6, "§8яу.1 %s: six chambers, no cursed one" % look)
		widget.queue_free()
		await frames(1)
	var widget := DrumWidget.new()
	widget.dial_look = true
	add_node(widget)
	widget.size = Vector2(164.0, 164.0)
	widget.bind(controller)
	controller.install(1, &"kinetic")
	controller.install(2, &"chain")
	controller.install(3, &"thermo_loop")
	widget.refresh()
	await frames(1)
	check_eq(widget.chamber_icon(1), &"kinetic", "task 30: a passive one's icon")
	check_eq(widget.dial_kind(1), ChamberIcon.PASSIVE, "control: passive")
	check_eq(widget.chamber_icon(3), &"", "a trophy keeps its letters")
	var trophy_letters := widget.chamber_node(3).get_node(^"Letters") as Label
	check(not trophy_letters.text.is_empty(), "the trophy's letters shown")
	widget.advance(0.5)
	await frames(1)
	_after()
	return true


## Every augment's card wears its icon: the actives' teal, the passives' dim.
func test_the_augment_cards_wear_them() -> bool:
	var cards: Array[Dictionary] = []
	for id in ModuleDb.AUGMENT_ACTIVES:
		if not AWAITING_ART.has(id):
			cards.append({"id": id, "kind": CardFrame.ACTIVE, "title": ModuleDb.get_def(id).title, "line": "—"})
	for id in ModuleDb.passive_ids():
		cards.append({"id": id, "kind": CardFrame.PASSIVE, "title": ModuleDb.get_def(id).title, "line": "—"})
	var screen := CardChoiceScreen.new()
	add_node(screen)
	for start in range(0, cards.size(), 3):
		var some := cards.slice(start, mini(start + 3, cards.size()))
		screen.open("АУГМЕНТАЦИЯ", some)
		await frames(1)
		for index in some.size():
			var icon := screen.card_icon(index)
			check(icon != null and icon.id == StringName(some[index]["id"]), "task 30: %s's card wears its icon" % some[index]["id"])
			if icon != null:
				var want := ChamberIcon.ACTIVE if some[index]["kind"] == CardFrame.ACTIVE else ChamberIcon.PASSIVE
				check_eq(icon.kind, want, "task 30: %s's by its type" % some[index]["id"])
	return true
