## The workshops' finish (PlaceLook, tier2.md): the walls' oil-paint band (§8яв.6), the cables up a column,
## stencils, the aisle lines and hatched zones painted on the floor (§8с.12). Its numbers are PlaceLook's.
extends RefCounted

static var _cable_paint: StandardMaterial3D
static var _clamp_paint: StandardMaterial3D


## The far and side walls' lower band (not the near wall), none over a doorway (PlaceLook.doorways).
static func wainscot(look: Node3D, layout: RoomLayout) -> int:
	var half := layout.size * 0.5
	# The factory's paint, chipped - T2Materials.
	var material := T2Materials.paint_of(PlaceLook.WAINSCOT_COLOR)
	# The classic hall's dado - dark stone, ClassicHall.DADO_HIGH.
	var high := PlaceLook.WAINSCOT_HEIGHT
	if ClassicHall.on(layout):
		material = ClassicHall.dado_of(layout)
		high = ClassicHall.DADO_HIGH
	var holder := Node3D.new()
	holder.name = "Wainscot"
	look.add_child(holder)
	var openings := PlaceLook.doorways(layout)
	var placed := 0
	# The far wall along x, the side ones along z.
	var walls: Array = [
		[Vector2(-half.x, -half.y + PlaceLook.WAINSCOT_OFF), Vector2(half.x, -half.y + PlaceLook.WAINSCOT_OFF)],
		[Vector2(-half.x + PlaceLook.WAINSCOT_OFF, -half.y), Vector2(-half.x + PlaceLook.WAINSCOT_OFF, half.y)],
		[Vector2(half.x - PlaceLook.WAINSCOT_OFF, -half.y), Vector2(half.x - PlaceLook.WAINSCOT_OFF, half.y)],
	]
	for wall: Array in walls:
		var from: Vector2 = wall[0]
		var to: Vector2 = wall[1]
		var length := from.distance_to(to)
		var steps := maxi(ceili(length / 0.25), 1)
		var run_from := -1.0
		for step in steps + 1:
			var t := float(step) / float(steps)
			var at := from.lerp(to, t)
			var open := step < steps
			if open:
				for box: AABB in openings:
					if box.grow(0.05).has_point(Vector3(at.x, 0.5, at.y)):
						open = false
			if open and run_from < 0.0:
				run_from = t
			elif not open and run_from >= 0.0:
				placed += _band(holder, from.lerp(to, run_from), at, material, high)
				run_from = -1.0
	return placed


static func _band(holder: Node3D, from: Vector2, to: Vector2, material: Material, high: float) -> int:
	var length := from.distance_to(to)
	if length < 0.2:
		return 0
	var along_x := absf(to.x - from.x) > absf(to.y - from.y)
	var box := BoxMesh.new()
	box.size = Vector3(length, high, PlaceLook.WAINSCOT_THICK) if along_x else Vector3(PlaceLook.WAINSCOT_THICK, high, length)
	box.material = material
	var piece := MeshInstance3D.new()
	piece.name = "Band"
	piece.mesh = box
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var middle := (from + to) * 0.5
	piece.position = Vector3(middle.x, high * 0.5, middle.y)
	holder.add_child(piece)
	return 1


## A bundle of three cables up a column's south face (`at` its middle on that face, `wide` its width) from
## its base's top to under its neck, in steel clamps (PlaceLook.CABLES_FROM, CABLES_TO, CLAMP_EVERY).
static func column_cables(look: Node3D, item: Dictionary, index: int) -> int:
	if _cable_paint == null:
		_cable_paint = StandardMaterial3D.new()
		_cable_paint.albedo_color = Color(0.09, 0.09, 0.1)
		_cable_paint.roughness = 0.55
		_clamp_paint = StandardMaterial3D.new()
		_clamp_paint.albedo_color = Color(0.4, 0.41, 0.43)
		_clamp_paint.metallic = 0.6
		_clamp_paint.roughness = 0.4
	var at: Vector2 = item.get("at", Vector2.ZERO)
	var wide := item.get("wide", 1.2) as float
	var holder := Node3D.new()
	holder.name = "ColumnCables%d" % index
	holder.position = Vector3(at.x, 0.0, at.y)
	look.add_child(holder)
	var length := PlaceLook.CABLES_TO - PlaceLook.CABLES_FROM
	for cable: Array in [[-0.17, 0.05], [0.0, 0.035], [0.15, 0.045]]:
		var tube := CylinderMesh.new()
		tube.top_radius = cable[1]
		tube.bottom_radius = cable[1]
		tube.height = length
		tube.radial_segments = 8
		tube.material = _cable_paint
		var mesh := MeshInstance3D.new()
		mesh.mesh = tube
		mesh.position = Vector3((cable[0] as float) * wide / 1.2, PlaceLook.CABLES_FROM + length * 0.5, 0.06 + (cable[1] as float))
		holder.add_child(mesh)
	var clamps := int(length / PlaceLook.CLAMP_EVERY)
	for step in clamps + 1:
		var box := BoxMesh.new()
		box.size = Vector3(wide * 0.5, 0.04, 0.16)
		box.material = _clamp_paint
		var clamp_piece := MeshInstance3D.new()
		clamp_piece.mesh = box
		clamp_piece.position = Vector3(0.0, PlaceLook.CABLES_FROM + 0.1 + step * PlaceLook.CLAMP_EVERY, 0.08)
		holder.add_child(clamp_piece)
	return 1


## A stencilled number or name in the factory's paint
## (T2Materials.stencil) - on the floor (`floor`: flat, its top to the far
## wall, read from the camera's side) or on a wall's face `lift` up, `yaw` its face.
static func stencil(look: Node3D, item: Dictionary, index: int) -> int:
	var node := T2Materials.stencil(str(item.get("text", "")), item.get("height", 0.22) as float)
	node.name = "Stencil%d" % index
	var at: Vector2 = item.get("at", Vector2.ZERO)
	if item.get("floor", false) as bool:
		node.position = Vector3(at.x, 0.004, at.y)
		node.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	else:
		node.position = Vector3(at.x, item.get("lift", 2.2) as float, at.y)
		node.rotation.y = deg_to_rad(item.get("yaw", 0.0) as float)
	look.add_child(node)
	return 1


## A painted line of an aisle ({from, to} in the room's XZ; `yellow`: tier 2's walkway, PlaceLook.AISLE_*).
static func aisle_line(look: Node3D, item: Dictionary, index: int) -> int:
	var from: Vector2 = item["from"]
	var to: Vector2 = item["to"]
	var length := from.distance_to(to)
	if length < 0.1:
		return 0
	var mesh := BoxMesh.new()
	var yellow := item.get("yellow", false) as bool
	mesh.size = Vector3(length, 0.004, item.get("width", PlaceLook.AISLE_YELLOW_WIDTH if yellow else PlaceLook.AISLE_WIDTH) as float)
	var material := StandardMaterial3D.new()
	material.albedo_color = PlaceLook.AISLE_YELLOW if yellow else PlaceLook.AISLE_COLOR
	material.roughness = 0.95
	mesh.material = material
	var line := MeshInstance3D.new()
	line.name = "AisleLine%d" % index
	line.mesh = mesh
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if yellow:
		line.add_to_group(ShaftLook.MARKINGS_GROUP)
	var middle := (from + to) * 0.5
	line.position = Vector3(middle.x, 0.012, middle.y)
	line.rotation.y = -atan2(to.y - from.y, to.x - from.x)
	look.add_child(line)
	return 1


## A hatched zone of the floor (`rect`), the workshops'
## yellow-black (T2Materials.stripe, muted; ShaftLook.MARKINGS_GROUP).
static func hatch_zone(look: Node3D, item: Dictionary, index: int) -> int:
	var rect: Rect2 = item.get("rect", Rect2())
	if not rect.has_area():
		return 0
	var plane := PlaneMesh.new()
	plane.size = rect.size
	plane.material = T2Materials.stripe()
	var zone := MeshInstance3D.new()
	zone.name = "HatchZone%d" % index
	zone.mesh = plane
	zone.position = Vector3(rect.get_center().x, 0.005, rect.get_center().y)
	zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_to_group(ShaftLook.MARKINGS_GROUP)
	look.add_child(zone)
	return 1
