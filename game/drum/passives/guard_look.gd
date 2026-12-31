## A white line round the hero while a passive of his chamber stops the next blow at him (rules §8яяг); its owner frees it
## (drop). No class_name: preload("res://drum/passives/guard_look.gd").
extends RefCounted

const CONTOUR := preload("res://drum/passives/contour_look.gd")
const LINE_PX := 4.0
const META := &"guard_look"

var _line: Array[MeshInstance3D] = []


## Round `hero` from now, unseen till hold().
func put_on(hero: Hero) -> void:
	var look := SkinShell.look_of(hero)
	if look != null and look.has_model():
		_line = SkinShell.over(look.model, CONTOUR.line(Color.WHITE, LINE_PX), META, "Guard")
	hold(false)


func hold(on: bool) -> void:
	for shell in _line:
		if is_instance_valid(shell):
			shell.visible = on


func drop() -> void:
	for shell in _line:
		if is_instance_valid(shell):
			shell.queue_free()
	_line.clear()
