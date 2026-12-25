## §8яд: puts a health bar (EnemyHealthBar) and the stun mark on every enemy once it is ready; bosses get
## no bar, and a warm-up's build none (its enemies under the shelter floor showed bars through it).
## Made by GameHud: the bars live where a HUD is.
class_name EnemyBars
extends Node

const NODE_NAME := "EnemyBars"
const STUN_MARK := preload("res://art/stun_mark.gd")


func _ready() -> void:
	STUN_MARK.tuned(&"fx/stun_mark")  # in F1 from the fight's start
	EnemyHealthBar.warm()
	get_tree().node_added.connect(_on_node_added)
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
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


## After the enemy's own ready (its Health, its guards): its bar, next frame's start. By its id: one freed in the
## same frame is no argument a deferred call can carry.
func _adopt(node: Node) -> void:
	_attach.call_deferred(node.get_instance_id())


func _attach(id: int) -> void:
	var enemy := instance_from_id(id) as Enemy
	if enemy != null and enemy.is_inside_tree() and not EnemyWarmup.is_warmup(enemy):
		EnemyHealthBar.attach(enemy)
		STUN_MARK.attach(enemy)
