## Rules §8яд (the author's task 25, section 10): puts a health bar
## (EnemyHealthBar) on every enemy that comes into the tree, once it is ready -
## the bosses none, a warm-up's build none (task 27, §8: EnemyWarmup's enemies
## under the shelter's floor showed their bars through it after «Продолжить»).
## Made by GameHud: the bars are where a HUD is.
class_name EnemyBars
extends Node

const NODE_NAME := "EnemyBars"


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		_adopt(node)


func _exit_tree() -> void:
	if get_tree() != null and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is not Enemy:
		return
	if node.is_node_ready():
		_adopt(node)
	elif not node.ready.is_connected(_adopt.bind(node)):
		node.ready.connect(_adopt.bind(node), CONNECT_ONE_SHOT)


## After the enemy's own ready (its Health, its guards): its bar, next frame's start.
func _adopt(node: Node) -> void:
	_attach.call_deferred(node)


func _attach(node: Node) -> void:
	if is_instance_valid(node) and node.is_inside_tree() and node is Enemy and not EnemyWarmup.is_warmup(node):
		EnemyHealthBar.attach(node as Enemy)
