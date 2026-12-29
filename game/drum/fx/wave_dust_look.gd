## The floor under «Импульс Гарина» (rules §8яд.5в, §8яяг.8): a bank of grey dust carried out by the wave's front and
## settling, crumbs of concrete hopping as it goes under them, the floor dented behind it - all of them as far as the
## wave struck and no farther. The echo's is wider and lower, a broad white ring on its front; before it the dust at the
## spot trembles. Three meshes and three materials for every wave, made once a game: a wave is three nodes of them and
## the seconds since it went. Under the zones of danger (PRIORITY). No class_name: preload("res://drum/fx/wave_dust_look.gd").
extends RefCounted

const PIECES := preload("res://drum/fx/chamber_pieces_look.gd")
const DUST_SHADER := preload("res://drum/fx/wave_dust.gdshader")
const CRUMBS_SHADER := preload("res://drum/fx/wave_crumbs.gdshader")
const RIPPLE_SHADER := preload("res://drum/fx/wave_ripple.gdshader")
const WAVE_NAME := "FxDust"
const ECHO_NAME := "FxEchoDust"
const TREMBLE_NAME := "FxEchoDue"
## Under the enemies' red (Telegraph's 0): a zone is seen whole through the dust.
const PRIORITY := -1
const FLOOR_Y := 0.05
const PUFFS := 150
const CRUMBS := 26
const SEED := 1904
## The seconds its front runs and the last of its dust lies; the echo's.
const RUN_SEC := 0.2
const LIE_SEC := 0.8
const ECHO_RUN_SEC := 0.28
const ECHO_LIE_SEC := 0.75
## The front starts this far off the middle, m.
const FROM := 0.4
## The echo's white ring, m (the wave's own mark is FloorTraces' RING_WIDTH).
const ECHO_RING := 0.6
## Where the dust trembles before the echo, m off the spot.
const TREMBLE_FROM := 0.7
const TREMBLE_TO := 1.7
const AGE := &"age"
const WARM_DEPTH := 30.0

static var _puffs: MultiMesh
static var _crumbs: MultiMesh
static var _floor: PlaneMesh
static var _warmed: bool = false


## One wave's dust, crumbs and dent, gone by itself.
class Front:
	extends PIECES.Timed

	## Where its front stops, m off the middle.
	var reach: float = 0.0
	var _age: float = 0.0
	var _parts: Array[GeometryInstance3D] = []

	## `way`, `look`: the shaders' (wave_dust.gdshader); the parts drawn within `wide` m of the middle.
	func wear(part: GeometryInstance3D, way: Vector4, look: Vector4, wide: float) -> void:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.custom_aabb = AABB(Vector3(-wide, -0.5, -wide), Vector3(wide * 2.0, 2.0, wide * 2.0))
		part.set_instance_shader_parameter(&"way", way)
		part.set_instance_shader_parameter(&"look", look)
		part.set_instance_shader_parameter(AGE, 0.0)
		_parts.append(part)
		add_child(part)

	func _process(delta: float) -> void:
		super(delta)
		_age += delta
		for part in _parts:
			part.set_instance_shader_parameter(AGE, _age)


## The wave from `at` out to `reach` m, or (`from` past it) in to it, its front there in `seconds`.
static func roll(parent: Node, at: Vector3, reach: float, from: float = FROM, seconds: float = RUN_SEC) -> Front:
	var way := Vector4(from, reach, seconds, seconds + LIE_SEC - RUN_SEC)
	return _front(parent, at, WAVE_NAME, way, Vector4(0.42, 0.6, 1.0, 0.0), 0.0)


## The echo out to `reach` m.
static func echo(parent: Node, at: Vector3, reach: float) -> Front:
	return _front(parent, at, ECHO_NAME, Vector4(FROM, reach, ECHO_RUN_SEC, ECHO_LIE_SEC), Vector4(0.16, 0.5, 1.35, 0.0), ECHO_RING)


## The spot the echo will go from, `seconds` before it.
static func tremble(parent: Node, at: Vector3, seconds: float) -> Front:
	return _front(parent, at, TREMBLE_NAME, Vector4(TREMBLE_FROM, TREMBLE_TO, seconds, seconds), Vector4(0.1, 0.55, 0.6, 1.0), 0.0)


## Drawn once a game under the floor.
static func warm(parent: Node) -> void:
	if _warmed or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	_warmed = true
	roll(parent, Vector3.ZERO, 1.0).global_position += Vector3.DOWN * WARM_DEPTH


static func _front(parent: Node, at: Vector3, front_name: String, way: Vector4, look: Vector4, ring: float) -> Front:
	_make()
	var front := Front.new()
	front.name = front_name
	front.reach = way.y
	front.left = way.w
	front.top_level = true
	# Appears in place: interpolation would smear it from the origin.
	front.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(front)
	# Turned by its place: two waves are not one picture.
	front.global_transform = Transform3D(Basis(Vector3.UP, float(hash(at.snappedf(0.01)) % 628) * 0.01), Vector3(at.x, FLOOR_Y, at.z))
	var wide := maxf(way.x, way.y) + 0.5
	for many: MultiMesh in [_puffs, _crumbs]:
		var bits := MultiMeshInstance3D.new()
		bits.multimesh = many
		front.wear(bits, way, look, wide)
	var dent := MeshInstance3D.new()
	dent.mesh = _floor
	dent.scale = Vector3(wide, 1.0, wide)
	dent.set_instance_shader_parameter(&"ring", ring)
	front.wear(dent, way, look, 1.0)
	return front


static func _make() -> void:
	if _puffs != null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var dust := _material(DUST_SHADER)
	dust.set_shader_parameter(&"puff", PIECES.soft_particles().albedo_texture)
	var quad := QuadMesh.new()
	quad.material = dust
	_puffs = _many(quad, PUFFS, func(share: float) -> Color: return Color(TAU * share, rng.randf(), rng.randf(), rng.randf()))
	var box := BoxMesh.new()
	box.material = _material(CRUMBS_SHADER)
	_crumbs = _many(box, CRUMBS, func(share: float) -> Color: return Color(TAU * share + rng.randf(), sqrt(rng.randf_range(0.06, 0.95)), rng.randf(), rng.randf()))
	_floor = PlaneMesh.new()
	_floor.size = Vector2(2.0, 2.0)
	_floor.material = _material(RIPPLE_SHADER)


static func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = PRIORITY
	return material


## `count` of `mesh` in one, `own` (its share of the count) -> its INSTANCE_CUSTOM.
static func _many(mesh: Mesh, count: int, own: Callable) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	for index in count:
		many.set_instance_transform(index, Transform3D.IDENTITY)
		var numbers: Color = own.call(float(index) / float(count))
		many.set_instance_custom_data(index, numbers)
	return many
