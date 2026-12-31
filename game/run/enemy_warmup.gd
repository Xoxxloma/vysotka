## Rules §8н.6: a fighting room's start builds one enemy of each kind not built yet in this run
## of the game, drawn under the floor for WARM_FRAMES, in no group but their own (Groups.WARMED_BODIES) -
## a kind's first build mid-fight (model, textures, clips, first draw) costs half a second; it moves to the build.
class_name EnemyWarmup
extends RefCounted

const WARM_FRAMES := 2
## The mark of a warm-up's build - no health bar on it (EnemyBars): the bar has no depth test
## and would show through the floor above it.
## How deep under the floor (m) and how far apart.
const DEPTH := 4.0
const APART := 1.5

## The scenes warmed in this run of the game (by path): their resources stay
## loaded (ArtModel's cache), their pipelines made.
static var _warmed: Dictionary[String, bool] = {}


## Builds under `at` the scenes of `scenes` not warmed yet, as children of `parent`, one of each of a kind's models
## (CharacterVisual.models_of_kind); they go after WARM_FRAMES drawn frames. The number built.
static func warm(parent: Node, scenes: Array[PackedScene], at: Vector3) -> int:
	var made: Array[Node3D] = []
	for packed in scenes:
		if not _takes(packed):
			continue
		var models := 1
		var which := 0
		while which < models:
			var node := _build(parent, packed, which, at + Vector3(float(made.size()) * APART, -DEPTH, 0.0))
			if node == null:
				break
			models = _models_of(node)
			made.append(node)
			which += 1
	if not made.is_empty():
		_free_after(parent.get_tree(), made)
	return made.size()


## In the shelter and on the stairs: one body on a frame `idle` allows (the hero standing - a kind's frame may
## pass 33 ms, his walk would stutter), at `body` under the floor, till all are built or `alive`
## says the place is left; each marked warmed as it is built - the first fight room warms the
## rest at once, in its fade's dark (14 kinds at once cost that room's build ~0.3 s).
static func warm_idle(parent: Node, scenes: Array[PackedScene], body: Node3D, idle: Callable, alive: Callable) -> void:
	var tree := parent.get_tree()
	var made := 0
	for packed in scenes:
		if packed == null or packed.resource_path.is_empty():
			continue
		var models := 1
		var which := 0
		while which < models:
			while true:
				await tree.process_frame
				if not is_instance_valid(parent) or not parent.is_inside_tree() or not is_instance_valid(body) or not alive.call():
					return
				if idle.call():
					break
			if which == 0 and not _takes(packed):
				break
			var node := _build(parent, packed, which, body.global_position + Vector3(float(made % 4) * APART, -DEPTH, 0.0))
			if node == null:
				break
			models = _models_of(node)
			made += 1
			which += 1
			var one: Array[Node3D] = [node]
			_free_after(tree, one)


## `packed` is to be warmed now: a scene of a file, not warmed yet - marked warmed.
static func _takes(packed: PackedScene) -> bool:
	if packed == null or packed.resource_path.is_empty() or _warmed.has(packed.resource_path):
		return false
	_warmed[packed.resource_path] = true
	return true


## One body of `packed` on its kind's model `which` at `at`, its looks' own first-time work done; null for no body.
static func _build(parent: Node, packed: PackedScene, which: int, at: Vector3) -> Node3D:
	var node := packed.instantiate() as Node3D
	if node == null:
		return null
	node.name = "Warmup_%s" % packed.resource_path.get_file().get_basename()
	_mark(node)
	# Its own _ready runs, nothing after: no AI, no physics, no group.
	node.process_mode = Node.PROCESS_MODE_DISABLED
	var looks := _looks_of(node)
	for look in looks:
		look.take_model_of_kind(which)
	parent.add_child(node)
	_leave_groups(node)
	node.add_to_group(Groups.WARMED_BODIES)
	node.global_position = at
	for look in looks:
		look.warm_up()
	return node


static func _models_of(node: Node3D) -> int:
	var most := 1
	for look in _looks_of(node):
		most = maxi(most, look.models_of_kind())
	return most


static func _looks_of(node: Node3D) -> Array[CharacterVisual]:
	var out: Array[CharacterVisual] = []
	out.assign(node.find_children("*", "CharacterVisual", true, false))
	return out


## `node` is a warm-up's build (no bar, nothing over it).
static func is_warmup(node: Node) -> bool:
	return node is Actor and (node as Actor).warmup


## `node` marked a warm-up's build before its _ready (a body: Actor.warmup; the Brigade's frame asks nothing).
static func _mark(node: Node) -> void:
	if node is Actor:
		(node as Actor).warmup = true


## True once `packed` was warmed in this run of the game.
static func is_warmed(packed: PackedScene) -> bool:
	return packed != null and _warmed.has(packed.resource_path)


## Forgets the scenes warmed (by path; all of them with none given), so the next warm-up builds them again;
## the set it held before, for remember() (a test of the warm-up shares one process with the tests before it).
static func forget(paths: Array[String] = []) -> Dictionary[String, bool]:
	var held := _warmed.duplicate()
	if paths.is_empty():
		_warmed.clear()
	for path in paths:
		_warmed.erase(path)
	return held


## The scenes of `held` (forget()'s) warmed again, on top of what is warmed now.
static func remember(held: Dictionary[String, bool]) -> void:
	_warmed.merge(held, true)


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
