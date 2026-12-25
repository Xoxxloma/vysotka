## The dress of tier 3's way behind the walls, «Пневмопочта» (TierDress; docs/levels/tier3.md §1.6, §3.12, §4): the
## institution's hazards and lift rules, but no hall - painted steel walls, clear tubes with capsules on their tops, on
## the masses and up the columns, receiving hatches for the grates, steel doors for the holes, an even cold white.
## No brass (the task's word for this path). Its rooms - rooms/service_ways.gd. No class_name: TierDef.POSTAL_DRESS.
extends "res://art/service_dress.gd"

const HALLS := preload("res://art/office_look.gd")
const PARTS := preload("res://art/service_parts.gd")
const TUBES := preload("res://art/postal_tubes.gd")
const WALLS := preload("res://art/service_walls.gd")

## The institution's own light (tier3.md §4): cold neutral white, no blue.
const COLD := Color(0.94, 0.96, 0.96)
## The ways in it draws (the rest - the house's).
const WAYS: Array[StringName] = [RoomLayout.ENTRY_VENT, RoomLayout.ENTRY_BREACH, RoomLayout.ENTRY_DOOR]
const COLOR_STEEL := Color(0.4, 0.41, 0.41)
const COLOR_CASING := Color(0.58, 0.58, 0.55)
const COLOR_DARK := Color(0.12, 0.125, 0.13)
const COLOR_INTAKE := Color(0.05, 0.052, 0.055)
## The wall: a pale grey-green paint over a dark steel band, its sheets this wide.
const COLOR_WALL := Color(0.72, 0.72, 0.67)
const COLOR_BAND := Color(0.4, 0.4, 0.375)
const WALL_TILE := 3.0
const WALL_PIXELS := 256
const BAND_HIGH := 1.1
## The tubes along the walls' tops: [how far in from the wall's face (out of the room), radius].
const CREST: Array = [[0.17, 0.13], [0.46, 0.1], [0.7, 0.12]]
## A drop from the crest to a receiver: its tube's radius, how far off the wall, the receiver's top.
const DROP_RADIUS := 0.1
const DROP_OUT := 0.16
const RECEIVER := Vector3(0.62, 0.62, 0.24)
const RECEIVER_LOW := 0.72
const DROP_EVERY := 3.4
## A column: its core, the radius of its risers, the manifold on its top.
const CORE := 0.74
const RISER := 0.13
const MANIFOLD_HIGH := 0.34
## A mass: its casing's share of the cut, its tubes' radius and step, its end boxes, a hatch every so far.
const TROUGH := 0.3
const MASS_RADIUS := 0.13
const MASS_STEP := 0.34
const END_BOX := 0.34
const HATCH_EVERY := 1.25
const HATCH := Vector2(0.62, 0.4)
## The channel in the floor: its width, its height over the floor (flat: nobody trips, no warning is hidden).
const CHANNEL := 0.3
const CHANNEL_LIFT := 0.008

static var _wall_paint: StandardMaterial3D

func _init() -> void:
	super(HALLS.new(), PARTS.paint(Color(0.34, 0.35, 0.35), 0.3, 0.6), COLD, 0.95, COLD)


## The air in its tubes, a capsule going by now and then.
func ambience() -> StringName:
	return &"amb_postal_loop"


# --- the background ----------------------------------------------------------

func wall() -> StandardMaterial3D:
	if _wall_paint == null:
		_wall_paint = _painted_wall()
	return _wall_paint


## Its concrete swept clean: no damp, no grate.
func floor_of(_layout: RoomLayout) -> StandardMaterial3D:
	return DuctSurfaces.concrete(true)


## Sheets of WALL_TILE / 2 with a thin seam; the picture as high as the wall, the band at its foot.
static func _painted_wall() -> StandardMaterial3D:
	var image := Image.create_empty(WALL_PIXELS, WALL_PIXELS, false, Image.FORMAT_RGB8)
	image.fill(COLOR_WALL)
	var foot := roundi(WALL_PIXELS * (1.0 - BAND_HIGH / WALL_TILE))
	image.fill_rect(Rect2i(0, foot, WALL_PIXELS, WALL_PIXELS - foot), COLOR_BAND)
	image.fill_rect(Rect2i(0, foot - 3, WALL_PIXELS, 3), COLOR_BAND.lightened(0.35))
	for x: int in [0, WALL_PIXELS >> 1]:
		image.fill_rect(Rect2i(x, 0, 2, WALL_PIXELS), COLOR_BAND.darkened(0.1))
	image.generate_mipmaps()
	var made := StandardMaterial3D.new()
	made.albedo_texture = ImageTexture.create_from_image(image)
	made.roughness = 0.85
	made.uv1_triplanar = true
	made.uv1_world_triplanar = true
	made.uv1_scale = Vector3.ONE / WALL_TILE
	return made


# --- the things --------------------------------------------------------------

func build_obstacle(holder: Node3D, layout: RoomLayout, index: int) -> bool:
	var rect := layout.obstacles[index]
	match layout.obstacle_kind(index):
		PlaceKit.PILLAR:
			_riser(holder, rect)
		PlaceKit.DUCT:
			_trunk(holder, layout, rect)
		PlaceKit.MAINS:
			_line(holder, rect)
		_:
			return false
	return true


## A column: a steel core with clear risers on the sides the camera sees, under a manifold.
func _riser(holder: Node3D, rect: Rect2) -> void:
	var root := Node3D.new()
	root.name = "Column"
	root.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	holder.add_child(root)
	var top := ArenaFrame.WALL_HEIGHT
	var under := top - MANIFOLD_HIGH
	var wide := minf(rect.size.x, rect.size.y)
	var steel := PARTS.paint(COLOR_STEEL, 0.3, 0.6)
	var casing := PARTS.paint(COLOR_CASING, 0.1, 0.75)
	var parts := PARTS.new()
	parts.box(Vector3(wide, 0.34, wide), Vector3(0.0, 0.17, 0.0), steel)
	parts.box(Vector3(CORE, under - 0.34, CORE), Vector3(0.0, (under + 0.34) * 0.5, 0.0), casing)
	parts.box(Vector3(wide + 0.12, MANIFOLD_HIGH, wide + 0.12), Vector3(0.0, under + MANIFOLD_HIGH * 0.5, 0.0), casing)
	parts.box(Vector3(wide * 0.7, 0.05, 0.02), Vector3(0.0, under + MANIFOLD_HIGH * 0.5, wide * 0.5 + 0.07), PARTS.lit(COLD, 1.15))
	var tubes := TUBES.new(hash(rect))
	var out := CORE * 0.5 + RISER + 0.02
	for at: Vector2 in [Vector2(-0.19, out), Vector2(0.19, out), Vector2(-out, 0.08), Vector2(out, 0.08)]:
		tubes.tube(Vector3(at.x, 0.34, at.y), Vector3(at.x, under, at.y), RISER, steel)
	# Its lines lie open on its top: from above the post's switch, not a plain lid.
	parts.box(Vector3(wide - 0.1, 0.02, wide - 0.1), Vector3(0.0, top + 0.01, 0.0), PARTS.paint(COLOR_DARK))
	for z: float in [-0.36, 0.0, 0.36]:
		tubes.tube(Vector3(-wide * 0.5, top + RISER, z), Vector3(wide * 0.5, top + RISER, z), RISER, steel)
	parts.commit(root, "Shaft")
	SeeThrough.mark_column(root)
	tubes.commit(root)


## A mass of the ducts: the trunk of the post - a casing with receiving hatches in its near side, its tubes lying open
## in a trough on top, a steel box at each end; as high as the house's cut.
func _trunk(holder: Node3D, layout: RoomLayout, rect: Rect2) -> void:
	var high := PlaceKit.mass_height()
	var centre := rect.get_center()
	var steel := PARTS.paint(COLOR_STEEL, 0.3, 0.6)
	var casing := PARTS.paint(COLOR_CASING, 0.1, 0.75)
	var low := high - TROUGH
	var parts := PARTS.new()
	parts.box(Vector3(rect.size.x, low, rect.size.y), Vector3(centre.x, low * 0.5, centre.y), casing)
	parts.box(Vector3(rect.size.x + 0.04, 0.16, rect.size.y + 0.04), Vector3(centre.x, 0.08, centre.y), PARTS.paint(COLOR_DARK))
	parts.box(Vector3(rect.size.x - END_BOX * 2.0, 0.02, rect.size.y - 0.1), Vector3(centre.x, low + 0.01, centre.y), PARTS.paint(COLOR_DARK))
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(END_BOX, TROUGH, rect.size.y), Vector3(centre.x + side * (rect.size.x - END_BOX) * 0.5, high - TROUGH * 0.5, centre.y), casing)
		parts.box(Vector3(rect.size.x, TROUGH * 0.55, 0.06), Vector3(centre.x, low + TROUGH * 0.275, centre.y + side * (rect.size.y * 0.5 - 0.03)), steel)
	var tubes := TUBES.new(hash(rect))
	var count := maxi(floori((rect.size.y - 0.2) / MASS_STEP), 2)
	for i in count:
		var z := rect.position.y + rect.size.y * (float(i) + 0.5) / count
		tubes.tube(Vector3(rect.position.x + END_BOX, high - MASS_RADIUS - 0.02, z), Vector3(rect.end.x - END_BOX, high - MASS_RADIUS - 0.02, z), MASS_RADIUS, steel)
	_hatches(parts, layout, rect, low)
	parts.commit(holder, "DuctWall")
	tubes.commit(holder)


## The receiving hatches along the near side of trunk `rect`, off its ways in.
func _hatches(parts: PARTS, layout: RoomLayout, rect: Rect2, low: float) -> void:
	var count := maxi(floori(rect.size.x / HATCH_EVERY), 1)
	var steel := PARTS.paint(COLOR_STEEL, 0.3, 0.6)
	for i in count:
		var x := rect.position.x + rect.size.x * (float(i) + 0.5) / count
		var face := Vector2(x, rect.end.y)
		var taken := false
		for way in layout.entry_points:
			taken = taken or way.distance_to(face) < 0.9
		if taken:
			continue
		var at := Vector3(x, low * 0.56, rect.end.y)
		parts.box(Vector3(HATCH.x, HATCH.y, 0.05), at + Vector3(0.0, 0.0, 0.025), steel)
		parts.rod(at + Vector3(-0.1, 0.0, 0.03), at + Vector3(-0.1, 0.0, 0.075), 0.15, PARTS.paint(COLOR_INTAKE))
		parts.box(Vector3(0.1, 0.05, 0.02), at + Vector3(0.18, 0.08, 0.055), PARTS.lit(COLD, 1.1 if i % 3 != 2 else 0.35))


## The mains of the floor: three clear tubes on low saddles (§8г.20: no fence of posts), a steel box at each end.
func _line(holder: Node3D, rect: Rect2) -> void:
	var steel := PARTS.paint(COLOR_STEEL, 0.3, 0.6)
	var parts := PARTS.new()
	var root := Node3D.new()
	root.name = "Mains"
	root.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var along_x := rect.size.x >= rect.size.y
	root.rotation.y = 0.0 if along_x else PI * 0.5
	holder.add_child(root)
	var half := (rect.size.x if along_x else rect.size.y) * 0.5
	var wide := rect.size.y if along_x else rect.size.x
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.3, 0.78, wide), Vector3(side * (half - 0.15), 0.39, 0.0), PARTS.paint(COLOR_CASING, 0.1, 0.75))
		parts.box(Vector3(0.06, 0.05, wide * 0.6), Vector3(side * (half - 0.15), 0.79, 0.0), PARTS.lit(COLD, 0.9))
	var saddles := maxi(roundi(half * 2.0 / 2.2), 2)
	for i in range(1, saddles):
		var x := -half + half * 2.0 * float(i) / saddles
		parts.box(Vector3(0.12, 0.3, wide - 0.06), Vector3(x, 0.15, 0.0), PARTS.paint(COLOR_DARK))
	var tubes := TUBES.new(hash(rect))
	# [its share of the width, its radius]
	for lane: Vector2 in [Vector2(-0.31, 0.17), Vector2(0.02, 0.13), Vector2(0.32, 0.16)]:
		var y := 0.34 + lane.y
		tubes.tube(Vector3(-half + 0.3, y, wide * lane.x), Vector3(half - 0.3, y, wide * lane.x), lane.y, steel)
	parts.commit(root, "Saddles")
	tubes.commit(root)


# --- the walls and the floor -------------------------------------------------

func furnish(look: Node3D, layout: RoomLayout) -> void:
	var root := Node3D.new()
	root.name = "Post"
	look.add_child(root)
	var steel := PARTS.paint(COLOR_STEEL, 0.3, 0.6)
	var parts := PARTS.new()
	var tubes := TUBES.new(hash(layout.id))
	_crest(parts, tubes, layout, steel)
	for x in WALLS.far_spots(look, layout, RECEIVER.x + 0.2, DROP_EVERY):
		_receiver(parts, tubes, Vector3(x, 0.0, -layout.size.y * 0.5), steel)
	for item: Dictionary in layout.decor:
		if item.get("kind", "") == "floor_run":
			var from: Vector2 = item["from"]
			var to: Vector2 = item["to"]
			for span in WALLS.floor_spans(layout, from, to, CHANNEL * 0.5):
				_channel(parts, tubes, span[0], span[1])
	parts.commit(root, "Fittings", false)
	tubes.commit(root)


## The trunk lines on the far and side walls' tops, over their boards and their doors.
func _crest(parts: PARTS, tubes: TUBES, layout: RoomLayout, steel: Material) -> void:
	var half := layout.size * 0.5
	var top := ArenaFrame.WALL_HEIGHT
	for lane: Array in CREST:
		var off: float = lane[0]
		var radius: float = lane[1]
		var y := top + radius + 0.04
		var corner := half + Vector2(off, off)
		tubes.tube(Vector3(-corner.x, y, -corner.y), Vector3(corner.x, y, -corner.y), radius, steel)
		for side: float in [-1.0, 1.0]:
			tubes.tube(Vector3(side * corner.x, y, -corner.y), Vector3(side * corner.x, y, half.y), radius, steel)
			parts.box(Vector3(radius * 2.6, radius * 2.6, radius * 2.6), Vector3(side * corner.x, y, -corner.y), steel)


## A drop from the crest to a receiver on the far wall at `foot`: capsules fall into its lit tray.
func _receiver(parts: PARTS, tubes: TUBES, foot: Vector3, steel: Material) -> void:
	var low := RECEIVER_LOW + RECEIVER.y
	var at := foot + Vector3(0.0, 0.0, DROP_OUT)
	tubes.tube(at + Vector3(0.0, low, 0.0), at + Vector3(0.0, ArenaFrame.WALL_HEIGHT + 0.1, 0.0), DROP_RADIUS, steel)
	parts.box(RECEIVER, foot + Vector3(0.0, RECEIVER_LOW + RECEIVER.y * 0.5, RECEIVER.z * 0.5), PARTS.paint(COLOR_CASING, 0.1, 0.75))
	parts.box(Vector3(RECEIVER.x * 0.76, 0.24, 0.02), foot + Vector3(0.0, RECEIVER_LOW + 0.2, RECEIVER.z), PARTS.paint(COLOR_INTAKE))
	parts.box(Vector3(RECEIVER.x * 0.76, 0.05, 0.03), foot + Vector3(0.0, RECEIVER_LOW + 0.42, RECEIVER.z), PARTS.lit(COLD, 1.3))


## A channel under the floor's glass from `from` to `to`: dark, steel-edged, capsules running flat in it.
func _channel(parts: PARTS, tubes: TUBES, from: Vector2, to: Vector2) -> void:
	var a := Vector3(from.x, CHANNEL_LIFT, from.y)
	var b := Vector3(to.x, CHANNEL_LIFT, to.y)
	var across := Vector3.UP.cross((b - a).normalized()) * CHANNEL * 0.5
	parts.bar(a, b, CHANNEL, 0.004, Vector3.UP, PARTS.paint(COLOR_DARK))
	for side: float in [-1.0, 1.0]:
		parts.bar(a + across * side, b + across * side, 0.05, 0.012, Vector3.UP, PARTS.paint(COLOR_CASING, 0.1, 0.75))
	tubes.run(a, b, 0.09, Vector3(1.0, 0.12, 1.0))


# --- the doors ---------------------------------------------------------------

func way_look(kind: StringName, size: Vector2) -> Node3D:
	if not WAYS.has(kind):
		return null
	var root := Node3D.new()
	var parts := PARTS.new()
	if kind == RoomLayout.ENTRY_VENT:
		_way_hatch(parts, size)
	else:
		_steel_doors(parts, size, 0.0)
	parts.commit(root, "Doors")
	return root


## The big receiving hatch an enemy drops out of: a steel frame, its dark mouth, a lit strip over it.
func _way_hatch(parts: PARTS, size: Vector2) -> void:
	var steel := PARTS.paint(COLOR_CASING, 0.1, 0.75)
	parts.box(Vector3(size.x + 0.24, size.y + 0.2, 0.08), Vector3(0.0, size.y * 0.5, 0.04), steel)
	parts.box(Vector3(size.x, size.y, 0.02), Vector3(0.0, size.y * 0.5, 0.085), PARTS.paint(COLOR_INTAKE))
	for i in 2:
		parts.box(Vector3(size.x, 0.05, 0.03), Vector3(0.0, size.y * (0.3 + 0.4 * i), 0.1), PARTS.paint(COLOR_STEEL, 0.3, 0.6))
	parts.box(Vector3(size.x * 0.8, 0.05, 0.03), Vector3(0.0, size.y + 0.05, 0.09), PARTS.lit(COLD, 1.1))


## Two sliding steel leaves in a frame, `front` off the wall: ribs, a dark slot of glass, a lit strip over them.
func _steel_doors(parts: PARTS, size: Vector2, front: float) -> void:
	var steel := PARTS.paint(COLOR_STEEL, 0.3, 0.6)
	var leaf := PARTS.paint(COLOR_CASING, 0.1, 0.75)
	var half := size.x * 0.5
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(half - 0.13, size.y - 0.14, 0.05), Vector3(side * half * 0.5, (size.y - 0.14) * 0.5, front + 0.035), leaf)
		parts.box(Vector3(0.12, size.y, 0.12), Vector3(side * (half - 0.06), size.y * 0.5, front + 0.06), steel)
		parts.box(Vector3(half - 0.3, 0.3, 0.02), Vector3(side * half * 0.5, size.y * 0.62, front + 0.065), PARTS.paint(COLOR_INTAKE))
		for y: float in [0.16, 0.38, 0.84]:
			parts.box(Vector3(half - 0.2, 0.05, 0.03), Vector3(side * half * 0.5, size.y * y, front + 0.07), steel)
	parts.box(Vector3(size.x, 0.14, 0.12), Vector3(0.0, size.y - 0.07, front + 0.06), steel)
	parts.box(Vector3(size.x * 0.6, 0.05, 0.02), Vector3(0.0, size.y - 0.07, front + 0.125), PARTS.lit(COLD, 1.1))


func dress_exit_grate(door: Door) -> bool:
	var leaf := Node3D.new()
	leaf.name = "SteelDoors"
	var parts := PARTS.new()
	_steel_doors(parts, Vector2(Door.WIDTH, Door.HEIGHT), DoorLook.LEAF_FRONT)
	parts.commit(leaf, "Doors")
	DoorLook.hang(door, leaf, "postal_doors")
	return true
