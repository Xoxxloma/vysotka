## Acceptance, task 27 sections 1 and 3 (the intro comic; game-developer's slice 5, the scriptwriter's
## game/story/comics/intro_c.json - its variants A and B dropped in task 32 T3): by the task.
##   - 6-9 panels on 2-3 pages; a caption of the monologue one or two a panel at most; till the art
##     grey panels with the description's text (each panel its stub); every caption's key in the table;
##   - «Новая игра»: the comic, then the basement - the hero there under it; the skip (holding E) ends
##     it into the basement too; once seen, a new run does not play it again;
##   - seen again from the menu (MainMenu.press_intro): over the menu, the menu there after it.
## The knob story/intro_comic: 1 the comic (variant C, the author's pick), 0 none (task 32 T3).
## PENDING till `func play_intro(` (game-developer's StoryDirector) is in the code.
extends "res://tests/qa/qa_base.gd"

const COMICS := "res://story/comics/%s.json"
## Rules 8як.10 (7c6bbbf, the author's pick; the task's 6-9 on 2-3 were the old storyboard): variant C,
## intro_c, 12 panels on 4 pages, ~1.5 min, one caption a panel of 1-2 long phrases. Task 49 (8885b38d,
## the author: the city only): variant Г, intro_d, the one played (story/intro_comic 1) - 12 panels on
## 4 pages, ~2 min; 49.P2 (a40279a2): played as a film, its end 121.5 s on the comic's clock.
const VARIANTS: Array[String] = ["intro_d"]
const PANELS := Vector2i(12, 12)
const PAGES := Vector2i(4, 4)
const CAPTIONS_MAX := 2
## ~2 min: the panels' seconds together; the film's end.
const LENGTH := Vector2(100.0, 140.0)
const FILM_END := 121.5
## A new game with the story on, the comics on, the run opening in the basement (the knob at its default).
const NEW_GAME := {&"story/intro": 1.0, &"story/comics": 1.0, &"run/basement": 1.0, &"run/structure": 1.0, &"run/end_screen": 0.0}
## The comics' skip held (Cutscene.HOLD_SEC 1 s) and a little more.
const HOLD := 1.4


func _strings() -> Dictionary:
	var out := {}
	var file := FileAccess.open("res://text/strings.csv", FileAccess.READ)
	if file == null:
		return out
	file.get_csv_line()
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() >= 2 and not row[0].is_empty():
			out[row[0]] = row[1]
	return out


func _comic() -> Node:
	for node in tree.get_nodes_in_group(&"comics"):
		if node.has_method(&"is_running") and bool(node.call(&"is_running")):
			return node
	return null


func _meta_fresh(tag: String) -> void:
	MetaStore.path = qa_meta_path(tag)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))


func _meta_done() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## §1: the intro 12 panels on 4 pages (§8як.10), at most two captions a panel, a grey panel's text
## while there is no art, every caption's key in strings.csv with its Russian; ~2 min, its film too.
func test_the_intro_6_to_9_panels_on_2_to_3_pages() -> bool:
	var strings := _strings()
	for id in VARIANTS:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(COMICS % id))
		check(parsed is Dictionary, "§1 %s.json read" % id)
		if not (parsed is Dictionary):
			continue
		var pages: Array = (parsed as Dictionary).get("pages", [])
		var panels := 0
		var seconds := 0.0
		for page: Variant in pages:
			for panel: Variant in (page as Dictionary).get("panels", []):
				panels += 1
				var data := panel as Dictionary
				seconds += float(data.get("sec", 0.0))
				check(not String(data.get("stub", "")).strip_edges().is_empty() or data.has("art"), "§3 %s: a panel with its description till the art (a grey panel)" % id)
				var captions := 0
				for line: Variant in data.get("lines", []):
					var key := String((line as Dictionary).get("key", ""))
					if String((line as Dictionary).get("as", "")) == "caption":
						captions += 1
					check(strings.has(key) and not String(strings[key]).strip_edges().is_empty(), "§1 %s: the line %s in strings.csv with its Russian" % [id, key])
				check(captions <= CAPTIONS_MAX, "§1 %s: one or two captions a panel: %d" % [id, captions])
		check(pages.size() >= PAGES.x and pages.size() <= PAGES.y, "§8як.10 %s: 4 pages: %d" % [id, pages.size()])
		check(panels >= PANELS.x and panels <= PANELS.y, "§8як.10 %s: 12 panels: %d" % [id, panels])
		check(seconds >= LENGTH.x and seconds <= LENGTH.y, "§8як.10 %s: ~2 min: %.1f s" % [id, seconds])
		var film: Variant = (parsed as Dictionary).get("film", null)
		check(film is Dictionary and is_equal_approx(float((film as Dictionary).get("end", 0.0)), FILM_END), "§8як.10 (49.P2) %s: a film to %.1f s: %s" % [id, FILM_END, (film as Dictionary).get("end", "none") if film is Dictionary else "no film"])
	return true


## §1, §3: a new game - the comic over everything, the hero in the basement under it; held E skips
## it into the basement; seen once, the next run opens without it.
func test_a_new_game_plays_the_intro_then_the_basement() -> bool:
	_meta_fresh("intro27")
	await start_main(27701, NEW_GAME)
	await physics_frames(5)
	var comic := _comic()
	check(comic != null, "§3 «Новая игра»: the intro's comic plays")
	check(bool(director.call(&"in_basement")), "§1 under it the hero already in the basement")
	if comic != null:
		hold(&"interact")
		await game_seconds(HOLD)
		release(&"interact")
		await game_seconds(0.5)
		check(_comic() == null, "§1 holding E skips the comic")
		check(bool(director.call(&"in_basement")), "§1 after the comic - the basement")
	await finish()
	await start_main(27702, NEW_GAME)
	await physics_frames(5)
	check(_comic() == null, "§3 the intro seen once: the next run opens without it")
	await finish()
	_meta_done()
	return true
