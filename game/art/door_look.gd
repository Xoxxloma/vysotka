## A door of the run in the look of the gutted flat (D-037): while the door is
## closed, a pair of worn iron leaves (the models of the workers' tier) fills
## its doorway; once it opens they are gone and the lit doorway with its sign
## («ОТДЫХ», «БОЙ», «ДАЛЬШЕ») shows as before. It only draws: the door, its
## trigger and its sign are the Door's own. Hangs under the Door it dresses.
class_name DoorLook
extends Node3D

const NAME := "Look"
## The models of the leaves, by the door's place in the room: worn, then wrecked.
const MODELS: Array[String] = ["door_iron_worn", "door_iron_wrecked"]
## The leaves stand just in front of the lit panel of the door.
const LEAF_DEPTH := 0.12
const LEAF_FRONT := 0.18

var door: Door
var _leaves: Node3D


## Dresses `door`, the `index`-th door of its room. False, and nothing added,
## without the models.
static func dress(door: Door, index: int) -> bool:
	var model := MODELS[index % MODELS.size()]
	var scene := ObstacleLook.scene_of(model)
	if scene == null:
		return false
	var look := DoorLook.new()
	look.name = NAME
	look.door = door
	look._leaves = Node3D.new()
	look._leaves.name = "Leaves"
	look.add_child(look._leaves)
	var box := ObstacleLook.bounds_of(model)
	var width := Door.WIDTH * 0.5
	var size := Vector3(width / maxf(box.size.x, 0.001), Door.HEIGHT / maxf(box.size.y, 0.001), LEAF_DEPTH / maxf(box.size.z, 0.001))
	# Two leaves meeting in the middle, the same way round (a mirrored one turns
	# its faces inside out and goes dark).
	for side: float in [-1.0, 1.0]:
		var leaf := scene.instantiate() as Node3D
		leaf.name = "LeafLeft" if side < 0.0 else "LeafRight"
		leaf.scale = size
		leaf.position = Vector3(
			side * width * 0.5 - box.get_center().x * size.x,
			-box.position.y * size.y,
			LEAF_FRONT + LEAF_DEPTH * 0.5 - box.get_center().z * size.z
		)
		look._leaves.add_child(leaf)
	door.add_child(look)
	look._update()
	return true


func _process(_delta: float) -> void:
	_update()


## True while the leaves stand in the doorway.
func is_shut() -> bool:
	return _leaves.visible


func _update() -> void:
	if is_instance_valid(door):
		_leaves.visible = not door.is_open()
