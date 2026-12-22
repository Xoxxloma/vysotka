## Rules §8д.15: the ad's product a hologram shows in its round - the VR glasses «ГОРИЗОНТ» or another ad's shape
## (holo_ads.json's _note), Godot's geometry under the hologram's shader, the brand's name on it or under it.
extends RefCounted

## The glasses: a visor this wide.
const GLASSES_WIDTH := 1.5
## The brand's name this tall on the glasses' visor and under a product.
const GLASSES_NAME := 0.22
const PRODUCT_NAME := 0.18
## A shape's face turned to the camera (a cylinder's or a ring's axis along z).
const _FACE := Vector3(PI * 0.5, 0.0, 0.0)
## Rules §8н.6: a TextMesh lays out its letters anew each time it is made - each brand's name made once a run of
## the game, by its text, and shared.
static var _names: Dictionary[String, TextMesh] = {}


## The product of `kind` (HoloAds.GLASSES or a shape of holo_ads.json) named `brand`, leaned back to the camera
## as the slogan; its materials from `material_of` (a layer's brightness -> the hologram's material).
static func build(kind: String, brand: String, material_of: Callable) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Glasses" if kind == HoloAds.GLASSES else "Product"
	var tilt := Node3D.new()
	tilt.name = "Tilt"
	tilt.rotation.x = -deg_to_rad(Hologram.SLOGAN_LEAN_DEG)
	holder.add_child(tilt)
	var body := material_of.call(1.0) as Material
	var front := material_of.call(1.6) as Material
	var dim := material_of.call(0.6) as Material
	if kind == HoloAds.GLASSES:
		_glasses(tilt, body, front, dim, brand, material_of)
		return holder
	tilt.scale = Vector3.ONE * Hologram.PRODUCT_SCALE
	match kind:
		"amulet_chip":
			_amulet_chip(tilt, body, front, dim)
		"pillow_plug":
			_pillow_plug(tilt, body, front, dim)
		"plate_plug":
			_plate_plug(tilt, body, front, dim)
		"volume_knob":
			_volume_knob(tilt, body, front, dim)
		"sun_waves":
			_sun_waves(tilt, body, front, dim)
	# Its brand under it, as the glasses wear their name.
	_name(tilt, brand, PRODUCT_NAME, Vector3(0.0, -0.78, 0.05), material_of)
	return holder


## A visor GLASSES_WIDTH wide, its bright front with the name on it, a thin strap round behind.
static func _glasses(tilt: Node3D, body: Material, front: Material, dim: Material, brand: String, material_of: Callable) -> void:
	# The visor: rounded at its ends (a capsule along x, flat in depth).
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.3
	capsule.height = GLASSES_WIDTH
	_part(tilt, capsule, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), body, Vector3(1.0, 1.0, 0.55), "Visor")
	_part(tilt, _box(Vector3(GLASSES_WIDTH - 0.45, 0.4, 0.03)), Vector3(0.0, 0.0, 0.16), Vector3.ZERO, front, Vector3.ONE, "Front")
	_name(tilt, brand, GLASSES_NAME, Vector3(0.0, 0.0, 0.19), material_of)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.64
	ring.outer_radius = 0.68
	_part(tilt, ring, Vector3(0.0, 0.0, -0.5), Vector3.ZERO, dim, Vector3(1.1, 1.0, 1.0), "Strap")


static func _amulet_chip(tilt: Node3D, body: Material, front: Material, dim: Material) -> void:
	_part(tilt, _box(Vector3(0.62, 0.62, 0.06)), Vector3.ZERO, Vector3.ZERO, body)
	_part(tilt, _box(Vector3(0.36, 0.36, 0.02)), Vector3(0.0, 0.0, 0.04), Vector3.ZERO, front)
	for i in 4:
		var y := -0.21 + i * 0.14
		_part(tilt, _box(Vector3(0.08, 0.04, 0.02)), Vector3(-0.29, y, 0.04), Vector3.ZERO, dim)
		_part(tilt, _box(Vector3(0.08, 0.04, 0.02)), Vector3(0.29, y, 0.04), Vector3.ZERO, dim)
	_part(tilt, _ring(0.3, 0.33), Vector3(0.0, 0.52, -0.02), _FACE, dim, Vector3(1.0, 1.0, 1.35))


static func _pillow_plug(tilt: Node3D, body: Material, front: Material, dim: Material) -> void:
	var pillow := CapsuleMesh.new()
	pillow.radius = 0.3
	pillow.height = 1.2
	_part(tilt, pillow, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), body, Vector3(1.0, 1.0, 0.45))
	_part(tilt, _cylinder(0.1, 0.05), Vector3(0.32, 0.02, 0.14), _FACE, front)
	_strand(tilt, [Vector3(0.32, 0.02, 0.16), Vector3(0.5, -0.25, 0.18), Vector3(0.45, -0.55, 0.15), Vector3(0.62, -0.7, 0.1)], dim)


static func _plate_plug(tilt: Node3D, body: Material, front: Material, dim: Material) -> void:
	_part(tilt, _cylinder(0.56, 0.04), Vector3.ZERO, _FACE, body)
	_part(tilt, _ring(0.48, 0.52), Vector3(0.0, 0.0, 0.03), _FACE, front)
	_part(tilt, _box(Vector3(0.22, 0.3, 0.1)), Vector3(0.0, 0.02, 0.08), Vector3.ZERO, front)
	for x: float in [-0.05, 0.05]:
		_part(tilt, _box(Vector3(0.03, 0.14, 0.03)), Vector3(x, 0.24, 0.08), Vector3.ZERO, dim)
	_strand(tilt, [Vector3(0.0, -0.13, 0.08), Vector3(0.1, -0.35, 0.1), Vector3(0.35, -0.5, 0.08), Vector3(0.6, -0.48, 0.05)], dim)


static func _volume_knob(tilt: Node3D, body: Material, front: Material, dim: Material) -> void:
	_part(tilt, _cylinder(0.4, 0.3), Vector3.ZERO, _FACE, body)
	_part(tilt, _ring(0.4, 0.44), Vector3(0.0, 0.0, 0.16), _FACE, front)
	# The notch turned to nought (down left), the scale's marks round it.
	var notch := deg_to_rad(-135.0)
	_part(tilt, _box(Vector3(0.05, 0.26, 0.03)), Vector3(sin(notch), cos(notch), 0.0) * 0.2 + Vector3(0.0, 0.0, 0.17), Vector3(0.0, 0.0, -notch), front)
	for i in 7:
		var angle := deg_to_rad(-135.0 + i * 45.0)
		_part(tilt, _box(Vector3(0.03, 0.08, 0.02)), Vector3(sin(angle), cos(angle), 0.0) * 0.55, Vector3(0.0, 0.0, -angle), dim if i > 0 else front)


static func _sun_waves(tilt: Node3D, body: Material, front: Material, dim: Material) -> void:
	_part(tilt, _cylinder(0.26, 0.04), Vector3(0.0, 0.3, 0.0), _FACE, front)
	for w in 3:
		var points: Array[Vector3] = []
		for k in 13:
			var x := -0.66 + k * 0.11
			points.append(Vector3(x, -0.12 - w * 0.17 + 0.05 * sin(x * 9.0 + w), 0.0))
		_strand(tilt, points, body if w == 0 else dim)


## The brand's name `tall` em at `at`: flat, one face culled from behind - with a depth its back face showed
## through the clear visor, its letters as if mirrored.
static func _name(tilt: Node3D, brand: String, tall: float, at: Vector3, material_of: Callable) -> void:
	var key := "brand " + brand
	if not _names.has(key):
		var text := TextMesh.new()
		text.font = ThemeDB.fallback_font
		text.font_size = Hologram.SLOGAN_FONT
		text.pixel_size = tall / float(Hologram.SLOGAN_FONT)
		text.depth = 0.0
		text.text = brand
		_names[key] = text
	_part(tilt, _names[key], at, Vector3.ZERO, material_of.call(2.0) as Material, Vector3.ONE, "Name")


static func _part(parent: Node3D, mesh: Mesh, at: Vector3, rotation_rad: Vector3, material: Material, scale_by: Vector3 = Vector3.ONE, part_name: String = "") -> MeshInstance3D:
	var part := MeshInstance3D.new()
	if part_name != "":
		part.name = part_name
	part.mesh = mesh
	part.position = at
	part.rotation = rotation_rad
	part.scale = scale_by
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


## A cable through `points`: thin tubes from each to the next.
static func _strand(parent: Node3D, points: Array[Vector3], material: Material) -> void:
	for i in range(1, points.size()):
		var from := points[i - 1]
		var to := points[i]
		var tube := _cylinder(0.022, from.distance_to(to))
		var direction := (to - from).normalized()
		var part := _part(parent, tube, (from + to) * 0.5, Vector3.ZERO, material)
		if absf(direction.dot(Vector3.UP)) < 0.999:
			part.basis = Basis(Quaternion(Vector3.UP, direction))


static func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


static func _cylinder(radius: float, height: float) -> CylinderMesh:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 24
	return cylinder


## A thin ring in its plane facing the camera.
static func _ring(inner: float, outer: float) -> TorusMesh:
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	return ring
