## The repair brigade's scaffolding as Soviet tubular scaffolds are (tubes, couplers, braces, two
## decked lifts, a ladder, a sagging net) with a repair's corner beside it, built from the obstacle's
## `rect`. No signal colour: galvanised grey, timber, grey-green net, dirty white paint.
class_name ScaffoldLook
extends RefCounted

## The lifts' decks over the floor, the guard rails over each deck.
const DECKS: Array[float] = [1.05, 2.1]
const RAIL_MID := 0.5
const RAIL_TOP := 1.0
## The standards' tops: the top lift's top rail and a little over it.
const TOP := 3.2
## A bay along the run, about; a run at least this long gets a repair's corner.
const BAY := 1.3
const CORNER := 0.8
const CORNER_FROM := 3.1
## The ladder's foot inside the rect: the scaffold starts this far in from its end.
const LADDER_ROOM := 0.4
## The standards this far in from the rect's long sides and from the ends of the
## scaffold's own part of it.
const EDGE := 0.08
const TUBE := 0.03
const COUPLER := Vector3(0.1, 0.075, 0.1)
const BOARD_WIDTH := 0.24
const BOARD_GAP := 0.03
const BOARD_THICK := 0.045
const TOE_BOARD := 0.15
const NET_SAG := 0.28
const NET_CELL := 0.12

const COLOR_TUBE := Color(0.5, 0.53, 0.57)
const COLOR_COUPLER := Color(0.27, 0.29, 0.32)
const COLOR_TIMBER := Color(0.45, 0.4, 0.33)
const COLOR_NET := Color(0.22, 0.29, 0.23, 0.85)
## Dirty white (clean white rounds read as the interface's marks or spots of light): greyed, a
## little yellow, each spot its own shade of it.
const COLOR_PAINT := Color(0.7, 0.68, 0.62)
const PAINT_SHADE := 0.07
## A spot's radius (m) and how ragged its edge (share of the radius).
const PAINT_RADIUS := Vector2(0.05, 0.16)
const PAINT_RAGGED := 0.35
const COLOR_FELT := Color(0.12, 0.12, 0.13)

static var _net_texture: ImageTexture


## The scaffold's tubes, couplers and boards gathered by material into one mesh
## (a surface a material): a few draw calls for a few hundred parts.
class Parts:
	var tools: Dictionary = {}
	var count: int = 0

	func add(mesh: Mesh, transform: Transform3D, material: Material) -> int:
		var tool: SurfaceTool = tools.get(material)
		if tool == null:
			tool = SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material] = tool
		tool.append_from(mesh, 0, transform)
		count += 1
		return 1

	func commit(root: Node3D) -> void:
		var mesh := ArrayMesh.new()
		for material: Material in tools:
			var tool: SurfaceTool = tools[material]
			tool.set_material(material)
			tool.commit(mesh)
		var frame := MeshInstance3D.new()
		frame.name = "Frame"
		frame.mesh = mesh
		root.add_child(frame)


## The scaffold's own span in `rect` (m): its standards' run along its long side
## (the ladder's room and the repair's corner out) and their depth across.
static func span(rect: Rect2) -> Vector2:
	var run := maxf(rect.size.x, rect.size.y)
	var depth := minf(rect.size.x, rect.size.y)
	var corner := CORNER if run >= CORNER_FROM else 0.0
	return Vector2(run - LADDER_ROOM - corner - EDGE * 2.0, depth - EDGE * 2.0)


## The scaffold and its repair's corner in `rect` (the holder's floor plane, its
## x and z): the number of parts made.
static func build(holder: Node3D, rect: Rect2, index: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([&"scaffold", index, rect])
	var root := Node3D.new()
	root.name = "Scaffold"
	holder.add_child(root)
	# Its run along the rect's long side: a frame where x is the run, z the depth.
	var along_x := rect.size.x >= rect.size.y
	var run := rect.size.x if along_x else rect.size.y
	var depth := rect.size.y if along_x else rect.size.x
	root.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	root.rotation.y = 0.0 if along_x else PI * 0.5
	var corner := CORNER if run >= CORNER_FROM else 0.0
	var left := -run * 0.5 + LADDER_ROOM
	var right := run * 0.5 - corner
	var front := -depth * 0.5 + EDGE
	var back := depth * 0.5 - EDGE
	var tube := _material(COLOR_TUBE, 0.6, 0.45)
	var coupler := _material(COLOR_COUPLER, 0.5, 0.55)
	var timber := _material(COLOR_TIMBER, 0.0, 0.9)
	var shades: Array[Material] = [timber, _material(COLOR_TIMBER.darkened(0.1), 0.0, 0.9), _material(COLOR_TIMBER.lightened(0.06), 0.0, 0.9)]
	var bays := maxi(1, roundi((right - left) / BAY))
	var xs: Array[float] = []
	for i in bays + 1:
		xs.append(lerpf(left + EDGE, right - EDGE, float(i) / bays))
	var parts := Parts.new()
	var made := _standards(parts, xs, front, back, tube, coupler, timber)
	for deck in DECKS:
		made += _lift(parts, deck, xs, front, back, tube, coupler, timber)
		made += _boards(parts, deck, xs, front, back, shades, rng)
	made += _braces(parts, xs, front, back, tube, coupler)
	made += _ladder(parts, xs[0], front, back, tube)
	parts.commit(root)
	# §8як.11: its two decks hide the floor as a column does - what is behind them shows through
	# (its tubes and boards marked: SeeThrough).
	SeeThrough.mark_column(root.get_node(^"Frame") as Node3D)
	made += _net(root, xs[0], xs[-1], front, back)
	if corner > 0.0:
		made += _repair(root, right, run * 0.5, front, back, rng)
	made += _paint(root, left, run * 0.5, depth * 0.5, rng)
	return made


## The standards at `xs` on the front and the back on base plates, the plates on sole boards.
static func _standards(parts: Parts, xs: Array[float], front: float, back: float, tube: Material, coupler: Material, timber: Material) -> int:
	var made := 0
	for z: float in [front, back]:
		made += _box(parts, Vector3((xs[0] + xs[-1]) * 0.5, 0.02, z), Vector3(xs[-1] - xs[0] + 0.3, 0.04, 0.22), timber, "SoleBoard")
		for x in xs:
			made += _box(parts, Vector3(x, 0.046, z), Vector3(0.16, 0.012, 0.16), coupler, "BasePlate")
			made += _tube(parts, Vector3(x, 0.05, z), Vector3(x, TOP, z), TUBE, tube, "Standard")
	return made


## The lift at `deck`: transoms across at every standard, ledgers along both sides at the deck, the toe
## boards, the guard rails (mid, top) round it but the ladder's end.
static func _lift(parts: Parts, deck: float, xs: Array[float], front: float, back: float, tube: Material, coupler: Material, timber: Material) -> int:
	var made := 0
	for x in xs:
		made += _tube(parts, Vector3(x, deck - 0.05, front), Vector3(x, deck - 0.05, back), TUBE, tube, "Transom")
		for z: float in [front, back]:
			made += _box(parts, Vector3(x, deck - 0.05, z), COUPLER, coupler, "Coupler")
	for z: float in [front, back]:
		made += _tube(parts, Vector3(xs[0] - 0.05, deck - 0.05, z), Vector3(xs[-1] + 0.05, deck - 0.05, z), TUBE, tube, "Ledger")
		for rail: float in [RAIL_MID, RAIL_TOP]:
			made += _tube(parts, Vector3(xs[0] - 0.05, deck + rail, z), Vector3(xs[-1] + 0.05, deck + rail, z), TUBE, tube, "GuardRail")
			for x in xs:
				made += _box(parts, Vector3(x, deck + rail, z), COUPLER * 0.8, coupler, "Coupler")
		made += _box(parts, Vector3((xs[0] + xs[-1]) * 0.5, deck + BOARD_THICK + TOE_BOARD * 0.5, z + (0.03 if z < 0.0 else -0.03)), Vector3(xs[-1] - xs[0], TOE_BOARD, 0.025), timber, "ToeBoard")
	# The far end's rails (the ladder's end open).
	for rail: float in [RAIL_MID, RAIL_TOP]:
		made += _tube(parts, Vector3(xs[-1], deck + rail, front), Vector3(xs[-1], deck + rail, back), TUBE, tube, "EndRail")
	return made


## The boards of the deck at `deck`, each of one of `shades`, a little off along the run.
static func _boards(parts: Parts, deck: float, xs: Array[float], front: float, back: float, shades: Array[Material], rng: RandomNumberGenerator) -> int:
	var made := 0
	var boards := maxi(2, floori((back - front) / (BOARD_WIDTH + BOARD_GAP)))
	var span := back - front
	for b in boards:
		var z := front + span * (float(b) + 0.5) / boards
		var shade: Material = shades[rng.randi_range(0, shades.size() - 1)]
		made += _box(parts, Vector3((xs[0] + xs[-1]) * 0.5 + rng.randf_range(-0.04, 0.04), deck + BOARD_THICK * 0.5, z),
			Vector3(xs[-1] - xs[0] + 0.18, BOARD_THICK, span / boards - BOARD_GAP), shade, "Board")
	return made


## The diagonal braces: every bay on both long sides, from a foot to the next standard's top lift, the
## way changing bay by bay.
static func _braces(parts: Parts, xs: Array[float], front: float, back: float, tube: Material, coupler: Material) -> int:
	var made := 0
	for z: float in [front - 0.04, back + 0.04]:
		for i in xs.size() - 1:
			var low := Vector3(xs[i], 0.15, z)
			var high := Vector3(xs[i + 1], DECKS[1] - 0.1, z)
			if i % 2 == 1:
				low = Vector3(xs[i + 1], 0.15, z)
				high = Vector3(xs[i], DECKS[1] - 0.1, z)
			made += _tube(parts, low, high, TUBE * 0.85, tube, "Brace")
			made += _box(parts, low, COUPLER * 0.8, coupler, "Coupler")
			made += _box(parts, high, COUPLER * 0.8, coupler, "Coupler")
	return made


## A steel ladder leaning on the open end, from the floor over the lower deck.
static func _ladder(parts: Parts, x: float, front: float, back: float, tube: Material) -> int:
	var made := 0
	var mid := (front + back) * 0.5
	var foot := x - LADDER_ROOM + 0.1
	var top := Vector3(x - 0.06, DECKS[0] + 0.95, 0.0)
	var rails: Array[float] = [mid - 0.22, mid + 0.22]
	for z in rails:
		made += _tube(parts, Vector3(foot, 0.0, z), Vector3(top.x, top.y, z), 0.022, tube, "LadderRail")
	var rungs := floori(top.y / 0.3)
	for r in range(1, rungs):
		var share := float(r) / rungs
		var at := Vector3(lerpf(foot, top.x, share), top.y * share, 0.0)
		made += _tube(parts, Vector3(at.x, at.y, rails[0]), Vector3(at.x, at.y, rails[1]), 0.016, tube, "Rung")
	return made


## The net over the top lift's rails, sagging in the middle.
static func _net(root: Node3D, x0: float, x1: float, front: float, back: float) -> int:
	var columns := 10
	var rows := 5
	var top := DECKS[1] + RAIL_TOP + 0.02
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	for r in rows + 1:
		for c in columns + 1:
			var u := float(c) / columns
			var v := float(r) / rows
			var sag := NET_SAG * (1.0 - pow(2.0 * u - 1.0, 2.0)) * (1.0 - pow(2.0 * v - 1.0, 2.0))
			points.append(Vector3(lerpf(x0, x1, u), top - sag, lerpf(front, back, v)))
			uvs.append(Vector2(u * (x1 - x0), v * (back - front)) / NET_CELL)
	var indices := PackedInt32Array()
	for r in rows:
		for c in columns:
			var a := r * (columns + 1) + c
			var b := a + 1
			var d := a + columns + 1
			var e := d + 1
			indices.append_array([a, b, d, b, e, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_NET
	material.albedo_texture = _net_grid()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.4
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.95
	mesh.surface_set_material(0, material)
	var net := MeshInstance3D.new()
	net.name = "Net"
	net.mesh = mesh
	root.add_child(net)
	return 1


## A grid's cell: its two edges opaque, the rest clear (the net's weave).
static func _net_grid() -> ImageTexture:
	if _net_texture != null:
		return _net_texture
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 1.0, 1.0, 0.0))
	for i in 16:
		for w in 2:
			image.set_pixel(i, w, Color.WHITE)
			image.set_pixel(w, i, Color.WHITE)
	_net_texture = ImageTexture.create_from_image(image)
	return _net_texture


## The repair's corner beside the scaffold: plaster sacks, paint buckets, a roll
## of roofing felt (ObstacleLook's props where their models are).
static func _repair(root: Node3D, from: float, to: float, front: float, back: float, rng: RandomNumberGenerator) -> int:
	var made := 0
	var mid := (from + to) * 0.5
	made += _prop(root, "sack", Vector3(mid - 0.05, 0.0, front + 0.3), Vector3(0.5, 0.55, 0.36), rng.randf_range(-20.0, 20.0))
	made += _prop(root, "sack", Vector3(mid + 0.05, 0.0, front + 0.72), Vector3(0.5, 0.55, 0.36), rng.randf_range(70.0, 110.0))
	made += _prop(root, "sack", Vector3(mid, 0.5, front + 0.45), Vector3(0.48, 0.5, 0.34), rng.randf_range(-35.0, 35.0))
	made += _prop(root, "bucket", Vector3(mid - 0.12, 0.0, back - 0.2), Vector3(0.3, 0.35, 0.3), 0.0)
	made += _prop(root, "bucket", Vector3(mid + 0.2, 0.0, back - 0.25), Vector3(0.26, 0.3, 0.26), 40.0)
	# The roll of felt lying along the scaffold, its ends lighter.
	var roll := CylinderMesh.new()
	roll.top_radius = 0.11
	roll.bottom_radius = 0.11
	roll.height = 0.7
	roll.material = _material(COLOR_FELT, 0.0, 0.85)
	var felt := MeshInstance3D.new()
	felt.name = "Roll"
	felt.mesh = roll
	felt.position = Vector3(mid, 0.11, back - 0.55)
	felt.rotation = Vector3(0.0, rng.randf_range(-0.2, 0.2), PI * 0.5)
	root.add_child(felt)
	return made + 1


## Dirty white paint spilt round the scaffold's feet and on its lower deck: small
## ragged flat spots just over the floor, a drop or two beside some (no collision).
static func _paint(root: Node3D, from: float, to: float, half_depth: float, rng: RandomNumberGenerator) -> int:
	var made := 0
	for i in 7:
		var shade := rng.randf_range(-PAINT_SHADE, PAINT_SHADE)
		var material := _material(Color(COLOR_PAINT.r + shade, COLOR_PAINT.g + shade, COLOR_PAINT.b + shade * 0.8), 0.0, 0.55)
		var mesh := MeshInstance3D.new()
		mesh.name = "Paint%d" % i
		mesh.mesh = _splash(rng.randf_range(PAINT_RADIUS.x, PAINT_RADIUS.y), rng, material)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var at := Vector3(rng.randf_range(from - 0.4, to + 0.4), 0.003 + 0.0008 * i, side * rng.randf_range(half_depth - 0.1, half_depth + 0.6))
		if i == 6:
			at = Vector3(rng.randf_range(from + 0.3, to - 0.3), DECKS[0] + BOARD_THICK + 0.003, 0.0)
		mesh.position = at
		mesh.rotation.y = rng.randf_range(0.0, TAU)
		root.add_child(mesh)
		made += 1
	return made


## A flat ragged spot of paint (radius `radius`, its edge noisy) on y = 0, with
## up to two drops beside it: one mesh, triangle fans.
static func _splash(radius: float, rng: RandomNumberGenerator, material: Material) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	_blob(surface, Vector2.ZERO, radius, Vector2(rng.randf_range(1.0, 1.5), rng.randf_range(0.7, 1.0)), rng)
	for drop in rng.randi_range(0, 2):
		var angle := rng.randf_range(0.0, TAU)
		var at := Vector2(cos(angle), sin(angle)) * radius * rng.randf_range(1.3, 2.0)
		_blob(surface, at, radius * rng.randf_range(0.12, 0.25), Vector2.ONE, rng)
	surface.set_material(material)
	return surface.commit()


static func _blob(surface: SurfaceTool, at: Vector2, radius: float, stretch: Vector2, rng: RandomNumberGenerator) -> void:
	const POINTS := 16
	var edge: Array[Vector3] = []
	var phase := rng.randf_range(0.0, TAU)
	for k in POINTS:
		var angle := TAU * k / POINTS
		var ragged := 1.0 + PAINT_RAGGED * (0.6 * sin(3.0 * angle + phase) + 0.4 * rng.randf_range(-1.0, 1.0))
		edge.append(Vector3(at.x + cos(angle) * radius * ragged * stretch.x, 0.0, at.y + sin(angle) * radius * ragged * stretch.y))
	var middle := Vector3(at.x, 0.0, at.y)
	# Clockwise seen from above: its front up.
	for k in POINTS:
		surface.add_vertex(middle)
		surface.add_vertex(edge[k])
		surface.add_vertex(edge[(k + 1) % POINTS])


static func _prop(root: Node3D, name: String, at: Vector3, size: Vector3, yaw_deg: float) -> int:
	var scene := ObstacleLook.scene_of(name)
	if scene == null:
		return 0
	var box := ObstacleLook.bounds_of(name)
	var scale := minf(size.x / maxf(box.size.x, 0.001), minf(size.y / maxf(box.size.y, 0.001), size.z / maxf(box.size.z, 0.001)))
	var prop := scene.instantiate() as Node3D
	prop.set_meta(&"prop", name)
	PropLight.lift(prop)
	prop.scale = Vector3.ONE * scale
	var yaw := deg_to_rad(yaw_deg)
	prop.rotation.y = yaw
	var shift := Basis(Vector3.UP, yaw) * Vector3(-box.get_center().x, 0.0, -box.get_center().z) * scale
	prop.position = Vector3(at.x + shift.x, at.y - box.position.y * scale, at.z + shift.z)
	root.add_child(prop)
	return 1


## A tube from `from` to `to`.
static func _tube(parts: Parts, from: Vector3, to: Vector3, radius: float, material: Material, _name: String) -> int:
	var length := from.distance_to(to)
	if length < 0.01:
		return 0
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	cylinder.radial_segments = 8
	cylinder.rings = 1
	var direction := (to - from).normalized()
	var basis := Basis.IDENTITY
	if absf(direction.dot(Vector3.UP)) < 0.999:
		basis = Basis(Quaternion(Vector3.UP, direction))
	elif direction.y < 0.0:
		basis = Basis(Vector3.RIGHT, PI)
	return parts.add(cylinder, Transform3D(basis, (from + to) * 0.5), material)


static func _box(parts: Parts, at: Vector3, size: Vector3, material: Material, _name: String) -> int:
	var box := BoxMesh.new()
	box.size = size
	return parts.add(box, Transform3D(Basis.IDENTITY, at), material)


static func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material
