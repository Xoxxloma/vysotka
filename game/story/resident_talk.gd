## Rules §8ш.2 (task 21, idea 10): a resident's talk - his name on the plate of
## the dialogue window (TalkPanel.show_voice), his 1-2 lines typed one after another: E the rest of a line, then
## the next; after the last, lines_done (the director offers the deals). The
## line after a deal (after()): shown till E or AFTER_SEC, then finished. While
## it lasts the hero has no control. Task 37.1 (start_lines, NeighbourTalks): a
## speaker a line - the neighbour's, the queue's three, the hero's on his teal plate;
## talk_heard once E passes the line of `heard_at` (the meeting talk's last). The
## neighbours' portraits (the author 10 Dec, 407cb2ac): each line's speaker's
## (`whos`, NeighbourTalks.portrait_of) bright on the left, the hero's dimmed on the
## right - his line his bright and the neighbour's (`portrait`) dimmed, as the three's
## in the basement; one with no portrait (the stray thing) as before, a plate alone.
class_name ResidentTalk
extends Node

signal lines_done
signal finished
signal talk_heard

const CHARS_PER_SEC := 60.0
const AFTER_SEC := 3.0
## The resident's voice: plain grey letters (his light is out).
const VOICE := Color(0.78, 0.8, 0.84)

var title: String = ""
var lines: Array[String] = []
## Task 37.1: each line's speaker's plate ("" for `title`) and the hero's lines.
var names: Array[String] = []
var heroes: Array[bool] = []
## The neighbour's portrait (NeighbourTalks.portrait_of; &"" none) - his lines'
## speaker when `whos` says nobody, the listener of the hero's - and each line's.
var portrait: StringName = &""
var whos: Array[StringName] = []
## The line whose passing makes the talk heard (-1: none).
var heard_at: int = -1
var index: int = 0
var _player: Node
var _typed: float = 0.0
var _after: bool = false
var _age: float = 0.0
var _running: bool = false
var _waiting: bool = false
## Task 48.8: the frame the talk was shut in (-1 never) - the E that shut it does
## not open it again (RunDirector's EventsPart reads it).
var closed_frame: int = -1


func start(p_title: String, p_lines: Array[String], player: Node) -> void:
	title = p_title
	lines = p_lines
	names.clear()
	heroes.clear()
	whos.clear()
	heard_at = -1
	_player = player
	index = 0
	_typed = 0.0
	_age = 0.0
	_after = false
	_running = true
	_waiting = false
	_hold_hero(true)
	if lines.is_empty():
		_lines_over()
		return
	_show()


## Task 37.1: `entries` ({text, name, hero, heard}: NeighbourTalks.opening) said in
## turn, each by its speaker; then as start().
func start_lines(p_title: String, entries: Array[Dictionary], player: Node) -> void:
	var texts: Array[String] = []
	var speakers: Array[String] = []
	var hero_lines: Array[bool] = []
	var voices: Array[StringName] = []
	var last_heard := -1
	for k in entries.size():
		texts.append(String(entries[k].get("text", "")))
		voices.append(StringName(entries[k].get("who", &"")))
		speakers.append(String(entries[k].get("name", "")))
		hero_lines.append(bool(entries[k].get("hero", false)))
		if bool(entries[k].get("heard", false)):
			last_heard = k
	start(p_title, texts, player)
	names = speakers
	heroes = hero_lines
	whos = voices
	heard_at = last_heard
	if _running:
		_show()


## The line after a deal: shown, then finished. Task 48.8: his short line when the
## hero comes back after the deal, by `speaker` (his plate's name; "" the title's)
## with `who`'s portrait (&"" the neighbour's).
func after(text: String, speaker: String = "", who: StringName = &"") -> void:
	names.assign([speaker])
	heroes.clear()
	whos.assign([who])
	heard_at = -1
	lines = [text] as Array[String]
	index = 0
	_typed = 0.0
	_age = 0.0
	_after = true
	_running = true
	_waiting = false
	_hold_hero(true)
	_show()


## Task 48.8: the hero back after the deal - `line` ({text, name, who}:
## NeighbourTalks.again) said as the line after a deal, no deals after it.
func say_again(p_title: String, line: Dictionary, player: Node) -> void:
	title = p_title
	_player = player
	after(String(line.get("text", "")), String(line.get("name", "")), StringName(line.get("who", &"")))


## The talk over with nothing more said (the hero left).
func end() -> void:
	_close()
	finished.emit()


func is_running() -> bool:
	return _running


## True between the lines and the deal (the choice open).
func is_waiting() -> bool:
	return _waiting


func line() -> String:
	return lines[index] if index < lines.size() else ""


func is_typing() -> bool:
	return _typed < float(line().length())


func _process(delta: float) -> void:
	if not _running or _waiting:
		return
	_age += minf(delta, 0.1)
	if is_typing():
		_typed = minf(_typed + delta * CHARS_PER_SEC, float(line().length()))
	_show()
	# The E that began the talk is not its first.
	if _age < 0.12:
		return
	var pressed := Input.is_action_just_pressed(&"interact")
	if _after and (_age >= AFTER_SEC or pressed and not is_typing()):
		end()
		return
	if not pressed:
		return
	if is_typing():
		_typed = float(line().length())
		return
	if _after:
		return
	index += 1
	_typed = 0.0
	if heard_at >= 0 and index > heard_at:
		heard_at = -1
		talk_heard.emit()
	if index >= lines.size():
		_lines_over()


func _lines_over() -> void:
	_waiting = true
	lines_done.emit()


## The speaker of the line now: his plate's name.
func speaker() -> String:
	return names[index] if index < names.size() and not names[index].is_empty() else title


## True when the line now is the hero's.
func hero_speaks() -> bool:
	return index < heroes.size() and heroes[index]


## Whose portrait says the line now: its own, else the neighbour's.
func voice() -> StringName:
	return whos[index] if index < whos.size() and whos[index] != &"" else portrait


func _show() -> void:
	var color := Palette.HERO if hero_speaks() else VOICE
	for panel in get_tree().get_nodes_in_group(TalkPanel.GROUP):
		(panel as TalkPanel).show_voice(portrait, voice(), hero_speaks(), speaker(), line(), int(_typed) if is_typing() else -1, color)


func _close() -> void:
	if _running:
		closed_frame = Engine.get_process_frames()
	_running = false
	_waiting = false
	for panel in get_tree().get_nodes_in_group(TalkPanel.GROUP):
		(panel as TalkPanel).close()
	_hold_hero(false)


func _hold_hero(hold: bool) -> void:
	if _player != null and is_instance_valid(_player) and &"control_enabled" in _player:
		_player.set(&"control_enabled", not hold)
