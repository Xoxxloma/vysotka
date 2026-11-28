## Base class for test files. The runner picks up every res://tests/**/test_*.gd
## that extends TestCase and calls each method named test_*.
##
## Rules:
##  - a test method ends with `return true` (a test that dies on a runtime error
##    returns null and is reported as failed);
##  - use check*/ helpers, never bare assert();
##  - add nodes with add_node() so they are freed after the test.
class_name TestCase
extends RefCounted

var tree: SceneTree
var failures: PackedStringArray = []
var checks: int = 0

var _nodes: Array[Node] = []


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)


func check_eq(actual: Variant, expected: Variant, label: String) -> void:
	checks += 1
	if actual != expected:
		failures.append("%s: expected %s, got %s" % [label, expected, actual])


func check_near(actual: float, expected: float, label: String, eps: float = 0.001) -> void:
	checks += 1
	if absf(actual - expected) > eps:
		failures.append("%s: expected %s +- %s, got %s" % [label, expected, eps, actual])


## Adds a node under the root and frees it when the test ends.
func add_node(node: Node) -> Node:
	_nodes.append(node)
	tree.root.add_child(node)
	return node


func frames(count: int = 1) -> void:
	for i in count:
		await tree.process_frame


func physics_frames(count: int = 1) -> void:
	for i in count:
		await tree.physics_frame


func seconds(duration: float) -> void:
	await tree.create_timer(duration, true, true).timeout


## Called by the runner after every test.
func cleanup() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
	failures = PackedStringArray()
	checks = 0
