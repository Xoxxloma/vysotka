## The lift shaft in the look of the gutted flat (D-037): a dark well going down
## through a hole in the floor instead of a black sheet on it. The floor is drawn
## round the hole in four thin slabs of its own material (the Floor's box is hidden;
## its body stays whole); the well's walls go PIT_DEPTH down, dark at the top
## and black below, onto a black bottom. Task 4 (rule 5, the lead after
## 6120618): no white and black edge - the shaft is a thing: a steel edge of dark
## angle iron round the hole, the remains of a fence on its sides that face the
## room (railing_broken, posts without it), the cable of the lift hanging into it
## and a faint cold light from below - but in the ventilation (rules §8г.20, no
## railings there): a hole torn in the sheet steel, dark inside (_torn). It only
## draws: the shaft's body, the edge that keeps walkers out and the fall stay
## the Arena's.
class_name ShaftLook
extends RefCounted

const PIT_DEPTH := 3.0
## The slabs round the hole are this thin: a thick one shows its tiled side down
## the well, where its dark wall should be.
const SLAB := 0.05
const COLOR_TOP := Color(0.13, 0.135, 0.15)
const COLOR_DEEP := Color(0.0, 0.0, 0.0)
const FLOOR_NAME := "AroundShaft"
const WELL_NAME := "Well"
const EDGE_NAME := "SteelEdge"
const COLOR_STEEL := Color(0.24, 0.25, 0.28)
const ANGLE_WIDTH := 0.12
const ANGLE_HEIGHT := 0.07
const FENCE_HEIGHT := 1.0
const COLOR_GLOW := Color(0.55, 0.62, 0.75)
const GLOW_ENERGY := 0.8
const GLOW_REACH := 4.5
## Rules §8г.20 (the author: no railings in the ventilation, RoomLayout.railings
## false): the hole torn in the sheet steel - a tongue every TORN_STEP along each
## side (TORN_GAP of them torn off), TORN_REACH long, bent TORN_BEND degrees
## down into the dark.
const TORN_STEP := 0.3
const TORN_GAP := 0.15
const TORN_REACH := Vector2(0.12, 0.4)
const TORN_BEND := Vector2(20.0, 70.0)
const TORN_THICK := 0.02
const COLOR_TORN := Color(0.36, 0.38, 0.41)


## Dresses the shaft of `layout` in `geometry` (with its Floor and Shaft
## bodies): the floor gets its hole, `look` the well. Task 27, §6: the floor
## gets the chute hatches' holes too, their black sheets give way to their
## wells (EnvTargets._hatch). Nothing without a shaft or a hatch.
static func dress(layout: RoomLayout, geometry: Node3D, look: Node3D) -> bool:
	if not layout.has_shaft() and layout.hatches.is_empty():
		return false
	var floor_body := geometry.get_node_or_null(^"Floor") as Node3D
	var shaft_body := geometry.get_node_or_null(^"Shaft") as Node3D
	if floor_body == null or (layout.has_shaft() and shaft_body == null):
		return false
	var floor_meshes := floor_body.find_children("*", "MeshInstance3D", false, false)
	if floor_meshes.is_empty():
		return false
	var floor_mesh := floor_meshes[0] as MeshInstance3D
	var slab := floor_mesh.mesh as BoxMesh
	if slab == null:
		return false
	# The floor's box in the room: its top at y = 0.
	var floor_size := slab.size
	var floor_centre := floor_body.position + floor_mesh.position
	var top := floor_centre.y + floor_size.y * 0.5
	var outer := Rect2(floor_centre.x - floor_size.x * 0.5, floor_centre.z - floor_size.z * 0.5, floor_size.x, floor_size.z)
	var holes: Array[Rect2] = []
	if layout.has_shaft():
		holes.append(layout.shaft)
	holes.append_array(layout.hatches)
	# The slabs hang under the Floor's body, in its space, the floor's material on them.
	var around := Node3D.new()
	around.name = FLOOR_NAME
	floor_body.add_child(around)
	for piece: Rect2 in _around(outer, holes):
		if piece.size.x <= 0.001 or piece.size.y <= 0.001:
			continue
		var box := BoxMesh.new()
		box.size = Vector3(piece.size.x, SLAB, piece.size.y)
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		mesh.material_override = floor_mesh.material_override
		mesh.position = Vector3(
			piece.get_center().x - floor_body.position.x, top - SLAB * 0.5 - floor_body.position.y, piece.get_center().y - floor_body.position.z
		)
		around.add_child(mesh)
	floor_mesh.visible = false
	for index in layout.hatches.size():
		var hatch := geometry.get_node_or_null(NodePath(EnvTargets.HATCH_NAME % index))
		if hatch != null and hatch.get_node_or_null(^"Pit") is MeshInstance3D:
			(hatch.get_node(^"Pit") as MeshInstance3D).visible = false
	if not layout.has_shaft():
		return true
	var hole := layout.shaft
	# The black sheet the grey room draws over the hole gives way to the well.
	var pit := shaft_body.get_node_or_null(^"Pit") as MeshInstance3D
	if pit != null:
		pit.visible = false
	var furnace := layout.pit_look == RoomLayout.PIT_FURNACE
	look.add_child(_well(hole, top, FURNACE_DEPTH if furnace else PIT_DEPTH, FURNACE_LOW if furnace else COLOR_DEEP))
	# Task 4: the striped edge gives way to the steel one, the fence, the cable, the light.
	var stripes := shaft_body.get_node_or_null(^"Rail") as Node3D
	if stripes != null:
		stripes.visible = false
	look.add_child(_furnace(hole, top) if furnace else _steel(layout, hole, top))
	return true


## Rules §8яв.5 (task 24): the foundry's furnace pit - its edge read from above
## (yellow-black, muted: the workshops' markings, never the elite's glowing
## gold), the molten metal at its bottom amber, not red, its glow on the floor
## round it; a low steel railing on three sides, the near one open (the glow
## seen). Only the look: the body and the fall are the shaft's.
const FURNACE_NAME := "FurnaceEdge"
const FURNACE_DEPTH := 1.6
const FURNACE_LOW := Color(0.55, 0.27, 0.06)
const FURNACE_MOLTEN := Color(0.85, 0.45, 0.12)
const FURNACE_GLOW := Color(1.0, 0.6, 0.25)
const FURNACE_GLOW_ENERGY := 3.0
const FURNACE_GLOW_REACH := 6.5
## Task 27, §4: the molten's crust, its glow's strength; its sparks.
const FURNACE_CRUST := Color(0.16, 0.08, 0.03)
const FURNACE_MOLTEN_ENERGY := 2.6
const FURNACE_SPARK := Color(1.0, 0.62, 0.25)
const SPARKS := 36
static var _molten_map: ImageTexture
## The edge: its stripes, how wide and high round the hole.
const MARK_YELLOW := Color(0.55, 0.47, 0.16)
const MARK_BLACK := Color(0.08, 0.08, 0.09)
const MARK_STRIPE := 0.5
const MARK_WIDTH := 0.28
const MARK_HEIGHT := 0.1
const RAIL_HEIGHT := 0.95
## QA's colours (§8яв.6): the workshops' yellow of their markings, in this group.
const MARKINGS_GROUP := &"t2_markings"


static func _furnace(hole: Rect2, top: float) -> Node3D:
	var edge := Node3D.new()
	edge.name = FURNACE_NAME
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = MARK_YELLOW
	yellow.roughness = 0.9
	var black := StandardMaterial3D.new()
	black.albedo_color = MARK_BLACK
	black.roughness = 0.9
	var half := hole.size * 0.5
	var centre := hole.get_center()
	# The curb of stripes round the hole, outside it.
	for side: Vector2 in [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]:
		var along_x := side.y != 0.0
		var length := (hole.size.x if along_x else hole.size.y) + MARK_WIDTH * 2.0
		var count := maxi(roundi(length / MARK_STRIPE), 2)
		for i in count:
			var stripe := BoxMesh.new()
			var piece_length := length / count
			stripe.size = Vector3(piece_length, MARK_HEIGHT, MARK_WIDTH) if along_x else Vector3(MARK_WIDTH, MARK_HEIGHT, piece_length)
			stripe.material = yellow if i % 2 == 0 else black
			var piece := MeshInstance3D.new()
			piece.name = "Mark"
			piece.mesh = stripe
			piece.add_to_group(MARKINGS_GROUP)
			var t := -length * 0.5 + (float(i) + 0.5) * piece_length
			var at := centre + side * (half + Vector2(MARK_WIDTH, MARK_WIDTH) * 0.5) + (Vector2(t, 0.0) if along_x else Vector2(0.0, t))
			piece.position = Vector3(at.x, top + MARK_HEIGHT * 0.5, at.y)
			edge.add_child(piece)
	# The railing on the far and the side ones: posts and a top rail of dark steel.
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_STEEL
	steel.metallic = 0.6
	steel.roughness = 0.45
	for side: Vector2 in [Vector2(0.0, -1.0), Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]:
		var along_x := side.y != 0.0
		var length := (hole.size.x if along_x else hole.size.y) + MARK_WIDTH * 2.0
		var at := centre + side * (half + Vector2(MARK_WIDTH, MARK_WIDTH))
		var rail := BoxMesh.new()
		rail.size = Vector3(length, 0.05, 0.05) if along_x else Vector3(0.05, 0.05, length)
		rail.material = steel
		var top_rail := MeshInstance3D.new()
		top_rail.name = "Rail"
		top_rail.mesh = rail
		top_rail.position = Vector3(at.x, top + RAIL_HEIGHT, at.y)
		edge.add_child(top_rail)
		for i in 3:
			var post := BoxMesh.new()
			post.size = Vector3(0.05, RAIL_HEIGHT, 0.05)
			post.material = steel
			var mesh := MeshInstance3D.new()
			mesh.name = "Post"
			mesh.mesh = post
			var t := (float(i) - 1.0) * length * 0.48
			var spot := at + (Vector2(t, 0.0) if along_x else Vector2(0.0, t))
			mesh.position = Vector3(spot.x, top + RAIL_HEIGHT * 0.5, spot.y)
			edge.add_child(mesh)
	# The molten metal: a glowing sheet at the bottom, the flame on noise over it.
	var molten := PlaneMesh.new()
	molten.size = hole.size * 0.96
	# Task 27, §4 (the critic after a09953c): its glow from the middle to the
	# edge in its emission (a map of its own), its paint a dark crust.
	var hot := StandardMaterial3D.new()
	hot.albedo_color = FURNACE_CRUST
	hot.roughness = 0.6
	hot.emission_enabled = true
	hot.emission = FURNACE_MOLTEN
	hot.emission_texture = _molten_glow()
	hot.emission_energy_multiplier = FURNACE_MOLTEN_ENERGY
	molten.material = hot
	var sheet := MeshInstance3D.new()
	sheet.name = "Molten"
	sheet.mesh = molten
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position = Vector3(centre.x, top - FURNACE_DEPTH + 0.02, centre.y)
	edge.add_child(sheet)
	var flame := ChamberFx.flame_disc(minf(hole.size.x, hole.size.y) * 0.5)
	flame.name = "MoltenFlame"
	flame.position = Vector3(centre.x, top - FURNACE_DEPTH + 0.06, centre.y)
	edge.add_child(flame)
	edge.add_child(_sparks(hole, top - FURNACE_DEPTH + 0.1))
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.position = Vector3(centre.x, top + 0.4, centre.y)
	glow.light_color = FURNACE_GLOW
	glow.light_energy = FURNACE_GLOW_ENERGY
	glow.omni_range = FURNACE_GLOW_REACH
	glow.shadow_enabled = false
	edge.add_child(glow)
	return edge


## The molten's glow: white in the middle to a dim edge, mottled (made once).
static func _molten_glow() -> ImageTexture:
	if _molten_map != null:
		return _molten_map
	var size := 128
	var noise := FastNoiseLite.new()
	noise.seed = 1600
	noise.frequency = 0.06
	var mottle := noise.get_seamless_image(size, size)
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for x in size:
		for y in size:
			var off := Vector2(x - size * 0.5, y - size * 0.5).length() / (size * 0.5)
			var glow := lerpf(1.0, 0.28, smoothstep(0.0, 1.0, off)) * (0.82 + mottle.get_pixel(x, y).r * 0.3)
			image.set_pixel(x, y, Color(glow, glow, glow))
	image.generate_mipmaps()
	_molten_map = ImageTexture.create_from_image(image)
	return _molten_map


## The melt's sparks: amber specks thrown up from it, falling back.
static func _sparks(hole: Rect2, low: float) -> GPUParticles3D:
	var sparks := GPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.amount = SPARKS
	sparks.lifetime = 1.4
	sparks.position = Vector3(hole.get_center().x, low, hole.get_center().y)
	sparks.visibility_aabb = AABB(Vector3(-hole.size.x, -0.5, -hole.size.y), Vector3(hole.size.x * 2.0, 4.0, hole.size.y * 2.0))
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(hole.size.x * 0.3, 0.05, hole.size.y * 0.3)
	motion.direction = Vector3.UP
	motion.spread = 22.0
	motion.initial_velocity_min = 2.2
	motion.initial_velocity_max = 3.8
	motion.gravity = Vector3(0.0, -4.0, 0.0)
	motion.scale_min = 0.6
	motion.scale_max = 1.0
	sparks.process_material = motion
	var quad := QuadMesh.new()
	quad.size = Vector2(0.06, 0.06)
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = FURNACE_SPARK
	hot.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	hot.billboard_keep_scale = true
	quad.material = hot
	sparks.draw_pass_1 = quad
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sparks


## The shaft as a thing: the angle iron round the hole, what is left of a fence
## on its sides that face the room, the lift's cable, a cold light from below.
static func _steel(layout: RoomLayout, hole: Rect2, top: float) -> Node3D:
	if not layout.railings:
		return _torn(hole, top)
	var edge := Node3D.new()
	edge.name = EDGE_NAME
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_STEEL
	steel.metallic = 0.6
	steel.roughness = 0.45
	var half := hole.size * 0.5
	var centre := hole.get_center()
	for side: Vector2 in [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]:
		var along_x := side.y != 0.0
		var length := hole.size.x if along_x else hole.size.y
		var angle := BoxMesh.new()
		angle.size = Vector3(length + ANGLE_WIDTH * 2.0, ANGLE_HEIGHT, ANGLE_WIDTH) if along_x else Vector3(ANGLE_WIDTH, ANGLE_HEIGHT, length + ANGLE_WIDTH * 2.0)
		angle.material = steel
		var bar := MeshInstance3D.new()
		bar.mesh = angle
		var at := centre + side * (half + Vector2(ANGLE_WIDTH, ANGLE_WIDTH) * 0.5)
		bar.position = Vector3(at.x, top + ANGLE_HEIGHT * 0.5, at.y)
		edge.add_child(bar)
	# The fence on the sides that face the room: the south one, and the one
	# towards the middle of the room.
	var sides: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(-signf(centre.x) if absf(centre.x) > 0.01 else 1.0, 0.0)]
	var scene := ObstacleLook.scene_of("railing_broken")
	for side in sides:
		var along_x := side.y != 0.0
		var length := hole.size.x if along_x else hole.size.y
		var at := centre + side * (half + Vector2(ANGLE_WIDTH, ANGLE_WIDTH))
		if scene != null:
			var box := ObstacleLook.bounds_of("railing_broken")
			var scale := minf(length * 0.8 / maxf(box.size.x, 0.001), FENCE_HEIGHT / maxf(box.size.y, 0.001))
			var fence := scene.instantiate() as Node3D
			fence.name = "Fence"
			fence.scale = Vector3.ONE * scale
			fence.rotation = Vector3(0.12 * side.y, 0.0 if along_x else PI * 0.5, 0.08)
			fence.position = Vector3(at.x, top - box.position.y * scale, at.y)
			edge.add_child(fence)
		else:
			for i in 3:
				var post := BoxMesh.new()
				post.size = Vector3(0.06, FENCE_HEIGHT, 0.06)
				post.material = steel
				var mesh := MeshInstance3D.new()
				mesh.mesh = post
				var t := (float(i) - 1.0) * length * 0.4
				var spot := at + (Vector2(t, 0.0) if along_x else Vector2(0.0, t))
				mesh.position = Vector3(spot.x, top + FENCE_HEIGHT * 0.5, spot.y)
				mesh.rotation.z = 0.15 * float(i - 1)
				edge.add_child(mesh)
	edge.add_child(_cable(hole, top, steel))
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.position = Vector3(centre.x, top - PIT_DEPTH * 0.6, centre.y)
	glow.light_color = COLOR_GLOW
	glow.light_energy = GLOW_ENERGY
	glow.omni_range = GLOW_REACH
	glow.shadow_enabled = false
	edge.add_child(glow)
	return edge


## Rules §8г.20 (the author: «перил в вентиляции нет совсем»): the shaft of
## a vent place is a hole torn through the sheet steel of its floor - jagged
## tongues of it bent down into the dark along every side; no angle iron, no
## fence, no light from below; the lift's cable still hangs in it.
static func _torn(hole: Rect2, top: float) -> Node3D:
	var edge := Node3D.new()
	edge.name = EDGE_NAME
	var sheet := StandardMaterial3D.new()
	sheet.albedo_color = COLOR_TORN
	sheet.metallic = 0.5
	sheet.roughness = 0.55
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(hole)
	var half := hole.size * 0.5
	var centre := hole.get_center()
	for side: Vector2 in [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]:
		var along_x := side.y != 0.0
		var length := hole.size.x if along_x else hole.size.y
		var count := maxi(roundi(length / TORN_STEP), 2)
		for i in count:
			if rng.randf() < TORN_GAP:
				continue
			var reach := rng.randf_range(TORN_REACH.x, TORN_REACH.y)
			var tongue := BoxMesh.new()
			tongue.size = Vector3(length / count * rng.randf_range(0.6, 1.0), TORN_THICK, reach)
			tongue.material = sheet
			var piece := MeshInstance3D.new()
			piece.name = "Tongue"
			piece.mesh = tongue
			piece.position = Vector3(0.0, 0.0, reach * 0.5)
			# Hinged on the edge at the floor's top, its +Z into the hole, bent down.
			var hinge := Node3D.new()
			var t := -length * 0.5 + (float(i) + 0.5) * length / count
			var at := centre + side * half + (Vector2(t, 0.0) if along_x else Vector2(0.0, t))
			hinge.position = Vector3(at.x, top - TORN_THICK * 0.5, at.y)
			hinge.rotation = Vector3(deg_to_rad(rng.randf_range(TORN_BEND.x, TORN_BEND.y)), atan2(-side.x, -side.y), rng.randf_range(-0.2, 0.2))
			hinge.add_child(piece)
			edge.add_child(hinge)
	edge.add_child(_cable(hole, top, sheet))
	return edge


## The lift's cable hanging into the shaft `hole`.
static func _cable(hole: Rect2, top: float, steel: Material) -> MeshInstance3D:
	var half := hole.size * 0.5
	var centre := hole.get_center()
	var cable := CylinderMesh.new()
	cable.top_radius = 0.02
	cable.bottom_radius = 0.02
	cable.height = PIT_DEPTH + 3.0
	cable.material = steel
	var rope := MeshInstance3D.new()
	rope.name = "Cable"
	rope.mesh = cable
	rope.position = Vector3(centre.x + half.x * 0.3, top + 1.5 - PIT_DEPTH * 0.5, centre.y - half.y * 0.2)
	rope.rotation.z = 0.04
	return rope


## The floor round `holes` inside `outer`: cut along every hole's sides into
## cells, those under no hole kept and joined along each row (one hole: the
## strips north and south of it the whole width, the pieces west and east).
static func _around(outer: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var xs: Array[float] = [outer.position.x, outer.end.x]
	var zs: Array[float] = [outer.position.y, outer.end.y]
	for hole in holes:
		var cut := hole.intersection(outer)
		if cut.has_area():
			xs.append_array([cut.position.x, cut.end.x])
			zs.append_array([cut.position.y, cut.end.y])
	xs = _levels(xs)
	zs = _levels(zs)
	var out: Array[Rect2] = []
	for row in zs.size() - 1:
		var run := Rect2()
		for column in xs.size() - 1:
			var cell := Rect2(xs[column], zs[row], xs[column + 1] - xs[column], zs[row + 1] - zs[row])
			var under := holes.any(func(hole: Rect2) -> bool: return hole.has_point(cell.get_center()))
			if not under:
				run = cell if not run.has_area() else run.merge(cell)
			elif run.has_area():
				out.append(run)
				run = Rect2()
		if run.has_area():
			out.append(run)
	return out


static func _levels(values: Array[float]) -> Array[float]:
	values.sort()
	var out: Array[float] = []
	for value in values:
		if out.is_empty() or value - out[-1] > 0.0001:
			out.append(value)
	return out


## Four walls down from the edge of `hole` at height `top`, `depth` deep, facing
## in, and a bottom: dark grey at the top, `low` below (black for the lift's).
static func _well(hole: Rect2, top: float, depth: float = PIT_DEPTH, low: Color = COLOR_DEEP) -> MeshInstance3D:
	var shape := ImmediateMesh.new()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [
		Vector2(hole.position.x, hole.position.y), Vector2(hole.end.x, hole.position.y),
		Vector2(hole.end.x, hole.end.y), Vector2(hole.position.x, hole.end.y),
	]
	var bottom := top - depth
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var a_top := Vector3(a.x, top, a.y)
		var b_top := Vector3(b.x, top, b.y)
		var a_low := Vector3(a.x, bottom, a.y)
		var b_low := Vector3(b.x, bottom, b.y)
		for vertex: Array in [[a_top, COLOR_TOP], [b_top, COLOR_TOP], [b_low, low], [a_top, COLOR_TOP], [b_low, low], [a_low, low]]:
			shape.surface_set_color(vertex[1])
			shape.surface_add_vertex(vertex[0])
	for vertex: Vector2 in [corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]]:
		shape.surface_set_color(low)
		shape.surface_add_vertex(Vector3(vertex.x, bottom, vertex.y))
	shape.surface_end()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	# The colours above are as seen on the screen, not linear.
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var well := MeshInstance3D.new()
	well.name = WELL_NAME
	well.mesh = shape
	well.material_override = material
	well.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return well
