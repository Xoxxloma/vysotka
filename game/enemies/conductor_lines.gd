## What the Conductor says and when: a moment of the fight is a set of lines of the strings table (its pattern % 1,
## 2...); a moment with no line there - he is silent. A lesser moment waits its turn: it never cuts a line said now.
## No class_name: preload("res://enemies/conductor_lines.gd").
extends RefCounted

const LABEL := preload("res://art/speech_label.gd")

## His greeting: the first meeting, the last fight with him lost by the hero, won by him.
const MEET := &"CONDUCTOR_MEET_%d"
const MEET_LOST := &"CONDUCTOR_MEET_LOST_%d"
const MEET_WON := &"CONDUCTOR_MEET_WON_%d"
## He killed the hero; he falls himself.
const KILL := &"CONDUCTOR_KILL_%d"
const FALL := &"CONDUCTOR_FALL_%d"
const TO_PODIUM := &"CONDUCTOR_PODIUM_%d"
const FORTE := &"CONDUCTOR_FORTE_%d"
const BOW := &"CONDUCTOR_BOW_%d"
## A pair put out, by its number from the top; a phase begun, by its own.
const OUT: Array[StringName] = [&"CONDUCTOR_OUT_1_%d", &"CONDUCTOR_OUT_2_%d", &"CONDUCTOR_OUT_3_%d"]
const PHASE: Dictionary[int, StringName] = {2: &"CONDUCTOR_ALLEGRO_%d", 3: &"CONDUCTOR_FINALE_%d"}
const LESSER: Array[StringName] = [TO_PODIUM, FORTE, BOW, &"CONDUCTOR_OUT_1_%d", &"CONDUCTOR_OUT_2_%d"]

var _label: Label3D
var _rng: RandomNumberGenerator
var _left: float = 0.0
## Each set's line said last: not the same one twice running.
var _said: Dictionary[StringName, StringName] = {}


## Said over `over`, `height` (m) above the floor.
func _init(over: Node3D, rng: RandomNumberGenerator, height: float) -> void:
	_label = LABEL.make(height)
	over.add_child(_label)
	_rng = rng


## One of the moment's lines over his head for `seconds`.
func say(moment: StringName, seconds: float) -> void:
	if _left > 0.0 and LESSER.has(moment):
		return
	var keys := LedBoard.numbered(moment)
	if keys.is_empty():
		return
	if keys.size() > 1:
		keys.erase(_said.get(moment, &""))
	var key := keys[_rng.randi_range(0, keys.size() - 1)]
	_said[moment] = key
	_label.text = Strings.of(key)
	_label.visible = true
	_left = seconds


func text() -> String:
	return _label.text if _label.visible else ""


func tick(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		_label.visible = false
