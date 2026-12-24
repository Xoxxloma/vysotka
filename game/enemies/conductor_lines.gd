## What the Conductor says and when: a moment of the fight is a set of lines of the strings table (its pattern % 1,
## 2...); a moment with no line there - he is silent. A lesser moment waits its turn: it never cuts a line said now.
## No class_name: preload("res://enemies/conductor_lines.gd").
extends RefCounted

const LABEL := preload("res://art/speech_label.gd")
const SPOKEN := preload("res://text/spoken.gd")

## His usual greeting; he falls. (Of the last fight and over the hero he killed - his row's, TierDef.BOSSES.)
const MEET := &"CONDUCTOR_MEET_%d"
const FALL := &"CONDUCTOR_FALL_%d"
const TO_PODIUM := &"CONDUCTOR_PODIUM_%d"
const FORTE := &"CONDUCTOR_FORTE_%d"
const BOW := &"CONDUCTOR_BOW_%d"
## A pair put out, by its number from the top; a phase begun, by its own.
const OUT: Array[StringName] = [&"CONDUCTOR_OUT_1_%d", &"CONDUCTOR_OUT_2_%d", &"CONDUCTOR_OUT_3_%d"]
const PHASE: Dictionary[int, StringName] = {2: &"CONDUCTOR_ALLEGRO_%d", 3: &"CONDUCTOR_FINALE_%d"}
## Whose lines said last the save keeps ([talks] conductor/...).
const SAVE_WHO := &"conductor"
## A line is no wider than this (px of its font): a long one goes on to the next row up off his head.
const WIDTH := 1000.0
const LESSER: Array[StringName] = [TO_PODIUM, FORTE, BOW, &"CONDUCTOR_OUT_1_%d", &"CONDUCTOR_OUT_2_%d"]

var _label: Label3D
## Whose lines, how high his head is and how far over it they stand (m).
var _whose: Node3D
var _head: float
var _over: float
## The show's own chance: the fight's draws never hear of his lines.
var _dice := SPOKEN.dice()
var _left: float = 0.0
## Each set's line said last: not the same one twice running.
var _said: Dictionary[StringName, StringName] = {}


## Said `over` (m) above the head of `whose`, `head` (m) up.
func _init(whose: Node3D, head: float, over: float) -> void:
	_whose = whose
	_head = head
	_over = over
	_label = LABEL.make(head + over)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.width = WIDTH
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	whose.add_child(_label)


## One of the moment's lines over his head for `seconds`, not the one it brought before in this fight.
func say(moment: StringName, seconds: float) -> void:
	if _left > 0.0 and LESSER.has(moment):
		return
	var last: StringName = _said.get(moment, &"")
	var key := SPOKEN.other_than(last, LedBoard.numbered(moment), _dice)
	if key != &"":
		_said[moment] = key
		say_text(Strings.of(key), seconds)


## One of the moment's lines that comes once a fight, `what` in the save: not the last fight's. A long one stays till
## it is read.
func say_once(moment: StringName, what: String, seconds: float) -> void:
	var key := SPOKEN.next(LedBoard.numbered(moment), SAVE_WHO, what)
	if key != &"":
		say_read(Strings.of(key), seconds)


## `text` for `seconds` or as long as it takes to read.
func say_read(text_now: String, seconds: float) -> void:
	say_text(text_now, SPOKEN.seconds(text_now, seconds))


## `text` over his head for `seconds`.
func say_text(text_now: String, seconds: float) -> void:
	_label.text = text_now
	_label.visible = true
	_left = seconds
	_place()


func text() -> String:
	return _label.text if _label.visible else ""


func tick(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_place()
	if _left <= 0.0:
		_label.visible = false


## Over his head; on his podium by the far wall, with no room there, under his feet.
func _place() -> void:
	if _whose.is_inside_tree():
		var feet := _whose.global_position
		LABEL.place_clear(_label, feet + Vector3.UP * _head, _over, feet)
