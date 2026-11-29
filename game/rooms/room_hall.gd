## One hall of a big floor: where it lies in the composed layout and where its
## group of enemies stands. Coordinates are those of the whole floor.
class_name RoomHall
extends Resource

const ROOM := &"room"
const HALL := &"hall"
const STAIRS := &"stairs"
const LIFT := &"lift"

@export var template_id: StringName
@export var rect: Rect2
@export var enemy_spawns: PackedVector2Array = PackedVector2Array()
## What the plan of the floor calls this place. Empty on a floor made of room templates.
@export var title: String = ""
## What kind of place it is (ROOM, HALL, STAIRS, LIFT): the floor tint and the light follow it.
@export var kind: StringName = HALL
