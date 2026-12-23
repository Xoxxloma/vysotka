## A thing of a room that is a node of its own (docs/engineering.md §14 П4): its layout lays it by kind into
## RoomLayout.things, RoomThings names its script by that kind, and the room's builder makes one per entry - set by
## lay() from its entry, then put under the room's geometry. Its rules and its look are its own: the builder knows
## none of them, the layout only its entry.
class_name RoomThing
extends Node3D


## Sets the thing from `entry` (one of its kind's in `layout`.things) before it goes into the room.
func lay(_layout: RoomLayout, _entry: Dictionary) -> void:
	pass
