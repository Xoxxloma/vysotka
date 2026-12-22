## The vents' net (PlaceLook, §8г.20): a duct's joints - ribs of its steel on the floor and up its walls -
## its floor's sheets turned along it, the dirt along its walls. Its numbers are PlaceLook's.
extends RefCounted

static var _grime_material: StandardMaterial3D


## The vents' net (a duct reads as a tunnel): the joints of the segments of a duct `rect` - every RIB_EVERY
## or so across the way a light rib of its steel on the floor and up its two walls, short of their cut;
## none where a rib would stand in `skip` (a chamber, a crossing way). Returns how many ribs.
static func build(look: Node3D, item: Dictionary) -> int:
	var rect: Rect2 = item["rect"]
	var skip: Array = item.get("skip", [])
	var along_x := rect.size.x >= rect.size.y
	var length := rect.size.x if along_x else rect.size.y
	var width := rect.size.y if along_x else rect.size.x
	var count := maxi(roundi(length / PlaceLook.RIB_EVERY), 1)
	var step := length / count
	var steel := StandardMaterial3D.new()
	steel.albedo_color = PlaceLook.COLOR_RIB
	steel.metallic = 0.5
	steel.roughness = 0.35
	var holder := Node3D.new()
	holder.name = "DuctRibs%d" % look.get_child_count()
	look.add_child(holder)
	# §8г.20: the sheets of its floor along it - the room's floor runs along X,
	# a duct along Z gets the sheets turned over it.
	if not along_x:
		var sheets := PlaneMesh.new()
		sheets.size = rect.size
		sheets.material = DuctSurfaces.duct_floor_z()
		var floor_z := MeshInstance3D.new()
		floor_z.name = "FloorZ"
		floor_z.mesh = sheets
		floor_z.position = Vector3(rect.get_center().x, PlaceLook.DUCT_FLOOR_LIFT, rect.get_center().y)
		floor_z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(floor_z)
	_grime_bands(holder, rect, along_x, skip)
	var ribs := 0
	for i in count:
		var along := (rect.position.x if along_x else rect.position.y) + step * (float(i) + 0.5)
		var middle := Vector2(along, rect.get_center().y) if along_x else Vector2(rect.get_center().x, along)
		if skip.any(func(other: Rect2) -> bool: return other.grow(PlaceLook.RIB_WIDTH).has_point(middle)):
			continue
		var floor_rib := BoxMesh.new()
		floor_rib.size = Vector3(PlaceLook.RIB_WIDTH, PlaceLook.RIB_HEIGHT, width) if along_x else Vector3(width, PlaceLook.RIB_HEIGHT, PlaceLook.RIB_WIDTH)
		floor_rib.material = steel
		holder.add_child(_rib(floor_rib, Vector3(middle.x, PlaceLook.RIB_HEIGHT * 0.5, middle.y)))
		# Up both walls, short of their cut: the ring of the joint inside the
		# duct (its top hidden in the wall, nothing over the cut's edge).
		for side: float in [-1.0, 1.0]:
			var edge := middle + (Vector2(0.0, side * width * 0.5) if along_x else Vector2(side * width * 0.5, 0.0))
			var band := BoxMesh.new()
			var height := ObstacleLook.mass_height() - PlaceLook.RIB_UNDER_CUT
			band.size = Vector3(PlaceLook.RIB_WIDTH, height, PlaceLook.RIB_OVER) if along_x else Vector3(PlaceLook.RIB_OVER, height, PlaceLook.RIB_WIDTH)
			band.material = steel
			var into := (Vector2(0.0, side) if along_x else Vector2(side, 0.0)) * (PlaceLook.RIB_OVER * 0.5 - PlaceLook.RIB_HEIGHT)
			holder.add_child(_rib(band, Vector3(edge.x + into.x, height * 0.5, edge.y + into.y)))
		ribs += 1
	return ribs


## The dirt along both long walls of duct `rect`, but where a chamber or a
## crossing duct (`skip`) opens it: bands, each as long as its wall runs.
static func _grime_bands(holder: Node3D, rect: Rect2, along_x: bool, skip: Array) -> void:
	var length := rect.size.x if along_x else rect.size.y
	var start := rect.position.x if along_x else rect.position.y
	for side: float in [-1.0, 1.0]:
		var wall := (rect.get_center().y + side * rect.size.y * 0.5) if along_x else (rect.get_center().x + side * rect.size.x * 0.5)
		var runs: Array[Vector2] = []
		var from := -1.0
		var steps := maxi(roundi(length / PlaceLook.GRIME_STEP), 1)
		for i in steps + 1:
			var along := start + length * float(i) / steps
			var point := Vector2(along, wall) if along_x else Vector2(wall, along)
			var open := i == steps or skip.any(func(other: Rect2) -> bool: return other.grow(0.05).has_point(point - (Vector2(0.0, side) if along_x else Vector2(side, 0.0)) * 0.1))
			if not open and from < 0.0:
				from = along
			elif open and from >= 0.0:
				runs.append(Vector2(from, along))
				from = -1.0
		for run in runs:
			var band := PlaneMesh.new()
			band.size = Vector2(run.y - run.x, PlaceLook.GRIME_WIDTH)
			band.material = _grime()
			var mesh := MeshInstance3D.new()
			mesh.name = "Grime%d" % holder.get_child_count()
			mesh.mesh = band
			var middle := (run.x + run.y) * 0.5
			var inward := wall - side * PlaceLook.GRIME_WIDTH * 0.5
			mesh.position = Vector3(middle, PlaceLook.GRIME_LIFT, inward) if along_x else Vector3(inward, PlaceLook.GRIME_LIFT, middle)
			# Its -Z edge (the dark one) against the wall.
			if along_x:
				mesh.rotation.y = 0.0 if side < 0.0 else PI
			else:
				mesh.rotation.y = PI * 0.5 if side < 0.0 else -PI * 0.5
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mesh)


## Dark at its -Z edge, gone at its +Z edge. Made once.
static func _grime() -> StandardMaterial3D:
	if _grime_material == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(PlaceLook.COLOR_GRIME, PlaceLook.GRIME_ALPHA))
		gradient.set_color(1, Color(PlaceLook.COLOR_GRIME, 0.0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill_from = Vector2(0.5, 0.0)
		texture.fill_to = Vector2(0.5, 1.0)
		texture.width = 8
		texture.height = 64
		_grime_material = StandardMaterial3D.new()
		_grime_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_grime_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_grime_material.albedo_texture = texture
	return _grime_material


static func _rib(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var rib := MeshInstance3D.new()
	rib.mesh = mesh
	rib.position = at
	rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return rib
