## Rules §8д.17: a hologram's projector - the props' model, its pictures turned the ad's amber (§8и.6), a plain
## drum when it is missing - and its lit lens on its front to the camera.
extends RefCounted

## Its lit lens on the projector's front, this share of its height up: on the top it stood in the slogan's lower
## line from the camera. The beam still rises from the top.
const LENS_UP := 0.4
## The projector's picture (a model of the props'): its brass and its lamps, the allies' ochre on it, turned the
## ad's amber (this hue) - PIXELS wide, made once.
const AMBER_HUE := 0.08
const PIXELS := 256
static var _pictures: Dictionary[Texture2D, Texture2D] = {}


## The projector and its lens put into `hologram`, the projector's foot at its origin.
static func build(hologram: Node3D) -> void:
	var scene := ObstacleLook.scene_of("holo_projector")
	var projector: Node3D
	if scene != null:
		projector = scene.instantiate() as Node3D
		projector.scale = Vector3.ONE * (Hologram.PROJECTOR_HEIGHT / 0.7)
		projector.position = Vector3(0.0, Hologram.PROJECTOR_HEIGHT * 0.5, 0.0)
		_amber(projector)
	else:
		var drum := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.25
		mesh.bottom_radius = 0.3
		mesh.height = Hologram.PROJECTOR_HEIGHT
		drum.mesh = mesh
		drum.position = Vector3(0.0, Hologram.PROJECTOR_HEIGHT * 0.5, 0.0)
		projector = drum
	projector.name = "Projector"
	hologram.add_child(projector)
	_lens(hologram, _box_in(projector, hologram))


## Its lens lit, on the front of the projector's `box` to the camera (LENS_UP).
static func _lens(hologram: Node3D, box: AABB) -> void:
	var lens := MeshInstance3D.new()
	lens.name = "Lens"
	var disc := CylinderMesh.new()
	disc.top_radius = Hologram.LENS_RADIUS
	disc.bottom_radius = Hologram.LENS_RADIUS
	disc.height = 0.02
	lens.mesh = disc
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = Hologram.LENS
	lens.material_override = lit
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.rotation.x = PI * 0.5
	lens.position = Vector3(0.0, box.position.y + box.size.y * LENS_UP, box.end.z + 0.012)
	hologram.add_child(lens)


## The box of `node`'s meshes in `root`'s space.
static func _box_in(node: Node3D, root: Node3D) -> AABB:
	var box := AABB(Vector3(-0.3, 0.0, -0.3), Vector3(0.6, Hologram.PROJECTOR_HEIGHT, 0.6))
	var first := true
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for each in meshes:
		var mesh := each as MeshInstance3D
		if mesh.mesh == null:
			continue
		var its := ArtModel.to_root(mesh, root) * mesh.get_aabb()
		box = its if first else box.merge(its)
		first = false
	return box


## The projector's pictures turned amber (amber_picture()), its own materials left as they are.
static func _amber(projector: Node3D) -> void:
	for mesh: MeshInstance3D in projector.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var base := mesh.get_active_material(surface) as StandardMaterial3D
			if base == null or base.albedo_texture == null:
				continue
			var picture := amber_picture(base.albedo_texture)
			if picture == null:
				continue
			var made := base.duplicate() as StandardMaterial3D
			made.albedo_texture = picture
			mesh.set_surface_override_material(surface, made)


## `source` PIXELS wide, its ochre and yellow (hue 0.085-0.18, as saturated as a lamp) turned AMBER_HUE - the
## ad's amber, not the allies' (§8и.6). Made once a picture; null when it cannot be read.
static func amber_picture(source: Texture2D) -> Texture2D:
	if _pictures.has(source):
		return _pictures[source]
	var image := source.get_image()
	if image == null:
		return null
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGB8)
	image.resize(PIXELS, roundi(float(PIXELS) * image.get_height() / image.get_width()), Image.INTERPOLATE_BILINEAR)
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.h >= 0.085 and c.h <= 0.18 and c.s >= 0.4:
				image.set_pixel(x, y, Color.from_hsv(AMBER_HUE, c.s, c.v))
	image.generate_mipmaps()
	var made := ImageTexture.create_from_image(image)
	_pictures[source] = made
	return made
