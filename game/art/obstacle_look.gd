## The obstacles of a room in the gutted flat's look: each layout Rect2 gets a low dark plinth of its footprint and junk props on
## it, one per CELL, chosen and turned by a generator seeded with the obstacle's place (the same junk every run). The grey box
## hides, its body stays; props' red turns grey (art bible §2: red is the enemies'); with no model the grey box stays.
class_name ObstacleLook
extends RefCounted

## The side of a cell the footprint is cut into, about.
const CELL := 0.9
## The share of its cell a prop may fill: the plinth shows round it.
const FILL := 0.92
const PLINTH_HEIGHT := 0.08
## Darker than the floor: the footprint of the obstacle reads from above.
const COLOR_PLINTH := Color(0.16, 0.17, 0.2)
## Random turn of a prop off its quarter turns, degrees.
const JITTER_DEG := 7.0
const SEED := 1952
## The column's plinth, chamfer, neck and cornice (m), the plinth's shade.
const COLUMN_PLINTH_OUT := 0.15
const COLUMN_PLINTH_HIGH := 0.45
const COLUMN_CHAMFER := 0.12
const COLUMN_NECK_OUT := 0.06
const COLUMN_NECK_HIGH := 0.12
const COLUMN_CORNICE_OUT := 0.14
const COLUMN_CORNICE_HIGH := 0.22
const COLUMN_PLINTH_SHADE := Color(0.62, 0.62, 0.64)
static var _plinths: Dictionary = {}
## The mains of the technical floor: painted pipe, its insulation, the steel of the supports and flanges (no
## signal colour), a support every this many metres, a flange every this many.
const COLOR_MAINS := Color(0.36, 0.4, 0.38)
const COLOR_MAINS_WRAP := Color(0.58, 0.56, 0.5)
const COLOR_MAINS_STEEL := Color(0.24, 0.25, 0.27)
const MAINS_STEP := 2.2
## Rules §8г.20: no railings in the ventilation - rows of pipes on posts read from above as a fence, so the
## mains lie low, side by side on saddles of angle steel MAINS_SADDLE over the floor.
const MAINS_SADDLE := 0.35
const MAINS_FLANGE_EVERY := 3.0
## Things that stand on a stage filling their obstacle (the red corner's tribune alone in its 3 x 8 m was a
## speck from above): the stage's height and the thing's real height on it, m.
const STAGED: Dictionary[String, Dictionary] = {"tribune": {"stage": 0.45, "height": 1.3}}
## Lighter than the floor's dark: from above a dark stage read as a hole.
const COLOR_STAGE := Color(0.36, 0.31, 0.27)
## A kitchen table takes about this much of its row.
const TABLE_CELL := 1.25
const THINGS_JITTER := 9.0
## A gas cylinder this near a row puts its stove next to it.
const GAS_BY_ROW := 1.0
## Props of the kitchen's rows (not in the junk): their real height.
const ROW_PROPS: Dictionary[String, float] = {"table_communal": 0.8, "stove_gas": 0.9}


## §8д.1-2: an assembly's lamp - a lamp of the room's (PlaceLook)
## this strong, this wide.
const ASSEMBLY_LAMP_ENERGY := 6.0
const ASSEMBLY_LAMP_ANGLE := 50.0


## The row of layout.assemblies whose obstacle is the `index`-th; {} for none.
static func _assembly_at(layout: RoomLayout, index: int) -> Dictionary:
	for row: Dictionary in layout.assemblies:
		if int(row.get("obstacle", -1)) == index:
			return row
	return {}


## The lamps of assembly `kit` (Kit.lamps_now, in its space as it stands)
## hung under `holder` where they are in the room.
static func _assembly_lamps(holder: Node3D, kit: Kit) -> int:
	var placed := 0
	for point in kit.lamps_now():
		var at := kit.transform * point
		placed += PlaceLook._lamp(holder, {"at": Vector2(at.x, at.z), "height": at.y, "energy": ASSEMBLY_LAMP_ENERGY, "angle": ASSEMBLY_LAMP_ANGLE})
	return placed


## Dresses every obstacle of `layout` in `geometry` (the room's, with its
## Obstacle<i> bodies) under `look`, its walls' material `walls` (RoomLook.wall_material_of) and the house's plain
## one `plain` (RoomLook.wall_material: the flats' cut; null without the art). Returns how many props were placed;
## 0 and nothing changed without the models.
static func dress(layout: RoomLayout, geometry: Node3D, look: Node3D, walls: StandardMaterial3D, plain: StandardMaterial3D) -> int:
	var names := PropModels.available_props()
	if names.is_empty():
		return 0
	var placed := 0
	for index in layout.obstacles.size():
		var body := geometry.get_node_or_null(NodePath("Obstacle%d" % index)) as Node3D
		if body == null:
			continue
		var holder := Node3D.new()
		holder.name = "Obstacle%d" % index
		look.add_child(holder)
		placed += _dress_obstacle(layout, index, body, holder, names, walls, plain)
	return placed


## Obstacle `index` of `layout` dressed by its kind under `holder`, its grey `body`
## hidden where its look takes the box's place. Returns the props placed.
static func _dress_obstacle(layout: RoomLayout, index: int, body: Node3D, holder: Node3D, names: PackedStringArray, walls: StandardMaterial3D, plain: StandardMaterial3D) -> int:
	var rect := layout.obstacles[index]
	var kind := layout.obstacle_kind(index)
	if String(kind).begins_with(PropScale.KIT_PREFIX):
		_hide_box(body)
		return _kit_obstacle(holder, layout, index)
	if TierDress.of(layout).build_obstacle(holder, layout, index):
		_hide_box(body)
		return 1
	if String(kind).begins_with(PropScale.THINGS_PREFIX) or kind == PlaceKit.SCAFFOLD:
		# The obstacle is a thing of the place (or the scaffolding), no plinth.
		_hide_box(body)
		if kind == PlaceKit.SCAFFOLD:
			return ScaffoldLook.build(holder, rect, index)
		# §8г.1: grown as its rect, its height too.
		return _things(holder, rect, String(kind).trim_prefix(PropScale.THINGS_PREFIX).split(","), layout.obstacle_yaw(index), layout.obstacle_height * layout.obstacle_scale(index), index)
	if kind == CorridorTemplate.WALL and minf(rect.size.x, rect.size.y) >= RoomKit.ROOF_FROM:
		# A block of the flats is the flats in a cut; §8с.13: on tier 2 the cut is the store's bays; in
		# tier 2's classic order its bays kept.
		_hide_box(body)
		var tier_dress := TierDress.of(layout)
		return FlatsLook.build(holder, rect, layout.bounds(), hash([SEED, index, rect]), tier_dress.cut_store(), ClassicPlan.on(layout), tier_dress, plain)
	if kind == PlaceKit.MAINS:
		# The mains of the heating on their supports (the technical floor).
		_hide_box(body)
		return _mains(holder, rect)
	if kind == PlaceKit.DUCT_WALL or kind == PlaceKit.DUCT:
		# The ducts' masses (§8д.8): the steel between two ducts, a concrete
		# duct of a chamber - cut low, the slab of the concrete on top.
		return _duct_wall(holder, body, rect, walls)
	if kind == MeatProxies.KIND:
		# A meat proxy - its figure, no box.
		_hide_box(body)
		return MeatProxyLook.build(holder, layout, index)
	if kind == PlaceKit.PILLAR:
		# The classic hall's white marble column (ClassicHall); else a column of the house - plinth,
		# chamfered shaft, cornice.
		if ClassicPlan.on(layout):
			return ClassicHall.column(holder, body, rect)
		return _column(holder, body, rect, walls)
	if kind == CorridorTemplate.WALL:
		# The corridor's wall: the grey box painted, up to the ceiling; no moon shadow - a 3 m wall
		# darkened half the corridor.
		return _pillar(holder, body, rect, false, walls)
	holder.add_child(_plinth(rect))
	var placed := 0
	if kind == PlaceKit.TABLE:
		placed = _tables(holder, rect, layout.obstacle_height, layout.barrels)
	else:
		placed = _junk(holder, rect, layout.obstacle_height * RoomKit.MAX_HEIGHT_SHARE, names)
	_hide_box(body)
	return placed


## The meshes of an obstacle's grey `body` hidden: its look stands in its place.
static func _hide_box(body: Node3D) -> void:
	for node in body.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).visible = false


## A kit of things (Kit) for obstacle `index`, turned as the room says, by its own seed; §8д.3: an
## assembly the room was set with in its variant, named Assembly_<name>, its lamps lit.
static func _kit_obstacle(holder: Node3D, layout: RoomLayout, index: int) -> int:
	var rect := layout.obstacles[index]
	var kind := layout.obstacle_kind(index)
	var assembly := _assembly_at(layout, index)
	var kit := Kit.make(String(kind).trim_prefix(PropScale.KIT_PREFIX), hash([SEED, index, rect]), layout.obstacle_scale(index), int(assembly.get("variant", Kit.VARIANT_PLAIN)))
	if kit == null:
		return 0
	kit.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	kit.rotation.y = deg_to_rad(-layout.obstacle_yaw(index))
	holder.add_child(kit)
	var placed := 1
	if not assembly.is_empty():
		kit.name = Assemblies.NODE_PREFIX + String(assembly["name"])
		placed += _assembly_lamps(holder, kit)
	return placed


## The junk props of `names` on a plain obstacle `rect`, a grid of cells about CELL wide, each
## filled under `top` by the rect's own seed.
static func _junk(holder: Node3D, rect: Rect2, top: float, names: PackedStringArray) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([SEED, rect.position, rect.size])
	var columns := maxi(1, roundi(rect.size.x / CELL))
	var rows := maxi(1, roundi(rect.size.y / CELL))
	var cell := Vector2(rect.size.x / columns, rect.size.y / rows)
	var placed := 0
	for column in columns:
		for row in rows:
			var centre := rect.position + cell * Vector2(column + 0.5, row + 0.5)
			placed += _fill(holder, names[_pick(names, rng)], centre, cell, top, rng)
	return placed


## Puts prop `name` into the cell at `centre` (flat x, z); a pair splits the
## cell along its longer side. Returns how many models were placed.
static func _fill(holder: Node3D, name: String, centre: Vector2, cell: Vector2, top: float, rng: RandomNumberGenerator) -> int:
	if PropModels.PROPS[name].get("pair", false):
		var along := Vector2(cell.x * 0.25, 0.0) if cell.x >= cell.y else Vector2(0.0, cell.y * 0.25)
		var half := Vector2(cell.x * 0.5, cell.y) if cell.x >= cell.y else Vector2(cell.x, cell.y * 0.5)
		return _place(holder, name, centre - along, half, top, rng) + _place(holder, name, centre + along, half, top, rng)
	return _place(holder, name, centre, cell, top, rng)


## One prop (a stack of them for a crate) in the cell `cell` at `centre`: as
## large as its real height allows, but its box, turned as it stands, inside
## FILL of the cell and the whole stack under `top`.
static func _place(holder: Node3D, name: String, centre: Vector2, cell: Vector2, top: float, rng: RandomNumberGenerator) -> int:
	var box := PropModels.bounds_of(name)
	var quarter := rng.randi_range(0, 3)
	var stacks: Array = PropModels.PROPS[name]["stack"]
	var stack := rng.randi_range(int(stacks[0]), int(stacks[1]))
	var yaws: Array[float] = []
	for level in stack:
		var yaw := quarter * PI * 0.5 + deg_to_rad(rng.randf_range(-JITTER_DEG, JITTER_DEG))
		if level > 0:
			yaw += deg_to_rad(rng.randf_range(-15.0, 15.0))
		yaws.append(yaw)
	var real: float = PropModels.PROPS[name]["height"]
	var scale := minf(real / maxf(box.size.y, 0.001), top / maxf(box.size.y * stack, 0.001))
	for yaw in yaws:
		# The footprint of the turned box on the floor's axes.
		var width := absf(box.size.x * cos(yaw)) + absf(box.size.z * sin(yaw))
		var depth := absf(box.size.x * sin(yaw)) + absf(box.size.z * cos(yaw))
		scale = minf(scale, minf(cell.x * FILL / maxf(width, 0.001), cell.y * FILL / maxf(depth, 0.001)))
	var count := 0
	var lift := PLINTH_HEIGHT
	for yaw in yaws:
		var prop := PropModels.scene_of(name).instantiate() as Node3D
		# Which prop it is (Breakables looks for "<prop>_broken").
		prop.set_meta(&"prop", name)
		PropLight.lift(prop)
		if prop == null:
			break
		prop.scale = Vector3.ONE * scale
		prop.rotation.y = yaw
		# The model's box stands on the plinth, its middle over the cell's.
		var offset := Basis(Vector3.UP, yaw) * Vector3(-box.get_center().x, 0.0, -box.get_center().z) * scale
		prop.position = Vector3(centre.x + offset.x, lift - box.position.y * scale, centre.y + offset.z)
		holder.add_child(prop)
		lift += box.size.y * scale
		count += 1
	return count


## A thick column: the obstacle's box painted with the walls' picture and a
## cap of it up to PILLAR_HEIGHT; without `shadow` it casts none. Returns 1.
static func _pillar(holder: Node3D, body: Node3D, rect: Rect2, shadow: bool, paint: StandardMaterial3D) -> int:
	var casting := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node in body.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).material_override = paint
		(node as MeshInstance3D).cast_shadow = casting
	var cap := BoxMesh.new()
	var below := body.position.y * 2.0
	cap.size = Vector3(rect.size.x, maxf(RoomKit.PILLAR_HEIGHT - below, 0.01), rect.size.y)
	var top := MeshInstance3D.new()
	top.name = "Column"
	top.mesh = cap
	top.material_override = paint
	top.cast_shadow = casting
	top.position = Vector3(rect.get_center().x, below + cap.size.y * 0.5, rect.get_center().y)
	holder.add_child(top)
	return 1


## A column of the Stalin house in the walls' own language, up to the walls' top (Arena.WALL_HEIGHT): a plinth
## COLUMN_PLINTH_OUT wider each side and darker than the walls' lower panel; the square shaft (the obstacle's
## rect - its body is the collision) chamfered by COLUMN_CHAMFER in the walls' plaster and brick; a neck and a
## cornice on top. Its body's own box hidden. Returns 1.
static func _column(holder: Node3D, body: Node3D, rect: Rect2, paint: StandardMaterial3D) -> int:
	for node in body.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).visible = false
	var top := ArenaFrame.WALL_HEIGHT
	var centre := rect.get_center()
	var column := Node3D.new()
	column.name = "Column"
	column.position = Vector3(centre.x, 0.0, centre.y)
	holder.add_child(column)
	var plinth_size := rect.size + Vector2.ONE * COLUMN_PLINTH_OUT * 2.0
	# (Its base: no junk's plinth, §8г.3, under that name.)
	column.add_child(_column_box("Base", plinth_size, 0.0, COLUMN_PLINTH_HIGH, _plinth_paint(paint)))
	var shaft := MeshInstance3D.new()
	shaft.name = "Shaft"
	shaft.mesh = _chamfered_prism(rect.size, COLUMN_CHAMFER, COLUMN_PLINTH_HIGH, top - COLUMN_CORNICE_HIGH - COLUMN_NECK_HIGH)
	shaft.material_override = paint
	column.add_child(shaft)
	var neck_size := rect.size + Vector2.ONE * COLUMN_NECK_OUT * 2.0
	column.add_child(_column_box("Neck", neck_size, top - COLUMN_CORNICE_HIGH - COLUMN_NECK_HIGH, top - COLUMN_CORNICE_HIGH, paint))
	var cornice_size := rect.size + Vector2.ONE * COLUMN_CORNICE_OUT * 2.0
	column.add_child(_column_box("Cornice", cornice_size, top - COLUMN_CORNICE_HIGH, top, paint))
	# §8як.11: what is behind it shows through (its pixels marked: SeeThrough).
	SeeThrough.mark_column(column)
	return 1


static func _column_box(name: String, size: Vector2, from_y: float, to_y: float, paint: StandardMaterial3D) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3(size.x, to_y - from_y, size.y)
	var mesh := MeshInstance3D.new()
	mesh.name = name
	mesh.mesh = box
	mesh.material_override = paint
	mesh.position = Vector3(0.0, (from_y + to_y) * 0.5, 0.0)
	return mesh


## A square prism `size` (flat x, z) round its middle with its four edges cut by
## `chamfer`, from `from_y` to `to_y`, its top closed (front faces clockwise).
static func _chamfered_prism(size: Vector2, chamfer: float, from_y: float, to_y: float) -> ArrayMesh:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var c := minf(chamfer, minf(hx, hz) * 0.5)
	var ring: Array[Vector2] = [
		Vector2(-hx + c, -hz), Vector2(hx - c, -hz), Vector2(hx, -hz + c), Vector2(hx, hz - c),
		Vector2(hx - c, hz), Vector2(-hx + c, hz), Vector2(-hx, hz - c), Vector2(-hx, -hz + c),
	]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var along := b - a
		tool.set_normal(Vector3(along.y, 0.0, -along.x).normalized())
		var a_low := Vector3(a.x, from_y, a.y)
		var a_high := Vector3(a.x, to_y, a.y)
		var b_low := Vector3(b.x, from_y, b.y)
		var b_high := Vector3(b.x, to_y, b.y)
		for corner: Vector3 in [b_high, a_high, a_low, b_high, a_low, b_low]:
			tool.add_vertex(corner)
	tool.set_normal(Vector3.UP)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		for corner: Vector3 in [Vector3(0.0, to_y, 0.0), Vector3(a.x, to_y, a.y), Vector3(b.x, to_y, b.y)]:
			tool.add_vertex(corner)
	return tool.commit()


## The walls' material darker (the plinth: the walls' dark lower panel); made once.
static func _plinth_paint(paint: StandardMaterial3D) -> StandardMaterial3D:
	if paint == null:
		return null
	if not _plinths.has(paint):
		var copy := paint.duplicate() as StandardMaterial3D
		copy.albedo_color = paint.albedo_color * COLUMN_PLINTH_SHADE
		_plinths[paint] = copy
	return _plinths[paint]


## A mass of the ducts (§8д.8): the steel between two ducts or a concrete duct seen from above in a cut - its
## sides of the room's walls up to mass_height(), on top a slab of the house's concrete (solid: only the shaft
## is a hole). The body stays (nobody goes through); the ducts and who is in them show past it. Returns 1.
static func _duct_wall(holder: Node3D, body: Node3D, rect: Rect2, paint: StandardMaterial3D) -> int:
	for node in body.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).visible = false
	var height := PlaceKit.mass_height()
	var box := BoxMesh.new()
	box.size = Vector3(rect.size.x, height, rect.size.y)
	var sides := MeshInstance3D.new()
	sides.name = "DuctWall"
	sides.mesh = box
	sides.material_override = paint
	sides.position = Vector3(rect.get_center().x, height * 0.5, rect.get_center().y)
	holder.add_child(sides)
	var plane := PlaneMesh.new()
	plane.size = rect.size
	plane.material = DuctSurfaces.concrete()
	var cut := MeshInstance3D.new()
	cut.name = "Cut"
	cut.mesh = plane
	cut.position = Vector3(rect.get_center().x, height + 0.01, rect.get_center().y)
	cut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(cut)
	return 1


## A row of the mains of the heating and the water along the longer
## side of `rect` - three pipes side by side, one wrapped in its insulation,
## flanges along them, lying low on saddles of angle steel every MAINS_STEP
## (MAINS_SADDLE: no fence of posts from above, §8г.20); under the obstacle's top.
static func _mains(holder: Node3D, rect: Rect2) -> int:
	var along_x := rect.size.x >= rect.size.y
	var length := rect.size.x if along_x else rect.size.y
	var width := rect.size.y if along_x else rect.size.x
	var group := Node3D.new()
	group.name = "Mains"
	group.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	group.rotation.y = 0.0 if along_x else PI * 0.5
	holder.add_child(group)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = COLOR_MAINS
	paint.roughness = 0.55
	paint.metallic = 0.35
	var wrap := StandardMaterial3D.new()
	wrap.albedo_color = COLOR_MAINS_WRAP
	wrap.roughness = 0.95
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_MAINS_STEEL
	steel.roughness = 0.5
	steel.metallic = 0.6
	# [across, height, radius, material]: side by side, lying on the saddles.
	var rest := MAINS_SADDLE + 0.03
	var pipes: Array = [[-width * 0.3, rest + 0.17, 0.17, wrap], [0.0, rest + 0.11, 0.11, paint], [width * 0.3, rest + 0.13, 0.13, paint]]
	for pipe: Array in pipes:
		_mains_pipe(group, pipe, length, steel)
	var supports := maxi(2, roundi(length / MAINS_STEP) + 1)
	for i in supports:
		_mains_saddle(group, -length * 0.5 + 0.15 + (length - 0.3) * float(i) / float(supports - 1), width, steel)
	return 1


## One pipe of the mains (`pipe`: [across, height, radius, material]) `length` long along x, its
## steel flanges every MAINS_FLANGE_EVERY.
static func _mains_pipe(group: Node3D, pipe: Array, length: float, steel: Material) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = pipe[2]
	tube.bottom_radius = pipe[2]
	tube.height = length - 0.1
	var mesh := MeshInstance3D.new()
	mesh.mesh = tube
	mesh.material_override = pipe[3]
	mesh.rotation.z = PI * 0.5
	mesh.position = Vector3(0.0, pipe[1], pipe[0])
	group.add_child(mesh)
	var flanges := maxi(1, floori(length / MAINS_FLANGE_EVERY))
	for i in flanges:
		var ring := CylinderMesh.new()
		ring.top_radius = float(pipe[2]) + 0.035
		ring.bottom_radius = ring.top_radius
		ring.height = 0.06
		var flange := MeshInstance3D.new()
		flange.mesh = ring
		flange.material_override = steel
		flange.rotation.z = PI * 0.5
		flange.position = Vector3(-length * 0.5 + length * (float(i) + 0.5) / flanges, pipe[1], pipe[0])
		group.add_child(flange)


## A low saddle of the mains at `x`: two short legs, the beam the pipes lie on, `width` across.
static func _mains_saddle(group: Node3D, x: float, width: float, steel: Material) -> void:
	for side: float in [-1.0, 1.0]:
		var post := BoxMesh.new()
		post.size = Vector3(0.07, MAINS_SADDLE, 0.07)
		var leg := MeshInstance3D.new()
		leg.mesh = post
		leg.material_override = steel
		leg.position = Vector3(x, MAINS_SADDLE * 0.5, side * (width * 0.5 - 0.06))
		group.add_child(leg)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.07, 0.06, width - 0.05)
	var beam := MeshInstance3D.new()
	beam.mesh = bar
	beam.material_override = steel
	beam.position = Vector3(x, MAINS_SADDLE, 0.0)
	group.add_child(beam)


## A row of kitchen tables with a gas stove in it, along the longer side of
## `rect`, each no wider than the row and under `top`; the stove stands by the
## gas cylinder (a barrel) next to the row, else in the middle. Returns the
## props placed.
static func _tables(holder: Node3D, rect: Rect2, top: float, barrels: PackedVector2Array) -> int:
	var along_x := rect.size.x >= rect.size.y
	var length := rect.size.x if along_x else rect.size.y
	var width := rect.size.y if along_x else rect.size.x
	var cells := maxi(1, roundi(length / TABLE_CELL))
	var cell := length / cells
	var stove := cells / 2
	for at in barrels:
		if rect.grow(GAS_BY_ROW).has_point(at):
			var along := (at.x - rect.position.x) if along_x else (at.y - rect.position.y)
			stove = clampi(floori(along / cell), 0, cells - 1)
	var placed := 0
	for i in cells:
		var name := "stove_gas" if i == stove else "table_communal"
		if PropModels.scene_of(name) == null:
			continue
		var box := PropModels.bounds_of(name)
		var offset := -length * 0.5 + (float(i) + 0.5) * cell
		var centre := rect.get_center() + (Vector2(offset, 0.0) if along_x else Vector2(0.0, offset))
		# The tables' long side along the row.
		var yaw := 0.0 if (box.size.x >= box.size.z) == along_x else PI * 0.5
		var footprint := Vector2(box.size.x, box.size.z) if yaw == 0.0 else Vector2(box.size.z, box.size.x)
		var room := Vector2(cell, width) if along_x else Vector2(width, cell)
		var scale := minf(room.x * FILL / maxf(footprint.x, 0.001), room.y * FILL / maxf(footprint.y, 0.001))
		scale = minf(scale, minf(ROW_PROPS[name] / maxf(box.size.y, 0.001) * 1.2, top / maxf(box.size.y, 0.001)))
		var prop := PropModels.scene_of(name).instantiate() as Node3D
		# Which prop it is (Breakables looks for "<prop>_broken").
		prop.set_meta(&"prop", name)
		PropLight.lift(prop)
		prop.scale = Vector3.ONE * scale
		prop.rotation.y = yaw
		var shift := Basis(Vector3.UP, yaw) * Vector3(-box.get_center().x, 0.0, -box.get_center().z) * scale
		prop.position = Vector3(centre.x + shift.x, PLINTH_HEIGHT - box.position.y * scale, centre.y + shift.z)
		holder.add_child(prop)
		placed += 1
	return placed


## The things `names` of an obstacle, side by side along the longer side of
## `rect`, each fitted to its share of it and no taller than `top`, the group
## turned by `yaw_deg` round the middle. Returns the things placed.
static func _things(holder: Node3D, rect: Rect2, names: PackedStringArray, yaw_deg: float, top: float, index: int) -> int:
	var along_x := rect.size.x >= rect.size.y
	var length := rect.size.x if along_x else rect.size.y
	var width := rect.size.y if along_x else rect.size.x
	var cell := length / maxf(names.size(), 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([SEED, index, rect])
	var group := Node3D.new()
	group.name = "Things"
	group.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	group.rotation.y = deg_to_rad(-yaw_deg)
	holder.add_child(group)
	var stage := 0.0
	if names.size() == 1 and STAGED.has(names[0]):
		stage = float(STAGED[names[0]]["stage"])
		top = float(STAGED[names[0]]["height"])
		holder.add_child(_stage(rect, stage))
	var placed := 0
	for i in names.size():
		var name := names[i]
		if PropModels.scene_of(name) == null:
			continue
		var box := PropModels.bounds_of(name)
		var offset := -length * 0.5 + (float(i) + 0.5) * cell
		var centre := Vector2(offset, 0.0) if along_x else Vector2(0.0, offset)
		var yaw := 0.0 if (box.size.x >= box.size.z) == along_x else PI * 0.5
		var footprint := Vector2(box.size.x, box.size.z) if yaw == 0.0 else Vector2(box.size.z, box.size.x)
		var room := Vector2(cell, width) if along_x else Vector2(width, cell)
		var scale := minf(room.x * FILL / maxf(footprint.x, 0.001), room.y * FILL / maxf(footprint.y, 0.001))
		scale = minf(scale, top / maxf(box.size.y, 0.001))
		if names.size() > 1:
			yaw += deg_to_rad(rng.randf_range(-THINGS_JITTER, THINGS_JITTER))
		var prop := PropModels.scene_of(name).instantiate() as Node3D
		# Which prop it is (Breakables looks for "<prop>_broken").
		prop.set_meta(&"prop", name)
		PropLight.lift(prop)
		prop.scale = Vector3.ONE * scale
		prop.rotation.y = yaw
		var shift := Basis(Vector3.UP, yaw) * Vector3(-box.get_center().x, 0.0, -box.get_center().z) * scale
		prop.position = Vector3(centre.x + shift.x, stage - box.position.y * scale, centre.y + shift.z)
		group.add_child(prop)
		placed += 1
	return placed


## The stage under a staged thing: its obstacle's whole floor, `height` high
## (in the holder's frame, as the rect: not turned with the things).
static func _stage(rect: Rect2, height: float) -> MeshInstance3D:
	var slab := BoxMesh.new()
	slab.size = Vector3(rect.size.x * FILL, height, rect.size.y * FILL)
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_STAGE
	material.roughness = 0.8
	slab.material = material
	var stage := MeshInstance3D.new()
	stage.name = "Stage"
	stage.mesh = slab
	stage.position = Vector3(rect.get_center().x, height * 0.5, rect.get_center().y)
	return stage


static func _plinth(rect: Rect2) -> MeshInstance3D:
	var slab := BoxMesh.new()
	slab.size = Vector3(rect.size.x, PLINTH_HEIGHT, rect.size.y)
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_PLINTH
	material.roughness = 0.9
	slab.material = material
	var plinth := MeshInstance3D.new()
	plinth.name = "Plinth"
	plinth.mesh = slab
	plinth.position = Vector3(rect.get_center().x, PLINTH_HEIGHT * 0.5, rect.get_center().y)
	return plinth


## An index of `names` drawn by their weights.
static func _pick(names: PackedStringArray, rng: RandomNumberGenerator) -> int:
	var total := 0
	for name in names:
		total += int(PropModels.PROPS[name]["weight"])
	var roll := rng.randi_range(1, total)
	for index in names.size():
		roll -= int(PropModels.PROPS[names[index]]["weight"])
		if roll <= 0:
			return index
	return names.size() - 1


