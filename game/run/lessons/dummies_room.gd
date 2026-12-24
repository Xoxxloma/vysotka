## The class's second room, the dummies: three mannequins by a wall for the strong strike to send into it, and a
## partition of the cover class - no plain punch counts on it. Done when the partition falls, by whatever felled it.
extends "res://run/lessons/mannequin_lesson.gd"

const HINT_STRIKE := &"CLASS_HINT_STRIKE"


func room() -> StringName:
	return ClassRooms.DUMMIES


func place() -> StringName:
	return &"CLASS_PLACE_DUMMIES"


func board() -> StringName:
	return &"CLASS_DUMMIES"


func begin() -> void:
	for at in ClassRooms.STANDS:
		add_mannequin(at, true).face(Vector3.RIGHT)
	Events.thing_broken.connect(_on_thing_broken)
	tell(HINT_STRIKE)


func _on_thing_broken(_thing: Node3D, break_class: StringName, _cause: StringName) -> void:
	if break_class == Breakable.COVER:
		pass_on()
