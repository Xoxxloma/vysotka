## A call for a show on the stage (§8о.4, §8у.7, §8ф.5 the entrances, §8ш.2 a resident's talk): the run makes it,
## sends it up (RunDirector.stage_due) and goes on by its signals; the story (StoryDirector) takes it and plays it.
## Taken by nobody (no story in the scene) it passes at once (pass_by). No class_name: preload("res://core/stage_cue.gd").
extends RefCounted

## The show over: `skipped` - cut short (E held, its actor gone) or passed by unplayed. A talk's - each time it ends.
signal finished(skipped: bool)
## A talk's lines said: its deals now (§8ш.3).
signal lines_done
## A talk's line that makes it heard has passed (§8ш.2).
signal heard
## The run to a talk under way: the line after a deal (§8ш.3), the talk over, the talk gone with its room.
signal after_asked(text: String)
signal end_asked
signal dropped

## What is called: the Trio's entrance (§8о.4), the Brigade's (§8у.7), the roof's (§8ф.5), a resident's talk (§8ш.2).
const TRIO := &"trio"
const BRIGADE := &"brigade"
const ROOF := &"roof"
const TALK := &"talk"
## How a talk opens: its lines in the title's voice, its entries each by its speaker, the short line after a deal.
const SAY_LINES := &"lines"
const SAY_ENTRIES := &"entries"
const SAY_AGAIN := &"again"

var kind: StringName
var hero: Node3D
## The Brigade, the roof's core (the Trio's entrance finds her among `waves`' enemies as she stands).
var actor: Node3D
var waves: Node
## The roof's spire board.
var board: Node
## The Trio's whole round of heads (§8о.4); the head the house remembers (§8ц.2, &"" none).
var full: bool = true
var remembered: StringName = &""
## A talk: the resident's name, his portrait (&"" none), how it opens and what is said ({text, name, hero, heard,
## who} entries; {text, name, who} the line again).
var title: String = ""
var portrait: StringName = &""
var say: StringName = SAY_LINES
var lines: Array[String] = []
var entries: Array[Dictionary] = []
var again: Dictionary = {}
var _taken: bool = false
var _running: Callable


func _init(p_kind: StringName) -> void:
	kind = p_kind


## The stage plays it; `running` tells while it plays.
func take(running: Callable) -> void:
	_taken = true
	_running = running


func taken() -> bool:
	return _taken


## True while its show plays.
func is_running() -> bool:
	if not _taken or not _running.is_valid():
		return false
	var on: bool = _running.call()
	return on


## The stage: the show is over.
func done(skipped: bool) -> void:
	finished.emit(skipped)


## The stage: a talk's lines said (its deals now).
func say_done() -> void:
	lines_done.emit()


## The stage: a talk's line that makes it heard has passed.
func hear() -> void:
	heard.emit()


## Taken by nobody: as if played at once - a talk's deals offered (none after the short line again), then over.
func pass_by() -> void:
	if kind == TALK and say != SAY_AGAIN:
		lines_done.emit()
	finished.emit(true)


## The run to its talk: the line after a deal.
func after(text: String) -> void:
	after_asked.emit(text)


## The run to its talk: over, nothing more said.
func end() -> void:
	end_asked.emit()


## The run to its talk: its room left, the talk goes.
func drop() -> void:
	dropped.emit()
