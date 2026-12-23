## A room's own look over its place's (RoomLayout.look names its script by path; docs/engineering.md §14 П4): RoomLook
## makes it under the room's Look after the place's tier's light and builds it. The look of a room of its own kind
## (the auditorium's stage and hall) - the place's look and its tier's dress never ask which room it is.
class_name OwnLook
extends Node3D


## Builds the look of `layout`'s room; `geometry` the room's (its blocks, its walls).
func build(_layout: RoomLayout, _geometry: Node3D) -> void:
	pass
