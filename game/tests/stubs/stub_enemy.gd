## Minimal enemy for tests of the systems around enemies (waves, run flow):
## it has the spawner contract and a Health child, and nothing else.
## No class_name on purpose: test files declare their own local stubs, and a
## global name would collide with them. Use preload().
extends Node3D

var display_name: String = "Заглушка"
var target: Node3D
var nav: RoomNav
var spawn_duration: float = -1.0
var dormant: bool = false
## What wake() was called with, or -1 when it never was.
var wake_delay: float = -1.0
var health: Health


func _init() -> void:
	health = Health.new()
	health.name = "Health"
	health.max_hp = 1.0
	add_child(health)
	health.died.connect(_on_died)


func setup(p_target: Node3D, p_nav: RoomNav) -> void:
	target = p_target
	nav = p_nav


func spawn_in(duration: float) -> void:
	spawn_duration = duration


func spawn_dormant() -> void:
	dormant = true


func wake(delay_sec: float) -> void:
	if dormant:
		dormant = false
		wake_delay = delay_sec


func is_dormant() -> bool:
	return dormant


func is_active() -> bool:
	return not dormant and not health.is_dead()


## A scene that instantiates one stub enemy.
static func make_scene() -> PackedScene:
	var node: Node3D = new()
	# The Health child is created in _init and has no owner, so only the root is packed.
	var packed := PackedScene.new()
	packed.pack(node)
	node.free()
	return packed


func _on_died(hit: HitInfo) -> void:
	Events.enemy_died.emit(self, hit)
	queue_free()
