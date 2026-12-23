## The surroundings to throw enemies into (§2.16-19): `env/count_min`–`env/count_max` switchboards, chute
## hatches, steam pipes and barrels, plus a room's gas cylinders. place() lays them into a RoomLayout by the
## room's seed; build() makes them in an Arena (EnvTarget nodes; a hatch is a pit Enemy asks hatch_at() of).
class_name EnvTargets
extends RefCounted

const HATCH_NAME := "Hatch%d"
## The rim of broken floor round a drop: slabs this long, wide and high.
const RIM_STEP := 0.55
const RIM_WIDTH := 0.22
const RIM_HEIGHT := 0.06
const COLOR_RIM := Color(0.3, 0.31, 0.34)
## The chute's hatch of Godot's geometry, open - it takes every thrown enemy: a steel frame flush with the
## floor over the hole's edge (HATCH_FRAME in, HATCH_FRAME_OUT out: no black round it), a well dark grey to
## black (HATCH_DEPTH), steel rungs down its wall side, the lid flipped open beside it (hatch_lid).
const HATCH_FRAME := 0.1
const HATCH_FRAME_OUT := 0.05
const HATCH_FRAME_HIGH := 0.025
const HATCH_DEPTH := 1.8
const HATCH_RUNGS := 4
const HATCH_RUNG_STEP := 0.32
const HATCH_RUNG_WIDE := 0.42
const HATCH_RUNG_OUT := 0.12
const HATCH_LID_THICK := 0.04
## The lid's room beside the hatch: off things, doors and ways in by these.
const LID_CLEAR := 0.1
const LID_FROM_DOOR := 1.2
const LID_FROM_ENV := 0.6
const COLOR_FRAME := Color(0.33, 0.34, 0.36)
const GAS_MODEL := "gas_cylinder"
const DROP_NAME := "Drop%d"
const COLOR_PIT := Color(0.02, 0.02, 0.025)
## Its lid: grey iron, no signal colour.
const COLOR_LID := Color(0.58, 0.6, 0.63)


## Tier 2's floor in order, the clean openings' edge.
const WORKSHOP_FLOOR := preload("res://rooms/workshop_floor.gd")
const PIT_EDGE := preload("res://art/pit_edge.gd")


## Builds the objects of `arena`'s layout under its geometry.
static func build(arena: ArenaFrame, geometry: Node3D) -> void:
	var layout := arena.layout
	# On a place of tier 3 its surroundings wear the institution's look (office_hazards.gd), on tier 4 the
	# palace's (palace_hazards.gd) - the same rules.
	var office := Offices.on(layout)
	var palace: bool = EnvTarget.PALACE_HAZARDS.on(layout)
	for at in layout.panels:
		geometry.add_child(_office(EnvTarget.new().setup(RoomLayout.HAZARD_PANEL, at, layout.inward_normal(at)), office, palace))
	for at in layout.pipes:
		geometry.add_child(_office(EnvTarget.new().setup(RoomLayout.HAZARD_PIPE, at, layout.inward_normal(at)), office, palace))
	# §8ял.9: tier 2's drops are clean openings - the lift's steel edge on their sides that face the room, no
	# broken rim; the gallery's edge there a service trench. Tier 1's and the ventilation's keep the broken
	# rim, the gallery's fallen edge over the floor below with no black sheet. Tier 4 (tier4.md §1.0) as tier 2.
	var workshop: bool = WORKSHOP_FLOOR.on(layout)
	for index in layout.drops.size():
		var rect := layout.drops[index]
		var fallen := not workshop and fallen_edge(layout, rect)
		var clean := workshop or (Palace.on(layout) and not fallen)
		geometry.add_child(_drop(rect, index, not clean, not clean and not fallen))
		if clean or fallen:
			# The well under it as «Капремонт»'s falls have it (CapitalPit, no broken lip).
			geometry.add_child(CapitalPit.make(rect, false))
		if clean:
			PIT_EDGE.build(rect, geometry, ShaftLook.open_sides(layout, rect), true)
	for at in layout.barrels:
		# Its front to the player's way in.
		var facing := (layout.player_spawn - at).normalized() if layout.player_spawn != at else Vector2(0.0, 1.0)
		var barrel := EnvTarget.new().setup(RoomLayout.HAZARD_BARREL, at, facing)
		if layout.gas.has(at):
			# The kitchen's gas cylinder: the model of the cylinder, taller.
			barrel.model_override = GAS_MODEL
		geometry.add_child(_office(barrel, office, palace))
		if palace and barrel.model_override == EnvTarget.PALACE_HAZARDS.CRATE:
			EnvTarget.PALACE_HAZARDS.stencil(barrel)
	for index in layout.hatches.size():
		var inward := _wall_side(layout, layout.hatches[index])
		var hatch := _hatch(layout.hatches[index], index, inward, hatch_lid(layout, layout.hatches[index], inward))
		if palace:
			EnvTarget.PALACE_HAZARDS.dress_hatch(hatch, layout.hatches[index], inward, layout)
		geometry.add_child(hatch)
	# §8с.5: the workshops' machines (Workshops) - the belts, the presses on their own timers, each from its
	# own moment of the period.
	for belt: Dictionary in layout.belts:
		geometry.add_child(Conveyor.new().setup(belt["rect"], belt["along"]))
	for press in layout.presses:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([press, &"press"])
		geometry.add_child(MachinePress.new().setup(press, rng.randf_range(0.0, MachinePress.period() - MachinePress.warn_sec())))


## `target` in tier 3's look when `office` (its kind's model there, office_hazards.gd),
## in tier 4's when `palace` (palace_hazards.gd).
static func _office(target: EnvTarget, office: bool, palace: bool = false) -> EnvTarget:
	if office and target.model_override == "":
		target.model_override = EnvTarget.OFFICE_HAZARDS.model_of(target.kind)
	elif palace and target.model_override == "":
		target.model_override = EnvTarget.PALACE_HAZARDS.model_of(target.kind)
	return target


## True when `world_point` is over a chute hatch of `arena`.
static func hatch_at(arena: ArenaFrame, world_point: Vector3) -> bool:
	if arena == null or arena.layout == null:
		return false
	var local := arena.to_local(world_point)
	for rect in arena.layout.hatches:
		if rect.has_point(Vector2(local.x, local.z)):
			return true
	return false


## The panels, pipes and barrels of the room `node` is in.
static func targets(node: Node) -> Array[EnvTarget]:
	var out: Array[EnvTarget] = []
	if node == null or not node.is_inside_tree():
		return out
	for found in node.get_tree().get_nodes_in_group(EnvTarget.GROUP):
		if found is EnvTarget and not found.is_queued_for_deletion():
			out.append(found as EnvTarget)
	return out


## The way into the room from the wall `rect` lies against.
static func _wall_side(layout: RoomLayout, rect: Rect2) -> Vector2:
	var half := layout.size * 0.5
	if absf(rect.position.x + half.x) < 0.01:
		return Vector2(1.0, 0.0)
	if absf(rect.end.x - half.x) < 0.01:
		return Vector2(-1.0, 0.0)
	if absf(rect.end.y - half.y) < 0.01:
		return Vector2(0.0, -1.0)
	# At the face of a wall inside the room (the corridor's): the way out of that wall.
	for edge in [Vector2(rect.end.x, rect.get_center().y), Vector2(rect.position.x, rect.get_center().y)]:
		var inward := layout.inward_normal(edge)
		if inward != Vector2.ZERO:
			return inward
	return Vector2(0.0, 1.0)


## `rect`, a drop of `layout`, under its fallen edge (the gallery's near side, its «fallen_edge» decor).
static func fallen_edge(layout: RoomLayout, rect: Rect2) -> bool:
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) == "fallen_edge" and item.has("edge") and (item["edge"] as Rect2).grow(0.05).encloses(rect):
			return true
	return false


## A drop of the room (the gallery's edge, a pit): a body on the `rail` layer over it; its broken rim when
## `broken_rim`, the black sheet of its void when `void_sheet` (none over a floor below).
static func _drop(rect: Rect2, index: int, broken_rim: bool = true, void_sheet: bool = true) -> StaticBody3D:
	var centre := rect.get_center()
	var body := StaticBody3D.new()
	body.name = DROP_NAME % index
	body.collision_layer = Layers.RAIL
	body.collision_mask = 0
	body.position = Vector3(centre.x, ArenaFrame.WALL_HEIGHT * 0.5, centre.y)
	var shape := BoxShape3D.new()
	shape.size = Vector3(rect.size.x, ArenaFrame.WALL_HEIGHT, rect.size.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var floor_y := -ArenaFrame.WALL_HEIGHT * 0.5
	var void_mesh := MeshInstance3D.new()
	void_mesh.name = "Void"
	var plane := PlaneMesh.new()
	plane.size = rect.size
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = COLOR_PIT
	plane.material = dark
	void_mesh.mesh = plane
	void_mesh.position = Vector3(0.0, floor_y + 0.025, 0.0)
	void_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (Tier 2's clean opening and the gallery's fallen edge a well instead: no black sheet over it.)
	if broken_rim and void_sheet:
		body.add_child(void_mesh)
	else:
		void_mesh.free()
	# No striped frame: the broken floor's rim round the void (tier 2's clean openings their steel edge
	# instead, built by build()).
	if broken_rim:
		body.add_child(_rim(rect, floor_y))
	return body


## The broken rim of the floor round a drop: slabs of concrete, uneven, tilted,
## along every side of it (the wall's side has the wall). Rim, a Node3D.
static func _rim(rect: Rect2, floor_y: float) -> Node3D:
	var rim := Node3D.new()
	rim.name = "Rim"
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = COLOR_RIM
	concrete.roughness = 0.95
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(rect)
	var half := rect.size * 0.5
	for side: Vector2 in [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]:
		var along := Vector2(absf(side.y), absf(side.x))
		var length := rect.size.x if side.y != 0.0 else rect.size.y
		var count := maxi(2, roundi(length / RIM_STEP))
		for i in count:
			var slab := BoxMesh.new()
			slab.size = Vector3(RIM_STEP * rng.randf_range(0.7, 1.1), RIM_HEIGHT, RIM_WIDTH * rng.randf_range(0.6, 1.2))
			slab.material = concrete
			var piece := MeshInstance3D.new()
			piece.mesh = slab
			var t := -length * 0.5 + (float(i) + 0.5) * length / count
			var at := side * Vector2(half.x, half.y) + along * t
			piece.position = Vector3(at.x, floor_y + RIM_HEIGHT * 0.5, at.y)
			piece.rotation = Vector3(rng.randf_range(-0.12, 0.12), atan2(along.x, along.y) + PI * 0.5 + rng.randf_range(-0.15, 0.15), rng.randf_range(-0.1, 0.1))
			rim.add_child(piece)
	return rim


## The chute's hatch at `rect` (see HATCH_FRAME): its body on the rail layer that keeps walkers out (the rule
## of the shaft), its frame, its well, its rungs on the wall's side (`inward` points away from the wall) and
## its lid lying at `lid` (hatch_lid; Rect2(): stood up against the wall).
static func _hatch(rect: Rect2, index: int, inward: Vector2, lid: Rect2 = Rect2()) -> StaticBody3D:
	var centre := rect.get_center()
	var body := StaticBody3D.new()
	body.name = HATCH_NAME % index
	body.collision_layer = Layers.RAIL
	body.collision_mask = 0
	body.position = Vector3(centre.x, ArenaFrame.WALL_HEIGHT * 0.5, centre.y)
	var shape := BoxShape3D.new()
	shape.size = Vector3(rect.size.x, ArenaFrame.WALL_HEIGHT, rect.size.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var floor_y := -ArenaFrame.WALL_HEIGHT * 0.5
	# The hole in the body's space.
	var hole := Rect2(-rect.size * 0.5, rect.size)
	# The black sheet in the frame's opening - the grey room's; the art cuts
	# the floor round the hole and hides it (ShaftLook), the well seen.
	var pit := MeshInstance3D.new()
	pit.name = "Pit"
	var plane := PlaneMesh.new()
	plane.size = hole.grow(-HATCH_FRAME).size
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = COLOR_PIT
	plane.material = dark
	pit.mesh = plane
	pit.position = Vector3(0.0, floor_y + 0.01, 0.0)
	pit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(pit)
	# Its depth: dark grey under the frame to black below (under the floor
	# till the art cuts it).
	body.add_child(ShaftLook._well(hole, floor_y, HATCH_DEPTH))
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_FRAME
	steel.metallic = 0.5
	steel.roughness = 0.55
	body.add_child(_hatch_frame(hole, floor_y, steel))
	body.add_child(_hatch_rungs(hole, inward, floor_y, steel))
	var lying := Rect2(lid.position - centre, lid.size) if lid.has_area() else Rect2()
	body.add_child(_hatch_lid(hole, inward, lying, floor_y, steel))
	return body


## Where the lid of the hatch `rect` lies open: flipped over its edge across the wall, beside it along the
## wall - on the side towards the room's middle first, the other when that one is not free (_lid_free);
## Rect2() when neither is (it stands up against the wall).
static func hatch_lid(layout: RoomLayout, rect: Rect2, inward: Vector2) -> Rect2:
	var along := Vector2(absf(inward.y), absf(inward.x))
	var shift := along * (along.x * rect.size.x + along.y * rect.size.y)
	var sides: Array[Vector2] = [shift, -shift]
	if (rect.get_center() + shift).length() > (rect.get_center() - shift).length():
		sides.reverse()
	for offset in sides:
		var lid := Rect2(rect.position + offset, rect.size)
		if _lid_free(layout, lid, rect):
			return lid
	return Rect2()


## The floor of `lid` free for the lid of `hatch`: in the room, LID_CLEAR off
## its things, blocks, drops, shaft and other hatches, LID_FROM_DOOR off its
## doors and ways in, LID_FROM_ENV off its panels, pipes and barrels.
static func _lid_free(layout: RoomLayout, lid: Rect2, hatch: Rect2) -> bool:
	if not layout.bounds().grow(0.001).encloses(lid):
		return false
	var solids: Array[Rect2] = []
	solids.append_array(layout.obstacles)
	solids.append_array(layout.blocks)
	solids.append_array(layout.drops)
	if layout.has_shaft():
		solids.append(layout.shaft)
	for other in layout.hatches:
		if other != hatch:
			solids.append(other)
	for solid in solids:
		if solid.grow(LID_CLEAR).intersects(lid):
			return false
	for at in layout.doors:
		if lid.grow(LID_FROM_DOOR).has_point(at):
			return false
	for at in layout.entry_points:
		if lid.grow(LID_FROM_DOOR).has_point(at):
			return false
	for at in layout.panels + layout.pipes + layout.barrels:
		if lid.grow(LID_FROM_ENV).has_point(at):
			return false
	return true


## Four steel bars round `hole` (the body's space) flush with the floor:
## HATCH_FRAME over the hole's edge, HATCH_FRAME_OUT past it.
static func _hatch_frame(hole: Rect2, floor_y: float, steel: Material) -> Node3D:
	var frame := Node3D.new()
	frame.name = "Frame"
	var outer := hole.grow(HATCH_FRAME_OUT)
	var inner := hole.grow(-HATCH_FRAME)
	for bar: Rect2 in [
		Rect2(outer.position.x, outer.position.y, outer.size.x, inner.position.y - outer.position.y),
		Rect2(outer.position.x, inner.end.y, outer.size.x, outer.end.y - inner.end.y),
		Rect2(outer.position.x, inner.position.y, inner.position.x - outer.position.x, inner.size.y),
		Rect2(inner.end.x, inner.position.y, outer.end.x - inner.end.x, inner.size.y),
	]:
		var box := BoxMesh.new()
		box.size = Vector3(bar.size.x, HATCH_FRAME_HIGH * 2.0, bar.size.y)
		box.material = steel
		var piece := MeshInstance3D.new()
		piece.mesh = box
		piece.position = Vector3(bar.get_center().x, floor_y, bar.get_center().y)
		frame.add_child(piece)
	return frame


## Steel rungs down the hole's side at the wall (-inward), HATCH_RUNG_STEP
## apart, each a bar HATCH_RUNG_OUT off that side on two legs.
static func _hatch_rungs(hole: Rect2, inward: Vector2, floor_y: float, steel: Material) -> Node3D:
	var rungs := Node3D.new()
	rungs.name = "Rungs"
	var along := Vector2(-inward.y, inward.x)
	var reach := absf(inward.x) * hole.size.x + absf(inward.y) * hole.size.y
	var side := hole.get_center() - inward * reach * 0.5
	for step in HATCH_RUNGS:
		var y := floor_y - 0.25 - HATCH_RUNG_STEP * step
		var bar := side + inward * HATCH_RUNG_OUT
		rungs.add_child(_rod(Vector3(bar.x, y, bar.y), along, HATCH_RUNG_WIDE, steel))
		for end: float in [-0.5, 0.5]:
			var leg := side + inward * HATCH_RUNG_OUT * 0.5 + along * HATCH_RUNG_WIDE * end
			rungs.add_child(_rod(Vector3(leg.x, y, leg.y), inward, HATCH_RUNG_OUT, steel))
	return rungs


## A square steel rod `length` long along `direction` (an axis of XZ), centred at `at`.
static func _rod(at: Vector3, direction: Vector2, length: float, steel: Material, thick: float = 0.03) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3(absf(direction.x) * length + absf(direction.y) * thick, thick, absf(direction.y) * length + absf(direction.x) * thick)
	box.material = steel
	var rod := MeshInstance3D.new()
	rod.mesh = box
	rod.position = at
	return rod


## The lid flipped open, its underside up (its rim and cross ribs): lying at
## `lid` (the body's space) beside the hole, hinged to the frame on the edge
## they share; with no `lid`, stood up against the wall on the hole's wall
## side, its underside to the room.
static func _hatch_lid(hole: Rect2, inward: Vector2, lid: Rect2, floor_y: float, steel: Material) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Lid"
	var along := Vector2(-inward.y, inward.x)
	var long := absf(along.x) * hole.size.x + absf(along.y) * hole.size.y - 0.04
	var deep := absf(inward.x) * hole.size.x + absf(inward.y) * hole.size.y - 0.04
	holder.add_child(_lid_plate(hole, inward, lid, floor_y, steel, long, deep))
	# Its hinges: on the edge the lid and the hole share, or at the wall.
	var reach := absf(inward.x) * hole.size.x + absf(inward.y) * hole.size.y
	var hinge_line: Vector2
	var hinge_axis: Vector2
	var hinge_span: float
	if lid.has_area():
		hinge_line = (hole.get_center() + lid.get_center()) * 0.5
		hinge_axis = inward
		hinge_span = deep
	else:
		hinge_line = hole.get_center() - inward * (reach * 0.5 - 0.03)
		hinge_axis = along
		hinge_span = long
	for end: float in [-0.3, 0.3]:
		var at := hinge_line + hinge_axis * hinge_span * end
		holder.add_child(_lid_hinge("Hinge%d" % (0 if end < 0.0 else 1), Vector3(at.x, floor_y + 0.035, at.y), hinge_axis, steel))
	return holder


## The lid's plate, `long` along the wall and `deep` across it, in its own space (x along the wall, z across it,
## its underside +y): lying at `lid`, or stood up at the hole's wall side with no `lid`.
static func _lid_plate(hole: Rect2, inward: Vector2, lid: Rect2, floor_y: float, steel: Material, long: float, deep: float) -> Node3D:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = COLOR_LID
	iron.metallic = 0.4
	iron.roughness = 0.5
	var along := Vector2(-inward.y, inward.x)
	var a3 := Vector3(along.x, 0.0, along.y)
	var i3 := Vector3(inward.x, 0.0, inward.y)
	var plate := Node3D.new()
	plate.name = "Plate"
	var reach := absf(inward.x) * hole.size.x + absf(inward.y) * hole.size.y
	if lid.has_area():
		plate.transform = Transform3D(Basis(a3, Vector3.UP, -i3), Vector3(lid.get_center().x, floor_y, lid.get_center().y))
	else:
		var wall := hole.get_center() - inward * reach * 0.5 + inward * 0.01
		plate.transform = Transform3D(Basis(a3, i3, a3.cross(i3)), Vector3(wall.x, floor_y + deep * 0.5 + 0.02, wall.y))
	var sheet := BoxMesh.new()
	sheet.size = Vector3(long, HATCH_LID_THICK, deep)
	sheet.material = iron
	var face := MeshInstance3D.new()
	face.name = "Sheet"
	face.mesh = sheet
	face.position = Vector3(0.0, HATCH_LID_THICK * 0.5, 0.0)
	plate.add_child(face)
	_lid_ribs(plate, long, deep, steel)
	return plate


## The plate's rim and its two ribs corner to corner, on its underside.
static func _lid_ribs(plate: Node3D, long: float, deep: float, steel: Material) -> void:
	var top := HATCH_LID_THICK + 0.015
	for bar: Array in [
		[Vector3(0.0, top, -deep * 0.5 + 0.03), Vector3(long, 0.03, 0.06)],
		[Vector3(0.0, top, deep * 0.5 - 0.03), Vector3(long, 0.03, 0.06)],
		[Vector3(-long * 0.5 + 0.03, top, 0.0), Vector3(0.06, 0.03, deep)],
		[Vector3(long * 0.5 - 0.03, top, 0.0), Vector3(0.06, 0.03, deep)],
	]:
		var box := BoxMesh.new()
		box.size = bar[1]
		box.material = steel
		var piece := MeshInstance3D.new()
		piece.mesh = box
		piece.position = bar[0]
		plate.add_child(piece)
	var diagonal := Vector2(long, deep).length() - 0.12
	for turn: float in [1.0, -1.0]:
		var box := BoxMesh.new()
		box.size = Vector3(diagonal, 0.03, 0.05)
		box.material = steel
		var rib := MeshInstance3D.new()
		rib.mesh = box
		rib.position = Vector3(0.0, top, 0.0)
		rib.rotation.y = turn * atan2(deep, long)
		plate.add_child(rib)


## One hinge's barrel at `at`, lying along `axis` (an axis of XZ).
static func _lid_hinge(named: String, at: Vector3, axis: Vector2, steel: Material) -> MeshInstance3D:
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.035
	barrel.bottom_radius = 0.035
	barrel.height = 0.16
	barrel.material = steel
	var hinge := MeshInstance3D.new()
	hinge.name = named
	hinge.mesh = barrel
	hinge.position = at
	if absf(axis.x) > 0.5:
		hinge.rotation.z = PI * 0.5
	else:
		hinge.rotation.x = PI * 0.5
	return hinge
