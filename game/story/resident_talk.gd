## Rules §8ш.2 (task 21, idea 10): a resident's talk - his name on the plate of
## the dialogue window, no portrait (TalkPanel.show_speaker with a speaker who
## has none), his 1-2 lines typed one after another: E the rest of a line, then
## the next; after the last, lines_done (the director offers the deals). The
## line after a deal (after()): shown till E or AFTER_SEC, then finished. While
## it lasts the hero has no control.
class_name ResidentTalk
extends Node

signal lines_done
signal finished

const WHO := &"resident"
const CHARS_PER_SEC := 60.0
const AFTER_SEC := 3.0
## The resident's voice: plain grey letters (his light is out).
const VOICE := Color(0.78, 0.8, 0.84)

var title: String = ""
var lines: Array[String] = []
var index: int = 0
var _player: Node
var _typed: float = 0.0
var _after: bool = false
var _age: float = 0.0
var _running: bool = false
var _waiting: bool = false


func start(p_title: String, p_lines: Array[String], player: Node) -> void:
	title = p_title
	lines = p_lines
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


## The line after a deal: shown, then finished.
func after(text: String) -> void:
	lines = [text] as Array[String]
	index = 0
	_typed = 0.0
	_age = 0.0
	_after = true
	_running = true
	_waiting = false
	_hold_hero(true)
	_show()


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
	if index >= lines.size():
		_lines_over()


func _lines_over() -> void:
	_waiting = true
	lines_done.emit()


func _show() -> void:
	for panel in get_tree().get_nodes_in_group(TalkPanel.GROUP):
		(panel as TalkPanel).show_speaker(WHO, title, line(), int(_typed) if is_typing() else -1, "", VOICE)


func _close() -> void:
	_running = false
	_waiting = false
	for panel in get_tree().get_nodes_in_group(TalkPanel.GROUP):
		(panel as TalkPanel).close()
	_hold_hero(false)


func _hold_hero(hold: bool) -> void:
	if _player != null and is_instance_valid(_player) and &"control_enabled" in _player:
		_player.set(&"control_enabled", not hold)
