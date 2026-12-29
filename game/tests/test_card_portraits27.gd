## The card index: every enemy's card in the archive's order; a met one its title, text and concept picture
## (res://art/enemy_cards/<role>.png), one not met «Наблюдений нет», no text, its model's dark silhouette; the
## core's card its model rendered (EnemyPortraits). Headless nothing is rendered.
extends TestCase

const ALLY_OFFER := preload("res://run/director/ally_offer.gd")
const KIT := preload("res://ui/perk_shop_kit.gd")

## The concepts' height at most (tools/art/enemy_cards.py: brought down, never up).
const CONCEPT_HEIGHT := 640
const NO_CONCEPT: Array[StringName] = [&"house_core"]


## The teacher's screen pauses the tree while open and puts it back only on
## close(): a test that left one open left every test after it paused.
func cleanup() -> void:
	tree.paused = false
	super.cleanup()


func test_every_card_listed_the_unmet_unknown() -> bool:
	var cards := Archive.cards_page()
	check_eq(cards.size(), Archive.CARDS.size(), "§9 every card listed")
	check_eq(cards.map(func(card: Dictionary) -> String: return card["id"]), Array(Archive.CARDS).map(func(role: StringName) -> String: return String(role)), "in the archive's order")
	for card: Dictionary in cards:
		if bool(card["met"]):
			continue
		check_eq(card["title"], Strings.of(Archive.UNKNOWN_TITLE), "§9 %s not met: «%s»" % [card["id"], Strings.of(Archive.UNKNOWN_TITLE)])
		check(String(card["text"]).is_empty() and bool(card["read"]), "§9 %s: no text, nothing new" % card["id"])
	check(Strings.of(Archive.UNKNOWN_TITLE) != String(Archive.UNKNOWN_TITLE), "its title in the strings table")
	return true


func test_every_card_has_a_scene_to_render() -> bool:
	for role in Archive.CARDS:
		check(not EnemyPortraits.scene_path(role).is_empty(), "§9 %s: a scene for its picture (%s)" % [role, EnemyPortraits.scene_path(role)])
	var got := [false, 1]
	EnemyPortraits.request(&"creep", tree.root, func(picture: Texture2D) -> void:
		got[0] = true
		got[1] = picture)
	check(got[0] and got[1] == null, "headless: no picture, told at once")
	got = [false, null]
	var told := func(picture: Texture2D) -> void:
		got[0] = true
		got[1] = picture
	EnemyPortraits.request(&"creep", tree.root, told, true)
	check(got[0] and got[1] != null and (got[1] as Texture2D).resource_path == EnemyPortraits.CONCEPTS % &"creep",
		"a met creep: its concept, at once (headless too): %s" % [got[1]])
	return true


## Every card but the core's has its concept: not over CONCEPT_HEIGHT, its edges
## clear (the plate's rim shows round it - the elite's red), its middle solid; no
## violet in the phantom's (art bible §2: psychosis is the white static).
func test_every_met_card_has_its_concept() -> bool:
	for role in Archive.CARDS:
		var path := EnemyPortraits.CONCEPTS % role
		if NO_CONCEPT.has(role):
			check(EnemyPortraits.concept(role) == null, "%s: no concept, its render shown" % role)
			continue
		check(EnemyPortraits.concept(role) != null, "%s: a concept (%s)" % [role, path])
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			check(false, "%s: its png read" % role)
			continue
		check(image.get_height() <= CONCEPT_HEIGHT, "%s: %d px high, %d at most" % [role, image.get_height(), CONCEPT_HEIGHT])
		var w := image.get_width()
		var h := image.get_height()
		check(image.get_pixel(0, h / 2).a < 0.05 and image.get_pixel(w / 2, 0).a < 0.05, "%s: its edges clear" % role)
		check(image.get_pixel(w / 2, h / 2).a > 0.99, "%s: its middle solid" % role)
		if role == &"phantom":
			check(_violet(image) < 0.01, "no violet in the phantom's: %.3f of it" % _violet(image))
	return true


## The share of `image` seen as violet: a clear colour between the blue and the red (a red line's soft edge has a few).
func _violet(image: Image) -> float:
	var count := 0
	var all := 0
	for y in range(0, image.get_height(), 4):
		for x in range(0, image.get_width(), 4):
			var pixel := image.get_pixel(x, y)
			all += 1
			if pixel.a > 0.5 and pixel.v > 0.15 and pixel.s > 0.35 and pixel.h > 0.7 and pixel.h < 0.92:
				count += 1
	return float(count) / float(all)


func test_the_card_tab_shows_a_picture_a_silhouette_when_unmet() -> bool:
	var screen := add_node(PerkShopScreen.new()) as PerkShopScreen
	var cards: Array[Dictionary] = [
		{"id": "hero", "title": "Незнакомец", "text": "Текст.", "read": true, "met": true},
		{"id": "creep", "title": Strings.of(Archive.UNKNOWN_TITLE), "text": "", "read": true, "met": false},
		{"id": "house_core", "title": "Ядро", "text": "Текст.", "read": true, "met": true},
	]
	var notes: Array[Dictionary] = [{"id": "1", "title": "Записка 1", "text": "Текст записки.", "read": true}]
	screen.show_offer(ALLY_OFFER.new({"who": PerkShopScreen.TEACHER, "title": "Учитель", "scrap": 0, "rows": [], "tasks": [], "pages": [],
		"notes": notes, "notes_total": 24, "cards": cards, "cards_total": 18}))
	await frames(1)
	screen.show_tab(KIT.TAB_CARDS)
	await frames(1)
	check(screen.get_text().contains(Strings.fill(&"ARCHIVE_CARDS_COUNT", {"met": 2, "all": 18})), "§9 the count the met ones': %s" % screen.get_text())
	screen.archive_button("hero").grab_focus()
	await frames(1)
	var picture := screen.find_child("ItemPicture", true, false) as Control
	var portrait := screen.find_child("Portrait", true, false) as TextureRect
	check(picture != null and picture.visible, "§9 a met card: its picture's plate")
	check(not screen.is_shown_silhouette(), "in its own colours")
	check(_shown(portrait) == EnemyPortraits.CONCEPTS % &"hero", "a met card: its concept: «%s»" % _shown(portrait))
	screen.archive_button("creep").grab_focus()
	await frames(1)
	check(picture.visible and screen.is_shown_silhouette(), "§9 not met: a dark silhouette")
	check(not _shown(portrait).begins_with(EnemyPortraits.CONCEPTS.get_base_dir()), "of its render, not its concept: «%s»" % _shown(portrait))
	screen.archive_button("house_core").grab_focus()
	await frames(1)
	check(picture.visible and not screen.is_shown_silhouette(), "the core met: in its own colours")
	check(not _shown(portrait).begins_with(EnemyPortraits.CONCEPTS.get_base_dir()), "the core: its render (no concept): «%s»" % _shown(portrait))
	screen.archive_button("creep").grab_focus()
	await frames(1)
	check(screen.archive_text().begins_with(Strings.of(Archive.UNKNOWN_TITLE)), "«%s», no text: %s" % [Strings.of(Archive.UNKNOWN_TITLE), screen.archive_text()])
	check_eq(screen.picture_rim(), KIT.PICTURE_EDGE, "§9 an unmet card's plate its plain rim")
	screen.close()
	# The elite's plate rimmed gold once met (its mark in the game).
	var elite := add_node(PerkShopScreen.new()) as PerkShopScreen
	var elites: Array[Dictionary] = [
		{"id": "elite", "title": "Элита", "text": "Текст.", "read": true, "met": true},
		{"id": "brute", "title": Strings.of(Archive.UNKNOWN_TITLE), "text": "", "read": true, "met": false},
	]
	elite.show_offer(ALLY_OFFER.new({"who": PerkShopScreen.TEACHER, "title": "Учитель", "scrap": 0, "rows": [], "tasks": [], "pages": [],
		"notes": [], "notes_total": 24, "cards": elites, "cards_total": 18}))
	await frames(1)
	elite.show_tab(KIT.TAB_CARDS)
	await frames(1)
	elite.archive_button("elite").grab_focus()
	await frames(1)
	check_eq(elite.picture_rim(), Palette.DANGER, "§9 the elite's plate rimmed red (gold is ours, art bible §2)")
	check_eq(_shown(elite.find_child("Portrait", true, false) as TextureRect), EnemyPortraits.CONCEPTS % &"elite", "the elite's concept in it")
	check(EnemyPortraits.red_rim(&"elite") and not EnemyPortraits.red_rim(&"brute"), "the elite's alone")
	check_eq(EnemyPortraits.SCALE_OF.get(&"elite", &""), &"brute", "§9 the elite drawn at the brute's scale (bigger)")
	elite.close()
	screen = add_node(PerkShopScreen.new()) as PerkShopScreen
	screen.show_offer(ALLY_OFFER.new({"who": PerkShopScreen.TEACHER, "title": "Учитель", "scrap": 0, "rows": [], "tasks": [], "pages": [],
		"notes": notes, "notes_total": 24, "cards": cards, "cards_total": 18}))
	await frames(1)
	picture = screen.find_child("ItemPicture", true, false) as Control
	screen.show_tab(KIT.TAB_NOTES)
	await frames(1)
	screen.archive_button("1").grab_focus()
	await frames(1)
	check(not picture.visible, "§9 the notes no picture")
	screen.close()
	return true


## The file of the picture `portrait` shows ("" none: a render, or none headless).
func _shown(portrait: TextureRect) -> String:
	return portrait.texture.resource_path if portrait != null and portrait.texture != null else ""
