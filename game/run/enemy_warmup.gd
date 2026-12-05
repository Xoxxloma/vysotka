## Rules §8н.6 (task 19, the frames' bench): the first enemy of a kind built in
## the middle of a fight cost a frame of half a second and more (the brute: his
## model, its textures and their mipmaps, his clips, his materials' first draw).
## A fighting room's start builds one of each kind not built yet in this run of
## the game, under the floor where the camera looks (drawn, so its materials'
## pipelines are made, hidden by the floor), stopped and out of every group (no
## one counts, aims at or hits it), for WARM_FRAMES; then it goes. The cost moves
## to the room's own build, before its fight.
class_name EnemyWarmup
extends RefCounted

const WARM_FRAMES := 2
## How deep under the floor (m) and how far apart.
const DEPTH := 4.0
const APART := 1.5

## The scenes warmed in this run of the game (by path): their resources stay
## loaded (ArtModel's cache), their pipelines made.
static var _warmed: Dictionary[String, bool] = {}


## Builds under `at` the scenes of `scenes` not warmed yet, as children of
## `parent`; they go after WARM_FRAMES drawn frames. The number built.
static func warm(parent: Node, scenes: Array[PackedScene], at: Vector3) -> int:
	var made: Array[Node3D] = []
	for packed in scenes:
		if packed == null or packed.resource_path.is_empty() or _warmed.has(packed.resource_path):
			continue
		_warmed[packed.resource_path] = true
		var node := packed.instantiate() as Node3D
		if node == null:
			continue
		node.name = "Warmup_%s" % packed.resource_path.get_file().get_basename()
		# Its own _ready runs, nothing after: no AI, no physics, no group.
		node.process_mode = Node.PROCESS_MODE_DISABLED
		parent.add_child(node)
		_leave_groups(node)
		node.global_position = at + Vector3(float(made.size()) * APART, -DEPTH, 0.0)
		made.append(node)
	if not made.is_empty():
		_free_after(parent.get_tree(), made)
	return made.size()


## True once `packed` was warmed in this run of the game.
static func is_warmed(packed: PackedScene) -> bool:
	return packed != null and _warmed.has(packed.resource_path)


static func _leave_groups(node: Node) -> void:
	var all: Array[Node] = [node]
	all.append_array(node.find_children("*", "", true, false))
	for each in all:
		for group in each.get_groups():
			if not String(group).begins_with("_"):
				each.remove_from_group(group)


static func _free_after(tree: SceneTree, made: Array[Node3D]) -> void:
	for i in WARM_FRAMES:
		await tree.process_frame
	for node in made:
		if is_instance_valid(node):
			node.queue_free()
