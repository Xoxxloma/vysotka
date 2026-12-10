## The bottle breaks (task 4): shards of dark glass fly out and fall, and a flash
## of fire rises where it hit; a moment, then nothing. The fire that stays is
## the FirePuddle. Nothing of the gameplay: no body, no hits.
class_name BottleBurst
extends Node3D

const SHARDS := 9
const SEC := 0.5
const SHARD_SPEED := 3.2
const SHARD_RISE := 2.6
const GRAVITY := 12.0
const FLASH_GROW := 2.4
## Dark glass; the flash is the fire's warm red: a danger.
const COLOR_GLASS := Color(0.2, 0.26, 0.24)

var _left: float = SEC
var _shards: Array[MeshInstance3D] = []
var _velocities: Array[Vector3] = []
var _flash: MeshInstance3D
var _flash_material: StandardMaterial3D


## A burst at `at` (flat).
static func at_point(at: Vector3, parent: Node) -> BottleBurst:
	var burst := BottleBurst.new()
	burst.position = Vector3(at.x, 0.05, at.z)
	if parent != null:
		parent.add_child(burst)
	return burst


func _ready() -> void:
	name = "BottleBurst"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = COLOR_GLASS
	glass.metallic = 0.3
	glass.roughness = 0.2
	for i in SHARDS:
		var piece := BoxMesh.new()
		piece.size = Vector3(rng.randf_range(0.03, 0.07), 0.015, rng.randf_range(0.05, 0.11))
		piece.material = glass
		var shard := MeshInstance3D.new()
		shard.mesh = piece
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shard.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, 0.0)
		add_child(shard)
		_shards.append(shard)
		var angle := TAU * (float(i) + rng.randf() * 0.6) / SHARDS
		_velocities.append(Vector3(cos(angle), 0.0, sin(angle)) * SHARD_SPEED * rng.randf_range(0.6, 1.0) + Vector3.UP * SHARD_RISE * rng.randf_range(0.5, 1.0))
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# §7а (the lead on 35.6's frames): the fire's flash warm, not the danger's red.
	_flash_material.albedo_color = Color(FireBottle.BOTTLE_LOOK.FLASH, 0.8)
	var ball := SphereMesh.new()
	ball.radius = 0.35
	ball.height = 0.7
	ball.material = _flash_material
	_flash = MeshInstance3D.new()
	_flash.name = "Flash"
	_flash.mesh = ball
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flash)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	var done := 1.0 - _left / SEC
	for i in _shards.size():
		_velocities[i].y -= GRAVITY * delta
		var shard := _shards[i]
		shard.position += _velocities[i] * delta
		if shard.position.y < 0.0:
			shard.position.y = 0.0
			_velocities[i] = Vector3.ZERO
	_flash.scale = Vector3.ONE * (1.0 + done * FLASH_GROW)
	_flash.position.y = done * 0.6
	_flash_material.albedo_color.a = 0.8 * (1.0 - done)
