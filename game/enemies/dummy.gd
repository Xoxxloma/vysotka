## Training dummy: stands still, takes hits, shows its hp and comes back at its
## spawn point so a playtest never runs out of targets.
class_name Dummy
extends Enemy

const TUNING: Dictionary[StringName, float] = {
	&"dummy/hp": 60.0,
	&"dummy/respawn_sec": 1.5,
}

## False: the dummy is removed on death like a normal enemy.
@export var respawn: bool = true

var _spawn_position: Vector3 = Vector3.ZERO
var _respawn_left: float = 0.0

@onready var _label: Label3D = $HpLabel


func _init() -> void:
	# Its traits (Traits): the range set it where it stands.
	traits.append(Traits.FIXED_BODY)


func _ready() -> void:
	separation_enabled = false
	super._ready()
	if health == null:
		return
	_spawn_position = global_position
	health.changed.connect(_on_health_changed)
	_revive()


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if health.is_dead():
		_respawn_left -= delta
		if _respawn_left <= 0.0:
			_revive()
		return
	super._physics_process(delta)


## Never put back out of walls (EnemyUnstuck): the range set it there.
func is_fixed_body() -> bool:
	return true


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"dummy/hp")


func _die(_hit: HitInfo) -> void:
	if not respawn:
		queue_free()
		return
	_respawn_left = tune(&"dummy/respawn_sec")
	_end_flash()
	clear_knockback()
	visible = false
	# Off the layers: a dead dummy must not take hits or block movement.
	collision_layer = 0
	hurtbox.collision_layer = 0


func _revive() -> void:
	global_position = _spawn_position
	reset_physics_interpolation()
	clear_knockback()
	collision_layer = Layers.ENEMY_BODY
	hurtbox.collision_layer = Layers.ENEMY_HURTBOX
	visible = true
	health.max_hp = _max_hp()
	health.reset()


func _on_health_changed(hp: float, max_hp: float) -> void:
	_label.text = "%d/%d" % [ceili(hp), ceili(max_hp)]
