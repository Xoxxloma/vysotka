## One hall of a big floor: the part of a RoomLayout a group of enemies lives in.
## Metres on the XZ plane of the layout (x = world X, y = world Z).
class_name RoomHall
extends Resource

## The room template the hall was built from.
@export var template_id: StringName = &""
@export var rect: Rect2 = Rect2()
## Where the hall's enemies stand.
@export var enemy_spawns: PackedVector2Array = PackedVector2Array()
