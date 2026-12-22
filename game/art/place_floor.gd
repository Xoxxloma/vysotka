## A place's floor coverings (PlaceLook): torn patches of parquet, linoleum and concrete cut round the
## floor's holes (§8в.16в), cables lying on it, wet glassy patches. Its numbers are PlaceLook's.
extends RefCounted


## A patch of `patch`'s surface over its rect, a few pieces of it; none over `holes`.
static func lay_patch(look: Node3D, patch: Dictionary, holes: Array[Rect2] = []) -> int:
	var file: String = PlaceLook.SURFACES.get(str(patch.get("surface", "")), "")
	if file == "" or not ResourceLoader.exists(PlaceLook.FLOOR_DIR + file):
		return 0
	var rect: Rect2 = patch["rect"]
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(PlaceLook.FLOOR_DIR + file)
	material.albedo_color = patch.get("lift", PlaceLook.PATCH_LIFT)  # FloorWear's parquet has its own.
	material.roughness = 0.85
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / PlaceLook.PATCH_TILE
	# A patch is torn, not a rectangle on the grid: a few pieces of it, each a little turned and shifted,
	# the picture mapped by the world so they meet as one covering.
	var holder := Node3D.new()
	holder.name = "FloorPatch%d" % look.get_child_count()
	holder.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	holder.rotation.y = deg_to_rad(patch.get("yaw", 0.0) as float)
	look.add_child(holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(rect)
	# §8яр.1: a whole covering (a neighbour's flat's floor) - one piece, the rect itself, wall to wall.
	var whole := patch.get("whole", false) as bool
	for i in 1 if whole else PlaceLook.PATCH_PIECES:
		var size := rect.size if whole else rect.size * Vector2(rng.randf_range(0.6, 1.0), rng.randf_range(0.6, 1.0))
		var mesh := MeshInstance3D.new()
		mesh.position = Vector3(0.0, PlaceLook.PATCH_Y, 0.0) if whole else Vector3(rng.randf_range(-0.2, 0.2) * rect.size.x, PlaceLook.PATCH_Y + 0.001 * i, rng.randf_range(-0.2, 0.2) * rect.size.y)
		mesh.rotation.y = 0.0 if whole else deg_to_rad(rng.randf_range(-PlaceLook.PATCH_TURN, PlaceLook.PATCH_TURN))
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Where the piece lies in the room: the holder's place and turn, then its own.
		var to_room := Transform3D(Basis(Vector3.UP, holder.rotation.y), holder.position) * Transform3D(Basis(Vector3.UP, mesh.rotation.y), mesh.position)
		mesh.mesh = _piece_mesh(size, to_room, holes, material)
		if mesh.mesh == null:
			mesh.free()
			continue
		holder.add_child(mesh)
	return 1


## A piece of a patch of `size`, lying by `to_room`: a plane, or where it
## reaches a hole its cells but those over the hole; null when none is left.
static func _piece_mesh(size: Vector2, to_room: Transform3D, holes: Array[Rect2], material: Material) -> Mesh:
	var reach := size.length() * 0.5
	var centre := Vector2(to_room.origin.x, to_room.origin.z)
	var near: Array[Rect2] = []
	for hole in holes:
		if hole.grow(reach).has_point(centre):
			near.append(hole)
	if near.is_empty():
		var plane := PlaneMesh.new()
		plane.size = size
		plane.material = material
		return plane
	var cells := Vector2i(maxi(ceili(size.x / PlaceLook.PATCH_CELL), 1), maxi(ceili(size.y / PlaceLook.PATCH_CELL), 1))
	var step := Vector2(size.x / cells.x, size.y / cells.y)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var kept := 0
	for x in cells.x:
		for z in cells.y:
			var a := Vector3(-size.x * 0.5 + step.x * x, 0.0, -size.y * 0.5 + step.y * z)
			var b := a + Vector3(step.x, 0.0, step.y)
			var middle := to_room * ((a + b) * 0.5)
			var over := false
			for hole in near:
				if hole.grow(step.length() * 0.5).has_point(Vector2(middle.x, middle.z)):
					over = true
					break
			if over:
				continue
			kept += 1
			# Two triangles, wound to face up.
			for corner: Vector3 in [a, Vector3(b.x, 0.0, a.z), b, a, b, Vector3(a.x, 0.0, b.z)]:
				tool.add_vertex(corner)
	if kept == 0:
		return null
	var mesh := tool.commit()
	mesh.surface_set_material(0, material)
	return mesh


## A cable lying on the floor (the basement: from the generator to the things it
## feeds), a smooth curve through `points` (x, z), CABLE_RADIUS thick, black rubber.
static func lay_cable(look: Node3D, item: Dictionary, index: int) -> int:
	var points: PackedVector2Array = item.get("points", PackedVector2Array())
	if points.size() < 2:
		return 0
	var along: Array[Vector3] = []
	for i in points.size() - 1:
		var p0 := points[maxi(i - 1, 0)]
		var p1 := points[i]
		var p2 := points[i + 1]
		var p3 := points[mini(i + 2, points.size() - 1)]
		for step in PlaceLook.CABLE_STEPS:
			var t := float(step) / PlaceLook.CABLE_STEPS
			var t2 := t * t
			var t3 := t2 * t
			var at := 0.5 * (2.0 * p1 + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			along.append(Vector3(at.x, PlaceLook.CABLE_RADIUS, at.y))
	var last := points[points.size() - 1]
	along.append(Vector3(last.x, PlaceLook.CABLE_RADIUS, last.y))
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	for i in along.size():
		var ahead := (along[mini(i + 1, along.size() - 1)] - along[maxi(i - 1, 0)]).normalized()
		var side := ahead.cross(Vector3.UP).normalized()
		var up := side.cross(ahead).normalized()
		var ring := PackedVector3Array()
		var ring_normals := PackedVector3Array()
		for k in PlaceLook.CABLE_SIDES:
			var angle := TAU * k / PlaceLook.CABLE_SIDES
			var out := side * cos(angle) + up * sin(angle)
			ring.append(along[i] + out * PlaceLook.CABLE_RADIUS)
			ring_normals.append(out)
		rings.append(ring)
		normals.append(ring_normals)
	for i in rings.size() - 1:
		for k in PlaceLook.CABLE_SIDES:
			var n := (k + 1) % PlaceLook.CABLE_SIDES
			for corner: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, n), Vector2i(i, k), Vector2i(i + 1, n), Vector2i(i, n)]:
				mesh.surface_set_normal(normals[corner.x][corner.y])
				mesh.surface_add_vertex(rings[corner.x][corner.y])
	mesh.surface_end()
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = PlaceLook.CABLE_COLOR
	rubber.roughness = 0.45
	var cable := MeshInstance3D.new()
	cable.name = "FloorCable%d" % index
	cable.mesh = mesh
	cable.material_override = rubber
	look.add_child(cable)
	return 1


## A wet patch of the floor that shows the lamps (the basement's puddles by the
## concept): the puddle's shape, glassy, a hair over the floor, with the faint
## light of the lamp over it in it ("glow": a PlaceLook.LAMP_COLORS key) - there are no
## reflections in the room's environment to show it.
static func lay_wet(look: Node3D, item: Dictionary, index: int) -> int:
	var file: String = PlaceLook.DECALS["puddle"]
	if not ResourceLoader.exists(PlaceLook.FLOOR_DIR + file):
		return 0
	var at: Vector2 = item["at"]
	var size := item.get("size", 1.5) as float
	var glass := StandardMaterial3D.new()
	glass.albedo_texture = load(PlaceLook.FLOOR_DIR + file)
	glass.albedo_color = PlaceLook.WET_COLOR
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Neutral dark glass: a lamp shows in it as a narrow highlight only.
	glass.roughness = 0.02
	glass.metallic_specular = 1.0
	var glow: Color = PlaceLook.LAMP_COLORS.get(str(item.get("glow", "")), Color.BLACK)
	if glow != Color.BLACK:
		glass.emission_enabled = true
		glass.emission = glow
		glass.emission_energy_multiplier = PlaceLook.WET_GLOW
		glass.emission_texture = glass.albedo_texture
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	plane.material = glass
	var wet := MeshInstance3D.new()
	wet.name = "Wet%d" % index
	wet.mesh = plane
	wet.position = Vector3(at.x, 0.006, at.y)
	wet.rotation.y = deg_to_rad(item.get("yaw", 0.0) as float)
	wet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.add_child(wet)
	return 1
