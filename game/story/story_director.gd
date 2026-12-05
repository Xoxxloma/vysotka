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

var noise: DeathNoise
var plate: SummaryPlate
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
	await noise.play()
	if not is_inside_tree():
		return
	pending_summary = ending
	_director.request_restart(true)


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
