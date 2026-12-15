## Task 30, slice B (the author's tasks/30_perks.md, «Плакаты»; the lead): every
## upgrade of the run its poster (tools/art/upgrade_posters.py: 2:3, the author's
## picks, a plain cream band at the bottom) and its slogan (the scriptwriter's
## bold picks, UPGRADE_<ID>_SLOGAN, till the author's); the choice card the
## poster with its name and slogan in its band, its line of effect under it;
## all of it fits at 1600 x 900.
extends TestCase

## Task 53: 29 (was 24) - the author's own «Одной ногой здесь, другой там» («Синапс»), one
## line of the band at the slogan's least size (the width is checked below).
const SLOGAN_MOST := 29
## Where the HUD's hints' line starts, a share of the height (1600 x 900).
const HINTS_FROM := 0.915


func test_every_upgrade_has_its_poster_and_slogan() -> bool:
	for id in Upgrades.ALL:
		var poster := CardChoiceScreen.poster_of(id)
		check(poster != null, "task 30: %s's poster" % id)
		if poster != null:
			check(absf(float(poster.get_width()) / poster.get_height() - 2.0 / 3.0) < 0.01, "%s 2:3: %dx%d" % [id, poster.get_width(), poster.get_height()])
			check(poster.get_width() <= 512, "%s no larger than 512 wide (the build's size)" % id)
		var slogan := CardChoiceScreen.slogan_of(id)
		check(not slogan.is_empty(), "task 30: %s's slogan (strings.csv)" % id)
		check(slogan.length() <= SLOGAN_MOST, "%s's slogan a line of %d at most: «%s»" % [id, SLOGAN_MOST, slogan])
	return true


## The band at the bottom plain cream (no red): the name and the slogan read on it.
func test_the_posters_band_is_plain_cream() -> bool:
	for id in Upgrades.ALL:
		var poster := CardChoiceScreen.poster_of(id)
		if poster == null:
			continue
		var image := poster.get_image()
		if image == null:
			continue
		image = image.duplicate() as Image
		if image.is_compressed():
			image.decompress()
		var from := int(image.get_height() * (1.0 - CardChoiceScreen.POSTER_BAND) + 3)
		var lums: Array[float] = []
		var hue_red := 0
		for y in range(from, image.get_height() - 2, 6):
			for x in range(6, image.get_width() - 6, 12):
				var pixel := image.get_pixel(x, y)
				lums.append(pixel.get_luminance())
				if pixel.s > 0.35 and (pixel.h < 0.05 or pixel.h > 0.95):
					hue_red += 1
		var mean := 0.0
		for l in lums:
			mean += l
		mean /= maxf(lums.size(), 1.0)
		var spread := 0.0
		for l in lums:
			spread = maxf(spread, absf(l - mean))
		check(mean > 0.8, "task 30: %s's band light: %.2f" % [id, mean])
		check(spread < 0.08, "task 30: %s's band plain: %.3f" % [id, spread])
		check_eq(hue_red, 0, "%s's band no red" % id)
	return true


func _open(ids: Array[StringName]) -> CardChoiceScreen:
	var cards: Array[Dictionary] = []
	for id in ids:
		cards.append(Upgrades.card(id))
	var screen := CardChoiceScreen.new()
	add_node(screen)
	screen.open("УЛУЧШЕНИЕ", cards)
	return screen


func test_the_card_is_the_poster_with_its_name_and_slogan() -> bool:
	var screen := _open([&"karepin", &"hydraulics", &"n7"])
	await frames(2)
	for index in 3:
		var id: StringName = [&"karepin", &"hydraulics", &"n7"][index]
		var poster := screen.card_poster(index)
		check(poster != null, "task 30: %s's card is its poster" % id)
		if poster == null:
			continue
		var title := poster.find_child("Title", true, false) as Label
		var slogan := poster.find_child("Slogan", true, false) as Label
		check(title != null and title.text == "«%s»" % Upgrades.TITLES[id], "its name in its band: %s" % (title.text if title != null else "none"))
		check(slogan != null and slogan.text == CardChoiceScreen.slogan_of(id), "its slogan in its band")
		if title != null and slogan != null:
			var band := Rect2(poster.global_position + Vector2(0.0, poster.size.y * (1.0 - CardChoiceScreen.POSTER_BAND)), Vector2(poster.size.x, poster.size.y * CardChoiceScreen.POSTER_BAND))
			check(band.grow(1.0).encloses(title.get_global_rect()) and band.grow(1.0).encloses(slogan.get_global_rect()), "%s: the name and the slogan inside the band" % id)
		var line := screen.card_button(index).find_child("Line", true, false) as Label
		check(line != null and line.text.replace(CardChoiceScreen.NBSP, " ") == Upgrades.line(id), "its line of effect under the poster")
		if line != null:
			check(line.global_position.y >= poster.get_global_rect().end.y, "%s: the line under the poster" % id)
	check(screen.get_text().contains("«Карепин»"), "the names in the screen's text")
	return true


## Rules of the UI's fit (1600 x 900): every upgrade, three by three as the
## game offers them - each card on the screen whole, its band's lines in the
## band's width, its line of effect inside its card («Нанорем»'s five lines),
## the keys' line over the HUD's hints.
func test_it_all_fits_at_1600_by_900() -> bool:
	var root := tree.root
	var before := root.size
	root.size = Vector2i(1600, 900)
	var view := Rect2(Vector2.ZERO, Vector2(1600.0, 900.0))
	var all: Array[StringName] = Upgrades.ALL.duplicate()
	for start in range(0, all.size(), 3):
		var ids: Array[StringName] = all.slice(start, mini(start + 3, all.size()))
		var screen := _open(ids)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await frames(3)
		for index in ids.size():
			var button := screen.card_button(index)
			check(view.encloses(button.get_global_rect()), "task 30: %s's card on the screen: %s" % [ids[index], button.get_global_rect()])
			var poster := screen.card_poster(index)
			if poster == null:
				continue
			for name: String in ["Title", "Slogan"]:
				var label := poster.find_child(name, true, false) as Label
				if label == null or not label.visible:
					continue
				var font := label.get_theme_font(&"font")
				var px := label.get_theme_font_size(&"font_size")
				var width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				check(width <= poster.size.x - CardChoiceScreen.POSTER_PAD * 2.0 + 0.5, "%s: its %s in the band's width: %.0f px at %d" % [ids[index], name, width, px])
				check(px >= CardChoiceScreen.POSTER_NAME_MIN - 2, "%s: its %s no smaller than %d" % [ids[index], name, CardChoiceScreen.POSTER_NAME_MIN - 2])
			var line := button.find_child("Line", true, false) as Label
			if line != null:
				check(button.get_global_rect().grow(0.5).encloses(line.get_global_rect()), "%s: its line of effect inside its card: %s in %s" % [ids[index], line.get_global_rect(), button.get_global_rect()])
		var keys := screen.find_child("Keys", true, false) as Control
		if keys != null:
			check(view.encloses(keys.get_global_rect()), "the keys' line on the screen")
			# The HUD's line of the controls' hints runs from HINTS_FROM of the
			# height down (GameHud): the keys' line ends over it, not on it.
			check(keys.get_global_rect().end.y <= HINTS_FROM * 900.0, "the keys' line over the HUD's hints: ends at %.0f" % keys.get_global_rect().end.y)
		screen.queue_free()
		await frames(1)
	root.size = before
	return true
