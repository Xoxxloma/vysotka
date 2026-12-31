## A group's members for one that walks them every frame (engineering §11.2: no search of the tree in a tick).
## The group is read from the tree once and again only after it changed. Each read checks the list against the
## tree without a search: every member still alive, in the tree and in the group, and the group's count the list's
## (the tree's own number). Both hold only for the same set: a member gone (freed, out of the tree or the group)
## fails the first, one come in (in its _ready or later, as another goes in the same frame) the second. A node
## entering the tree in the group marks the list too (one come back under another parent: the tree's new order).
## So the same nodes in the same order (the tree's) as SceneTree.get_nodes_in_group at that moment, never a freed
## one. The lists of one group are one list, and one watch of the tree serves every group (a fight keeps a hundred
## readers: a watch each woke them all at every node that came in). Not seen: a member moved among its siblings
## (move_child) - the old order till the next re-read.
class_name GroupList
extends RefCounted


## What the readers of one group share: its members as last read, whether they must be read again.
class Shared:
	extends RefCounted

	var nodes: Array[Node] = []
	var stale: bool = true


## The tree's groups read by someone, and the one watch of the tree.
class Watch:
	extends RefCounted

	var tree: SceneTree
	var groups: Dictionary[StringName, Shared] = {}

	func _init(watched: SceneTree) -> void:
		tree = watched
		tree.node_added.connect(_on_added)

	func _on_added(node: Node) -> void:
		for group in node.get_groups():
			if groups.has(group):
				groups[group].stale = true


## Kept for the tree in play.
static var _cache: Watch

var _tree: SceneTree
var _group: StringName
var _shared: Shared


func _init(tree: SceneTree, group: StringName) -> void:
	_tree = tree
	_group = group
	if _cache == null or _cache.tree != tree:
		_cache = Watch.new(tree)
	if not _cache.groups.has(group):
		_cache.groups[group] = Shared.new()
	_shared = _cache.groups[group]


## The members now, in the tree's order (the list itself: read, not changed).
func nodes() -> Array[Node]:
	if not _shared.stale and _tree.get_node_count_in_group(_group) != _shared.nodes.size():
		_shared.stale = true
	if not _shared.stale:
		# Untyped: a freed member read into a Node is itself an error.
		for member: Variant in _shared.nodes:
			if not is_instance_valid(member) or not (member as Node).is_inside_tree() or not (member as Node).is_in_group(_group):
				_shared.stale = true
				break
	if _shared.stale:
		_shared.stale = false
		_shared.nodes = _tree.get_nodes_in_group(_group)
	return _shared.nodes


## The first member in the tree's order (null: none).
func first() -> Node:
	var members := nodes()
	return members[0] if not members.is_empty() else null
