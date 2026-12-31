## The pneumatic post's clear tubes with capsules running in them (docs/levels/tier3.md §1.6, §4): add the tubes of a
## thing, commit them - the glass one mesh, the capsules one MultiMesh moved by their shader. No class_name: preload it.
extends RefCounted

const PARTS := preload("res://art/service_parts.gd")
const GLASS := preload("res://art/postal_glass.gdshader")
const CAPSULE := preload("res://art/postal_capsule.gdshader")
## A steel ring every this far along a tube; how far it stands out of the glass, how long it is.
const RING_EVERY := 2.0
const RING_OUT := 0.025
const RING_LONG := 0.07
## A capsule fills this share of its tube, is this many of its radii long; one about every this far.
const CAPSULE_FILL := 0.68
const CAPSULE_LONG := 2.6
const CAPSULE_EVERY := 3.6
## How fast they run (m/s): unhurried, well under anything that flies in a fight.
const SPEED := Vector2(1.1, 1.9)

static var _glass: ShaderMaterial
static var _capsule: CapsuleMesh

var _parts := PARTS.new()
var _runs: Array[Transform3D] = []
var _customs: Array[Color] = []
var _bounds := AABB()
var _rng := RandomNumberGenerator.new()


func _init(capsule_seed: int) -> void:
	_rng.seed = capsule_seed


static func glass() -> ShaderMaterial:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = GLASS
	return _glass


## A tube of `radius` from `from` to `to` with its rings of `steel`; its capsules run either way.
func tube(from: Vector3, to: Vector3, radius: float, steel: Material) -> void:
	_parts.rod(from, to, radius, glass())
	var length := from.distance_to(to)
	var way := (to - from) / maxf(length, 0.001)
	var rings := maxi(roundi(length / RING_EVERY), 1)
	for i in rings + 1:
		var at := from + way * clampf(length * float(i) / rings, RING_LONG * 0.5, length - RING_LONG * 0.5)
		_parts.rod(at - way * RING_LONG * 0.5, at + way * RING_LONG * 0.5, radius + RING_OUT, steel)
	run(from, to, radius * CAPSULE_FILL, Vector3.ONE)


## Capsules of `radius` on the way from `from` to `to`, squeezed by `flat` in the room's axes (a floor's channel).
func run(from: Vector3, to: Vector3, radius: float, flat: Vector3) -> void:
	var half := radius * CAPSULE_LONG * 0.5
	var length := from.distance_to(to) - half * 2.0
	if length <= half:
		return
	if _rng.randf() < 0.5:
		var other := from
		from = to
		to = other
	var way := (to - from).normalized()
	var speed := _rng.randf_range(SPEED.x, SPEED.y)
	var phase := _rng.randf()
	var count := maxi(roundi(length / CAPSULE_EVERY), 1)
	var turn := Basis.from_scale(flat) * PARTS.along(way).scaled_local(Vector3.ONE * radius)
	for i in count:
		_runs.append(Transform3D(turn, from + way * half))
		# (The way in the capsule's own units: the basis scales it back to metres.)
		_customs.append(Color(length / radius, speed / length, phase + float(i) / count))
	var box := AABB(from, Vector3.ZERO).expand(to).grow(radius)
	_bounds = box if _bounds.size == Vector3.ZERO else _bounds.merge(box)


func commit(root: Node3D) -> void:
	_parts.commit(root, "Tubes", false)
	if _runs.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _capsule_mesh()
	many.instance_count = _runs.size()
	for i in _runs.size():
		many.set_instance_transform(i, _runs[i])
		many.set_instance_custom_data(i, _customs[i])
	many.custom_aabb = _bounds
	var node := MultiMeshInstance3D.new()
	node.name = "Capsules"
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


static func _capsule_mesh() -> CapsuleMesh:
	if _capsule == null:
		var material := ShaderMaterial.new()
		material.shader = CAPSULE
		_capsule = CapsuleMesh.new()
		_capsule.radius = 1.0
		_capsule.height = CAPSULE_LONG
		_capsule.radial_segments = 10
		_capsule.rings = 3
		_capsule.material = material
	return _capsule
