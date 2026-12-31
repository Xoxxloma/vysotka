## Boxes, rods and lit strips of the ways behind the walls (postal_look.gd, backstage_look.gd), merged by material into
## one mesh a commit: a room full of brackets and frames costs a draw a paint. No class_name: preload it.
extends RefCounted

const SIDES := 12

static var _box: BoxMesh
static var _rod: CylinderMesh
static var _paints: Dictionary[Array, StandardMaterial3D] = {}

var _parts := ScaffoldLook.Parts.new()


## A plain paint, made once and kept: one made in a fight compiles a shader.
static func paint(color: Color, metallic: float = 0.0, roughness: float = 0.8) -> StandardMaterial3D:
	var key := [color, metallic, roughness]
	if not _paints.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = color
		made.metallic = metallic
		made.roughness = roughness
		_paints[key] = made
	return _paints[key]


## A lamp's or an indicator's face: its colour as it is, `power` times it (over 1 it glows).
static func lit(color: Color, power: float) -> StandardMaterial3D:
	var hot := Color(color.r * power, color.g * power, color.b * power)
	var key := [hot]
	if not _paints.has(key):
		var made := StandardMaterial3D.new()
		made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		made.albedo_color = hot
		_paints[key] = made
	return _paints[key]


## A box of `size`, its middle at `at`, turned by `turn`.
func box(size: Vector3, at: Vector3, material: Material, turn: Basis = Basis.IDENTITY) -> void:
	if _box == null:
		_box = BoxMesh.new()
	_parts.add(_box, Transform3D(turn.scaled_local(size), at), material)


## A round rod of `radius` from `from` to `to`.
func rod(from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	if _rod == null:
		_rod = CylinderMesh.new()
		_rod.top_radius = 1.0
		_rod.bottom_radius = 1.0
		_rod.height = 1.0
		_rod.radial_segments = SIDES
		_rod.rings = 1
	var turn := along(to - from)
	_parts.add(_rod, Transform3D(turn.scaled_local(Vector3(radius, from.distance_to(to), radius)), (from + to) * 0.5), material)


## A flat bar of `width` by `thick` from `from` to `to`, its width across the way `face` looks.
func bar(from: Vector3, to: Vector3, width: float, thick: float, face: Vector3, material: Material) -> void:
	var up := (to - from).normalized()
	var turn := Basis(up.cross(face).normalized(), up, face.normalized())
	box(Vector3(width, from.distance_to(to), thick), (from + to) * 0.5, material, turn)


## The turn that lays +Y along `way`.
static func along(way: Vector3) -> Basis:
	var up := way.normalized()
	if absf(up.y) > 0.999:
		return Basis.IDENTITY if up.y > 0.0 else Basis(Vector3.RIGHT, PI)
	return Basis(Vector3.UP.cross(up).normalized(), Vector3.UP.angle_to(up))


## The one mesh of them under `root`, named `node_name`; null when there were none.
func commit(root: Node3D, node_name: String, shadow: bool = true) -> MeshInstance3D:
	if _parts.count == 0:
		return null
	_parts.commit(root)
	var made := root.get_child(root.get_child_count() - 1) as MeshInstance3D
	made.name = node_name
	if not shadow:
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made
