## A call for a show on the stage (a boss's entrance by its BossDef, §8о.4, §8у.7, §8ф.5; §8ш.2 a resident's talk; the
## house between the tiers, docs/tasks/139_tower_between_tiers.md):
## the run makes it, sends it up (RunDirector.stage_due) and goes on by its signals; the story (StageShows) takes it and
## plays it. Taken by nobody (no story in the scene, no entrance of its boss) it passes at once (pass_by). No
## class_name: preload("res://core/stage_cue.gd").
extends RefCounted

const SELF := preload("res://core/stage_cue.gd")

## The show over: `skipped` - cut short (E held, its actor gone) or passed by unplayed. A talk's - each time it ends.
signal finished(skipped: bool)
## A talk's lines said: its deals now (§8ш.3).
signal lines_done
## A talk's line that makes it heard has passed (§8ш.2).
signal heard
## The house between the tiers is on the screen, its own pictures read: what it covers may be asked of the loader now.
signal began
## The run to a talk under way: the lines after a deal (§8ш.3: `entries`), the talk over, the talk gone with its room.
signal after_asked
signal end_asked
signal dropped

## What is called: a boss's entrance (its BossDef's `intro`: entrance()), a resident's talk (§8ш.2), the house between
## the tiers (tower()).
const ENTRANCE := &"entrance"
const TALK := &"talk"
const TOWER := &"tower"
## How a talk opens: its lines in the title's voice, its entries each by its speaker, the short lines (the entries)
## when the hero comes back after his deal.
const SAY_LINES := &"lines"
const SAY_ENTRIES := &"entries"
const SAY_AGAIN := &"again"

var kind: StringName
var hero: Node3D
## An entrance's boss: the stage plays the scene of its `intro` (BossDef; "" none - the call passes).
var boss: BossDef
## The boss's body its entrance holds, if the room has it at hand (else the entrance finds it among `waves`' enemies
## as it stands); the room's board its entrance lights (null: the entrance's own or none).
var actor: Node3D
var waves: Node
var board: Node
## An entrance's whole show (the first meeting's, §8о.4), the house's (the first time this way up); the key of the boss's line about its last fight with the hero
## or its note (§8ц.9-10, &"" - the entrance says its own) and whose it is (BossRoom.mark, with the line only).
var full: bool = true
var line: StringName = &""
var remembered: StringName = &""
## A talk: the resident's name, his portrait (&"" none), how it opens and what is said ({text, name, hero, heard,
## who} entries).
var title: String = ""
var portrait: StringName = &""
var say: StringName = SAY_LINES
var lines: Array[String] = []
var entries: Array[Dictionary] = []
## The house: the levels he goes from (0 - the shelter) and to; what says its end may come (func() -> bool) - while it
## is false, the last picture goes on (empty: nothing to wait for).
var from_level: int = 0
var to_level: int = 0
var may_end: Callable
var _taken: bool = false
var _running: Callable


func _init(p_kind: StringName) -> void:
	kind = p_kind


## A call for `p_boss`'s entrance (its BossDef's `intro`).
static func entrance(p_boss: BossDef) -> SELF:
	var cue := SELF.new(ENTRANCE)
	cue.boss = p_boss
	return cue


## A call for the house on the way from level `p_from` (0 - the shelter) up to `p_to`.
static func tower(p_from: int, p_to: int) -> SELF:
	var cue := SELF.new(TOWER)
	cue.from_level = p_from
	cue.to_level = p_to
	return cue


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


## The stage: the house is on the screen.
func begin() -> void:
	began.emit()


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


## The run to its talk: the lines after a deal.
func after(said: Array[Dictionary]) -> void:
	entries = said
	after_asked.emit()


## The run to its talk: over, nothing more said.
func end() -> void:
	end_asked.emit()


## The run to its talk: its room left, the talk goes.
func drop() -> void:
	dropped.emit()
