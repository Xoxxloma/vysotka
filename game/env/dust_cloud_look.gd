## A puff of dust where a body was struck, ran into a wall (D-040) or a thing broke: soft round light-grey
## clouds, PUFFS_MIN to PUFFS_MAX, each swelling, drifting apart and up, fading over LIFE_SEC. No signal colour:
## dust is the room's. Soft gradients, since square plates read as boxes. One quad and one material a colour for every
## puff of the game, each fading by its instance's transparency: nothing is made or compiled in a fight (engineering
## §11.1) - a crowd pushed into itself raises a dozen clouds in one tick.
class_name DustCloud
extends Node3D

const WARMING := preload("res://core/warming.gd")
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
## How deep under the floor the first cloud is drawn before a fight (m).
const WARM_DEPTH := 4.0

static var _soft: GradientTexture2D
static var _quad: QuadMesh
static var _looks: Dictionary[Color, StandardMaterial3D] = {}

var _left: float = SEC
var _puffs: Array[MeshInstance3D] = []
## Per puff: [life, start size, swell, way out (flat), rise, its share of the look's alpha].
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


## The game's first cloud, under the floor below `at`, as a fighting room starts: its shader is made there. Left to the
## first body struck into another, it held that frame for 0.13 s (engineering §11.1).
static func warm(parent: Node, at: Vector3) -> void:
	if _quad != null or not WARMING.has_use():
		return
	var cloud := puff(at, parent)
	if cloud != null:
		cloud.global_position.y = at.y - WARM_DEPTH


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


## The one material of the puffs of `color` (its alpha a fresh puff's).
static func look(color: Color = Color(COLOR, ALPHA)) -> StandardMaterial3D:
	if not _looks.has(color):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.albedo_texture = soft_texture()
		material.albedo_color = color
		material.disable_receive_shadows = true
		_looks[color] = material
	return _looks[color]


static func quad() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
	return _quad


func _ready() -> void:
	var count := _rng.randi_range(PUFFS_MIN, PUFFS_MAX)
	for index in count:
		var mesh := MeshInstance3D.new()
		mesh.mesh = quad()
		mesh.material_override = look()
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
			_rng.randf_range(0.7, 1.0),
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
		mesh.transparency = 1.0 - float(way[5]) * pow(1.0 - done, 1.5)
