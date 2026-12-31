## The room probe's own thing (test_extension_room): a node that stands where its entry says and keeps the entry.
extends RoomThing

var entry: Dictionary = {}


func lay(_layout: RoomLayout, p_entry: Dictionary) -> void:
	entry = p_entry
	name = "ProbeThing"
	var at: Vector2 = p_entry.get("at", Vector2.ZERO)
	position = Vector3(at.x, 0.0, at.y)
