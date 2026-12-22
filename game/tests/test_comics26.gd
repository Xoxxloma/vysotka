## The author's plan 26, А2: the breakthroughs as comics - ComicBook (the
## format: its defaults, what is wrong told, the page's slots, the camera's
## views, the length), ComicPlayer (the panels one by one, the lines, the
## camera, skipped by holding E, Esc or the gamepad's Y / Start / B, the game
## standing under it, ending dark) and StoryDirector (story/comics 1: a
## breakthrough's comic where its file is; 0: the scene of task 19). The comics
## of game/story/comics (scriptwriter's) read clean.
extends TestCase

const BREAKTHROUGHS: Array[StringName] = [&"before_the_job", &"the_job", &"the_van", &"the_time"]
const ASPECT := ComicPlayer.PAGE.x / ComicPlayer.PAGE.y
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _dir_was: String = ""
var _fixtures: String = ""


func pinned() -> Dictionary:
	return {&"story/comics": 1.0}


func _fixture_dir() -> String:
	if _fixtures.is_empty():
		_fixtures = "user://comics26_%d" % OS.get_process_id()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_fixtures))
	return _fixtures


## A comic of `data` laid as a file of the fixtures' dir, ComicBook pointed at it.
func _lay(comic_id: StringName, data: Dictionary) -> void:
	_dir_was = ComicBook.dir if _dir_was.is_empty() else _dir_was
	ComicBook.dir = _fixture_dir()
	var file := FileAccess.open(ComicBook.path_of(comic_id), FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func cleanup() -> void:
	if not _dir_was.is_empty():
		ComicBook.dir = _dir_was
		_dir_was = ""
	if not _fixtures.is_empty():
		for name in DirAccess.get_files_at(_fixtures):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_fixtures.path_join(name)))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_fixtures))
		_fixtures = ""
	Input.action_release(&"interact")
	super.cleanup()


static func _short(panels: int, sec: float = 1.0, glitch: bool = false) -> Dictionary:
	var list: Array = []
	for index in panels:
		list.append({"stub": "панель %d" % (index + 1), "sec": sec, "camera": {"move": "push", "to": [0.7, 0.3]}})
	return {"id": "the_job", "glitch": glitch, "fade_in": 0.2, "fade_out": 0.2, "pages": [{"panels": list}]}


func test_the_format_and_its_defaults() -> bool:
	var book := ComicBook.from_data({"id": "the_job", "pages": [{"panels": [
		{"stub": "Крупно: барабан искрит.", "art": "a brief for the art, passed over"},
		{"stub": "Разряд.", "camera": {"move": "snap", "to": [0.7, 0.3]}, "lines": [{"key": "SCENE_JOB_LINE", "as": "caption", "where": [0.75, 0.25], "who": "house"}]},
	]}]})
	check(book.errors.is_empty(), "no errors (an unknown field passed over): %s" % [book.errors])
	check_eq(book.id, &"the_job", "its id")
	check(not book.glitch and book.fade_color == Color.BLACK, "no glitch, out of black by default")
	check_near(book.fade_in, 1.0, "fade in 1 s")
	var panels := book.panels()
	check_eq(panels.size(), 2, "two panels")
	check_eq(panels[0]["camera"]["move"], ComicBook.MOVE_STILL, "the camera still by default")
	check_near(float(panels[0]["sec"]), ComicBook.PANEL_MIN_SEC, "a panel's own length: 3 s")
	check_eq(panels[0]["slot"], Rect2(0.0, 0.0, 0.5, 1.0), "two panels: two columns")
	check_near(float(panels[1]["camera"]["zoom"]), ComicBook.ZOOM_PUSH, "the snap's zoom 1.6")
	var line: Dictionary = book.lines()[0]
	var text := ComicBook.text_of("SCENE_JOB_LINE")
	check(text != "SCENE_JOB_LINE" and not text.is_empty(), "control: the key's words in the table: %s" % text)
	check_near(float(line["sec"]), ComicBook.line_seconds(text), "the line's own length by its words")
	check_eq(line["as"], ComicBook.AS_CAPTION, "a caption")
	check_near(float(panels[1]["sec"]), maxf(ComicBook.PANEL_MIN_SEC, ComicBook.LINE_AT + float(line["sec"]) + ComicBook.LINE_AFTER), "the panel as long as its line and a half second")
	check_near(book.seconds(), float(panels[0]["sec"]) + float(panels[1]["sec"]) + book.fade_out, "its length: the panels and the fade out")
	return true


func test_what_is_wrong_is_told() -> bool:
	check(not ComicBook.from_data([]).errors.is_empty(), "not an object")
	check(not ComicBook.from_data({"id": "x"}).errors.is_empty(), "no pages")
	var book := ComicBook.from_data({"id": "x", "pages": [{"panels": [
		{"camera": {"move": "zoomies"}, "lines": [{"as": "balloon", "who": "cat"}]},
	]}]})
	var told := "\n".join(book.errors)
	for words: String in ["no stub", "no camera move", "no key", "no way to show it", "nobody"]:
		check(told.contains(words), "told: %s (%s)" % [words, told])
	return true


func test_the_page_s_slots_cover_it_once() -> bool:
	for count in range(1, 8):
		var slots := ComicBook.slots_for(count)
		check_eq(slots.size(), count, "%d slots" % count)
		var area := 0.0
		for i in slots.size():
			area += slots[i].get_area()
			check(Rect2(0.0, 0.0, 1.0, 1.0).encloses(slots[i]), "%d: slot %d on the page" % [count, i])
			for j in range(i + 1, slots.size()):
				check(slots[i].intersection(slots[j]).get_area() < 0.0001, "%d: slots %d and %d apart" % [count, i, j])
		check_near(area, 1.0, "%d: the page covered" % count, 0.0001)
	return true


func test_the_camera_s_views() -> bool:
	var panel := Rect2(100.0, 50.0, 800.0, 400.0)
	var whole := ComicBook.fit(panel, ASPECT)
	check(whole.encloses(panel), "the whole panel's view holds it")
	check_near(whole.size.x / whole.size.y, ASPECT, "the page's shape", 0.0001)
	var cameras := {
		&"still": {"move": ComicBook.MOVE_STILL, "zoom": 1.0, "from": ComicBook.CENTRE, "to": ComicBook.CENTRE},
		&"push": {"move": ComicBook.MOVE_PUSH, "zoom": 1.6, "from": ComicBook.CENTRE, "to": Vector2(0.7, 0.3)},
		&"pull": {"move": ComicBook.MOVE_PULL, "zoom": 1.6, "from": Vector2(0.3, 0.6), "to": ComicBook.CENTRE},
		&"pan": {"move": ComicBook.MOVE_PAN, "zoom": 1.4, "from": Vector2(0.2, 0.5), "to": Vector2(0.8, 0.5)},
		&"snap": {"move": ComicBook.MOVE_SNAP, "zoom": 1.6, "from": ComicBook.CENTRE, "to": Vector2(0.7, 0.3)},
	}
	for move: StringName in cameras:
		for t: float in [0.0, 0.5, 1.5, 3.0]:
			var view := ComicBook.view_of(cameras[move], t, 3.0, panel, ASPECT)
			check_near(view.size.x / view.size.y, ASPECT, "%s at %.1f s: the page's shape" % [move, t], 0.0001)
			if move != &"snap":
				check(whole.grow(0.01).encloses(view), "%s at %.1f s: within the whole panel" % [move, t])
	var start := ComicBook.view_of(cameras[&"push"], 0.0, 3.0, panel, ASPECT)
	var end := ComicBook.view_of(cameras[&"push"], 3.0, 3.0, panel, ASPECT)
	check(start.is_equal_approx(whole), "push: from the whole panel")
	check_near(end.size.x, whole.size.x / 1.6, "push: to 1.6 times nearer", 0.01)
	check(end.get_center().x > whole.get_center().x and end.get_center().y < whole.get_center().y, "push: toward its point (right, up)")
	var pull_start := ComicBook.view_of(cameras[&"pull"], 0.0, 3.0, panel, ASPECT)
	var pull_end := ComicBook.view_of(cameras[&"pull"], 3.0, 3.0, panel, ASPECT)
	check_near(pull_start.size.x, whole.size.x / 1.6, "pull: from near", 0.01)
	check(pull_end.is_equal_approx(whole), "pull: to the whole panel")
	var pan_start := ComicBook.view_of(cameras[&"pan"], 0.0, 3.0, panel, ASPECT)
	var pan_end := ComicBook.view_of(cameras[&"pan"], 3.0, 3.0, panel, ASPECT)
	check_near(pan_start.size.x, pan_end.size.x, "pan: the same nearness", 0.01)
	check(pan_end.position.x > pan_start.position.x + 1.0, "pan: along, from left to right")
	check(ComicBook.view_of(cameras[&"still"], 2.0, 3.0, panel, ASPECT).is_equal_approx(whole), "still: the whole panel all along")
	var snapped := ComicBook.view_of(cameras[&"snap"], ComicBook.SNAP_SEC, 3.0, panel, ASPECT)
	check_near(snapped.size.x, whole.size.x / 1.6, "snap: near at once (%.2f s)" % ComicBook.SNAP_SEC, 0.01)
	var moved := 0.0
	for i in 20:
		var a := ComicBook.view_of(cameras[&"snap"], 1.0 + i * 0.05, 3.0, panel, ASPECT)
		moved = maxf(moved, a.position.distance_to(snapped.position))
	# Two shakes apart: twice the most of one (the waves' sum, both axes).
	check(moved > 0.5 and moved <= snapped.size.x * ComicBook.SHAKE * 3.0, "snap: then the frame shakes a little: %.2f (of a view %.0f wide)" % [moved, snapped.size.x])
	return true


func test_the_panels_come_one_by_one() -> bool:
	var data := _short(2, 1.2)
	data["pages"][0]["panels"][1]["lines"] = [{"key": "SCENE_VAN_LINE", "at": 0.2, "sec": 0.8}]
	data["pages"][0]["panels"][0]["lines"] = [{"key": "SCENE_JOB_LINE", "as": "caption", "at": 0.3}]
	data["pages"][0]["hold"] = 1.2
	var book := ComicBook.from_data(data)
	check(book.errors.is_empty(), "control: clean data %s" % [book.errors])
	var player := add_node(ComicPlayer.new()) as ComicPlayer
	var shown := [false]
	player.camera_on.connect(func() -> void: shown[0] = true)
	var ended: Array = []
	player.finished.connect(func(skipped: bool) -> void: ended.append(skipped))
	player.play(book)
	await frames(2)
	check(player.is_running() and tree.paused, "plays; the game stands")
	check(shown[0], "its page on: the world may go")
	await seconds(0.6)
	check_eq(player.panels_out(), 1, "the first panel out")
	var caption := player.page_panels()[0].find_child("Caption", true, false) as Control
	check(caption != null and caption.visible, "its caption on the panel")
	var first_view := player.view
	# Two columns: a panel narrower than the page's shape - the camera on its middle, its
	# neighbour in the frame too.
	check(first_view.get_center().x < ComicPlayer.PAGE.x * 0.5, "the camera on the first panel (left): %s" % first_view)
	await seconds(1.0)
	check_eq(player.panels_out(), 2, "then the second, the first kept")
	check(player.view.get_center().x > ComicPlayer.PAGE.x * 0.5, "the camera gone over to it (right): %s" % player.view)
	var first := player.page_panels()[0]
	check(first.modulate.r < 0.5 and first.modulate.a > 0.99, "the first dimmed, still there: %s" % first.modulate)
	check(player.page_panels()[1].modulate.r > 0.99, "the second bright")
	check_eq(player.subtitle.text, ComicBook.text_of("SCENE_VAN_LINE"), "its line a subtitle")
	await seconds(1.5)
	check(player.view.size.x > ComicPlayer.PAGE.x * 0.9, "the hold: the whole page: %s" % player.view)
	check(player.subtitle.text.is_empty(), "the line over")
	check(player.page_panels()[0].modulate.r > 0.99, "the hold: every panel bright again")
	await seconds(1.0)
	check_eq(ended, [false], "finished, not skipped")
	check(not player.is_running() and not tree.paused, "the game on again")
	check(player.dark.color.a > 0.99 and player.dark.color.r < 0.01, "ends dark (black)")
	return true


func test_a_new_page_and_a_white_start() -> bool:
	var data := _short(1, 0.8)
	data["fade_color"] = "white"
	data["pages"].append({"panels": [{"stub": "вторая страница", "sec": 0.8}]})
	var book := ComicBook.from_data(data)
	var player := add_node(ComicPlayer.new()) as ComicPlayer
	player.play(book)
	await frames(1)
	check(player.dark.color.r > 0.99 and player.dark.color.a > 0.8, "out of white")
	# Its panel 0.8 s, then the dark between pages (the next laid at its middle, 0.3 s in).
	await seconds(1.25)
	check_eq(player.page_index, 1, "the second page")
	check_eq(player.page_panels().size(), 1, "its own panels only")
	await seconds(1.5)
	check(not player.is_running(), "done")
	check(player.dark.color.r < 0.01, "into black")
	return true


func test_held_e_skips_it_a_tap_does_not() -> bool:
	var player := add_node(ComicPlayer.new()) as ComicPlayer
	player.play(ComicBook.from_data(_short(3, 10.0)))
	await frames(2)
	Input.action_press(&"interact")
	await seconds(0.5)
	Input.action_release(&"interact")
	await seconds(0.2)
	check(player.is_running() and not player.skipped, "held under 1 s: no skip")
	Input.action_press(&"interact")
	await seconds(1.2)
	Input.action_release(&"interact")
	await frames(3)
	check(player.skipped and not player.is_running(), "held 1 s: skipped")
	check(not tree.paused, "the game on again")
	return true


func test_the_gamepad_skips_it() -> bool:
	for button: int in [JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_B]:
		var player := add_node(ComicPlayer.new()) as ComicPlayer
		var keyboard := player.skip_label.text
		player.play(ComicBook.from_data(_short(3, 10.0)))
		await frames(2)
		var press := InputEventJoypadButton.new()
		press.button_index = button as JoyButton
		press.pressed = true
		Input.parse_input_event(press)
		await frames(2)
		check(player.skip_label.text != keyboard, "button %d: the hint the gamepad's: %s" % [button, player.skip_label.text])
		await seconds(1.2)
		var release := InputEventJoypadButton.new()
		release.button_index = button as JoyButton
		release.pressed = false
		Input.parse_input_event(release)
		await frames(3)
		check(player.skipped and not player.is_running(), "button %d held 1 s: skipped" % button)
		player.queue_free()
		await frames(1)
	return true


func test_its_glitch_first_and_a_skip_in_it() -> bool:
	var player := add_node(ComicPlayer.new()) as ComicPlayer
	var shown := [false]
	player.camera_on.connect(func() -> void: shown[0] = true)
	player.play(ComicBook.from_data(_short(2, 5.0, true)))
	await frames(2)
	check(player.noise.is_playing() and not shown[0], "the frame breaks up first, the page not yet")
	Input.action_press(&"interact")
	await seconds(DeathNoise.NOISE_SEC + 0.3)
	Input.action_release(&"interact")
	await frames(3)
	check(player.skipped and not player.is_running() and not shown[0], "held through the glitch: skipped, no page")
	return true


func _story_director() -> Array:
	var arena := Arena.new()
	add_node(arena)
	var player := HeroStub.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	player.add_child(health)
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	director.setup(arena, player, waves)
	return [director, director.story()]


func _skip_while(running: Callable) -> void:
	Input.action_press(&"interact")
	for i in 600:
		if not running.call():
			break
		await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(2)


func test_the_story_plays_a_breakthrough_s_comic() -> bool:
	_lay(&"the_job", _short(2, 4.0, true))
	MetaStore.set_breakthroughs(1)
	var story: StoryDirector = _story_director()[1]
	await physics_frames(2)
	var started: Array[StringName] = []
	story.scene_started.connect(func(id: StringName) -> void: started.append(id))
	var done := [false]
	var run := func() -> void:
		await story.count_pass()
		done[0] = true
	run.call()
	await seconds(DeathNoise.NOISE_SEC + 0.5)
	check_eq(started, [&"the_job"] as Array[StringName], "«Дело» started")
	check(story.comic != null and story.comic.is_running(), "as a comic")
	check(story.cutscene == null, "no scene of task 19")
	await _skip_while(func() -> bool: return not done[0])
	check(done[0] and story.comic.skipped, "skipped by holding E")
	check_eq(MetaStore.breakthroughs(), 2, "counted")
	return true


func test_no_file_or_the_knob_off_plays_the_old_scene() -> bool:
	_lay(&"the_job", _short(2, 4.0))
	Tuning.set_value(&"story/comics", 0.0)
	MetaStore.set_breakthroughs(1)
	var story: StoryDirector = _story_director()[1]
	await physics_frames(2)
	var done := [false]
	var run := func() -> void:
		await story.count_pass()
		done[0] = true
	run.call()
	await seconds(0.5)
	check(story.cutscene != null and story.comic == null, "story/comics 0: the scene of task 19")
	await _skip_while(func() -> bool: return not done[0])
	Tuning.set_value(&"story/comics", 1.0)
	# No file of «Кузов» among the fixtures: its scene of task 19.
	story = _story_director()[1]
	await physics_frames(2)
	done[0] = false
	run = func() -> void:
		await story.count_pass()
		done[0] = true
	run.call()
	await seconds(0.5)
	check(story.cutscene != null and story.comic == null, "no file: the scene of task 19")
	await _skip_while(func() -> bool: return not done[0])
	return true


func test_the_wake_s_comic_out_of_the_roof_s_white() -> bool:
	var data := _short(1, 4.0)
	data["id"] = "wake"
	data["fade_color"] = "white"
	_lay(&"wake", data)
	var story: StoryDirector = _story_director()[1]
	await physics_frames(2)
	var started: Array[StringName] = []
	story.scene_started.connect(func(id: StringName) -> void: started.append(id))
	var done := [false]
	var run := func() -> void:
		await story.play_wake()
		done[0] = true
	run.call()
	await frames(2)
	check_eq(started, [WakeScene.WAKE_ID] as Array[StringName], "the wake")
	check(story.comic != null and story.comic.dark.color.r > 0.99 and story.comic.dark.color.a > 0.8, "out of white")
	check(not story.comic.noise.is_playing(), "no static: no glitch")
	await _skip_while(func() -> bool: return not done[0])
	check(done[0], "played")
	return true


## The comics of game/story/comics (scriptwriter's) as they are: clean, their
## words in the table, a line at most, panels 2.5-4 s; the four breakthroughs
## out of the violet break-up, the wake out of white without it.
func test_the_game_s_comics_read_clean() -> bool:
	var ids: Array[StringName] = BREAKTHROUGHS.duplicate()
	ids.append_array([WakeScene.WAKE_ID, StoryDirector.STAY_ID])
	var read := 0
	for id in ids:
		if not ComicBook.exists(id):
			continue
		read += 1
		var book := ComicBook.load_id(id)
		check(book != null and book.errors.is_empty(), "%s: clean %s" % [id, book.errors if book != null else []])
		if book == null:
			continue
		check_eq(book.id, id, "%s: its id" % id)
		check(book.lines().size() <= 1, "%s: a line at most (the storyboards): %d" % [id, book.lines().size()])
		for line in book.lines():
			var text := ComicBook.text_of(str(line["key"]))
			check(text != str(line["key"]) and not text.is_empty(), "%s: «%s» in the strings table" % [id, line["key"]])
		for panel in book.panels():
			check(float(panel["sec"]) >= 2.5 - 0.001 and float(panel["sec"]) <= 4.5, "%s: a panel 2.5-4 s: %.1f" % [id, float(panel["sec"])])
			var image := str(panel["image"])
			check(image.is_empty() or ResourceLoader.exists(image), "%s: its picture there: %s" % [id, image])
		if BREAKTHROUGHS.has(id):
			check(book.glitch and book.fade_color == Color.BLACK, "%s: out of the break-up into static" % id)
		elif id == WakeScene.WAKE_ID:
			check(not book.glitch and book.fade_color == Color.WHITE, "wake: out of white, no static")
	print("    comics read: %d" % read)
	return true


## The lead and the critic on 22dd5d0: no move of the camera cuts a stand-in's
## words - in every panel of the game's comics (a stand-in's) they lie in what the
## camera sees at its nearest on it and fit their box at their size.
func test_the_stand_in_s_words_fit_what_the_camera_sees() -> bool:
	var checked := 0
	# Every panel a stand-in (their pictures of the engine left out).
	var art_was := ComicBook.art_dir
	ComicBook.art_dir = "res://no_comic_art"
	for id: StringName in [&"before_the_job", &"the_job", &"the_van", &"the_time", &"wake"]:
		var book := ComicBook.load_id(id)
		if book == null:
			continue
		var player := add_node(ComicPlayer.new()) as ComicPlayer
		await frames(1)
		player.book = book
		for page in book.pages.size():
			player.call(&"_build_page", page)
			var panels: Array = book.pages[page]["panels"]
			for index in panels.size():
				var node := player.page_panels()[index]
				var words := node.find_child("StubText", true, false) as Label
				if words == null:
					continue
				checked += 1
				var inner := words.get_parent() as Control
				var seen: Rect2 = player.call(&"_nearest_view", node, panels[index])
				var on_sheet := Rect2(node.position + inner.position + words.position, words.size)
				check(seen.grow(1.0).encloses(on_sheet), "%s %d.%d: the words in what is seen: %s in %s" % [id, page + 1, index + 1, on_sheet, seen])
				var size := words.get_theme_font_size(&"font_size")
				var tall := words.get_theme_font(&"font").get_multiline_string_size(words.text, HORIZONTAL_ALIGNMENT_CENTER, words.size.x, size).y
				check(tall <= words.size.y + 1.0, "%s %d.%d: they fit at %d: %.0f of %.0f" % [id, page + 1, index + 1, size, tall, words.size.y])
				var on_screen := size * ComicPlayer.PAGE.x / seen.size.x
				check(on_screen >= ComicPlayer.STUB_FONT.x - 1.5, "%s %d.%d: readable, %.0f px" % [id, page + 1, index + 1, on_screen])
		player.queue_free()
		await frames(1)
	ComicBook.art_dir = art_was
	check(checked >= 15, "control: the game's comics' panels as stand-ins: %d" % checked)
	print("    stand-ins checked: %d" % checked)
	return true
