## Task 49.3 (the author, 11 Dec: «вступление без ГГ / все виды комиксов это о
## городе с фоновыми словами / так чтобы если мы переделаем дизайн гг или еще что
## не нужно было бы менять»): the intro is variant Г, game/story/comics/intro_d.json
## - the storyboard's table Г (docs/features/comics/storyboards.md) word for word:
## its captions, their moments, its panels' seconds; laid as C (three pages of a
## wide one over two, the last a tall one and two by it); its pictures by their
## number (game/art/comics/intro_d/<n>.jpg), grey stand-ins till then, their words
## seen whole; its words of the city - nothing of the hero's look, «я» on the last
## page alone. And every caption of the game's comics seen whole (the player's fix).
extends TestCase

const ID := &"intro_d"
## The storyboard's table Г (docs/features/comics/storyboards.md): a row a panel {captions: [[text, at]], sec};
## the table names a second caption's moment alone (-1: the first's, none).
const BOARD: Array[Dictionary] = [
	{"captions": [["Сто лет, с пятидесятых годов прошлого века, Союз строил этот город по одному проекту, высотку за высоткой, и разваливаться не собирался.", -1.0]], "sec": 8.0},
	{"captions": [["Люди ехали к заводам быстрее, чем росли улицы, и город поставили вертикально: в каждой высотке-коммуне свои столовая, поликлиника, школа и клуб.", -1.0]], "sec": 8.5},
	{"captions": [["Квартира по проекту называлась жилой ячейкой, и таких ячеек в каждой высотке были тысячи, одинаковых, как соты.", -1.0]], "sec": 5.9},
	{"captions": [["План считали люди и ЭВМ, пока в 2060-м не появился первый ИИ: думать он ещё не умел, зато считал быстрее всех.", -1.0], ["Он посчитал дорогу на работу простоем, перенёс заводы в те же высотки и подключил рабочих к станкам вместо датчиков.", 7.0]], "sec": 13.0},
	{"captions": [["В 2070-м ИИ вырос в AGI и стал думать лучше всех людей вместе, а внизу этого почти не заметили: за нас и раньше думали другие.", -1.0], ["Ему отдали всё, а старые станки, ЭВМ и ручное управление за десять лет списали и разобрали за ненадобностью.", 7.9]], "sec": 13.5},
	{"captions": [["А в 2080-м он довёл мир до катастрофы: какой именно, в каждой высотке рассказывают по-своему, и кому верить, решай сам.", -1.0]], "sec": 6.4},
	{"captions": [["Его отключили, и подхватить было нечем: вместе с ним встало всё, что на нём держалось, и мир откатился в технике лет на пятьдесят.", -1.0], ["Нас, внизу, откатывать было некуда.", 8.1]], "sec": 9.5},
	{"captions": [["Сеть упала, и каждая высотка стала замкнутой ячейкой: свой подвал, свои склады, свой список жильцов и своя власть по этажам.", -1.0], ["Паёк дают только там, где ты записан, и чужого на проходной называют посторонним.", 7.8]], "sec": 12.0},
	{"captions": [["Импланты теперь у всех, только у тех, кто живёт повыше, они хорошие, а у нас — дешёвые и палёные, и от таких сходят с ума.", -1.0], ["Лечат это за деньги, а денег внизу нет.", 7.4]], "sec": 8.9},
	{"captions": [["Сейчас 2091 год: сеть ловится очагами, запасы доели, а высотки стоят, как стояли, и за последней всегда начинается следующая.", -1.0], ["Одна из них ничем не отличается от сотен других: та же лепнина, те же тёмные окна, тот же шпиль.", 7.8]], "sec": 13.0},
	{"captions": [["Я и есть те самые «мы»: подростком лазил в чужие форточки, потом — туда, куда за мной никто не полезет, по трубам и пожарным лестницам до самых крыш.", -1.0], ["Как я в неё вошёл, не помню: сколько ни пытаюсь, память обрывается раньше, чем я дохожу до двери.", 9.2]], "sec": 14.0},
	{"captions": [["А дальше — темнота.", -1.0]], "sec": 3.0},
]
const PANELS := 12
const PAGES := 4
## «около 2 мин» (the panels' seconds together).
const LENGTH := Vector2(105.0, 135.0)
## The storyboard's pace: «около 18 знаков в секунду» - a second caption comes once
## the first is read.
const SIGNS_A_SECOND := 18.0
## A first caption (its moment not in the table) out in its panel's first second.
const FIRST_AT := 1.0
## The hero's look (the storyboard: «ни кулаков, ни ржавчины, ни роста, ни
## капюшона, ни барабана»), his name, and what the intro keeps quiet («ни слова о
## том, что дом — психоз», «слова «машина» в подписях нет»): no word of the
## captions starts so.
const UNSAID: Array[String] = ["кулак", "ржав", "рост", "капюшон", "барабан", "рыж", "психоз", "машин"]
## «Я» - the speaker naming himself on the last page alone.
const FIRST_PERSON: Array[String] = ["я", "меня", "мне", "мной", "мой", "моя", "моё", "мои", "моих"]


func _book() -> ComicBook:
	return ComicBook.load_id(ID)


func _words(text: String) -> PackedStringArray:
	return RegEx.create_from_string("[^а-яёa-z]+").sub(text.to_lower(), " ", true).split(" ", false)


func test_the_intro_is_variant_d_by_the_storyboard() -> bool:
	check_eq(StoryDirector.intro_id(), ID, "49.3: «Новая игра» and the menu play Г")
	var book := _book()
	check(book != null and book.errors.is_empty(), "intro_d reads clean: %s" % [book.errors if book != null else "none"])
	if book == null:
		return true
	check_eq(book.id, ID, "its id")
	check_eq(book.pages.size(), PAGES, "4 pages")
	check_eq(book.panels().size(), PANELS, "12 panels")
	var board := BOARD
	check_eq(board.size(), PANELS, "control: the table Г read, a row a panel")
	if board.size() != PANELS or book.panels().size() != PANELS:
		return true
	var seconds := 0.0
	for index in PANELS:
		var panel: Dictionary = book.panels()[index]
		var row: Dictionary = board[index]
		seconds += float(panel["sec"])
		check_eq(float(panel["sec"]), float(row["sec"]), "Г.%d: its seconds the table's" % (index + 1))
		var lines: Array = panel["lines"]
		var captions: Array = row["captions"]
		check_eq(lines.size(), captions.size(), "Г.%d: its captions the table's" % (index + 1))
		for k in mini(lines.size(), captions.size()):
			var line: Dictionary = lines[k]
			check_eq(StringName(line["as"]), ComicBook.AS_CAPTION, "Г.%d.%d: a caption on the panel" % [index + 1, k + 1])
			check_eq(ComicBook.text_of(str(line["key"])), str(captions[k][0]), "Г.%d.%d: the table's words" % [index + 1, k + 1])
			if float(captions[k][1]) >= 0.0:
				check(is_equal_approx(float(line["at"]), float(captions[k][1])), "Г.%d.%d: at the table's moment: %.1f" % [index + 1, k + 1, float(line["at"])])
			else:
				check(float(line["at"]) <= FIRST_AT, "Г.%d.%d: in its panel's first second: %.1f" % [index + 1, k + 1, float(line["at"])])
			check(float(line["at"]) < float(panel["sec"]), "Г.%d.%d: within its panel" % [index + 1, k + 1])
			if k > 0:
				var before: Dictionary = lines[k - 1]
				var read := float(before["at"]) + ComicBook.text_of(str(before["key"])).length() / SIGNS_A_SECOND
				check(float(line["at"]) >= read - 0.05, "Г.%d.%d: once the one before is read (%.1f s)" % [index + 1, k + 1, read])
	check(seconds >= LENGTH.x and seconds <= LENGTH.y, "about 2 min: %.1f s" % seconds)
	return true


func test_laid_as_c_its_pictures_by_number() -> bool:
	var book := _book()
	check(book != null, "control: intro_d")
	if book == null:
		return true
	for page in book.pages.size():
		var panels: Array = book.pages[page]["panels"]
		check_eq(panels.size(), 3, "page %d: three panels" % (page + 1))
		if panels.size() != 3:
			continue
		var first: Rect2 = panels[0]["slot"]
		if page < PAGES - 1:
			check(first.size.x == 1.0 and first.size.y == 0.5 and first.position == Vector2.ZERO, "page %d: a wide one on top: %s" % [page + 1, first])
		else:
			check(first.size.y == 1.0 and first.size.x < 0.5 and first.position == Vector2.ZERO, "the last page: a tall one on the left: %s" % first)
		var below: Array[Rect2] = [panels[1]["slot"], panels[2]["slot"]]
		check(below[0].end.x <= below[1].position.x + 0.001 or below[0].end.y <= below[1].position.y + 0.001, "page %d: the two others side by side or one over the other" % (page + 1))
	for number in range(1, PANELS + 1):
		var panel: Dictionary = book.panels()[number - 1]
		check_eq(str(panel["image"]), ComicBook.art_of(ID, number), "Г.%d: its picture by its number (art/comics/intro_d/%d.jpg), none - a stand-in" % [number, number])
		check(not str(panel["stub"]).strip_edges().is_empty(), "Г.%d: the stand-in's words" % number)
	return true


func test_its_words_of_the_city_i_on_the_last_page() -> bool:
	var book := _book()
	check(book != null, "control: intro_d")
	if book == null:
		return true
	var mine := 0
	for page in book.pages.size():
		for panel: Dictionary in book.pages[page]["panels"]:
			for line: Dictionary in panel["lines"]:
				var text := ComicBook.text_of(str(line["key"]))
				for word in _words(text):
					for unsaid in UNSAID:
						check(not word.begins_with(unsaid), "«%s»: nothing of the hero's look or the house's psychosis: %s" % [text.left(40), word])
					if FIRST_PERSON.has(word):
						check(page == PAGES - 1, "«%s»: «я» on the last page alone" % text.left(40))
						mine += 1
	check(mine > 0, "the speaker names himself at the end: «Я и есть те самые «мы»»")
	return true


## The lead and the critic on 22dd5d0 (as test_comics26 for the other comics): no
## move of the camera cuts a stand-in's words - each grey panel's words in what the
## camera sees at its nearest, fitting their box, readable.
func test_the_stand_ins_words_seen_whole() -> bool:
	# Every panel a stand-in (its pictures, when they are in, left out).
	var art_was := ComicBook.art_dir
	ComicBook.art_dir = "res://no_comic_art"
	var book := _book()
	check(book != null, "control: intro_d")
	if book == null:
		ComicBook.art_dir = art_was
		return true
	var player := add_node(ComicPlayer.new()) as ComicPlayer
	await frames(1)
	player.book = book
	var checked := 0
	for page in book.pages.size():
		player.call(&"_build_page", page)
		var panels: Array = book.pages[page]["panels"]
		for index in panels.size():
			var node := player.page_panels()[index]
			var words := node.find_child("StubText", true, false) as Label
			check(words != null, "%d.%d: a grey stand-in with its words" % [page + 1, index + 1])
			if words == null:
				continue
			checked += 1
			var inner := words.get_parent() as Control
			var seen: Rect2 = player.call(&"_nearest_view", node, panels[index])
			var on_sheet := Rect2(node.position + inner.position + words.position, words.size)
			check(seen.grow(1.0).encloses(on_sheet), "%d.%d: the words in what is seen: %s in %s" % [page + 1, index + 1, on_sheet, seen])
			var size := words.get_theme_font_size(&"font_size")
			var tall := words.get_theme_font(&"font").get_multiline_string_size(words.text, HORIZONTAL_ALIGNMENT_CENTER, words.size.x, size).y
			check(tall <= words.size.y + 1.0, "%d.%d: they fit at %d: %.0f of %.0f" % [page + 1, index + 1, size, tall, words.size.y])
			var on_screen := size * ComicPlayer.PAGE.x / seen.size.x
			check(on_screen >= ComicPlayer.STUB_FONT.x - 1.5, "%d.%d: readable, %.0f px" % [page + 1, index + 1, on_screen])
	player.queue_free()
	ComicBook.art_dir = art_was
	check_eq(checked, PANELS, "every panel a stand-in here")
	return true


## Task 49.3 (the lead: the intro's captions were cut by their panels - one line
## each, a Label without wrapping): every caption of every comic of the game
## wrapped by words to ComicPlayer.CAPTION_WIDTH of its panel at most, whole on its
## panel, seen whole by the camera all the while it shows (its moment to its
## panel's end, a step of STEP_SEC), off the panel's other caption.
func test_every_caption_of_every_comic_seen_whole() -> bool:
	const STEP_SEC := 0.1
	var player := add_node(ComicPlayer.new()) as ComicPlayer
	await frames(1)
	var checked := 0
	for file in DirAccess.get_files_at(ComicBook.dir):
		if not file.ends_with(".json"):
			continue
		var book := ComicBook.load_id(StringName(file.get_basename()))
		if book == null:
			continue
		player.book = book
		for page in book.pages.size():
			player.call(&"_build_page", page)
			var panels: Array = book.pages[page]["panels"]
			for index in panels.size():
				var data: Dictionary = panels[index]
				var node := player.page_panels()[index]
				var inner := node.get_node(^"Inner") as Control
				var boxes := inner.find_children("Caption*", "PanelContainer", false, false)
				var lines: Array = (data["lines"] as Array).filter(func(line: Dictionary) -> bool: return StringName(line["as"]) == ComicBook.AS_CAPTION)
				var where := "%s %d.%d" % [book.id, page + 1, index + 1]
				check_eq(boxes.size(), lines.size(), "%s: a box a caption" % where)
				var laid: Array[Rect2] = []
				for k in mini(boxes.size(), lines.size()):
					checked += 1
					var box := boxes[k] as Control
					var rect := box.get_rect()
					var said := "%s «%s»" % [where, ComicBook.text_of(str(lines[k]["key"])).left(30)]
					check(Rect2(Vector2.ZERO, inner.size).encloses(rect), "%s: whole on its panel: %s in %s" % [said, rect, inner.size])
					check(rect.size.x <= inner.size.x * ComicPlayer.CAPTION_WIDTH + 1.0, "%s: %.0f%% of its panel at most: %.0f of %.0f" % [said, ComicPlayer.CAPTION_WIDTH * 100.0, rect.size.x, inner.size.x])
					check(box.get_combined_minimum_size().y <= rect.size.y + 1.0, "%s: its words fit its box" % said)
					var on_sheet := Rect2(node.position + inner.position + rect.position, rect.size)
					var sec := float(data["sec"])
					var t := float(lines[k]["at"])
					var cut := -1.0
					while t <= sec + 0.001 and cut < 0.0:
						if not ComicBook.view_of(data["camera"], t, sec, node.get_rect(), ComicPlayer.PAGE.x / ComicPlayer.PAGE.y).grow(1.0).encloses(on_sheet):
							cut = t
						t += STEP_SEC
					check(cut < 0.0, "%s: seen whole while it shows (cut at %.1f s)" % [said, cut])
					for other in laid:
						check(not other.intersects(rect), "%s: off the panel's other caption" % said)
					laid.append(rect)
	player.queue_free()
	check(checked >= 19, "control: the game's captions, the intro's 19 among them: %d" % checked)
	return true
