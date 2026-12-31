## «Литавры»'s ring (rules §8яф.24): while it is awaited a small white ring closes on the place, then a cold white band
## with the hero's teal at its outer edge runs out over the floor to the ring's radius. White and teal only: the
## Conductor's own rings are red. One mesh, one material, static and warmed (engineering §11.1).
extends Node3D

const FLOOR_Y := 0.075
## The awaited ring: its radius as it begins and as it is about to go (m).
const WAIT_RADIUS := Vector2(1.1, 0.45)
const WAIT_CLEAR := 0.45
const RUN_SEC := 0.2
const FADE_SEC := 0.24
## The band's width over its radius; the share of it the teal edge takes.
const BAND := 0.15
const EDGE := 0.22
const COLD := Color(0.93, 0.97, 1.0)
const SEGMENTS := 72
const SHAKE := 0.12
const WARM_SEC := 0.3
const WARM_DEPTH := 4.0

static var _ring_look: StandardMaterial3D
static var _ring_mesh: ArrayMesh
static var _warmed: bool = false

var _band: MeshInstance3D


## At `place` on the floor, closing for `seconds`.
func wait_at(place: Vector3, seconds: float) -> void:
	name = "TimpaniRing"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D(Basis.IDENTITY, Vector3(place.x, FLOOR_Y, place.z))
	_band = band()
	_band.transparency = WAIT_CLEAR
	_band.scale = Vector3(WAIT_RADIUS.x, 1.0, WAIT_RADIUS.x)
	add_child(_band)
	create_tween().tween_property(_band, ^"scale", Vector3(WAIT_RADIUS.y, 1.0, WAIT_RADIUS.y), maxf(seconds, 0.01)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)


## Out to `radius` and gone.
func beat(radius: float) -> void:
	_band.transparency = 0.0
	var out := create_tween()
	out.tween_property(_band, ^"scale", Vector3(radius, 1.0, radius), RUN_SEC).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	out.tween_property(_band, ^"transparency", 1.0, FADE_SEC).set_ease(Tween.EASE_IN)
	out.tween_callback(queue_free)
	Events.camera_shake_requested.emit(SHAKE)


static func band() -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = _mesh()
	out.material_override = look()
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func look() -> StandardMaterial3D:
	if _ring_look == null:
		_ring_look = StandardMaterial3D.new()
		_ring_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring_look.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ring_look.albedo_texture = _across()
	return _ring_look


## The band's colours from its inner side to its outer: nothing, cold white, the teal edge.
static func _across() -> GradientTexture1D:
	var tones := Gradient.new()
	tones.offsets = PackedFloat32Array([0.0, 1.0 - EDGE * 1.6, 1.0 - EDGE, 1.0])
	tones.colors = PackedColorArray([Color(COLD, 0.0), Color(COLD, 0.95), Palette.HERO, Palette.HERO])
	var out := GradientTexture1D.new()
	out.gradient = tones
	out.width = 128
	return out


## A flat ring of radius 1 on the floor, u across its band.
static func _mesh() -> ArrayMesh:
	if _ring_mesh == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for index in SEGMENTS + 1:
			var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * float(index) / float(SEGMENTS))
			for edge: float in [0.0, 1.0]:
				tool.set_normal(Vector3.UP)
				tool.set_uv(Vector2(edge, 0.5))
				tool.add_vertex(way * lerpf(1.0 - BAND, 1.0, edge))
		_ring_mesh = tool.commit()
	return _ring_mesh


## Its band drawn once a game under the floor at `at`.
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	_warmed = true
	var part := band()
	part.transparency = 0.5
	parent.add_child(part)
	part.global_position = at + Vector3.DOWN * WARM_DEPTH
	part.create_tween().tween_callback(part.queue_free).set_delay(WARM_SEC)
