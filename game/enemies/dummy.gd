## Training dummy: stands still, takes hits, shows its hp and comes back at its
## spawn point so a playtest never runs out of targets.
class_name Dummy
extends Enemy

## False: the dummy is removed on death like a normal enemy.
@export var respawn: bool = true

var _spawn_position: Vector3 = Vector3.ZERO
var _respawn_left: float = 0.0

@onready var _label: Label3D = $HpLabel


func _ready() -> void:
	super._ready()
	if health == null:
		return
	_spawn_position = global_position
	health.changed.connect(_on_health_changed)
	_revive()


func _physics_process(delta: float) -> void:
	if health.is_dead():
		_respawn_left -= delta
		if _respawn_left <= 0.0:
			_revive()
		return
	super._physics_process(delta)


func _die(_hit: HitInfo) -> void:
	if not respawn:
		queue_free()
		return
	_respawn_left = Tuning.f(&"dummy/respawn_sec", 1.5)
	_end_flash()
	clear_knockback()
	visible = false
	# Off the layers: a dead dummy must not stop bullets or block movement.
	collision_layer = 0
	hurtbox.collision_layer = 0


func _revive() -> void:
	global_position = _spawn_position
	clear_knockback()
	collision_layer = Layers.ENEMY_BODY
	hurtbox.collision_layer = Layers.ENEMY_HURTBOX
	visible = true
	health.max_hp = Tuning.f(&"dummy/hp", 10.0)
	health.reset()


func _on_health_changed(hp: float, max_hp: float) -> void:
	_label.text = "%d/%d" % [ceili(hp), ceili(max_hp)]
