## Rules §8яо.2 (task 35, the author's drop on task-34: the first shot of
## «Четвёртое измерение» in a session cost 58-117 ms, each 16-27 ms - its
## shaders compiled at the shot): the chamber warm before its first shot. At a
## room's start and as the drum changes, with the chamber in the drum, the
## room's node of drum/slowtime.gd is made now (warm(): its shaders drawn once,
## unseen); its shot then only switches it on. One under ModuleEffects (setup()).
extends Node

const SELF := preload("res://drum/slowtime_watch.gd")
const SLOWTIME := preload("res://drum/slowtime.gd")
const ID := &"slowtime"
const NAME := &"SlowtimeWatch"

var controller: DrumController
var hero: Node3D


## The watch under `parent` for `p_controller`'s drum and `p_hero` (a second
## setup() sets its own anew).
static func watch(parent: Node, p_controller: DrumController, p_hero: Node3D) -> void:
	var node := parent.get_node_or_null(NodePath(NAME)) as SELF
	if node == null:
		node = SELF.new()
		node.name = NAME
		parent.add_child(node)
	node.controller = p_controller
	node.hero = p_hero


func _ready() -> void:
	Events.tier_room_started.connect(_on_room_started)
	Events.drum_changed.connect(_on_drum_changed)


func _on_room_started(_info: Dictionary) -> void:
	check.call_deferred()


func _on_drum_changed() -> void:
	check.call_deferred()


## The room's node warm now when the drum holds the chamber.
func check() -> void:
	if not is_instance_valid(controller) or not is_instance_valid(hero) or controller.drum == null:
		return
	if controller.drum.module_ids().has(ID):
		SLOWTIME.warm(hero)
