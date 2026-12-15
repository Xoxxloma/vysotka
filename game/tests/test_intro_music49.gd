## Task 49 (the lead; the author chose the track, 0b97017b; its dark loop a27170e9, the
## author: «тёмный»): the prologue's music - game/audio/music/intro_theme.mp3, cut to
## the intro comic intro_d (panel 6, the catastrophe, at 50.5 s): its first big hit in
## panel 6, its final hit with panel 12; 121.5 s, once. On at full from the comic's first panel, by the comic's clock (played from it
## again once they part by 0.1 s); held E skips the comic and takes the track out over
## 1.5 s; after it the basement's shelter_calm as before; the menu's theme going over
## 1.5 s under it as before; as loud as the menu's theme (music/intro_lufs -18).
## The director is stepped by hand (its own frames off); the comic's seconds by its
## advance() where they are counted.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
## The track's cut (the lead's build, .logs/lead/music49/intro_theme_dark.json): panel
## 6 at 50.5 s, its first big hit, its final hit; its length.
const PANEL_6_AT := 50.5
const FIRST_HIT := 50.99
const HIT_AT := 117.5
const LENGTH := 121.5
## Where they fall in the comic (its page, the panel on it): panel 6, panel 12.
const CATASTROPHE := Vector2i(1, 2)
const LAST := Vector2i(3, 2)
const SYNC := 0.1
const STEP := 1.0 / 60.0


func pinned() -> Dictionary:
	# The comics on (TestCase pins them off), a new game's run into the basement.
	return {&"run/basement": 1.0, &"story/intro": 1.0, &"story/comics": 1.0, &"run/structure": 1.0, &"run/end_screen": 0.0, &"meta/shop": 0.0}


func cleanup() -> void:
	Input.action_release(&"interact")
	tree.paused = false
	super.cleanup()


func _music() -> MusicDirector:
	var music := add_node(MusicDirector.new()) as MusicDirector
	music.set_process(false)
	return music


func _step(music: MusicDirector, seconds: float) -> void:
	music.call(&"_process", seconds)


func _until(done: Callable, most: float) -> bool:
	var waited := 0.0
	while not done.call() and waited < most:
		await frames(1)
		waited += STEP
	return done.call()


func test_the_track_is_the_prologue_s_own_once_as_loud_as_the_menu_s() -> bool:
	check(MusicDirector.is_there(MusicDirector.INTRO), "49 intro_theme.mp3 in the game")
	check_eq(MusicDirector.COMIC_TRACKS.get(StoryDirector.INTRO_ID, &""), MusicDirector.INTRO, "the prologue's comic's own")
	var stream := load(MusicDirector.DIR % MusicDirector.INTRO) as AudioStreamMP3
	check(stream != null and not stream.loop, "once, not looped")
	if stream != null:
		check_near(stream.get_length(), LENGTH, "121.5 s", 0.1)
	check_near(MusicDirector.tuned(&"music/intro_lufs"), -18.0, "music/intro_lufs -18, the menu's", 0.0001)
	var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
	check(own.has(MusicDirector.INTRO), "measured (tools/audio/levels.py --write)")
	check_near(float(own.get(MusicDirector.INTRO, 0.0)) + MusicDirector.level_db(MusicDirector.INTRO), -18.0, "brought to -18 LUFS from its own", 0.01)
	return true


## The comic stepped through by hand: the moment each panel came (Vector2i(page,
## panel) -> its clock), till it ends.
func _panels_met(comic: ComicPlayer, music: MusicDirector) -> Dictionary:
	var met := {}
	while comic.is_running() and comic.clock() < LENGTH + 5.0:
		comic.advance(STEP)
		_step(music, STEP)
		var at := Vector2i(comic.page_index, comic.panel_index)
		if comic.panel_index >= 0 and not met.has(at):
			met[at] = comic.clock()
	return met


func test_it_starts_on_the_first_panel_and_panel_6_meets_its_dark_part() -> bool:
	var music := _music()
	var book := ComicBook.load_id(StoryDirector.INTRO_ID)
	check(book != null and book.pages.size() == 4, "control: intro_d, 4 pages")
	if book == null or book.pages.size() != 4:
		return true
	var comic := add_node(ComicPlayer.new()) as ComicPlayer
	comic.cover(book.fade_color)
	await frames(1)
	_step(music, STEP)
	check(music.player_of(MusicDirector.INTRO) == null, "control: before the comic no track")
	comic.play(book)
	check_near(comic.clock(), 0.0, "control: its first panel out (no glitch before it)", 0.0001)
	_step(music, STEP)
	check_eq(music.playing(), MusicDirector.INTRO, "49 the track with the first panel")
	check_near(music.fade_of(MusicDirector.INTRO), 1.0, "at full at once - no come-in", 0.0001)
	var player := music.player_of(MusicDirector.INTRO)
	check(player != null and player.bus == AudioBuses.MUSIC, "on the Music bus")
	if player != null:
		check_near(player.volume_db, MusicDirector.level_db(MusicDirector.INTRO), "at its level", 0.01)
	var met := _panels_met(comic, music)
	check(met.has(CATASTROPHE) and met.has(LAST), "control: panels 6 and 12 came: %s" % [met.keys()])
	if not met.has(CATASTROPHE) or not met.has(LAST):
		return true
	var six: float = met[CATASTROPHE]
	check(absf(six - PANEL_6_AT) <= SYNC, "49 panel 6 where the track has it, %.1f s: %.2f s" % [PANEL_6_AT, six])
	var six_sec := float((book.pages[1]["panels"] as Array)[2]["sec"])
	check(FIRST_HIT >= six - SYNC and FIRST_HIT < six + six_sec, "49 the first big hit %.2f s on panel 6 (%.2f-%.2f s)" % [FIRST_HIT, six, six + six_sec])
	var twelve: float = met[LAST]
	var last_sec := float((book.pages[3]["panels"] as Array)[2]["sec"])
	check(HIT_AT >= twelve - SYNC and HIT_AT < twelve + last_sec, "49 the final hit %.2f s with panel 12 (%.2f-%.2f s)" % [HIT_AT, twelve, twelve + last_sec])
	var dark_from := twelve + last_sec + float(book.pages[3]["hold"])
	check(absf(dark_from - LENGTH) <= SYNC, "the track over as the comic goes dark: %.2f s" % dark_from)
	await frames(3)
	check(not tree.paused, "control: the comic over")
	return true


func test_the_track_follows_the_comic_s_clock() -> bool:
	check_near(MusicDirector.SYNC_SEC, SYNC, "49 0.1 s apart at most", 0.0001)
	check_eq(MusicDirector.resync(30.0, 30.05, LENGTH), -1.0, "within it: plays on")
	check_eq(MusicDirector.resync(30.0, 30.3, LENGTH), 30.3, "behind (a long frame): from the comic's clock")
	check_eq(MusicDirector.resync(30.3, 30.0, LENGTH), 30.0, "ahead the same")
	check_eq(MusicDirector.resync(-1.0, 12.0, LENGTH), 12.0, "stopped with the comic on: from its clock")
	check_eq(MusicDirector.resync(-1.0, LENGTH + 0.5, LENGTH), -1.0, "past its end: nothing")
	return true


func test_held_e_takes_it_out_in_1_5_s_then_the_basement_s() -> bool:
	check(not MetaStore.has_returned() and not MetaStore.story_flag(StoryDirector.INTRO_SEEN), "control: a new game's save")
	(load("res://main.gd") as GDScript).set(&"pending_seed", 4901)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	var music := _music()
	await frames(5)
	var director: RunDirector = scene.get(&"director")
	var story := director.story()
	check(await _until(func() -> bool: return story.comic != null and story.comic.is_running(), 3.0), "control: «Новая игра» plays the prologue")
	if story.comic == null:
		return true
	_step(music, STEP)
	check_eq(music.playing(), MusicDirector.INTRO, "49 the prologue's track over the shelter")
	var comic := story.comic
	Input.action_press(&"interact")
	check(await _until(func() -> bool: return not is_instance_valid(comic) or comic.skipped, Cutscene.HOLD_SEC + 1.0), "control: held E skips it")
	Input.action_release(&"interact")
	_step(music, 0.75)
	check(music.playing() != MusicDirector.INTRO, "49 skipped: the track going")
	check_near(music.fade_of(MusicDirector.INTRO), 0.5, "out over 1.5 s: half at 0.75 s", 0.02)
	_step(music, 0.8)
	check(music.player_of(MusicDirector.INTRO) == null, "gone")
	check(await _until(func() -> bool: return story.comic == null, 3.0), "control: the comic over")
	await frames(3)
	_step(music, STEP)
	check(director.in_basement(), "control: in the shelter")
	check_eq(music.playing(), MusicDirector.SHELTER, "49 after it the basement's shelter_calm, as before")
	return true


func test_from_the_menu_its_theme_goes_under_it_and_comes_back() -> bool:
	var music := _music()
	var menu := add_node(MainMenu.new()) as MainMenu
	await frames(2)
	menu.show_menu()
	_step(music, 2.0)
	check_eq(music.playing(), MusicDirector.MENU, "control: the menu's theme")
	menu.press_intro()
	await frames(2)
	check(menu.intro != null and menu.intro.is_running(), "control: «Вступление» plays")
	_step(music, 0.75)
	check_eq(music.playing(), MusicDirector.INTRO, "49 the prologue's track over the menu")
	check_near(music.fade_of(MusicDirector.INTRO), 1.0, "at full", 0.0001)
	check_near(music.fade_of(MusicDirector.MENU), 1.0 - 0.75 / MusicDirector.MENU_OUT_SEC, "the theme out over 1.5 s, as before", 0.01)
	if menu.intro != null:
		menu.intro.skipped = true
	check(await _until(func() -> bool: return menu.intro == null, 3.0), "control: skipped, over")
	_step(music, 0.1)
	check_eq(music.playing(), MusicDirector.MENU, "the menu back: its theme")
	return true
