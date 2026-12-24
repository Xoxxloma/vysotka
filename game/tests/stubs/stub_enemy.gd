## Minimal enemy for tests of the systems around enemies (waves, run flow): an Actor (core/actor.gd) with the
## spawner contract and a Health child, nothing else - no Enemy, so no system takes it for one. No class_name:
## test files declare their own local stubs, use preload().
extends Actor

var target: Node3D
var nav: RoomNav
var spawn_duration: float = -1.0
## Still coming in (an enemy on its way is not active yet).
var on_its_way: bool = false


func _init() -> void:
	# Its name and role are the Actor's (display_name, role); the stand-in's own name.
	display_name = "Заглушка"
	health = Health.new()
	health.name = "Health"
	health.max_hp = 1.0
	add_child(health)
	health.died.connect(_on_died)


## The stand-in's role packs with its scene (make_scene): the Actor's role is no stored property.
func _get_property_list() -> Array[Dictionary]:
	return [{"name": "role", "type": TYPE_STRING_NAME, "usage": PROPERTY_USAGE_STORAGE}]


func setup(p_target: Node3D, p_nav: RoomNav) -> void:
	target = p_target
	nav = p_nav


func make_elite() -> void:
	is_elite = true


func spawn_in(duration: float) -> void:
	spawn_duration = duration


func is_active() -> bool:
	return not health.is_dead() and not on_its_way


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
