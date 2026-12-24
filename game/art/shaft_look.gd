## The lift shaft's look (D-037): a dark well down through a hole in the floor, the floor drawn round it in
## thin slabs; the freight lift's frame, band, railing and lamp (_steel) or the tier's own lift (LiftLook), in
## the ventilation a torn hole with no railings (§8г.20, _torn). It only draws: the body, the edge and the fall are the Arena's.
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
const COLOR_GLOW := Color(0.55, 0.62, 0.75)
const GLOW_ENERGY := 0.8
const GLOW_REACH := 4.5
## Rules §8г.20 (no railings in the ventilation, RoomLayout.railings
## false): the hole torn in the sheet steel - a tongue every TORN_STEP along each
## side (TORN_GAP of them torn off), TORN_REACH long, bent TORN_BEND degrees
## down into the dark.
const TORN_STEP := 0.3
const TORN_GAP := 0.15
const TORN_REACH := Vector2(0.12, 0.4)
const TORN_BEND := Vector2(20.0, 70.0)
const TORN_THICK := 0.02
const COLOR_TORN := Color(0.36, 0.38, 0.41)
## The four sides of a hole, outward.
const SIDES: Array[Vector2] = [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]
## A side faces the room when the floor goes on this far past it.
const OPEN_PAST := 0.4
## The band of yellow-black stripes outside the angle iron, its stripes this long.
const LIFT_BAND := 0.16
const LIFT_BAND_HEIGHT := 0.03
const LIFT_STRIPE := 0.35
## The low railing: its top rail this high, its tubes this thick, its posts about this far apart.
const LIFT_RAIL_HEIGHT := 0.9
const LIFT_TUBE := 0.025
const LIFT_POST_STEP := 1.0
const RAILING_NAME := "Railing"
## The guide rails (x by z) down the well's side walls.
const GUIDE_SIZE := Vector2(0.08, 0.14)
## The lift's cables, this many, this far apart.
const CABLES := 3
const CABLE_APART := 0.12
## The lift's lamp: its housing, how far under the floor, its lens dark till a lift comes.
const LAMP_NAME := "LiftLamp"
## A spot from the camera, not a dot.
const LAMP_SIZE := Vector3(0.36, 0.26, 0.14)
const LAMP_DROP := 0.35
const LAMP_OFF := Color(0.3, 0.17, 0.04)


## Dresses the shaft of `layout` in `geometry` (with its Floor and Shaft
## bodies): the floor gets its hole, `look` the well. The floor gets the chute
## hatches' holes too, their black sheets give way to their wells
## (EnvTargets._hatch). Nothing without a shaft or a hatch.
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
		var hatch := geometry.get_node_or_null(NodePath(ArenaFrame.HATCH_NAME % index))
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
	# The striped edge gives way to the steel one, the fence, the cable, the light.
	var stripes := shaft_body.get_node_or_null(^"Rail") as Node3D
	if stripes != null:
		stripes.visible = false
	look.add_child(_furnace(hole, top) if furnace else _steel(layout, hole, top))
	return true


## Rules §8яв.5: the foundry's furnace pit - its edge read from above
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
## The molten's crust, its glow's strength; its sparks.
const FURNACE_CRUST := Color(0.16, 0.08, 0.03)
const FURNACE_MOLTEN_ENERGY := 2.6
const FURNACE_SPARK := Color(1.0, 0.62, 0.25)
const SPARKS := 36
static var _molten_map: ImageTexture
const MARK_STRIPE := 0.5
const MARK_WIDTH := 0.28
const MARK_HEIGHT := 0.1
const RAIL_HEIGHT := 0.95
## The workshops' yellow of their markings (§8яв.6), in this group for the colour checks.
const MARKINGS_GROUP := &"t2_markings"


static func _furnace(hole: Rect2, top: float) -> Node3D:
	var edge := Node3D.new()
	edge.name = FURNACE_NAME
	_furnace_curb(edge, hole, top)
	_furnace_railing(edge, hole, top)
	_molten(edge, hole, top)
	var centre := hole.get_center()
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.position = Vector3(centre.x, top + 0.4, centre.y)
	glow.light_color = FURNACE_GLOW
	glow.light_energy = FURNACE_GLOW_ENERGY
	glow.omni_range = FURNACE_GLOW_REACH
	glow.shadow_enabled = false
	edge.add_child(glow)
	return edge


## The furnace's curb of yellow-black stripes round the hole, outside it.
static func _furnace_curb(edge: Node3D, hole: Rect2, top: float) -> void:
	var yellow := _mark_paint(RoomKit.MARK_YELLOW)
	var black := _mark_paint(RoomKit.MARK_BLACK)
	var half := hole.size * 0.5
	var centre := hole.get_center()
	for side: Vector2 in SIDES:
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


## The furnace's railing on the far and the side ones: posts and a top rail of dark steel.
static func _furnace_railing(edge: Node3D, hole: Rect2, top: float) -> void:
	var steel := _steel_material()
	var half := hole.size * 0.5
	var centre := hole.get_center()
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


## The molten metal at the furnace's bottom: a glowing sheet (its glow from the middle to the edge in its
## emission, a map of its own; its paint a dark crust), the flame on noise over it, its sparks.
static func _molten(edge: Node3D, hole: Rect2, top: float) -> void:
	var centre := hole.get_center()
	var molten := PlaneMesh.new()
	molten.size = hole.size * 0.96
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


## The dark steel of a frame, its pieces sharing it.
static func _steel_material() -> StandardMaterial3D:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_STEEL
	steel.metallic = 0.6
	steel.roughness = 0.45
	return steel


## The markings' matt paint of `color` (the yellow, the black).
static func _mark_paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.9
	return paint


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


## The freight lift's shaft: a square well with a frame - the angle iron round the
## hole, a muted yellow-black band outside it on the sides that face the room (the
## workshops' markings, MARK_YELLOW: never the allies' gold), a low tube railing past
## the band on those sides (none against a wall), the guide rails down the well's
## side walls, the lift's cables into the dark, its amber lamp on the well's far
## wall under the floor (dark till a lift comes: FreightLift), the cold light
## from below. It only draws: a body knocked over shaft/min_speed goes over the
## railing and falls by the Arena's rules, a walker is held by the edge. A tier with a
## lift of its own (TierDress.lift_look) has its edge and landing in place of the frame,
## the band, the railing, the cables and the lamp.
static func _steel(layout: RoomLayout, hole: Rect2, top: float) -> Node3D:
	var own := TierDress.of(layout).lift_look()
	if own == null and not layout.railings:
		return _torn(hole, top)
	var edge := Node3D.new()
	edge.name = EDGE_NAME
	var steel := _steel_material()
	var centre := hole.get_center()
	var open := open_sides(layout, hole)
	if own != null:
		own.rim(edge, hole, top, open, layout.railings)
	else:
		_freight_frame(edge, hole, top, open, steel)
	for guide in _guides(hole, top, steel):
		edge.add_child(guide)
	# (Its cables hang in sight over the floor: a freight lift's.)
	for index in (0 if own != null else CABLES):
		var cable := _cable(hole, top, steel)
		if index > 0:
			cable.name = "Cable%d" % (index + 1)
			cable.position.x += CABLE_APART * float(index)
			cable.rotation.z = -0.02 * float(index)
		edge.add_child(cable)
	# (No lift runs where there are no railings: no landing tells of one.)
	var landing: Node3D = null
	if layout.railings:
		landing = own.landing(layout, hole, top, open) if own != null else _lamp(layout, hole, top, open)
	if landing != null:
		edge.add_child(landing)
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.position = Vector3(centre.x, top - PIT_DEPTH * 0.6, centre.y)
	glow.light_color = own.light() if own != null else COLOR_GLOW
	glow.light_energy = GLOW_ENERGY
	glow.omni_range = GLOW_REACH
	glow.shadow_enabled = false
	edge.add_child(glow)
	# The freight lift through it now and then (not the shaft room's, whose cabin
	# hangs still).
	if FreightLift.runs_in(layout):
		edge.add_child(FreightLift.make(layout, hole, top, landing))
	return edge


## The freight lift's frame under `edge`: the angle iron round the whole hole, the band and the railing on its
## `open` sides.
static func _freight_frame(edge: Node3D, hole: Rect2, top: float, open: Array[Vector2], steel: Material) -> void:
	var half := hole.size * 0.5
	for side: Vector2 in SIDES:
		var along_x := side.y != 0.0
		var length := hole.size.x if along_x else hole.size.y
		var angle := BoxMesh.new()
		angle.size = Vector3(length + ANGLE_WIDTH * 2.0, ANGLE_HEIGHT, ANGLE_WIDTH) if along_x else Vector3(ANGLE_WIDTH, ANGLE_HEIGHT, length + ANGLE_WIDTH * 2.0)
		angle.material = steel
		var bar := MeshInstance3D.new()
		bar.mesh = angle
		var at := hole.get_center() + side * (half + Vector2(ANGLE_WIDTH, ANGLE_WIDTH) * 0.5)
		bar.position = Vector3(at.x, top + ANGLE_HEIGHT * 0.5, at.y)
		edge.add_child(bar)
	_band(edge, hole, top, open)
	var railing := _railing(hole, top, open, steel)
	if railing.get_child_count() > 0:
		edge.add_child(railing)


## The sides of `hole` (of SIDES) that face the room: past them is floor, not a
## wall (the shafts by a far wall: three; in a corner: two; in the middle: four).
static func open_sides(layout: RoomLayout, hole: Rect2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var room := layout.bounds().grow(-0.05)
	var half := hole.size * 0.5
	for side: Vector2 in SIDES:
		if room.has_point(hole.get_center() + side * (half + Vector2(OPEN_PAST, OPEN_PAST))):
			out.append(side)
	return out


## Shared with art/pit_edge.gd (tier 2's holes as the lift's): the angle iron
## round `hole` on its `open` sides, its yellow-black band and (`railings`)
## its low tube railing under `edge`, `top` the floor's height.
static func frame(edge: Node3D, hole: Rect2, top: float, open: Array[Vector2], railings: bool) -> void:
	var steel := _steel_material()
	var half := hole.size * 0.5
	var centre := hole.get_center()
	for side in open:
		var along_x := side.y != 0.0
		var length := hole.size.x if along_x else hole.size.y
		var angle := BoxMesh.new()
		angle.size = Vector3(length + ANGLE_WIDTH * 2.0, ANGLE_HEIGHT, ANGLE_WIDTH) if along_x else Vector3(ANGLE_WIDTH, ANGLE_HEIGHT, length + ANGLE_WIDTH * 2.0)
		angle.material = steel
		var bar := MeshInstance3D.new()
		bar.name = "Angle%d" % edge.get_child_count()
		bar.mesh = angle
		var at := centre + side * (half + Vector2(ANGLE_WIDTH, ANGLE_WIDTH) * 0.5)
		bar.position = Vector3(at.x, top + ANGLE_HEIGHT * 0.5, at.y)
		edge.add_child(bar)
	_band(edge, hole, top, open)
	if railings:
		var railing := _railing(hole, top, open, steel)
		if railing.get_child_count() > 0:
			edge.add_child(railing)
		else:
			railing.free()


## The yellow-black band round the frame on its `open` sides - stripes
## LIFT_STRIPE long across it, the workshops' markings (MARKINGS_GROUP).
static func _band(edge: Node3D, hole: Rect2, top: float, open: Array[Vector2]) -> void:
	var yellow := _mark_paint(RoomKit.MARK_YELLOW)
	var black := _mark_paint(RoomKit.MARK_BLACK)
	var half := hole.size * 0.5
	var out := ANGLE_WIDTH + LIFT_BAND
	for side in open:
		var along_x := side.y != 0.0
		var axis := Vector2(1.0, 0.0) if along_x else Vector2(0.0, 1.0)
		# Its ends run on round a corner whose next side is open too.
		var low := -(hole.size.x if along_x else hole.size.y) * 0.5 - (out if open.has(-axis) else 0.0)
		var high := (hole.size.x if along_x else hole.size.y) * 0.5 + (out if open.has(axis) else 0.0)
		var count := maxi(roundi((high - low) / LIFT_STRIPE), 2)
		var piece_length := (high - low) / count
		for i in count:
			var stripe := BoxMesh.new()
			stripe.size = Vector3(piece_length, LIFT_BAND_HEIGHT, LIFT_BAND) if along_x else Vector3(LIFT_BAND, LIFT_BAND_HEIGHT, piece_length)
			stripe.material = yellow if i % 2 == 0 else black
			var piece := MeshInstance3D.new()
			piece.name = "Mark%d" % edge.get_child_count()
			piece.mesh = stripe
			piece.add_to_group(MARKINGS_GROUP)
			var at := hole.get_center() + side * (half + Vector2(ANGLE_WIDTH + LIFT_BAND * 0.5, ANGLE_WIDTH + LIFT_BAND * 0.5)) + axis * (low + (float(i) + 0.5) * piece_length)
			piece.position = Vector3(at.x, top + LIFT_BAND_HEIGHT * 0.5, at.y)
			edge.add_child(piece)


## The low railing of steel tubes past the band on the `open` sides -
## posts about LIFT_POST_STEP apart, a top rail and a middle one.
static func _railing(hole: Rect2, top: float, open: Array[Vector2], steel: Material) -> Node3D:
	var railing := Node3D.new()
	railing.name = RAILING_NAME
	var half := hole.size * 0.5
	var out := ANGLE_WIDTH + LIFT_BAND + LIFT_TUBE
	for side in open:
		var along_x := side.y != 0.0
		var axis := Vector2(1.0, 0.0) if along_x else Vector2(0.0, 1.0)
		# Round a corner to the next open side; against a wall, a tube's width off it.
		var low := -(hole.size.x if along_x else hole.size.y) * 0.5 + (-out if open.has(-axis) else LIFT_TUBE)
		var high := (hole.size.x if along_x else hole.size.y) * 0.5 + (out if open.has(axis) else -LIFT_TUBE)
		var line := hole.get_center() + side * (half + Vector2(out, out))
		for height: float in [LIFT_RAIL_HEIGHT, LIFT_RAIL_HEIGHT * 0.5]:
			var tube := CylinderMesh.new()
			tube.top_radius = LIFT_TUBE
			tube.bottom_radius = LIFT_TUBE
			tube.height = high - low
			tube.radial_segments = 8
			tube.material = steel
			var rail := MeshInstance3D.new()
			rail.name = "Rail%d" % railing.get_child_count()
			rail.mesh = tube
			var at := line + axis * (low + high) * 0.5
			rail.position = Vector3(at.x, top + height, at.y)
			# A cylinder stands along y: laid along x (z) by turning it about z (x).
			rail.rotation = Vector3(0.0, 0.0, PI * 0.5) if along_x else Vector3(PI * 0.5, 0.0, 0.0)
			railing.add_child(rail)
		var posts := maxi(ceili((high - low) / LIFT_POST_STEP), 1)
		for i in posts + 1:
			var tube := CylinderMesh.new()
			tube.top_radius = LIFT_TUBE
			tube.bottom_radius = LIFT_TUBE
			tube.height = LIFT_RAIL_HEIGHT
			tube.radial_segments = 8
			tube.material = steel
			var post := MeshInstance3D.new()
			post.name = "Post%d" % railing.get_child_count()
			post.mesh = tube
			var at := line + axis * lerpf(low, high, float(i) / posts)
			post.position = Vector3(at.x, top + LIFT_RAIL_HEIGHT * 0.5, at.y)
			railing.add_child(post)
	return railing


## The lift's guide rails down the well's two side walls (across the
## far one: the cabin runs between them).
static func _guides(hole: Rect2, top: float, steel: Material) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var centre := hole.get_center()
	for x: float in [hole.position.x + GUIDE_SIZE.x * 0.5, hole.end.x - GUIDE_SIZE.x * 0.5]:
		var rail := BoxMesh.new()
		rail.size = Vector3(GUIDE_SIZE.x, PIT_DEPTH, GUIDE_SIZE.y)
		rail.material = steel
		var guide := MeshInstance3D.new()
		# (Numbered: a second child of the same name would be renamed.)
		guide.name = "Guide%d" % (out.size() + 1)
		guide.mesh = rail
		guide.position = Vector3(x, top - PIT_DEPTH * 0.5, centre.y)
		out.append(guide)
	return out


## The lift's amber lamp on the well's far wall just under the floor -
## seen from the camera inside the well; its lens dark till a lift comes
## (FreightLift lights and blinks it).
static func _lamp(layout: RoomLayout, hole: Rect2, top: float, open: Array[Vector2]) -> Node3D:
	var lamp := Node3D.new()
	lamp.name = LAMP_NAME
	# The far wall of the well: its north one unless the shaft is turned so that
	# north is open and south a wall.
	var far := Vector2(0.0, -1.0) if not open.has(Vector2(0.0, -1.0)) or open.has(Vector2(0.0, 1.0)) else Vector2(0.0, 1.0)
	var at := hole.get_center() + far * (hole.size * 0.5 - Vector2(LAMP_SIZE.z, LAMP_SIZE.z) * 0.5)
	lamp.position = Vector3(at.x, top - LAMP_DROP, at.y)
	var housing := BoxMesh.new()
	housing.size = LAMP_SIZE
	var dark := StandardMaterial3D.new()
	dark.albedo_color = COLOR_STEEL
	housing.material = dark
	var body := MeshInstance3D.new()
	body.name = "Housing"
	body.mesh = housing
	lamp.add_child(body)
	var glass := SphereMesh.new()
	glass.radius = LAMP_SIZE.x * 0.38
	glass.height = LAMP_SIZE.x * 0.76
	var off := StandardMaterial3D.new()
	off.albedo_color = LAMP_OFF
	off.roughness = 0.3
	glass.material = off
	var lens := MeshInstance3D.new()
	lens.name = "Lens"
	lens.mesh = glass
	lens.position = Vector3(0.0, 0.0, -far.y * LAMP_SIZE.z * 0.5)
	lamp.add_child(lens)
	return lamp


## Rules §8г.20 (no railings in the ventilation at all): the shaft of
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
