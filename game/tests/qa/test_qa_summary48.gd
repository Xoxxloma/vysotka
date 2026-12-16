## Acceptance, rules 8яж.7 (task 48.5, the author: «карточка, которая после игры отображается, её бы
## тоже в общем дизайне отрисовать»; on the frames: «плашка хорошая, оставляем»; game-developer-3's
## 3c885115, the rules a33867af): the run's end in the pause's design.
## - The plate over the shelter (run/end_screen 0) and EndScreen (1): the pause's dark plate with its
##   ochre rim; words cream, headings the interface's ochre (Palette.UI_HEAD); no white, no signal
##   colour (a death not orange, a victory not green).
## - The plate: its heading the place («Ярус 2 · Цеха»), its numbers tiles beside it (the number, its
##   word under it: «11 комнат · +140 лом · 72 психоз»); the results on the left (п. 6), «Улучшения» on
##   the right - the run's cards as «Прокачка» shows them: a poster's top, a frame with the first letter
##   for a card with none, its level's marks (§8яь.1, task 67: ●●○ on one taken again, ●○○ once;
##   the «×N» gone), its name under it (a long word smaller, never
##   broken); 14 cards at most, 7 a row, the rest «и ещё N» beside «Улучшения»; no cards, no
##   «Улучшения». Still over «Дом помнит» (8ц.8): the longest case of two tiers with 16 cards ends at
##   570 px of 900.
## - EndScreen: the title ochre; the full results on the left, «Где · Убил · Время боя · Убито врагов ·
##   Лом · Сид забега» on the right with the cards (12 at most, 6 a row); the keys ochre chips.
## - The cards: RunDirector.summary()["cards"] - {id: times}, in the order taken; not in the run's log.
## From 8яж.4 (kept): «{interact} — дальше» at the plate's bottom.
## The code by name (game-developer-3's 3c885115): SummaryPlate panel, label, tiles, stats, cards,
## close_hint, show_summary; RunCards views() ("Art", "Frame", "Pips", "Name"), ids(); EndScreen
## get_panel(), cards_view(); RunDirector run_ended.
extends "res://tests/qa/qa_base.gd"

const PAUSE47 := preload("res://tests/qa/test_qa_pause47.gd")
const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const SHELTER := {&"story/intro": 1.0, &"run/end_screen": 0.0, &"run/basement": 1.0, &"run/structure": 1.0, &"wave/spawn_telegraph": 0.0}
const END_SCREEN := {&"story/intro": 0.0, &"run/end_screen": 1.0, &"run/basement": 0.0, &"run/structure": 1.0, &"wave/spawn_telegraph": 0.0}
## §8яж.7 by the numbers.
const PLATE_MOST := 14
const PLATE_ROW := 7
const SCREEN_MOST := 12
const SCREEN_ROW := 6
const LONGEST_BOTTOM := 570.0
## The frame the rule's pixels are in.
const FRAME := Vector2i(1600, 900)
const UPGRADES_WORD := "Улучшения"
const MORE_WORD := "и ещё"
const SCREEN_WORDS: Array[String] = ["Где", "Убил", "Время боя", "Убито врагов", "Лом", "Сид забега"]
## How near a word's ink must be to one of the pause's three (per channel).
const INK_SLACK := 0.03

var _root_size := Vector2i.ZERO


func _fresh_meta() -> void:
	MetaStore.path = qa_meta_path("summary48")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.add_scrap(30)
	MetaStore.add_story_return()


func _done() -> void:
	if _root_size != Vector2i.ZERO:
		tree.root.size = _root_size
		_root_size = Vector2i.ZERO
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	StoryDirector.pending_summary = {}


func _frame_1600() -> void:
	_root_size = tree.root.size
	tree.root.size = FRAME


## The cards of the catalog: some with a poster and some without, in the catalog's order.
static func _cards(with_poster: bool, count: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in PAUSE47._cards():
		if PAUSE47._has_poster(id) == with_poster and out.size() < count:
			out.append(id)
	return out


## Sixteen cards of the catalog: up to eight with a poster, the rest without.
static func _sixteen() -> Array[StringName]:
	var out: Array[StringName] = _cards(true, 8)
	out.append_array(_cards(false, 16 - out.size()))
	# Task 53: every card of the catalog has its poster - the rest with posters too.
	for id: StringName in PAUSE47._cards():
		if out.size() < 16 and not out.has(id):
			out.append(id)
	return out


## The run takes `taken` (id -> times) in order, as a choice records it.
func _take(taken: Dictionary) -> void:
	for id: StringName in taken:
		director.run.upgrades[id] = int(director.run.upgrades.get(id, 0)) + int(taken[id])
		for i in int(taken[id]):
			director.run.cards_taken.append(id)


## The pause's three inks: cream, its dim, the interface's ochre.
static func _inks() -> Array[Color]:
	return [PauseOverlay.PAPER, PauseOverlay.PAPER_DIM, Palette.UI_HEAD]


static func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) <= INK_SLACK and absf(a.g - b.g) <= INK_SLACK and absf(a.b - b.b) <= INK_SLACK


## Every visible word of `root` not in one of the pause's three inks: ["«words» #colour"].
static func _off_inks(root: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for node in root.find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_visible_in_tree() or label.text.strip_edges().is_empty():
			continue
		var ink := PAUSE47._ink(label)
		var ok := false
		for each in _inks():
			ok = ok or _near(Color(ink, 1.0), each)
		if not ok:
			out.append("«%s» #%s" % [label.text.left(24), ink.to_html(false)])
	return out


## The pause's plate: `panel`'s box as the pause draws its own - a solid dark fill, an ochre rim.
func _check_plate(panel: Control, what: String) -> void:
	var box := panel.get_theme_stylebox(&"panel") as StyleBoxFlat
	var pause_box := PauseOverlay.panel_box()
	check(box != null, "§8яж.7 %s: a drawn plate" % what)
	if box == null:
		return
	check(box.bg_color.a >= 0.95 and box.bg_color.v <= 0.25, "§8яж.7 %s: a solid dark plate: #%s" % [what, box.bg_color.to_html()])
	check(box.bg_color.is_equal_approx(pause_box.bg_color), "§8яж.7 %s: the pause's fill: #%s, the pause #%s" % [what, box.bg_color.to_html(), pause_box.bg_color.to_html()])
	check(box.border_width_top > 0 and box.border_color.is_equal_approx(pause_box.border_color), "§8яж.7 %s: the pause's ochre rim: #%s, the pause #%s" % [what, box.border_color.to_html(), pause_box.border_color.to_html()])
	var hue := box.border_color.h * 360.0
	check(hue >= 20.0 and hue <= 55.0 and COLORS.signal_of(Color(box.border_color, 1.0)) == &"", "§8яж.7 %s: the rim ochre, no signal (%.0f°)" % [what, hue])


## Words: no white, no signal colour (the pause's acceptance), each in one of the pause's inks.
func _check_inks(root: Node, what: String) -> void:
	var wrong := PAUSE47._wrong_inks(root)
	check(wrong.is_empty(), "§8яж.7 %s: no white word and no signal colour: %s" % [what, wrong])
	var off := _off_inks(root)
	check(off.is_empty(), "§8яж.7 %s: words cream, headings the interface's ochre: %s" % [what, off])


func _visible_labels(root: Node, start: String) -> Array[Label]:
	var out: Array[Label] = []
	for node in root.find_children("*", "Label", true, false):
		var label := node as Label
		if label.is_visible_in_tree() and label.text.begins_with(start):
			out.append(label)
	return out


## The cards' rows by their tops: [cards in row 1, in row 2, ...].
static func _rows(views: Array[Node]) -> Array[int]:
	var tops: Array[float] = []
	var counts: Array[int] = []
	for view in views:
		var top := (view as Control).get_global_rect().position.y
		var row := -1
		for index in tops.size():
			if absf(tops[index] - top) < 4.0:
				row = index
		if row < 0:
			tops.append(top)
			counts.append(0)
			row = tops.size() - 1
		counts[row] += 1
	return counts


## No word of a card's name wider than its box (the name smaller, never broken).
func _check_names(views: Array[Node], what: String) -> void:
	for view in views:
		var name_label := (view as Node).find_child("Name", true, false) as Label
		if name_label == null:
			check(false, "§8яж.7 %s: a card with its name under it" % what)
			continue
		var font := name_label.get_theme_font(&"font")
		var px := name_label.get_theme_font_size(&"font_size")
		for word in name_label.text.split(" ", false):
			var width := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			check(width <= name_label.size.x + 0.5, "§8яж.7 %s: «%s» whole in its box (%.0f of %.0f px)" % [what, word, width, name_label.size.x])


## The longest end: two tiers, every row of the short results, 16 cards (long names, posters, frames).
static func _longest(cards: Array[StringName]) -> Dictionary:
	var taken := {}
	for index in cards.size():
		taken[cards[index]] = 2 if index == 0 else 1
	return {
		"victory": false, "level": 2, "tier": 2, "tier_name": "Цеха", "room": 5, "rooms": 7, "rooms_done": 11, "scrap": 140,
		"psychosis": 72.0, "time_sec": 1234.0, "kills": 87, "seed": 123456, "killer": "Громила", "cards": taken,
		"stats": {
			"last_blow": {"who": "brute", "name": "Громила", "how": "piston"},
			"recent": [{"who": "brute", "name": "Громила", "damage": 64.0, "hits": 3}, {"who": "press_blow", "name": "", "damage": 40.0, "hits": 1},
				{"who": "shock", "name": "Стахановец", "damage": 18.0, "hits": 2}],
			"recent_total": 122.0, "recent_sec": 10.0, "damage_total": 1268.0, "hits_total": 74,
			"who": [
				{"who": "brute", "name": "Громила", "damage": 420.0, "hits": 14, "attacks": [{"how": "circle", "damage": 200.0, "hits": 8}, {"how": "piston", "damage": 160.0, "hits": 4}, {"how": "charge", "damage": 60.0, "hits": 2}]},
				{"who": "boss", "name": "Трёхликая", "damage": 310.0, "hits": 12, "attacks": [{"how": "boil_puddle", "damage": 120.0, "hits": 5}, {"how": "keys", "damage": 100.0, "hits": 4}]},
				{"who": "shock", "name": "Стахановец", "damage": 220.0, "hits": 22, "attacks": [{"how": "lunge", "damage": 220.0, "hits": 22}]},
				{"who": "shooter", "name": "Стрелок", "damage": 60.0, "hits": 12, "attacks": [{"how": "rivet", "damage": 40.0, "hits": 10}]},
			],
			"shots": {"wave": 14, "heartburst": 6, "chain": 5, "arson": 3, "stun": 3}, "shots_total": 31,
			"misfires": {"empty": 4, "tax": 2, "jammed": 1}, "misfires_total": 7,
			"broken": {"hit": 3, "stun": 1}, "broken_total": 4, "psychosis_peak": 96.0, "psychosis_floor": 30.0,
		},
	}


## Out of the shelter by its door (E); true when in room 1.
func _out_of_the_shelter() -> bool:
	for door in arena.get_doors():
		if door.kind == Door.KIND_NEXT:
			place_player(door.get_entry_point() + door.global_basis.z * 0.8)
			await physics_frames(3)
			await tap(&"interact")
			var until := clock.now + 3.0
			while director.in_basement() and clock.now < until:
				await physics_frames(1)
			return not director.in_basement()
	return false


## The hero killed; the summary the run ended with (or {}).
func _die() -> Dictionary:
	var ended: Array[Dictionary] = []
	director.run_ended.connect(func(summary: Dictionary) -> void: ended.append(summary))
	knob(&"player/hurt_invuln", 0.0)
	player.health.apply_hit(HitInfo.make(player.health.hp + 1000.0, HitInfo.KIND_MELEE))
	var until := clock.now + 10.0
	while clock.now < until and ended.is_empty():
		await physics_frames(1)
	return ended[0] if not ended.is_empty() else {}


## The plate after a real death: the pause's design, the heading and tiles, results left and cards
## right in the order taken (the level's marks, a poster's top, a frame), «{interact} — дальше» at the bottom; the
## summary's cards in order; none in the run's log.
func test_the_plate_after_a_death_in_the_pause_s_design() -> bool:
	_fresh_meta()
	_frame_1600()
	await start_main(48501, SHELTER)
	no_hit_stop()
	await physics_frames(5)
	check(await _out_of_the_shelter(), "control: out of the shelter, room 1")
	var poster: Array[StringName] = _cards(true, 1)
	var bare: Array[StringName] = _cards(false, 1)
	# Task 53: every card of the catalog has its poster - the one without is an id outside the posters.
	if bare.is_empty():
		bare = [&"qa_bare_card"]
	check(poster.size() == 1 and bare.size() == 1, "control: a card with a poster and one without in the catalog")
	var taken := {}
	if poster.size() == 1 and bare.size() == 1:
		taken = {bare[0]: 1, poster[0]: 2}
	_take(taken)
	catch_restarts()
	var summary := await _die()
	check(not summary.is_empty(), "control: the run ended")
	var cards: Dictionary = summary.get("cards", {})
	check_eq(cards, taken, "§8яж.7 summary()[\"cards\"]: {id: times}")
	check_eq(cards.keys(), taken.keys(), "§8яж.7 the cards in the order taken")
	var log_node := main.find_child("RunLog", true, false)
	if log_node != null and log_node.has_method(&"snapshot"):
		var result: Dictionary = (log_node.call(&"snapshot") as Dictionary).get("result", {})
		check(not result.is_empty() and not result.has("cards"), "§8яж.7 the cards not in the run's log: %s" % [result.keys()])
	else:
		check(false, "control: the run's log (RunLog.snapshot)")
	var until := clock.now + 10.0
	while clock.now < until and restarts.is_empty():
		await physics_frames(1)
	if restarts.is_empty():
		check(false, "control: the death asked for the shelter")
		await _done()
		return true
	await reload(restarts[restarts.size() - 1], SHELTER)
	var plate := director.story().plate if director.story() != null else null
	until = clock.now + 5.0
	while clock.now < until and not (plate != null and plate.is_open()):
		await physics_frames(1)
	check(plate != null and plate.is_open(), "control: the summary plate over the shelter")
	if plate == null or not plate.is_open():
		await _done()
		return true
	await frames(2)
	_check_plate(plate.panel, "the plate")
	_check_inks(plate.panel, "the plate")
	check_eq(plate.label.text, "Ярус 1", "§8яж.7 the heading the place")
	check(_near(Color(PAUSE47._ink(plate.label), 1.0), Palette.UI_HEAD), "§8яж.7 the heading in the interface's ochre: #%s" % PAUSE47._ink(plate.label).to_html(false))
	var tiles := PackedStringArray()
	for tile in plate.tiles.get_children():
		var number := tile.get_node_or_null(^"Number") as Label
		var word := tile.get_node_or_null(^"Word") as Label
		if number != null and word != null:
			tiles.append("%s %s" % [word.text, number.text])
			check(word.get_global_rect().position.y >= number.get_global_rect().end.y - 6.0, "§8яж.7 the tile's word under its number («%s»)" % word.text)
			check(number.get_theme_font_size(&"font_size") > word.get_theme_font_size(&"font_size"), "§8яж.7 the tile's number large («%s»)" % number.text)
	check_eq(", ".join(tiles), "комнат %d, лом +%d, психоз %d" % [int(summary.get("rooms_done", -1)), int(summary.get("scrap", -1)), roundi(float(summary.get("psychosis", 0.0)))], "§8яж.7 its numbers, a tile each")
	check(plate.tiles.get_global_rect().position.x >= plate.label.get_global_rect().end.x, "§8яж.7 the tiles beside the heading")
	check(plate.stats.visible and plate.cards.visible, "§8яж.7 the results and the cards shown")
	check(plate.stats.get_global_rect().end.x <= plate.cards.get_global_rect().position.x, "§8яж.7 the results on the left, «Улучшения» on the right")
	var heads := _visible_labels(plate.cards, UPGRADES_WORD)
	check(heads.size() == 1, "§8яж.7 «Улучшения» over the cards")
	check_eq(plate.cards.ids(), taken.keys(), "§8яж.7 the run's cards on the plate, in the order taken")
	_check_two_cards(plate.cards.views(), taken)
	check(plate.close_hint.is_visible_in_tree() and plate.close_hint.text.contains("— дальше"), "§8яж.4 «{interact} — дальше»: «%s»" % plate.close_hint.text)
	check(plate.close_hint.get_global_rect().position.y >= plate.cards.get_global_rect().end.y - 1.0 and plate.close_hint.get_global_rect().position.y >= plate.stats.get_global_rect().end.y - 1.0, "§8яж.4 «— дальше» at the bottom")
	await _done()
	return true


## The run's two cards on the plate, in the order taken: the frame of one with no poster, the poster's
## top and ●●○ of the one taken twice (●○○ the other: §8яь.1, its level), each card's name under it.
func _check_two_cards(views: Array[Node], taken: Dictionary) -> void:
	if views.size() == 2:
		check(views[0].find_child("Frame", true, false) != null and views[0].find_child("Art", true, false) == null, "§8яж.7 a card with no poster: a frame")
		var art := views[1].find_child("Art", true, false) as TextureRect
		check(art != null and art.texture != null, "§8яж.7 a card with a poster: its top")
		if art != null and art.texture is AtlasTexture:
			var region := (art.texture as AtlasTexture).region
			var whole := (art.texture as AtlasTexture).atlas
			check(region.position.y == 0.0 and region.size.y < whole.get_height(), "§8яж.7 the poster's top, not all of it: %s of %d" % [region, whole.get_height()])
		for index in 2:
			var pips := views[index].find_child("Pips", true, false)
			var marks := PAUSE47.LEVEL_PIPS.glyphs(pips.call(&"marks")) if pips != null else ""
			# A card with no levels (the stand-in id with no poster) has no marks.
			var leveled := Upgrades.LEVELS.has_levels(StringName(taken.keys()[index]))
			check_eq(marks, ("●●○" if index == 1 else "●○○") if leveled else "", "§8яж.7, §8яь.1 the card's level: %s" % ("●●○ on the one taken twice" if index == 1 else "●○○ once, none for a card with no levels"))
			check(views[index].find_child("Times", true, false) == null, "§8яь.1 no «×N»")
		for index in 2:
			var name_label := views[index].find_child("Name", true, false) as Label
			var id: StringName = taken.keys()[index]
			check(name_label != null and name_label.text == PAUSE47._title(id), "§8яж.7 the card's name under it: «%s»" % (name_label.text if name_label != null else ""))
	else:
		check(false, "control: two cards on the plate: %d" % views.size())


## The longest end (two tiers, 16 cards): over «Дом помнит» (570 of 900), 14 cards in rows of 7 and
## «и ещё 2» beside «Улучшения», every name's word whole; the heading «Ярус 2 · Цеха» and its tiles;
## no cards - no «Улучшения».
func test_the_longest_plate_14_cards_in_rows_of_7() -> bool:
	_fresh_meta()
	_frame_1600()
	await start_main(48502, SHELTER)
	await physics_frames(5)
	var cards := _sixteen()
	check_eq(cards.size(), 16, "control: 16 cards of the catalog")
	var summary := _longest(cards)
	var plate := director.story().plate if director.story() != null else null
	check(plate != null, "control: the shelter's plate")
	if plate == null:
		await _done()
		return true
	plate.show_summary(summary)
	await frames(2)
	var bottom := plate.panel.get_global_rect().end.y
	print("NOTE §8яж.7 the longest plate: %.0f-%.0f px of 900" % [plate.panel.get_global_rect().position.y, bottom])
	check(bottom <= LONGEST_BOTTOM + 6.0, "§8яж.7 the longest plate over «Дом помнит»: ends at %.0f of 900 (the rule %.0f)" % [bottom, LONGEST_BOTTOM])
	check(plate.panel.get_global_rect().end.x <= FRAME.x and plate.panel.get_global_rect().position.x >= 0.0, "§8яж.7 the plate within the frame's width: %s" % plate.panel.get_global_rect())
	check_eq(plate.label.text, "Ярус 2 · Цеха", "§8яж.7 the heading the place")
	var tiles := PackedStringArray()
	for tile in plate.tiles.get_children():
		tiles.append("%s %s" % [(tile.get_node(^"Number") as Label).text, (tile.get_node(^"Word") as Label).text])
	check_eq(" · ".join(tiles), "11 комнат · +140 лом · 72 психоз", "§8яж.7 the rule's tiles")
	var views: Array[Node] = plate.cards.views()
	check_eq(views.size(), PLATE_MOST, "§8яж.7 14 cards at most")
	check_eq(_rows(views), [PLATE_ROW, PLATE_ROW] as Array[int], "§8яж.7 7 a row")
	var more := _visible_labels(plate.cards, MORE_WORD)
	var heads := _visible_labels(plate.cards, UPGRADES_WORD)
	check(more.size() == 1 and more[0].text.contains("2"), "§8яж.7 «и ещё 2» for the rest: %s" % [more.map(func(l: Label) -> String: return l.text)])
	if more.size() == 1 and heads.size() == 1:
		var beside := absf(more[0].get_global_rect().get_center().y - heads[0].get_global_rect().get_center().y) <= 12.0 and more[0].get_global_rect().position.x >= heads[0].get_global_rect().end.x
		check(beside, "§8яж.7 «и ещё N» beside «Улучшения»")
	_check_names(views, "the plate")
	_check_plate(plate.panel, "the longest plate")
	_check_inks(plate.panel, "the longest plate")
	summary["cards"] = {}
	plate.show_summary(summary)
	await frames(2)
	check(_visible_labels(plate.panel, UPGRADES_WORD).is_empty(), "§8яж.7 no cards - no «Улучшения»")
	await _done()
	return true


## EndScreen (run/end_screen 1) after a real death: the pause's design, the ochre title, the right
## column's six, the keys ochre chips; 12 cards at most in rows of 6.
func test_the_end_screen_in_the_pause_s_design() -> bool:
	_frame_1600()
	await start_main(48503, END_SCREEN)
	no_hit_stop()
	await physics_frames(5)
	var poster: Array[StringName] = _cards(true, 1)
	_take({poster[0]: 1} if poster.size() == 1 else {})
	var summary := await _die()
	check(not summary.is_empty(), "control: the run ended")
	var screen: EndScreen = overlay.end_screen
	var until := clock.now + 6.0
	while clock.now < until and not screen.is_open():
		await physics_frames(1)
	check(screen.is_open(), "control: the end screen")
	if not screen.is_open():
		await _done()
		return true
	await frames(2)
	_check_plate(screen.get_panel(), "the end screen")
	_check_inks(screen.get_panel(), "the end screen")
	var title := _visible_labels(screen.get_panel(), "")
	var heads: Array[String] = []
	for label in title:
		if _near(Color(PAUSE47._ink(label), 1.0), Palette.UI_HEAD):
			heads.append(label.text)
	check(heads.size() >= 1, "§8яж.7 the title in the interface's ochre: %s" % [heads])
	var texts := PackedStringArray()
	for label in title:
		texts.append(label.text)
	for word in SCREEN_WORDS:
		check(Array(texts).any(func(text: String) -> bool: return text == word or text.begins_with(word + ":")), "§8яж.7 «%s» on the right: %s" % [word, " | ".join(texts).left(300)])
	check_eq(screen.cards_view().ids(), (summary.get("cards", {}) as Dictionary).keys(), "§8яж.7 the run's cards on the end screen")
	var chips := 0
	for label in title:
		var box := label.get_theme_stylebox(&"normal") as StyleBoxFlat
		if box != null and box.border_width_top > 0:
			chips += 1
			var hue := box.border_color.h * 360.0
			check(hue >= 20.0 and hue <= 55.0 and COLORS.signal_of(Color(box.border_color, 1.0)) in [&"", COLORS.GOLD] and box.border_color.s < 0.6, "§8яж.7 the key «%s» an ochre chip (%.0f°, sat %.2f)" % [label.text, hue, box.border_color.s])
	check(chips >= 2, "§8яж.7 the keys as chips: %d" % chips)
	screen.show_summary(_longest(_sixteen()))
	await frames(2)
	var views: Array[Node] = screen.cards_view().views()
	check_eq(views.size(), SCREEN_MOST, "§8яж.7 the end screen: 12 cards at most")
	check_eq(_rows(views), [SCREEN_ROW, SCREEN_ROW] as Array[int], "§8яж.7 the end screen: 6 a row")
	_check_names(views, "the end screen")
	var rect := screen.get_panel().get_global_rect()
	check(rect.position.y >= 0.0 and rect.end.y <= FRAME.y and rect.position.x >= 0.0 and rect.end.x <= FRAME.x, "§8яж.7 the end screen within the frame: %s" % rect)
	await _done()
	return true
