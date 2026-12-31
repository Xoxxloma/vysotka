## Engineering §11.2: no search of the tree in a tick - a reader keeps a group in a GroupList, which answers the
## same nodes in the same order as the tree's search at that moment: joined before the tree, joining in their
## _ready or later, leaving the tree or the group, moved in it.
extends TestCase

const HERO_STUB := preload("res://tests/stubs/hero_stub.gd")
const STUB_ENEMY := preload("res://tests/stubs/stub_enemy.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")


class JoinsInReady:
	extends "res://tests/stubs/hero_stub.gd"

	func _ready() -> void:
		add_to_group(Groups.PLAYER)


class EnemyJoinsInReady:
	extends Node

	func _ready() -> void:
		add_to_group(Groups.ENEMIES)


func _same(list: GroupList, group: StringName, label: String) -> void:
	check_eq(list.nodes(), tree.get_nodes_in_group(group), label)


func test_the_same_members_in_the_same_order_as_the_tree_s() -> bool:
	var heroes := GroupList.new(tree, Groups.PLAYER)
	var enemies := GroupList.new(tree, Groups.ENEMIES)
	var room := add_node(Node3D.new())
	var other := add_node(Node3D.new())
	_same(heroes, Groups.PLAYER, "none yet")
	var stub := HERO_STUB.new()
	stub.add_to_group(Groups.PLAYER)
	room.add_child(stub)
	_same(heroes, Groups.PLAYER, "one joined before the tree")
	other.add_child(JoinsInReady.new())
	_same(heroes, Groups.PLAYER, "one joining in its _ready")
	var creep := CREEP_SCENE.instantiate() as Node3D
	other.add_child(creep)
	var dummy := STUB_ENEMY.new()
	dummy.add_to_group(Groups.ENEMIES)
	room.add_child(dummy)
	_same(enemies, Groups.ENEMIES, "an enemy of its _ready and one joined before")
	check_eq(enemies.nodes().size(), 2, "control: both")
	room.remove_child(stub)
	other.add_child(stub)
	_same(heroes, Groups.PLAYER, "one moved under another parent: the tree's order")
	creep.remove_from_group(Groups.ENEMIES)
	_same(enemies, Groups.ENEMIES, "one out of its group in the tree")
	dummy.free()
	_same(enemies, Groups.ENEMIES, "one freed")
	check(enemies.nodes().is_empty(), "control: none left")
	check(heroes.first() == tree.get_first_node_in_group(Groups.PLAYER), "the first the tree's first")
	return true


func test_a_member_joining_or_leaving_inside_a_tick() -> bool:
	var enemies := GroupList.new(tree, Groups.ENEMIES)
	var room := add_node(Node3D.new())
	await physics_frames(1)
	var creep := CREEP_SCENE.instantiate() as Node3D
	room.add_child(creep)
	creep.set_physics_process(false)
	await physics_frames(1)
	_same(enemies, Groups.ENEMIES, "a creep of the last tick")
	creep.queue_free()
	await physics_frames(1)
	_same(enemies, Groups.ENEMIES, "gone at the tick's end")
	return true


## A node already in the tree joining later than its _ready (a decree started in the room): seen at the next read,
## and one joining as another leaves.
func test_a_member_joining_after_its_ready() -> bool:
	var decrees := GroupList.new(tree, Decree.GROUP)
	var room := add_node(Node3D.new())
	var first := Node.new()
	var second := Node.new()
	room.add_child(first)
	room.add_child(second)
	_same(decrees, Decree.GROUP, "none yet")
	second.add_to_group(Decree.GROUP)
	_same(decrees, Decree.GROUP, "one joined in the tree")
	first.add_to_group(Decree.GROUP)
	_same(decrees, Decree.GROUP, "another before it in the tree's order")
	check_eq(decrees.nodes().size(), 2, "control: both")
	second.remove_from_group(Decree.GROUP)
	var third := Node.new()
	room.add_child(third)
	third.add_to_group(Decree.GROUP)
	_same(decrees, Decree.GROUP, "one out and one in: the same count, other members")
	return true


## One leaving its group and freed as another joins after its _ready, in the same frame (an enemy dying at the
## boss as the boss's call comes in): the same count, so only the members tell - never a freed one in the answer.
func test_one_gone_and_one_come_in_the_same_frame() -> bool:
	var enemies := GroupList.new(tree, Groups.ENEMIES)
	var room := add_node(Node3D.new())
	var dying := Node.new()
	var staying := Node.new()
	room.add_child(dying)
	room.add_child(staying)
	dying.add_to_group(Groups.ENEMIES)
	staying.add_to_group(Groups.ENEMIES)
	_same(enemies, Groups.ENEMIES, "two")
	dying.remove_from_group(Groups.ENEMIES)
	room.add_child(EnemyJoinsInReady.new())
	check_eq(tree.get_node_count_in_group(Groups.ENEMIES), 2, "control: the same count")
	_same(enemies, Groups.ENEMIES, "one out of its group alive, one joined in its _ready: not the one out")
	staying.remove_from_group(Groups.ENEMIES)
	staying.free()
	room.add_child(EnemyJoinsInReady.new())
	check_eq(tree.get_node_count_in_group(Groups.ENEMIES), 2, "control: the same count again")
	_same(enemies, Groups.ENEMIES, "one out of its group and freed, one joined in its _ready: the tree's members")
	dying.queue_free()
	var wanderer := Node.new()
	room.add_child(wanderer)
	wanderer.add_to_group(Groups.ENEMIES)
	_same(enemies, Groups.ENEMIES, "three")
	wanderer.remove_from_group(Groups.ENEMIES)
	room.remove_child(wanderer)
	wanderer.add_to_group(Groups.ENEMIES)
	var late := Node.new()
	room.add_child(late)
	late.add_to_group(Groups.ENEMIES)
	_same(enemies, Groups.ENEMIES, "one out of the tree with its group again, one joined: not the one outside")
	wanderer.free()
	return true
