## Base of every enemy: body layers, Health + Hurtbox children, knockback, hit
## flash and the global Events.
##
## Subclasses steer by setting `move_velocity` in _tick() and change what death
## does in _die(). A subclass that overrides _ready() or _physics_process()
## must call super.
class_name Enemy
extends CharacterBody3D

const GROUP := &"enemies"
const FLASH_SEC := 0.08

## Mesh that flashes white when the enemy takes damage. Optional.
@export var flash_mesh: GeometryInstance3D

## Velocity the AI wants this tick (XZ only). Knockback is added on top.
var move_velocity: Vector3 = Vector3.ZERO
var health: Health
var hurtbox: Hurtbox

var _knockback: Vector3 = Vector3.ZERO
var _flash_left: float = 0.0
var _flash_material: StandardMaterial3D
var _normal_material: Material


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = Layers.ENEMY_BODY
	collision_mask = Layers.WORLD | Layers.PLAYER_BODY | Layers.ENEMY_BODY
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING

	var health_node := get_node_or_null(^"Health")
	var hurtbox_node := get_node_or_null(^"Hurtbox")
	if health_node is not Health or hurtbox_node is not Hurtbox:
		push_error("Enemy %s needs child nodes Health (Health) and Hurtbox (Hurtbox)" % get_path())
		set_physics_process(false)
		return
	health = health_node
	hurtbox = hurtbox_node
	hurtbox.health = health
	hurtbox.collision_layer = Layers.ENEMY_HURTBOX
	hurtbox.collision_mask = 0
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color.WHITE
	if flash_mesh != null:
		_normal_material = flash_mesh.material_override


func _physics_process(delta: float) -> void:
	_tick(delta)
	velocity = Vector3(move_velocity.x + _knockback.x, 0.0, move_velocity.z + _knockback.z)
	move_and_slide()
	var friction := Tuning.f(&"enemy/knockback_friction", 30.0)
	_knockback = _knockback.move_toward(Vector3.ZERO, friction * delta)
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_end_flash()


## Adds a push in m/s (flattened to XZ) that fades with `enemy/knockback_friction`.
func apply_knockback(impulse: Vector3) -> void:
	_knockback += Vector3(impulse.x, 0.0, impulse.z)


func knockback_velocity() -> Vector3:
	return _knockback


func clear_knockback() -> void:
	_knockback = Vector3.ZERO


# --- for subclasses ---------------------------------------------------------

## AI step: set `move_velocity` here. Runs every physics tick before the move.
func _tick(_delta: float) -> void:
	pass


## What death does. The default removes the enemy.
func _die(_hit: HitInfo) -> void:
	queue_free()


func _end_flash() -> void:
	_flash_left = 0.0
	if flash_mesh != null:
		flash_mesh.material_override = _normal_material


# --- internals --------------------------------------------------------------

func _on_damaged(hit: HitInfo) -> void:
	apply_knockback(hit.direction * hit.knockback)
	if flash_mesh != null:
		flash_mesh.material_override = _flash_material
		_flash_left = FLASH_SEC
	Events.enemy_hit.emit(self, hit)


func _on_died(hit: HitInfo) -> void:
	Events.enemy_died.emit(self, hit)
	_die(hit)
