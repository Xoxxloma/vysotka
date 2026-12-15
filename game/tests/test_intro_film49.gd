## Task 49.P2 (the author: «пролог выглядит сейчас как презентация PowerPoint, а не тяжёлый
## пролог»; the lead's ideas, «идеи по поводу пролога окей»): the prologue intro_d played as a
## film (its "film" block, ComicPlayer's film mode, story/comic_film.gd) - each picture full
## screen, no page, no frame, no bars; its panels cut hard at the film's cuts, each within half
## a second of the comic's own start (the music's marks); the catastrophe (panel 6) torn and
## flashed white (its shake seen on the frames), the glitch's violet its only violet; its captions subtitles at the bottom,
## word by word, cream, no plate; a hit in the sound on a cut. The other comics as pages still.
extends TestCase

const ID := &"intro_d"
const STEP := 1.0 / 60.0
## «время панелей прежние»: a cut this near its panel's start in the pages.
const NEAR_SEC := 0.5
const CATASTROPHE := 5
## The dark take's first big hit (.logs/lead/music49/intro_theme_dark.json, test_intro_music49).
const FIRST_HIT := 50.99


func cleanup() -> void:
	tree.paused = false
	super.cleanup()


func _film(comic: ComicPlayer) -> Control:
	return comic.film_view


func _look(comic: ComicPlayer) -> ShaderMaterial:
	return (comic.film_view.get_node(^"Picture") as CanvasItem).material as ShaderMaterial


## The comic's own panel starts in pages (its clock): each panel's sec, a page's hold and the dark between.
func _page_starts(book: ComicBook) -> Array[float]:
	var out: Array[float] = []
	var at := 0.0
	for page in book.pages.size():
		if page > 0:
			at += ComicPlayer.PAGE_FADE * 2.0
		for panel: Dictionary in book.pages[page]["panels"]:
			out.append(at)
			at += float(panel["sec"])
		at += float(book.pages[page]["hold"])
	return out


## Plays `book` and steps it (by its advance) to the clock's `at`.
func _to(comic: ComicPlayer, at: float) -> void:
	while comic.is_running() and comic.clock() < at:
		comic.advance(STEP)


func test_the_prologue_is_a_film_cut_by_the_music() -> bool:
	var book := ComicBook.load_id(ID)
	check(book != null and not book.film.is_empty(), "49.P2: the prologue has its film")
	if book == null or book.film.is_empty():
		return true
	var cuts: Array = book.film["cuts"]
	var starts := _page_starts(book)
	check_eq(cuts.size(), book.panels().size(), "a cut a panel")
	for k in mini(cuts.size(), starts.size()):
		check(absf(float(cuts[k]) - starts[k]) <= NEAR_SEC + 0.001, "Г.%d's cut %.2f s near its start %.2f s" % [k + 1, float(cuts[k]), starts[k]])
	var comic := add_node(ComicPlayer.new()) as ComicPlayer
	comic.play(book)
	check(_film(comic) != null and _film(comic).visible, "a film's view, full screen")
	check(not comic.page_area.visible and comic.page_panels().is_empty(), "no page, no frames")
	var bar := comic.get_node_or_null(^"BarTop") as CanvasItem
	check(bar == null or not bar.visible, "no bars")
	for k in cuts.size():
		_to(comic, float(cuts[k]) + 0.05)
		check_eq(int(_film(comic).get(&"index")), k, "Г.%d on from its cut %.2f s" % [k + 1, float(cuts[k])])
	_to(comic, float(book.film["end"]) + 0.1)
	comic.skipped = true
	return true


func test_the_catastrophe_torn_flashed_and_shaken() -> bool:
	var book := ComicBook.load_id(ID)
	check(book != null and not book.film.is_empty(), "control: the film")
	if book == null or book.film.is_empty():
		return true
	var comic := add_node(ComicPlayer.new()) as ComicPlayer
	comic.play(book)
	var at := float(book.film["cuts"][CATASTROPHE])
	_to(comic, at - 0.5)
	check(float(_look(comic).get_shader_parameter(&"glitch")) == 0.0, "control: Г.5 whole")
	_to(comic, at + 0.05)
	var look := _look(comic)
	check(float(look.get_shader_parameter(&"glitch")) > 0.1 and float(look.get_shader_parameter(&"flash")) == 0.0, "Г.6, the catastrophe: torn from its cut, in the music's silence")
	check((look.get_shader_parameter(&"glitch_color") as Color).is_equal_approx(Palette.GLITCH), "its glitch's colour the glitch's (the bible; task 57: white)")
	var hit := at + float(book.film["panels"][CATASTROPHE].get("hit", 0.0))
	check_near(hit, FIRST_HIT, "its hit on the music's first big hit", 0.05)
	_to(comic, hit + 0.05)
	check(float(look.get_shader_parameter(&"glitch")) > 0.5 and float(look.get_shader_parameter(&"flash")) > 0.5, "on its hit: torn whole and flashed white")
	_to(comic, hit + 1.5)
	check(float(look.get_shader_parameter(&"glitch")) == 0.0 and float(look.get_shader_parameter(&"flash")) == 0.0, "and whole again in 1.5 s")
	comic.skipped = true
	return true


func test_its_words_come_word_by_word_at_the_bottom() -> bool:
	var book := ComicBook.load_id(ID)
	check(book != null and not book.film.is_empty(), "control: the film")
	if book == null or book.film.is_empty():
		return true
	var comic := add_node(ComicPlayer.new()) as ComicPlayer
	comic.play(book)
	var words := _film(comic).get_node(^"Words") as Label
	check(words.anchor_top >= 0.6 and is_equal_approx(words.anchor_right - words.anchor_left, ComicPlayer.CAPTION_WIDTH), "at the bottom, as wide as a caption")
	check(words.get_theme_color(&"font_color").is_equal_approx(PauseOverlay.PAPER), "cream")
	check(words.get_theme_stylebox(&"normal") == null or words.get_theme_stylebox(&"normal") is StyleBoxEmpty, "no plate")
	var line: Dictionary = book.panels()[0]["lines"][0]
	var text := ComicBook.text_of(str(line["key"]))
	var seen: Array[int] = []
	_to(comic, float(line["at"]) - 0.1)
	check(words.text.is_empty() or words.visible_characters == 0, "control: none before its moment")
	for k in 12:
		_to(comic, float(line["at"]) + 0.15 * (k + 1))
		var shown := words.visible_characters
		check(words.text == text and (shown == -1 or shown == 0 or text[shown] == " "), "whole words only: %d" % shown)
		seen.append(shown if shown >= 0 else text.length())
	check(seen.front() < seen.back() and seen.back() > text.length() / 4, "coming word by word: %s" % [seen])
	_to(comic, float(line["at"]) + text.length() / float(comic.film_view.get(&"REVEAL_CPS")) + 0.2)
	check(words.visible_characters == -1 or words.visible_characters >= text.length(), "all of it in time")
	comic.skipped = true
	return true


func test_a_hit_on_a_cut_and_the_others_as_pages() -> bool:
	var book := ComicBook.load_id(ID)
	check(book != null and not book.film.is_empty(), "control: the film")
	if book == null or book.film.is_empty():
		return true
	for part: Dictionary in book.film["panels"]:
		var sound := str(part.get("sound", ""))
		check(sound.is_empty() or ResourceLoader.exists(sound), "its sound there: %s" % sound)
	var comic := add_node(ComicPlayer.new()) as ComicPlayer
	comic.play(book)
	_to(comic, float(book.film["cuts"][1]) + 0.05)
	var hit := _film(comic).get_node(^"Hit") as AudioStreamPlayer
	check(hit.stream != null and hit.stream.resource_path == str(book.film["panels"][1]["sound"]), "Г.2's cut: its hit")
	comic.skipped = true
	await frames(2)
	for id: StringName in [&"wake", &"stay"]:
		var other := ComicBook.load_id(id)
		if other == null:
			continue
		check(other.film.is_empty(), "%s: no film" % id)
		var pages := add_node(ComicPlayer.new()) as ComicPlayer
		pages.play(other)
		await frames(1)
		check(pages.film_view == null and not pages.page_panels().is_empty(), "%s as pages still" % id)
		pages.skipped = true
	return true


## The smoke run's red (game-developer, .logs/check-25456): a film whose picture does not load
## (not imported yet) plays on, dark, with no error.
func test_a_picture_missing_plays_on() -> bool:
	var book := ComicBook.load_id(ID)
	check(book != null and not book.film.is_empty(), "control: the film")
	if book == null or book.film.is_empty():
		return true
	var film: Dictionary = book.film.duplicate(true)
	for part: Dictionary in film["panels"]:
		part["image"] = "res://no_such_film/1.jpg"
	book.film = film
	var comic := add_node(ComicPlayer.new()) as ComicPlayer
	comic.play(book)
	_to(comic, float(film["cuts"][1]) + 0.5)
	check_eq(int(_film(comic).get(&"index")), 1, "on to Г.2 with no picture, dark")
	var centre: Vector2 = _look(comic).get_shader_parameter(&"centre")
	check(centre.x >= 0.0 and centre.x <= 1.0 and centre.y >= 0.0 and centre.y <= 1.0, "its view kept in the frame: %s" % centre)
	comic.skipped = true
	return true
