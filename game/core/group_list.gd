## A group's members for one that walks them every frame (engineering §11.2: no search of the tree in a tick).
## The group is read from the tree once and again only after the tree said it changed: a node entering the tree
## in the group or of `kind` (a member joining in its own _ready), a member leaving the tree or the group. So the
## same nodes in the same order (the tree's) as SceneTree.get_nodes_in_group at that moment. Not seen: a node
## already in the tree joining the group after its _ready - such a node joins before it enters the tree.
class_name GroupList
extends RefCounted

var _tree: SceneTree
var _group: StringName
## A member's class (a script or an engine class): one entering the tree is read again after its _ready.
var _kind: Variant
var _nodes: Array[Node] = []
var _stale: bool = true


func _init(tree: SceneTree, group: StringName, kind: Variant = null) -> void:
	_tree = tree
	_group = group
	_kind = kind
	tree.node_added.connect(_on_added)
	tree.node_removed.connect(_on_removed)


## The members now, in the tree's order (the list itself: read, not changed).
func nodes() -> Array[Node]:
	if not _stale:
		for node: Node in _nodes:
			if not node.is_in_group(_group):
				_stale = true
				break
	if _stale:
		_stale = false
		_nodes = _tree.get_nodes_in_group(_group)
	return _nodes


## The first member in the tree's order (null: none).
func first() -> Node:
	var members := nodes()
	return members[0] if not members.is_empty() else null


func _on_added(node: Node) -> void:
	if node.is_in_group(_group):
		_stale = true
	elif _kind != null and is_instance_of(node, _kind):
		_stale = true
		if not node.is_node_ready():
			node.ready.connect(_on_kind_ready, CONNECT_ONE_SHOT)


func _on_kind_ready() -> void:
	_stale = true


# A node leaving the tree is still in its groups here.
func _on_removed(node: Node) -> void:
	if not _stale and node.is_in_group(_group):
		_stale = true
