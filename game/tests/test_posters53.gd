## Task 53 (docs/tasks/53_posters.md; the author: «остальное пофиг - оставить так и
## вносить в игру»): the 43 cards that wore a frame for a picture - the four styles'
## with their rungs, the neutral three, the twelve crossings, the teacher's five -
## each its poster (tools/art/upgrade_posters.py: 2:3, a plain cream band at the
## bottom), on a choice card of every kind with its marks beside the poster (the
## rarity's stamps, the style's path, «перк учителя»); the band reads with no slogan
## (the scriptwriter's); four cards renamed (the author's words) - «Больше хрома»,
## «Разминка», «Техника безопасности», «Уклон» - the long one whole on its card, in
## the teacher's notebook, on the run's end, on «Прокачка» and in «Перемена»'s list,
## at 1600 x 900.
extends TestCase

## The task's table «Плакаты» (docs/tasks/53_posters.md): the card's id -> its name.
const TABLE: Dictionary[StringName, String] = {
	&"hammer": "Молот", &"payback": "Ответка", &"tumbler": "Неваляшка", &"heavy_hand": "Тяжёлая рука",
	&"torsion": "Торсион", &"keen_eye": "Глазомер", &"opening": "Выпад", &"dodge": "Уклон",
	&"second_wind": "Болевая точка", &"caliber": "Накал Корчатова", &"clip": "Конденсатор", &"long_range": "Дальнобой",
	&"bolt": "Барабанная дробь", &"recoil": "Отдача", &"cover": "Периметр", &"belt": "Пулемётная лента",
	&"overload": "Перепрошивка", &"sweep": "Амплитуда", &"comedown": "Аварийный режим", &"haze": "Под напряжением",
	&"numb": "Нейроблок", &"on_demand": "Замыкание", &"resonance": "Резонанс", &"scavenger": "Старьёвщик",
	&"request": "Заявка", &"refine": "Модернизация", &"dash_ram": "Наскок", &"armored": "Вездеход", &"spark": "Искра",
	&"execute": "Добивание", &"buckshot": "Картечь", &"breach": "Пробой", &"berserk": "Инерция",
	&"straitjacket": "Центрифуга", &"tremor": "Тремор", &"mania": "Вечный двигатель", &"overheat": "Шунт",
	&"double_count": "Больше хрома", &"otlichnik": "Отличник", &"konspekt": "Конспект",
	&"shpargalka": "Техника безопасности", &"dezhurny": "Разминка", &"peremena": "Перемена",
}
const SCREEN := Vector2i(1600, 900)
## The pause's director: its run and what it has taken.
const DirectorStub := preload("res://tests/stubs/director_stub.gd")
## Where the HUD's hints' line starts, a share of the height (test_upgrade_posters30).
const HINTS_FROM := 0.915
## The author's names (the task's «Три переименования»; «Уклон» his word after it:
## «Увертка - переименовать в уклон»).
const RENAMED: Dictionary[StringName, String] = {
	&"double_count": "Больше хрома",
	&"dezhurny": "Разминка",
	&"shpargalka": "Техника безопасности",
	&"dodge": "Уклон",
}
const LONG := &"shpargalka"
## A card of every kind of the set: a style's, a rung, a crossing, a teacher's perk,
## a neutral one («Старьёвщик»; task 67: «Модернизация» gone from the choice).
## Task 67: the table's cards gone from the game («Заявка», «Модернизация»).
const GONE: Array[StringName] = [&"request", &"refine"]
const KINDS: Dictionary[String, StringName] = {
	"a style's card": &"keen_eye",
	"a rung": &"second_wind",
	"a crossing": &"double_count",
	"a teacher's perk": &"shpargalka",
	"a neutral card": &"scavenger",
}

var _size_was := Vector2i.ZERO


func pin() -> void:
	super.pin()
	_size_was = tree.root.size
	tree.root.size = SCREEN


func cleanup() -> void:
	tree.paused = false
	if _size_was != Vector2i.ZERO:
		tree.root.size = _size_was
	super.cleanup()


## Every card a run's choice may show: the old upgrades, the styles' tables, the teacher's perks.
static func _catalog() -> Array[StringName]:
	var out: Array[StringName] = Upgrades.ALL.duplicate()
	out.append_array(StyleCards.all_ids())
	for id: StringName in TeacherTasks.PERKS:
		out.append(id)
	return out


func _open(ids: Array[StringName]) -> CardChoiceScreen:
	var cards: Array[Dictionary] = []
	for id in ids:
		cards.append(Upgrades.card(id))
	var screen := CardChoiceScreen.new()
	add_node(screen)
	screen.open("УЛУЧШЕНИЕ", cards)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return screen


## A label's widest word at its font, px.
static func _widest_word(label: Label) -> float:
	var font := label.get_theme_font(&"font")
	var px := label.get_theme_font_size(&"font_size")
	var widest := 0.0
	for word in label.text.split(" ", false):
		widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return widest


static func _line_width(label: Label) -> float:
	return label.get_theme_font(&"font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size(&"font_size")).x


## The table's 43 are the game's cards under the table's names - the four new
## names among them, their ids as they were.
func test_the_tables_43_cards_are_the_games_under_its_names() -> bool:
	var table := TABLE
	check_eq(table.size(), 43, "task 53: the table's cards")
	for id: StringName in table:
		# Task 67.2: «Перемена» no card - a rest's action (run/rest_swaps.gd).
		if id == &"peremena":
			check(not TeacherTasks.is_perk(id) and not StyleCards.has(id), "67.2 «Перемена» no card any more")
			continue
		if GONE.has(id):
			check(not StyleCards.has(id), "task 67: %s gone from the game" % id)
			continue
		check(StyleCards.has(id) or TeacherTasks.is_perk(id), "%s: a card of the game (a style's table or the teacher's)" % id)
		# The table's name; a card renamed after the table was written - the author's later word.
		var named: String = RENAMED.get(id, table[id])
		check_eq(Upgrades.title_of(id), named, "task 53: %s's name in the game as the table's" % id)
		check_eq(String(Upgrades.card(id)["title"]), named, "%s's name on its card" % id)
	for id: StringName in RENAMED:
		check_eq(Upgrades.title_of(id), RENAMED[id], "task 53 (the author's word): %s renamed" % id)
		check(not String(Upgrades.card(id)["line"]).is_empty(), "%s: its line of effect on its card" % id)
	check_eq(StyleCards.pair(&"double_count"), [&"shooter", &"psych"], "«Больше хрома» the crossing it was")
	check(TeacherTasks.is_perk(&"dezhurny") and TeacherTasks.is_perk(&"shpargalka"), "«Разминка» and «Техника безопасности» the teacher's perks they were")
	return true


## Each of the 43 - and with them every card a choice may show - has its poster: the
## file read, 2:3, the build's size, its band plain cream with no red (the name and
## the slogan read on it).
func test_every_card_has_its_poster() -> bool:
	var table := TABLE
	for id: StringName in table:
		var poster := CardChoiceScreen.poster_of(id)
		check(poster != null, "task 53: %s's poster (art/ui/posters/%s.jpg)" % [id, id])
		if poster == null:
			continue
		check(absf(float(poster.get_width()) / poster.get_height() - 2.0 / 3.0) < 0.01, "%s 2:3: %dx%d" % [id, poster.get_width(), poster.get_height()])
		check(poster.get_width() <= 512, "%s no larger than 512 wide (the build's size)" % id)
		var image := poster.get_image()
		check(image != null, "%s's picture read" % id)
		if image == null:
			continue
		image = image.duplicate() as Image
		if image.is_compressed():
			image.decompress()
		var from := int(image.get_height() * (1.0 - CardChoiceScreen.POSTER_BAND) + 3)
		var lums: Array[float] = []
		var red := 0
		for y in range(from, image.get_height() - 2, 6):
			for x in range(6, image.get_width() - 6, 12):
				var pixel := image.get_pixel(x, y)
				lums.append(pixel.get_luminance())
				if pixel.s > 0.35 and (pixel.h < 0.05 or pixel.h > 0.95):
					red += 1
		var mean := 0.0
		for l in lums:
			mean += l
		mean /= maxf(lums.size(), 1.0)
		var spread := 0.0
		for l in lums:
			spread = maxf(spread, absf(l - mean))
		check(mean > 0.8, "%s's band light: %.2f" % [id, mean])
		check(spread < 0.08, "%s's band plain: %.3f" % [id, spread])
		check_eq(red, 0, "%s's band no red" % id)
		# Right over the band the picture, not more plain cream: the source's own band
		# was found whole (none of it left in the art's box).
		var low := 1.0
		var high := 0.0
		for x in range(6, image.get_width() - 6, 8):
			var l := image.get_pixel(x, from - 20).get_luminance()
			low = minf(low, l)
			high = maxf(high, l)
		check(high - low > 0.08, "%s: the picture right over its band (a row's light %.2f-%.2f)" % [id, low, high])
	var bare: Array[StringName] = []
	for id in _catalog():
		if CardChoiceScreen.poster_of(id) == null:
			bare.append(id)
	check(bare.is_empty(), "task 53: no card of a choice without its poster: %s" % [bare])
	return true


## A choice of three for each kind of card: the card is its poster (no frame) with
## its name in the band, its line of effect under it; the marks beside the poster,
## none on it - the rarity's stamps and the style's path of a style's card, «перк
## учителя» of a perk (no rarity: §8яу.26); all of it on the screen at 1600 x 900.
func test_a_card_of_every_kind_shows_its_poster_with_its_marks() -> bool:
	var view := Rect2(Vector2.ZERO, Vector2(SCREEN))
	for kind: String in KINDS:
		var id := KINDS[kind]
		var card := Upgrades.card(id)
		var styled := id == &"keen_eye"
		if styled:
			# As the director gives it (Styles.marked; task 67 a rise): its path and a level.
			card["style"] = "Проныра 1/3"
			card["level"] = 2
			card["level_from"] = 1
		var cards: Array[Dictionary] = [card, Upgrades.card(&"karepin"), Upgrades.card(&"dezhurny")]
		var screen := CardChoiceScreen.new()
		add_node(screen)
		screen.open("УЛУЧШЕНИЕ", cards)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await frames(3)
		var button := screen.card_button(0)
		var poster := screen.card_poster(0)
		check(poster != null and screen.card_frame(0) == null, "task 53: %s («%s») is its poster, no frame" % [kind, card["title"]])
		if poster == null:
			screen.queue_free()
			continue
		check(poster.texture == CardChoiceScreen.poster_of(id), "%s: the poster its own" % kind)
		check(view.encloses(button.get_global_rect()), "%s: its card on the screen: %s" % [kind, button.get_global_rect()])
		var title := poster.find_child("Title", true, false) as Label
		check(title != null and title.text == "«%s»" % card["title"], "%s: its name in the band" % kind)
		var band := Rect2(poster.global_position + Vector2(0.0, poster.size.y * (1.0 - CardChoiceScreen.POSTER_BAND)), Vector2(poster.size.x, poster.size.y * CardChoiceScreen.POSTER_BAND))
		for label_name: String in ["Title", "Slogan"]:
			var label := poster.find_child(label_name, true, false) as Label
			if label != null and label.visible:
				check(band.grow(1.0).encloses(label.get_global_rect()), "%s: its %s inside the band: %s in %s" % [kind, label_name, label.get_global_rect(), band])
				check(_line_width(label) <= poster.size.x - CardChoiceScreen.POSTER_PAD * 2.0 + 0.5, "%s: its %s in the band's width" % [kind, label_name])
		var under := poster.get_global_rect().end.y - 0.5
		var line := button.find_child("Line", true, false) as Label
		check(line != null and line.text == CardChoiceScreen.typeset(String(card["line"])), "%s: its line of effect" % kind)
		check(line != null and line.global_position.y >= under and button.get_global_rect().grow(0.5).encloses(line.get_global_rect()), "%s: the line under the poster, inside the card" % kind)
		var rarity := button.find_child("Level", true, false) as Control
		var style := button.find_child("Style", true, false) as Label
		var note := button.find_child("Note", true, false) as Label
		if styled:
			check(rarity != null and rarity.is_visible_in_tree() and rarity.global_position.y >= under, "task 67 a style's card: its level under the poster")
			check(rarity != null and button.get_global_rect().encloses(rarity.get_global_rect()), "its level inside the card")
			check(style != null and style.is_visible_in_tree() and style.text == "Проныра 1/3" and style.global_position.y >= under, "§8яс.2 its style's path under the poster")
		if TeacherTasks.is_perk(id):
			check(note != null and note.is_visible_in_tree() and note.text == Strings.of(CardChoiceScreen.NOTE_TEACHER), "§8л.12 a perk: «перк учителя»: %s" % (note.text if note != null else "none"))
			check(note != null and note.global_position.y >= under and button.get_global_rect().grow(0.5).encloses(note.get_global_rect()), "«перк учителя» under the poster, inside the card")
			check(rarity == null, "task 67 a perk has no level")
		var keys := screen.find_child("Keys", true, false) as Control
		check(keys != null and keys.get_global_rect().end.y <= HINTS_FROM * SCREEN.y, "%s: the keys' line over the HUD's hints" % kind)
		screen.queue_free()
		await frames(1)
	return true


## The 43, three by three as a choice shows them: each card whole on the screen,
## its name (and its slogan once it has one) one line in the band's width, no
## smaller than the least; its line of effect inside its card.
func test_the_43_fit_three_by_three_at_1600_by_900() -> bool:
	var view := Rect2(Vector2.ZERO, Vector2(SCREEN))
	var all: Array[StringName] = []
	for id: StringName in TABLE:
		all.append(id)
	for start in range(0, all.size(), 3):
		var ids: Array[StringName] = all.slice(start, mini(start + 3, all.size()))
		var screen := _open(ids)
		await frames(3)
		for index in ids.size():
			var button := screen.card_button(index)
			check(view.encloses(button.get_global_rect()), "task 53: %s's card on the screen: %s" % [ids[index], button.get_global_rect()])
			var poster := screen.card_poster(index)
			if poster == null:
				continue
			for label_name: String in ["Title", "Slogan"]:
				var label := poster.find_child(label_name, true, false) as Label
				if label == null or not label.visible:
					continue
				var px := label.get_theme_font_size(&"font_size")
				check(_line_width(label) <= poster.size.x - CardChoiceScreen.POSTER_PAD * 2.0 + 0.5, "%s: its %s in the band's width: %.0f px at %d" % [ids[index], label_name, _line_width(label), px])
				check(px >= (CardChoiceScreen.POSTER_NAME_MIN if label_name == "Title" else CardChoiceScreen.POSTER_NAME_MIN - 2), "%s: its %s no smaller than the least: %d" % [ids[index], label_name, px])
			var line := button.find_child("Line", true, false) as Label
			check(line != null and button.get_global_rect().grow(0.5).encloses(line.get_global_rect()), "%s: its line of effect inside its card" % ids[index])
		var keys := screen.find_child("Keys", true, false) as Control
		check(keys != null and keys.get_global_rect().end.y <= HINTS_FROM * SCREEN.y, "the keys' line over the HUD's hints")
		screen.queue_free()
		await frames(1)
	return true


## Till the scriptwriter's slogan a band holds the name alone: no empty line of a
## slogan, the name in the middle of the band - and with one, both inside it.
func test_a_band_reads_with_no_slogan() -> bool:
	var texture := CardChoiceScreen.poster_of(LONG)
	check(texture != null, "control: the poster")
	if texture == null:
		return true
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_node(holder)
	var row := HBoxContainer.new()
	holder.add_child(row)
	var bare := CardChoiceScreen._poster(texture, "«%s»" % RENAMED[LONG], "")
	var said := CardChoiceScreen._poster(texture, "«%s»" % RENAMED[LONG], "Сначала каска, потом подвиг")
	row.add_child(bare)
	row.add_child(said)
	await frames(3)
	for poster: TextureRect in [bare, said]:
		var band := Rect2(poster.global_position + Vector2(0.0, poster.size.y * (1.0 - CardChoiceScreen.POSTER_BAND)), Vector2(poster.size.x, poster.size.y * CardChoiceScreen.POSTER_BAND))
		var title := poster.find_child("Title", true, false) as Label
		var slogan := poster.find_child("Slogan", true, false) as Label
		check_eq(poster.size, CardChoiceScreen.POSTER_SIZE, "the poster its size with %s" % ("a slogan" if poster == said else "no slogan"))
		check(band.grow(1.0).encloses(title.get_global_rect()), "the name inside the band: %s in %s" % [title.get_global_rect(), band])
		if poster == bare:
			check(not slogan.is_visible_in_tree(), "no slogan: no line of it")
			check(absf(title.get_global_rect().get_center().y - band.get_center().y) <= 1.5, "the name alone in the middle of the band: %.1f of %.1f" % [title.get_global_rect().get_center().y, band.get_center().y])
		else:
			check(slogan.is_visible_in_tree() and band.grow(1.0).encloses(slogan.get_global_rect()), "the slogan inside the band")
			check(slogan.get_global_rect().position.y >= title.get_global_rect().end.y - 1.0, "the slogan under the name")
	return true


## «Техника безопасности», the longest of the three: one line of the poster's band at
## the name's least size or larger; on the run's end and on «Прокачка» each word
## whole in the name's box, two lines at most.
func test_the_long_name_on_its_card_the_end_and_the_build() -> bool:
	var screen := _open([LONG, &"dezhurny", &"double_count"])
	await frames(3)
	var poster := screen.card_poster(0)
	var title := poster.find_child("Title", true, false) as Label if poster != null else null
	check(title != null and title.text == "«Техника безопасности»", "the name on its card")
	if title != null:
		var px := title.get_theme_font_size(&"font_size")
		check(px >= CardChoiceScreen.POSTER_NAME_MIN and _line_width(title) <= poster.size.x - CardChoiceScreen.POSTER_PAD * 2.0 + 0.5, "task 53: «Техника безопасности» one line of the band: %.0f px wide at %d" % [_line_width(title), px])
	screen.queue_free()
	# The run's end (SummaryPlate: RunCards).
	var plate := SummaryPlate.new()
	add_node(plate)
	plate.show_summary({"victory": false, "level": 1, "tier": 1, "tier_name": "Подвал", "room": 3, "rooms": 7, "rooms_done": 3, "scrap": 10,
		"psychosis": 20.0, "time_sec": 100.0, "kills": 5, "seed": 1, "killer": "Громила", "cards": {LONG: 1, &"dezhurny": 1, &"double_count": 1}, "stats": {}})
	await frames(3)
	check_eq(plate.cards.views().size(), 3, "control: the three on the plate")
	for card_view in plate.cards.views():
		var name_label := card_view.find_child("Name", true, false) as Label
		check(card_view.find_child("Art", true, false) != null, "the run's end: %s its poster's top" % card_view.name)
		check(_widest_word(name_label) <= name_label.size.x, "the run's end: «%s» each word whole: %.0f in %.0f at %d" % [name_label.text, _widest_word(name_label), name_label.size.x, name_label.get_theme_font_size(&"font_size")])
		check(name_label.get_line_count() <= 2, "the run's end: «%s» two lines at most: %d" % [name_label.text, name_label.get_line_count()])
	plate.queue_free()
	# «Прокачка» (the pause's build screen).
	var director := DirectorStub.new()
	director.add_to_group(&"run_director")
	for id: StringName in [LONG, &"dezhurny", &"double_count"]:
		director.run.upgrades[id] = 1
		director.run.cards_taken.append(id)
	add_node(director)
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.set_paused(true)
	pause.open_build()
	await frames(3)
	var build := pause.build_screen()
	for id: StringName in [LONG, &"dezhurny", &"double_count"]:
		var button := build.card_button(id)
		check(button != null and build.card_poster(id) == CardChoiceScreen.poster_of(id), "«Прокачка»: %s its poster" % id)
		if button == null:
			continue
		var name_label := button.find_child("Name", true, false) as Label
		check(_widest_word(name_label) <= name_label.size.x, "«Прокачка»: «%s» each word whole: %.0f in %.0f" % [name_label.text, _widest_word(name_label), name_label.size.x])
		check(name_label.get_line_count() <= 2, "«Прокачка»: «%s» two lines at most" % name_label.text)
		check(button.get_global_rect().grow(1.0).encloses(name_label.get_global_rect()), "«Прокачка»: «%s» inside its card" % name_label.text)
	pause.set_paused(false)
	return true


## The teacher's notebook: the drill's row with «перк «Техника безопасности»» one
## line; done, «выполнено · перк «Техника безопасности»» is wider than the note's
## column (391 px of 310) and takes two lines, no word broken, the row on the screen
## (reported to the lead: the name is the author's, the column the notebook's).
## «Перемена»'s list: the name in its column.
func test_the_long_name_in_the_notebook_and_the_swap_list() -> bool:
	var screen := add_node(PerkShopScreen.new()) as PerkShopScreen
	await frames(1)
	var tasks: Array[Dictionary] = []
	for state: StringName in [PerkShopScreen.TASK_ACTIVE, PerkShopScreen.TASK_DONE]:
		tasks.append({"id": StringName("long_%s" % state), "kind": "упражнение", "text": "Отбрось трёх врагов в опасность за одну комнату", "perk": RENAMED[LONG], "state": state})
		tasks.append({"id": StringName("short_%s" % state), "kind": "урок", "text": "Пробей броню громилы выстрелом барабана", "perk": "Отличник", "state": state})
	screen.open({"who": PerkShopScreen.TEACHER, "title": "Учитель", "scrap": 0, "rows": [], "tasks": tasks, "pages": []})
	await frames(3)
	var view := Rect2(Vector2.ZERO, Vector2(SCREEN))
	for state: StringName in [PerkShopScreen.TASK_ACTIVE, PerkShopScreen.TASK_DONE]:
		var long_row := screen.find_child("Task_long_%s" % state, true, false) as Control
		var short_row := screen.find_child("Task_short_%s" % state, true, false) as Control
		check(long_row != null and short_row != null, "control: the notebook's rows (%s)" % state)
		if long_row == null or short_row == null:
			continue
		var note := long_row.find_child("Note", true, false) as Label
		check(note.text.contains("перк «Техника безопасности»"), "the notebook (%s): «%s»" % [state, note.text])
		check(note.get_line_count() <= (1 if state == PerkShopScreen.TASK_ACTIVE else 2), "task 53: the notebook (%s): «%s» in %d line(s) (%.0f px of %.0f)" % [state, note.text, note.get_line_count(), _line_width(note), note.size.x])
		check(_widest_word(note) <= note.size.x, "the notebook (%s): no word of the note broken: %.0f in %.0f" % [state, _widest_word(note), note.size.x])
		if state == PerkShopScreen.TASK_ACTIVE:
			check(is_equal_approx(long_row.size.y, short_row.size.y), "the active row no taller than a short perk's: %.0f, %.0f" % [long_row.size.y, short_row.size.y])
		check(view.encloses(long_row.get_global_rect()), "the row on the screen: %s" % long_row.get_global_rect())
	screen.close()
	var swap := add_node(UpgradeSwapScreen.new()) as UpgradeSwapScreen
	await frames(1)
	var cards: Array[Dictionary] = []
	for id: StringName in [LONG, &"dezhurny", &"karepin"]:
		var card := Upgrades.card(id)
		card["count"] = 1
		cards.append(card)
	swap.open(cards)
	await frames(3)
	var long_title := swap.row(LONG).get_child(0).get_child(0) as Label
	var short_title := swap.row(&"karepin").get_child(0).get_child(0) as Label
	check_eq(long_title.text, "«Техника безопасности»", "«Перемена»'s list: the name")
	check(is_equal_approx(long_title.size.x, short_title.size.x), "task 53: the long name in the names' column (the lines after it in one column): %.0f, %.0f" % [long_title.size.x, short_title.size.x])
	check(view.encloses(swap.row(LONG).get_global_rect()), "its row on the screen")
	swap.close()
	return true
