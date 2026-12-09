## The jet of a steam pipe, as steam (the critic's review of the run 1: a red
## strip with white balls read as an interface): two translucent layers of
## steam along the floor, their noise running away from the pipe, thin at the
## nozzle and widening, fading at the sides and at the far end. Steam is no
## signal (art bible §2): its white-grey is the world's; the danger is told by
## the red edge of the zone on the floor (EnvTarget's JetMark).
## Local frame as the pipe's: +Z into the room, the jet from `start` to `length`.
class_name SteamJet
extends Node3D

const COLOR := Color(0.92, 0.94, 0.96)
## Steam layers: height above the floor, share of the jet's width, flow speed (m/s).
const LAYERS: Array[Vector3] = [Vector3(0.3, 1.0, 3.2), Vector3(0.65, 0.75, 4.6)]
## Strongest alpha of the steam, at full strength.
const ALPHA := 0.7
## Seconds to reach full strength when the jet starts.
const RISE_SEC := 0.12
## Along the jet (0 nozzle .. 1 far end): its width share and its alpha.
const PROFILE: Array[Vector3] = [
	Vector3(0.0, 0.45, 0.55), Vector3(0.12, 0.6, 1.0), Vector3(0.55, 0.85, 0.9),
	Vector3(0.85, 1.0, 0.5), Vector3(1.0, 1.0, 0.0),
]

static var _noise: NoiseTexture2D

## How strong the steam is shown now, 0..1, and the share of the jet it reaches.
var strength: float = 0.0
var reach: float = 0.0
var _target_strength: float = 0.0
var _materials: Array[StandardMaterial3D] = []
var _layers: Array[MeshInstance3D] = []
var _start: float = 0.2
var _length: float = 3.0
var _width: float = 1.1


func setup(start: float, length: float, width: float) -> SteamJet:
	_start = start
	_length = length
	_width = width
	return self


func _ready() -> void:
	name = "SteamJet"
	visible = false
	for layer in LAYERS:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.vertex_color_use_as_albedo = true
		material.albedo_color = Color(COLOR, 0.0)
		material.albedo_texture = noise()
		var mesh := MeshInstance3D.new()
		mesh.name = "Layer%d" % _layers.size()
		mesh.mesh = _strip(layer.y)
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.position = Vector3(0.0, layer.x, 0.0)
		add_child(mesh)
		_layers.append(mesh)
		_materials.append(material)
	_place()


## Shows the steam at `p_strength` (0 hides it) reaching `p_reach` of the jet.
## The strength rises in RISE_SEC; it drops at once.
func show_steam(p_strength: float, p_reach: float) -> void:
	_target_strength = clampf(p_strength, 0.0, 1.0)
	if _target_strength < strength:
		strength = _target_strength
	reach = clampf(p_reach, 0.0, 1.0)
	_place()


## Sets where the jet runs (its length is tuned, it may change in a run).
func set_length(length: float) -> void:
	if not is_equal_approx(length, _length):
		_length = length
		_place()


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	strength = move_toward(strength, _target_strength, delta / RISE_SEC)
	visible = strength > 0.001 and reach > 0.001
	for index in _materials.size():
		var material := _materials[index]
		material.albedo_color = Color(COLOR, ALPHA * strength)
		# The noise runs away from the pipe: the steam flows.
		material.uv1_offset.y -= LAYERS[index].z * delta / maxf(_length, 0.1)


## The layers' alpha now (tests): ALPHA x strength.
func alpha() -> float:
	return _materials[0].albedo_color.a if not _materials.is_empty() else 0.0


## The steam's own materials (tests).
func materials() -> Array[StandardMaterial3D]:
	return _materials


func _place() -> void:
	var run := maxf((_length - _start) * reach, 0.001)
	for index in _layers.size():
		var layer := _layers[index]
		layer.position.z = _start
		layer.scale = Vector3(_width, 1.0, run)
		# The noise keeps its size whatever the jet's length.
		_materials[index].uv1_scale = Vector3(1.0, run / maxf(_width, 0.1), 1.0)


## A strip from z 0 to 1, `share` of 1 m wide, after PROFILE: alpha 0 at its sides.
static func _strip(share: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	# Across: side, inner side, inner side, side.
	var across: Array[Vector2] = [Vector2(-0.5, 0.0), Vector2(-0.22, 1.0), Vector2(0.22, 1.0), Vector2(0.5, 0.0)]
	for row in PROFILE:
		for column in across:
			vertices.append(Vector3(column.x * share * row.y, 0.0, row.x))
			colours.append(Color(1.0, 1.0, 1.0, column.y * row.z))
			uvs.append(Vector2(column.x + 0.5, row.x))
	for row in PROFILE.size() - 1:
		for column in across.size() - 1:
			var a := row * across.size() + column
			var b := a + across.size()
			indices.append_array([a, b, a + 1, a + 1, b, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The steam's noise: soft clouds, clear between them; seamless, so it can run.
static func noise() -> NoiseTexture2D:
	if _noise == null:
		var source := FastNoiseLite.new()
		source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		source.frequency = 0.025
		source.fractal_octaves = 3
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.35, 0.85])
		ramp.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 1.0)])
		_noise = NoiseTexture2D.new()
		_noise.width = 128
		_noise.height = 128
		_noise.seamless = true
		_noise.noise = source
		_noise.color_ramp = ramp
	return _noise
