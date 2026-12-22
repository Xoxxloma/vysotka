## What a body of the fight may ask of the room's sound (docs/engineering.md §1.1): a sound by its name - the
## 8-bit synth's stand-ins (§13.9), its books kept. AudioDirector (audio/) is it; a boss or the Brigade finds it
## in the tree by this contract and never names the director above them.
## No class_name: preload("res://core/room_sound.gd").
extends Node

const ROOM_SOUND := preload("res://core/room_sound.gd")


## The room's sound under `root`: the first in the tree's order, null with none.
static func find_in(root: Node) -> Node:
	for node in root.find_children("*", "Node", true, false):
		if node is ROOM_SOUND:
			return node
	return null


## Plays `sound`; false when it is not played (silent, unknown, the same sound this frame).
func play(_sound: StringName) -> bool:
	return false
