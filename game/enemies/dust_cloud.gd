## A puff of dust where a body was struck, ran into a wall (the brute's charge,
## D-040) or a thing broke (task 5): soft round clouds - a radial gradient that
## fades to nothing at its edge - light grey and see-through, PUFFS_MIN to
## PUFFS_MAX of them, each its own size, way and life (LIFE_SEC), swelling,
## drifting apart and up, fading. No signal colour: dust is the room's, not
## the enemy's. (The lead after 5051c7d: square grey plates read as boxes.)
class_name DustCloud
extends Node3D

## The longest a puff lives; each lives LIFE_SHARE of it at least.
const SEC := 1.0
const LIFE_SHARE := 0.6
const PUFFS_MIN := 4
const PUFFS_MAX := 8
## A puff's size, m: the least and the most it starts at, and how much it swells.
const START_SIZE := Vector2(0.45, 0.95)
const SWELL := Vector2(1.8, 2.8)
## How far a puff drifts out (m over its life), and up.
const DRIFT := Vector2(0.4, 1.3)
const RISE := Vector2(0.2, 0.6)
const ALPHA := 0.55
const COLOR := Color(0.78, 0.76, 0.72)
const TEXTURE_SIZE := 64

static var _soft: GradientTexture2D

var _left: float = SEC
var _puffs: Array[MeshInstance3D] = []
## Per puff: [life, start size, swell, way out (flat), rise, alpha].
var _ways: Array[Array] = []
var _rng := RandomNumberGenerator.new()


## A cloud on the floor at `at` (flat), under `parent`; null without a parent.
static func puff(at: Vector3, parent: Node) -> DustCloud:
	if parent == null or not parent.is_inside_tree():
		return null
	var cloud := DustCloud.new()
	cloud.top_level = true
	cloud._rng.seed = hash([snappedf(at.x, 0.01), snappedf(at.z, 0.01)])
	parent.add_child(cloud)
	cloud.global_position = Vector3(at.x, 0.0, at.z)
	return cloud


## The soft round picture of a puff: white, opaque at its middle, nothing at its edge.
static func soft_texture() -> GradientTexture2D:
	if _soft == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		gradient.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.55), Color(1.0, 1.0, 1.0, 0.0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = gradient
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = TEXTURE_SIZE
		_soft.height = TEXTURE_SIZE
	return _soft


func _ready() -> void:
	var count := _rng.randi_range(PUFFS_MIN, PUFFS_MAX)
	for index in count:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.albedo_texture = soft_texture()
		material.albedo_color = Color(COLOR, ALPHA)
		material.disable_receive_shadows = true
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var mesh := MeshInstance3D.new()
		mesh.mesh = quad
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
		_puffs.append(mesh)
		var angle := TAU * (float(index) + _rng.randf_range(-0.3, 0.3)) / float(count)
		_ways.append([
			SEC * _rng.randf_range(LIFE_SHARE, 1.0),
			_rng.randf_range(START_SIZE.x, START_SIZE.y),
			_rng.randf_range(SWELL.x, SWELL.y),
			Vector3(cos(angle), 0.0, sin(angle)) * _rng.randf_range(DRIFT.x, DRIFT.y),
			_rng.randf_range(RISE.x, RISE.y),
			ALPHA * _rng.randf_range(0.7, 1.0),
		])
	_show(0.0)


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	_show(SEC - _left)


## How far the cloud has gone, 0..1.
func progress() -> float:
	return clampf(1.0 - _left / SEC, 0.0, 1.0)


## How many puffs it has.
func puff_count() -> int:
	return _puffs.size()


func _show(age: float) -> void:
	for index in _puffs.size():
		var way: Array = _ways[index]
		var done := clampf(age / float(way[0]), 0.0, 1.0)
		var out := ease(done, 0.4)
		var mesh := _puffs[index]
		mesh.visible = done < 1.0
		mesh.scale = Vector3.ONE * float(way[1]) * lerpf(1.0, float(way[2]), out)
		mesh.position = (way[3] as Vector3) * out + Vector3.UP * (0.3 + float(way[4]) * out)
		(mesh.material_override as StandardMaterial3D).albedo_color.a = float(way[5]) * pow(1.0 - done, 1.5)
