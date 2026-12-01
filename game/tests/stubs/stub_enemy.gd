## Minimal enemy for tests of the systems around enemies (waves, run flow):
## it has the spawner contract and a Health child, and nothing else.
## No class_name on purpose: test files declare their own local stubs, and a
## global name would collide with them. Use preload().
extends Node3D

@export var display_name: String = "Заглушка"
@export var role: StringName = &""

var target: Node3D
var nav: RoomNav
var spawn_duration: float = -1.0
var is_elite: bool = false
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


func make_elite() -> void:
	is_elite = true


func spawn_in(duration: float) -> void:
	spawn_duration = duration


func is_active() -> bool:
	return not health.is_dead()


## A scene that instantiates one stub enemy of `p_role`.
static func make_scene(p_role: StringName = &"", shown_name: String = "Заглушка") -> PackedScene:
	var node: Node3D = new()
	node.set(&"role", p_role)
	node.set(&"display_name", shown_name)
	# The Health child is created in _init and has no owner, so only the root is packed.
	var packed := PackedScene.new()
	packed.pack(node)
	node.free()
	return packed


func _on_died(hit: HitInfo) -> void:
	Events.enemy_died.emit(self, hit)
	queue_free()
