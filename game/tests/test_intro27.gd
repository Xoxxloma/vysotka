## Task 27 §1, §3, slice 5: the intro comic (the scriptwriter's «intro_d», the
## author's version Г of task 49.3 - story/intro_comic on; A and B removed in task
## 32, T3; C kept till the author sees Г with its pictures) on
## the comics' player: a new game's first start plays it over the shelter, then
## the shelter comes up (the world and the interface back, the game running),
## seen once a save; held E skips it into the shelter too; the main menu's
## «Вступление» plays it again over the menu.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")


func pinned() -> Dictionary:
	# The comics on (TestCase pins them off: the old tests see no «Вступление»).
	return {&"run/basement": 1.0, &"story/intro": 1.0, &"story/comics": 1.0, &"run/structure": 1.0, &"run/end_screen": 0.0, &"meta/shop": 0.0}


func cleanup() -> void:
	tree.paused = false
	super.cleanup()


func _until(done: Callable, most: float) -> bool:
	var waited := 0.0
	while not done.call() and waited < most:
		await frames(1)
		waited += 1.0 / 60.0
	return done.call()


func test_the_intro_is_the_author_s_version_d() -> bool:
	check_eq(StoryDirector.intro_id(), &"intro_d", "§1 task 49.3: the author's version Г by default")
	check(StoryDirector.intro_playable(), "its file there, the comics on")
	var book := ComicBook.load_id(StoryDirector.intro_id())
	check(book != null and not book.pages.is_empty(), "control: the book")
	if book == null:
		return true
	var panels := 0
	for page in book.pages:
		panels += (page.get("panels", []) as Array).size()
	check(book.pages.size() >= 2 and panels >= 6, "its pages %d, panels %d" % [book.pages.size(), panels])
	return true


func test_a_new_game_plays_it_then_the_shelter_once() -> bool:
	check(not MetaStore.has_returned() and not MetaStore.story_flag(StoryDirector.INTRO_SEEN), "control: a new game's save")
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2705)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	var director: RunDirector = scene.get(&"director")
	var story := director.story()
	check(await _until(func() -> bool: return story.comic != null and story.comic.is_running(), 3.0), "§3 «Новая игра»: the intro plays")
	if story.comic == null:
		return true
	check_eq(story.comic.book.id, &"intro_d", "the author's version Г")
	check(director.in_basement(), "over the shelter (built under it)")
	check(tree.paused, "the game stands under it")
	# Held E skips it (the comics' way): into the shelter.
	story.comic.skipped = true
	check(await _until(func() -> bool: return story.comic == null, 3.0), "§3 skipped: over")
	await frames(3)
	check(not tree.paused, "§3 the game on")
	check(director.in_basement(), "§1 it ends in the shelter")
	var arena := director.get(&"_arena") as Node3D
	check(arena != null and arena.visible, "the world back")
	var overlay := scene.get(&"overlay") as CanvasLayer
	check(overlay != null and overlay.visible, "the interface back")
	check(MetaStore.story_flag(StoryDirector.INTRO_SEEN), "seen: kept in the save")
	# A start again (the save the same): no intro.
	scene.queue_free()
	await frames(3)
	var again := MAIN_SCENE.instantiate()
	add_node(again)
	await frames(30)
	var second: StoryDirector = (again.get(&"director") as RunDirector).story()
	check(second.comic == null or not second.comic.is_running(), "§3 once a save")
	return true


func test_the_menu_plays_it_again() -> bool:
	var menu := MainMenu.new()
	add_node(menu)
	await frames(2)
	menu.show_menu()
	await frames(1)
	var names: Array[String] = []
	for button in menu.buttons():
		names.append(String(button.name))
	check(names.has("Intro"), "§3 «Вступление» in the menu: %s" % [names])
	menu.press_intro()
	await frames(2)
	check(menu.intro != null and menu.intro.is_running(), "§3 the intro again over the menu")
	if menu.intro != null:
		check_eq(menu.intro.book.id, StoryDirector.intro_id(), "the same comic")
		menu.intro.skipped = true
	check(await _until(func() -> bool: return menu.intro == null, 3.0), "skipped: over")
	await frames(2)
	check(menu.is_shown() and not tree.paused, "the menu back")
	return true
