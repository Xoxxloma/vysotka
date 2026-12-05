## Rules §8н.7-12 (task 19): the story's run ends. RunDirector makes it (setup).
## With run/end_screen 0, at the run's end (run_ended): a death - the violet noise
## (DeathNoise) and back in the shelter with the summary over it (SummaryPlate);
## a victory the same, the first one (no breakthrough yet) after the scene
## «Перед делом» (breakthroughs 1; in the slice build its end card and the menu
## instead of the shelter). The summary crosses the scene's reload in
## `pending_summary`. With run/end_screen 1 nothing here: the end screen of before.
class_name StoryDirector
extends Node

## A scene of the story is played: `scene_id`. The slice's end: the menu next.
signal scene_started(scene_id: StringName)
signal scene_finished(scene_id: StringName)

const END_SCREEN_KEY := &"run/end_screen"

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
## The scene playing now and its set (null outside it); the slice's end card.
var cutscene: Cutscene
var scene_set: BeforeTheJob
var end_card: EndCard
var _director: RunDirector


func setup(director: RunDirector) -> void:
	_director = director
	name = "StoryDirector"
	noise = DeathNoise.new()
	add_child(noise)
	plate = SummaryPlate.new()
	add_child(plate)
	director.run_ended.connect(_on_run_ended)
	director.state_changed.connect(_on_state_changed)


static func story_ending() -> bool:
	return Tuning.f(END_SCREEN_KEY, 0.0) < 0.5


func _on_run_ended(summary: Dictionary) -> void:
	if not story_ending():
		return
	var ending := summary.duplicate()
	# Rules §8н.12: the first victory over the boss (no breakthrough yet) - the
	# scene «Перед делом», the counter to 1; a later one as a death's return.
	var breakthrough := bool(ending.get("victory", false)) and MetaStore.breakthroughs() == 0
	# The scene breaks the screen up itself (its first step).
	if not breakthrough:
		await noise.play()
	if not is_inside_tree():
		return
	if breakthrough:
		await play_before_the_job()
		MetaStore.set_breakthroughs(1)
		if not is_inside_tree():
			return
		if slice_build:
			end_card = EndCard.new()
			add_child(end_card)
			await end_card.closed
			if not menu_scene.is_empty():
				get_tree().change_scene_to_file(menu_scene)
			return
	pending_summary = ending
	_director.request_restart(true)


## Rules §8н.12: the scene «Перед делом» (BeforeTheJob) played by a Cutscene -
## the rooms, the hero and the day's lights out of it; returns when it is done
## or skipped (dark then).
func play_before_the_job() -> void:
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
	for light: Node in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		if scene_set == null or not scene_set.is_ancestor_of(light):
			(light as Node3D).visible = false
	var arena := _director.get(&"_arena") as Node3D
	if arena != null:
		arena.visible = false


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
