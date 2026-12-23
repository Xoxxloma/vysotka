## A test room thing (RoomThing): stands where its entry says, keeps the entry it was laid with.
extends RoomThing

var entry: Dictionary = {}
var laid_in: StringName = &""


func lay(layout: RoomLayout, p_entry: Dictionary) -> void:
	entry = p_entry
	laid_in = layout.id
	var at: Vector2 = p_entry.get("at", Vector2.ZERO)
	position = Vector3(at.x, 0.0, at.y)
