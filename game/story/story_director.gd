## Rules §8н.7-12 (task 19): the story's run ends. RunDirector makes it (setup).
## With run/end_screen 0, at the run's end (run_ended): a death - the noise of static
## (DeathNoise) and back in the shelter with the summary over it (SummaryPlate);
## a victory the same, the first one (no breakthrough yet) after the scene
## «Перед делом» (breakthroughs 1; in the slice build its end card and the menu
## instead of the shelter). The summary crosses the scene's reload in
## `pending_summary`. With run/end_screen 1 nothing here: the end screen of before.
## The author's plan 26, А2: the breakthroughs, the wake and the stay as comics
## (ComicPlayer, their ComicBook's file) with story/comics 1; 0, or no file, the
## scenes of task 19 (Cutscene) - the old tests.
class_name StoryDirector
extends Node

## A scene of the story is played: `scene_id`. The slice's end: the menu next.
signal scene_started(scene_id: StringName)
signal scene_finished(scene_id: StringName)
## Rules §8х.1 (task 21, idea 7): a pass counted - breakthrough `n` shown.
signal pass_counted(n: int)
## Rules §8х.4 (slice C): the choice is due on the roof (RoofChoice listens).
signal choice_due

## §8х.1: what the next pass brings.
const PASS_SCENE := &"scene"
const PASS_CHOICE := &"choice"
const PASS_NONE := &"none"

const END_SCREEN_KEY := &"run/end_screen"
## Plan 26, А2: 1 the comics; 0 the scenes on the engine of task 19.
const COMICS_KEY := &"story/comics"
## Plan 26, А2: «остаться» as a comic too (if its file is there).
const STAY_ID := &"stay"
## §8яд.7: the story's director in the scene (FightCursor finds it here).
const GROUP := &"story_director"

## The summary of the run that ended, for the shelter the reload builds.
static var pending_summary: Dictionary = {}
## Rules §8н.12: the slice build (the export's feature `slice`) - after the
## scene its end card and the menu; a test may set it.
static var slice_build: bool = OS.has_feature("slice")
## Where the slice's end card leads: the main menu (game-developer2's boot); "" stays
## (a test).
static var menu_scene: String = Boot.SCENE

var noise: DeathNoise
var plate: SummaryPlate
## §8х.4-6 (slice C): the roof's choice; the credits after «очнуться».
var roof_choice: RoofChoice
var credits: CreditsRoll
## The scene playing now and its set (null outside it); the slice's end card.
var cutscene: Cutscene
var scene_set: BeforeTheJob
## Plan 26, А2: the comic playing now (null outside it).
var comic: ComicPlayer
## Task 27 §3: the lights _hide_world hid (_show_world puts them back).
var _hidden_lights: Array[Node] = []
var end_card: EndCard
## §8яд.7 (the critic): the scene or comic playing now (scene_started, till its
## scene_finished); &"" outside one. FightCursor draws nothing over a film.
var playing: StringName = &""
var _director: RunDirector


func _init() -> void:
	# §8яд.7: found by FightCursor; what plays kept as it starts and ends.
	add_to_group(GROUP)
	scene_started.connect(func(id: StringName) -> void: playing = id)
	scene_finished.connect(func(_id: StringName) -> void: playing = &"")


func setup(director: RunDirector) -> void:
	_director = director
	name = "StoryDirector"
	noise = DeathNoise.new()
	add_child(noise)
	plate = SummaryPlate.new()
	add_child(plate)
	director.run_ended.connect(_on_run_ended)
	director.state_changed.connect(_on_state_changed)
	# Rules §8х (task 21): the roof's core down (game-developer's, §8ф.4) - a pass.
	director.core_fell.connect(_on_core_fell)
	# §8х.4 (slice C): the choice on the roof, its ways opened as it is due.
	roof_choice = RoofChoice.new()
	roof_choice.name = "RoofChoice"
	add_child(roof_choice)
	choice_due.connect(_open_choice)
	roof_choice.decided.connect(_on_choice_decided)


## §8яд.7: a film of the story on the screen now - a comic or a scene (playing),
## a death's decay (DeathNoise), the credits.
func in_film() -> bool:
	if playing != &"":
		return true
	if noise != null and noise.is_playing():
		return true
	return credits != null and is_instance_valid(credits) and credits.is_running()


## Rules §8х.1 with §8яг.1 (225a740, the author: «прорыв это ПРОХОД ВСЕЙ
## ИГРЫ»): what the next pass brings - a breakthrough's scene (1: «Перед делом»,
## 2-4 their own), the choice on the fifth, nothing once an ending is chosen.
static func next_pass() -> StringName:
	if not MetaStore.ending().is_empty():
		return PASS_NONE
	if MetaStore.breakthroughs() >= MetaStore.BREAKTHROUGHS_MAX:
		return PASS_CHOICE
	return PASS_SCENE


## The roof's core down: a breakthrough's scene (the run held - hold_roof right
## in the signal, before RunDirector's time starts - then won with
## finish_roof(&"scene"): the noise, the shelter, the three's after<N>) or the
## choice. Before breakthrough 1 nothing: the roof's time wins the run and its
## end plays «Перед делом» (§8н.12). With run/end_screen 1 nothing (the end
## screen of before: the soak bot, the tests).
func _on_core_fell(_info: Dictionary) -> void:
	if not story_ending():
		return
	match next_pass():
		PASS_SCENE:
			_director.hold_roof()
			var first := MetaStore.breakthroughs() == 0
			await count_pass()
			if not is_inside_tree():
				return
			# §8н.15б with §8яг.5: the slice's «to be continued» after the first pass.
			if first and slice_build:
				end_card = EndCard.new()
				add_child(end_card)
				await end_card.closed
				if not menu_scene.is_empty():
					get_tree().change_scene_to_file(menu_scene)
				return
			_director.finish_roof(PASS_SCENE)
		PASS_CHOICE:
			# Held only for a choice to make (RoofChoice, slice C): without one
			# the run is won by the roof's time.
			if choice_due.get_connections().is_empty():
				return
			_director.hold_roof()
			choice_due.emit()


## §8х.4: the choice due - its two ways open on the roof.
func _open_choice() -> void:
	roof_choice.begin(_director.get(&"_player") as Node3D, _director.get(&"_arena") as Node3D, _director.roof_spots())


## §8х.5-6: a way taken (the ending saved) - the run won with it (finish_roof):
## _on_run_ended plays what follows.
func _on_choice_decided(end: StringName) -> void:
	_director.finish_roof(end)


## §8х.1-2, §8х.7 (F1 «засчитать прохождение»): the next breakthrough's scene
## played and counted (+1) - §8яг.3: the first «Перед делом», then back to the
## basement; nothing past the fourth (the choice's own).
func count_pass() -> void:
	var shown := MetaStore.breakthroughs() + 1
	if shown < 1 or shown > MetaStore.BREAKTHROUGHS_MAX:
		return
	if shown == 1:
		await play_before_the_job()
	else:
		await play_breakthrough(shown)
	MetaStore.set_breakthroughs(shown)
	pass_counted.emit(shown)


## §8х.7 F1 «засчитать прохождение»: the pass without a run - the scene, then
## the shelter again (as after a death's noise).
func count_pass_now() -> void:
	if next_pass() != PASS_SCENE:
		return
	await count_pass()
	if is_inside_tree():
		_director.request_restart(true)


## §8х.7 F1 «выбор: остаться» without a run: the ending, the shelter.
func choose_stay_now() -> void:
	MetaStore.set_ending(MetaStore.ENDING_STAY)
	if is_inside_tree():
		_director.request_restart(true)


## §8х.7 F1 «выбор: очнуться» without a run: the ending, the wake, the credits,
## the menu.
func choose_wake_now() -> void:
	MetaStore.set_ending(MetaStore.ENDING_WAKE)
	await _wake_to_the_menu()


## §8х.5: «очнуться» played - the wake (out of white), the credits, the menu
## (menu_scene; "" stays: a test).
func _wake_to_the_menu() -> void:
	await play_wake()
	if not is_inside_tree():
		return
	await play_credits()
	if is_inside_tree() and not menu_scene.is_empty():
		get_tree().change_scene_to_file(menu_scene)


## §8х.5: the wake (WakeScene) played by a Cutscene out of white - its comic
## (plan 26, А2) where there is one.
func play_wake() -> void:
	if await play_comic(WakeScene.WAKE_ID, roof_choice.end_flood):
		return
	scene_started.emit(WakeScene.WAKE_ID)
	plate.close()
	_hide_interface()
	scene_set = WakeScene.new()
	add_child(scene_set)
	cutscene = Cutscene.new()
	cutscene.name = "Cutscene"
	add_child(cutscene)
	# Out of the roof's white flood: the scene's own white over it first.
	cutscene.dark.color = Color(1.0, 1.0, 1.0, 1.0)
	roof_choice.end_flood()
	noise.rect.visible = false
	cutscene.camera_on.connect(_hide_world, CONNECT_ONE_SHOT)
	await cutscene.play(scene_set.steps(), scene_set.camera, scene_set.actors)
	scene_finished.emit(WakeScene.WAKE_ID)


## §8х.5: the credits (CreditsRoll), then they are gone.
func play_credits() -> void:
	credits = CreditsRoll.new()
	credits.name = "Credits"
	add_child(credits)
	await credits.play()


## §8х.2: breakthrough `n`'s scene (BreakthroughScenes) played by a Cutscene -
## its comic (plan 26, А2) where there is one.
func play_breakthrough(n: int) -> void:
	if await play_comic(BreakthroughScenes.id_of(n)):
		return
	var made := BreakthroughScenes.make(n)
	if made == null:
		return
	var id: StringName = made.get_meta(&"scene_id", &"")
	scene_started.emit(id)
	plate.close()
	_hide_interface()
	scene_set = made as BeforeTheJob
	add_child(made)
	cutscene = Cutscene.new()
	cutscene.name = "Cutscene"
	add_child(cutscene)
	noise.rect.visible = false
	cutscene.camera_on.connect(_hide_world, CONNECT_ONE_SHOT)
	await cutscene.play(BreakthroughScenes.steps_of(made), made.get(&"camera"), made.get(&"actors"))
	scene_finished.emit(id)


## Task 27 §1, §3 (the author): the intro comic - a new game's first start,
## before he comes to in the shelter: the scriptwriter's Г, «intro_d» (task 49.3,
## the author: the city only, no hero on its pictures), 12 panels; story/intro_comic
## 0 none, else on (task 32, T3: the rejected A and B removed; C, «intro_c», kept
## till the author sees Г with its pictures); seen once a save (the save's [story]
## intro_seen), again from the main menu (MainMenu.press_intro).
const INTRO_KEY := &"story/intro_comic"
const INTRO_ID := &"intro_d"
const INTRO_DEFAULT := 1.0
const INTRO_SEEN := "intro_seen"


## The intro's comic now (INTRO_ID while story/intro_comic is on); &"" none.
static func intro_id() -> StringName:
	return INTRO_ID if Tuning.f(INTRO_KEY, INTRO_DEFAULT) >= 0.5 else &""


## True when the intro may play: the comics on, its file there.
static func intro_playable() -> bool:
	var id := intro_id()
	return id != &"" and comics_on() and ComicBook.exists(id)


## True when a run starting now plays the intro first: a new game's (no
## return yet), not seen in this save.
static func intro_due() -> bool:
	return intro_playable() and not MetaStore.has_returned() and not MetaStore.story_flag(INTRO_SEEN)


## Task 27 §3: the intro played over the shelter just built - the world and the
## interface back after it, the shelter coming up out of its black; marked seen.
## True when it played.
func play_intro() -> bool:
	var id := intro_id()
	if not await play_comic(id):
		return false
	MetaStore.set_story_flag(INTRO_SEEN, true)
	if is_instance_valid(comic):
		comic.queue_free()
	comic = null
	_show_world()
	var overlay := _director.get_parent().get(&"overlay") as CanvasLayer if _director != null and _director.get_parent() != null else null
	if overlay != null:
		overlay.visible = true
		var hud: Variant = overlay.get(&"hud")
		if hud is CanvasItem:
			(hud as CanvasItem).visible = true
	noise.rect.visible = true
	noise.material.set_shader_parameter(&"dark", 1.0)
	noise.material.set_shader_parameter(&"amount", 0.0)
	noise.lift()
	return true


## Plan 26, А2: true when the comics are on (story/comics 1).
static func comics_on() -> bool:
	return Tuning.f(COMICS_KEY, 1.0) >= 0.5


## Plan 26, А2: the comic `id` played (ComicPlayer) - the interface gone, the
## world hidden once its page is on, `covered` called once the screen is
## covered in its colour (the wake's white over the roof's flood); true when it
## played, false (nothing done) with the comics off or no file of it.
func play_comic(id: StringName, covered: Callable = Callable()) -> bool:
	if id == &"" or not comics_on() or not ComicBook.exists(id):
		return false
	var book := ComicBook.load_id(id)
	if book == null or book.pages.is_empty():
		return false
	scene_started.emit(id)
	plate.close()
	_hide_interface()
	scene_set = null
	comic = ComicPlayer.new()
	comic.name = "Comic"
	add_child(comic)
	if not book.glitch:
		comic.cover(book.fade_color)
	if covered.is_valid():
		covered.call()
	noise.rect.visible = false
	comic.camera_on.connect(_hide_world, CONNECT_ONE_SHOT)
	await comic.play(book)
	scene_finished.emit(id)
	return true


func _hide_interface() -> void:
	var overlay := _director.get_parent().get(&"overlay") as CanvasLayer if _director != null and _director.get_parent() != null else null
	if overlay != null:
		overlay.visible = false
		var hud: Variant = overlay.get(&"hud")
		if hud is CanvasItem:
			(hud as CanvasItem).visible = false


static func story_ending() -> bool:
	return Tuning.f(END_SCREEN_KEY, 0.0) < 0.5


func _on_run_ended(summary: Dictionary) -> void:
	# Rules §8яе.0: the Host's arena (run/start_at_host) - its end screen, no shelter.
	if not story_ending() or bool(summary.get("host", false)):
		return
	var ending := summary.duplicate()
	# Task 55: the trophies' slots as the run ended, for the plate (the reload empties the drum).
	preload("res://ui/trophy_slots.gd").into_summary(ending, get_tree())
	# §8х.5-6 (slice C): the roof's choice ended the run.
	match _director.roof_end():
		RoofChoice.WAKE:
			await _wake_to_the_menu()
			return
		RoofChoice.STAY:
			# Plan 26, А2: its comic first, where there is one.
			await play_comic(STAY_ID)
			if not is_inside_tree():
				return
			# Down the hatch: the dark, no noise of static (no death), the shelter
			# - the three's `stay` first (Dialogues), the summary over it.
			noise.rect.visible = true
			noise.material.set_shader_parameter(&"dark", 1.0)
			noise.material.set_shader_parameter(&"amount", 0.0)
			pending_summary = ending
			_director.request_restart(true)
			return
	# Rules §8яг.2 (225a740): no breakthrough for a victory over a boss - the
	# Trio's always leads on; a breakthrough is the roof core's fall (the pass,
	# _on_core_fell: «Перед делом» the first). An end as a death's return.
	await noise.play()
	if not is_inside_tree():
		return
	pending_summary = ending
	_director.request_restart(true)


## Rules §8н.12: the scene «Перед делом» (BeforeTheJob) played by a Cutscene -
## the rooms, the hero and the day's lights out of it; returns when it is done
## or skipped (dark then).
func play_before_the_job() -> void:
	# Plan 26, А2: its comic where there is one.
	if await play_comic(BeforeTheJob.ID):
		return
	scene_started.emit(BeforeTheJob.ID)
	plate.close()
	# §8н.10: no interface of the game under it.
	var overlay := _director.get_parent().get(&"overlay") as CanvasLayer if _director.get_parent() != null else null
	if overlay != null:
		overlay.visible = false
		var hud: Variant = overlay.get(&"hud")
		if hud is CanvasItem:
			(hud as CanvasItem).visible = false
	scene_set = BeforeTheJob.new()
	add_child(scene_set)
	cutscene = Cutscene.new()
	cutscene.name = "Cutscene"
	add_child(cutscene)
	noise.rect.visible = false
	cutscene.camera_on.connect(_hide_world, CONNECT_ONE_SHOT)
	await cutscene.play(scene_set.steps(), scene_set.camera, scene_set.actors)
	scene_finished.emit(BeforeTheJob.ID)


## The rooms and the day's lights out of the scene's yard once its camera is on.
func _hide_world() -> void:
	_hidden_lights.clear()
	for light: Node in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		if scene_set == null or not scene_set.is_ancestor_of(light):
			if (light as Node3D).visible:
				_hidden_lights.append(light)
			(light as Node3D).visible = false
	var arena := _director.get(&"_arena") as Node3D
	if arena != null:
		arena.visible = false


## Task 27 §3: the world _hide_world hid shown again (the intro goes on into the game).
func _show_world() -> void:
	for light in _hidden_lights:
		if is_instance_valid(light):
			(light as Node3D).visible = true
	_hidden_lights.clear()
	var arena := _director.get(&"_arena") as Node3D if _director != null else null
	if arena != null:
		arena.visible = true


func _on_state_changed(state: RunDirector.State) -> void:
	if state != RunDirector.State.BASEMENT or pending_summary.is_empty():
		return
	var summary := pending_summary
	pending_summary = {}
	# The shelter built under the dark: it comes up, the summary over it.
	noise.rect.visible = true
	noise.material.set_shader_parameter(&"dark", 1.0)
	noise.material.set_shader_parameter(&"amount", 0.0)
	plate.show_summary(summary)
	noise.lift()
