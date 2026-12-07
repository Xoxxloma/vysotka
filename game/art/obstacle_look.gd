## The obstacles of a room in the look of the gutted flat (D-037). Each Rect2 of
## the layout gets a low dark plinth of exactly its footprint, the edge the
## bodies stop at, and on it the junk of the workers' tier: a grid of cells of
## about CELL metres, one prop to a cell (a pair of barrels, crates stacked two
## high), each turned to fit and no wider than its cell, chosen and turned by a
## generator seeded with the obstacle's place: the same junk in every run.
## The grey box of the obstacle is hidden; its body and shape stay as they are.
##
## The props are the copies of assets/props/tier1_workers in game/art/props,
## their red turned grey (art bible, section 2: red is the enemies'). A prop
## whose model does not load (a clone without Git LFS) is not used; with none,
## the grey box stays.
class_name ObstacleLook
extends RefCounted

const PROPS_DIR := "res://art/props"
const MODEL_FILE := "model.glb"
## The side of a cell the footprint is cut into, about.
const CELL := 0.9
## The share of its cell a prop may fill: the plinth shows round it.
const FILL := 0.92
## Never taller than this share of the obstacle's height.
const MAX_HEIGHT_SHARE := 0.9
const PLINTH_HEIGHT := 0.08
## Darker than the floor: the footprint of the obstacle reads from above.
const COLOR_PLINTH := Color(0.16, 0.17, 0.2)
## Random turn of a prop off its quarter turns, degrees.
const JITTER_DEG := 7.0
const SEED := 1952
## A column of the hall reaches this high (the walls' height).
const PILLAR_HEIGHT := 3.0
## Task 27, §5: the column's plinth, chamfer, neck and cornice (m), the plinth's shade.
const COLUMN_PLINTH_OUT := 0.15
const COLUMN_PLINTH_HIGH := 0.45
const COLUMN_CHAMFER := 0.12
const COLUMN_NECK_OUT := 0.06
const COLUMN_NECK_HIGH := 0.12
const COLUMN_CORNICE_OUT := 0.14
const COLUMN_CORNICE_HIGH := 0.22
const COLUMN_PLINTH_SHADE := Color(0.62, 0.62, 0.64)
## The author (7 December, the critic: a near column hid the floor behind it,
## and what comes on it, from the camera at 55°): the columns south of the
## room's middle cut this high; their bodies whole. On the cut the concrete of
## the ducts' (the lead: the walls' dark cut read a black hole on the frame, as
## the ducts' did after task 12).
const COLUMN_CUT := 1.2
static var _plinths: Dictionary = {}
## Task 6, the mains of the technical floor: painted pipe, its insulation, the
## steel of the supports and flanges (no signal colour), a support every this
## many metres, a flange every this many.
const COLOR_MAINS := Color(0.36, 0.4, 0.38)
const COLOR_MAINS_WRAP := Color(0.58, 0.56, 0.5)
const COLOR_MAINS_STEEL := Color(0.24, 0.25, 0.27)
const MAINS_STEP := 2.2
## Rules §8г.20 (the author: no railings in the ventilation; the lead: rows of
## pipes on posts a metre high read from above as a fence): the mains lie low,
## side by side on saddles of angle steel MAINS_SADDLE over the floor.
const MAINS_SADDLE := 0.35
const MAINS_FLANGE_EVERY := 3.0
## A wall this thick at least is a block of the flats: its top a dark roof.
const ROOF_FROM := 3.0
## Rules §8д.8 (task 13): the masses of the ducts - the steel between two ducts
## of the net (PlaceRooms.DUCT_WALL) and the concrete ducts of the chambers
## (PlaceRooms.DUCT) - cut this high (`vent/mass_height`), a slab of the
## concrete on the cut (not the dark of a hole: the author after task 12), not
## see-through. The measure (R-67): one standing close behind a mass, on the far
## side from the camera, is seen from the game's camera from his waist (0.9 m)
## and his crown (1.7 m), wherever the camera's bounds hold its focus (it is
## held 4-5 m south of one by the north wall: the ray to his waist crosses the
## mass's edge at about 1.3 m). Was 1.5 (task 10).
const MASS_HEIGHT := 1.2
const MASS_KEY := &"vent/mass_height"
const COLOR_ROOF := Color(0.035, 0.04, 0.05)
const COLOR_ROOF_EDGE := Color(0.3, 0.31, 0.34)
const COLOR_ROOF_WINDOW := Color(0.3, 0.21, 0.12)
const ROOF_EDGE := 0.25
## Things that stand on a stage filling their obstacle (the red corner's
## tribune: alone in its 3 x 8 m it was a speck from above, the critic after the
## run 1): the stage's height and the thing's real height on it, m.
const STAGED: Dictionary[String, Dictionary] = {"tribune": {"stage": 0.45, "height": 1.3}}
## Lighter than the floor's dark: from above a dark stage read as a hole.
const COLOR_STAGE := Color(0.36, 0.31, 0.27)
## A kitchen table takes about this much of its row.
const TABLE_CELL := 1.25
## Task 4: an obstacle of kind "props:<model>[,<model>...]" is those things, side
## by side along its longer side, turned by its yaw; a few turned a little more
## (THINGS_JITTER degrees): a pile, not a row.
const THINGS_PREFIX := "props:"
## Task 5: an obstacle of kind "kit:<name>" is the kit `name` (Kit, game/rooms/kits).
const KIT_PREFIX := "kit:"
const THINGS_JITTER := 9.0
## The scaffolding: poles this thick, planks at these heights.
const SCAFFOLD_POLE := 0.07
const SCAFFOLD_DECKS: Array[float] = [1.2, 2.4]
const COLOR_SCAFFOLD := Color(0.42, 0.4, 0.37)
const COLOR_PLANK := Color(0.45, 0.4, 0.33)
## A gas cylinder this near a row puts its stove next to it.
const GAS_BY_ROW := 1.0
## The junk: name -> height it really has (m), how often it is chosen, how
## many stacked (the least and the most), barrels in pairs. A prop is brought to
## its height unless its cell is narrower: then it fits the cell. Stacks make
## the barricade read as one: a body cannot get over it.
const PROPS: Dictionary[String, Dictionary] = {
	"crate_scrap": {"height": 0.6, "weight": 3, "stack": [2, 3]},
	"cardboard_stack": {"height": 1.0, "weight": 2, "stack": [1, 2]},
	"trash_bags": {"height": 0.7, "weight": 2, "stack": [1, 1]},
	"stove_gas": {"height": 0.85, "weight": 1, "stack": [1, 1]},
	"fridge_old": {"height": 1.6, "weight": 1, "stack": [1, 1]},
	"tire_stack": {"height": 0.9, "weight": 2, "stack": [1, 2]},
	"rubble_pile": {"height": 0.6, "weight": 1, "stack": [1, 1]},
}
## Props of the kitchen's rows (not in the junk): their real height.
const ROW_PROPS: Dictionary[String, float] = {"table_communal": 0.8, "stove_gas": 0.9}

## name -> PackedScene (null: not there), and the model's box as drawn.
static var _scenes: Dictionary[String, PackedScene] = {}
static var _bounds: Dictionary[String, AABB] = {}


## The path of the model of prop `name`.
static func model_path(name: String) -> String:
	return PROPS_DIR.path_join(name).path_join(MODEL_FILE)


## Props whose model loads, in the order of PROPS.
static func available_props() -> PackedStringArray:
	var out := PackedStringArray()
	for name: String in PROPS:
		if scene_of(name) != null:
			out.append(name)
	return out


## Task 13 (§8д.1-2): an assembly's lamp - a lamp of the room's (PlaceLook)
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
## Obstacle<i> bodies) under `look`. Returns how many props were placed; 0 and
## nothing changed without the models.
static func dress(layout: RoomLayout, geometry: Node3D, look: Node3D) -> int:
	var names := available_props()
	if names.is_empty():
		return 0
	var placed := 0
	for index in layout.obstacles.size():
		var rect := layout.obstacles[index]
		var body := geometry.get_node_or_null(NodePath("Obstacle%d" % index)) as Node3D
		if body == null:
			continue
		var holder := Node3D.new()
		holder.name = "Obstacle%d" % index
		look.add_child(holder)
		var kind := layout.obstacle_kind(index)
		if String(kind).begins_with(KIT_PREFIX):
			# Task 5: a kit of things (Kit), turned as the room says, by its own seed.
			# Task 13 (§8д.3): an assembly the room was set with in its variant,
			# named Assembly_<name>, its lamps lit.
			for node in body.find_children("*", "MeshInstance3D", false, false):
				(node as MeshInstance3D).visible = false
			var assembly := _assembly_at(layout, index)
			var kit := Kit.make(String(kind).trim_prefix(KIT_PREFIX), hash([SEED, index, rect]), layout.obstacle_scale(index), int(assembly.get("variant", Kit.VARIANT_PLAIN)))
			if kit != null:
				kit.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
				kit.rotation.y = deg_to_rad(-layout.obstacle_yaw(index))
				holder.add_child(kit)
				placed += 1
				if not assembly.is_empty():
					kit.name = Assemblies.NODE_PREFIX + String(assembly["name"])
					placed += _assembly_lamps(holder, kit)
			continue
		if String(kind).begins_with(THINGS_PREFIX) or kind == PlaceRooms.SCAFFOLD:
			# Task 4: the obstacle is a thing of the place (or the scaffolding), no plinth.
			for node in body.find_children("*", "MeshInstance3D", false, false):
				(node as MeshInstance3D).visible = false
			if kind == PlaceRooms.SCAFFOLD:
				placed += _scaffold(holder, rect)
			else:
				# §8г.1: grown as its rect, its height too.
				placed += _things(holder, rect, String(kind).trim_prefix(THINGS_PREFIX).split(","), layout.obstacle_yaw(index), layout.obstacle_height * layout.obstacle_scale(index), index)
			continue
		if kind == CorridorTemplate.WALL and minf(rect.size.x, rect.size.y) >= ROOF_FROM:
			# Task 5, the author: a block of the flats is the flats in a cut.
			for node in body.find_children("*", "MeshInstance3D", false, false):
				(node as MeshInstance3D).visible = false
			# §8с.13: on tier 2 the cut is the store's bays.
			placed += FlatsLook.build(holder, rect, layout.bounds(), hash([SEED, index, rect]), String(layout.id).begins_with(RoomTemplates.T2_PREFIX))
			continue
		if kind == PlaceRooms.MAINS:
			# Task 6: the mains of the heating on their supports (the technical floor).
			for node in body.find_children("*", "MeshInstance3D", false, false):
				(node as MeshInstance3D).visible = false
			placed += _mains(holder, rect)
			continue
		if kind == PlaceRooms.DUCT_WALL or kind == PlaceRooms.DUCT:
			# The ducts' masses (§8д.8): the steel between two ducts, a concrete
			# duct of a chamber - cut low, the slab of the concrete on top.
			placed += _duct_wall(holder, body, rect, RoomLook.wall_material_of(layout))
			continue
		if kind == RoomTemplates.PILLAR:
			# Task 27, §5: a column of the house - plinth, chamfered shaft, cornice.
			placed += _column(holder, body, rect, RoomLook.wall_material_of(layout))
			continue
		if kind == CorridorTemplate.WALL:
			# The corridor's wall: the grey box painted, up to the ceiling.
			# The corridor's walls cast no shadow of the moon: one 3 m high
			# darkened half the corridor (the lead, after 89cdedc).
			placed += _pillar(holder, body, rect, false, RoomLook.wall_material_of(layout))
			if kind == CorridorTemplate.WALL and minf(rect.size.x, rect.size.y) >= ROOF_FROM:
				# A block of the flats, not a wall: its top is the dark of a roof,
				# not stripes of the wall's picture (the lead, after 7da7ea0).
				holder.add_child(_roof(rect))
			continue
		holder.add_child(_plinth(rect))
		if kind == RoomTemplates.TABLE:
			placed += _tables(holder, rect, layout.obstacle_height, layout.barrels)
			for node in body.find_children("*", "MeshInstance3D", false, false):
				(node as MeshInstance3D).visible = false
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([SEED, rect.position, rect.size])
		var columns := maxi(1, roundi(rect.size.x / CELL))
		var rows := maxi(1, roundi(rect.size.y / CELL))
		var cell := Vector2(rect.size.x / columns, rect.size.y / rows)
		var top := layout.obstacle_height * MAX_HEIGHT_SHARE
		for column in columns:
			for row in rows:
				var centre := rect.position + cell * Vector2(column + 0.5, row + 0.5)
				placed += _fill(holder, names[_pick(names, rng)], centre, cell, top, rng)
		for node in body.find_children("*", "MeshInstance3D", false, false):
			(node as MeshInstance3D).visible = false
	return placed


## Puts prop `name` into the cell at `centre` (flat x, z); a pair splits the
## cell along its longer side. Returns how many models were placed.
static func _fill(holder: Node3D, name: String, centre: Vector2, cell: Vector2, top: float, rng: RandomNumberGenerator) -> int:
	if PROPS[name].get("pair", false):
		var along := Vector2(cell.x * 0.25, 0.0) if cell.x >= cell.y else Vector2(0.0, cell.y * 0.25)
		var half := Vector2(cell.x * 0.5, cell.y) if cell.x >= cell.y else Vector2(cell.x, cell.y * 0.5)
		return _place(holder, name, centre - along, half, top, rng) + _place(holder, name, centre + along, half, top, rng)
	return _place(holder, name, centre, cell, top, rng)


## One prop (a stack of them for a crate) in the cell `cell` at `centre`: as
## large as its real height allows, but its box, turned as it stands, inside
## FILL of the cell and the whole stack under `top`.
static func _place(holder: Node3D, name: String, centre: Vector2, cell: Vector2, top: float, rng: RandomNumberGenerator) -> int:
	var box := bounds_of(name)
	var quarter := rng.randi_range(0, 3)
	var stacks: Array = PROPS[name]["stack"]
	var stack := rng.randi_range(int(stacks[0]), int(stacks[1]))
	var yaws: Array[float] = []
	for level in stack:
		var yaw := quarter * PI * 0.5 + deg_to_rad(rng.randf_range(-JITTER_DEG, JITTER_DEG))
		if level > 0:
			yaw += deg_to_rad(rng.randf_range(-15.0, 15.0))
		yaws.append(yaw)
	var real: float = PROPS[name]["height"]
	var scale := minf(real / maxf(box.size.y, 0.001), top / maxf(box.size.y * stack, 0.001))
	for yaw in yaws:
		# The footprint of the turned box on the floor's axes.
		var width := absf(box.size.x * cos(yaw)) + absf(box.size.z * sin(yaw))
		var depth := absf(box.size.x * sin(yaw)) + absf(box.size.z * cos(yaw))
		scale = minf(scale, minf(cell.x * FILL / maxf(width, 0.001), cell.y * FILL / maxf(depth, 0.001)))
	var count := 0
	var lift := PLINTH_HEIGHT
	for yaw in yaws:
		var prop := scene_of(name).instantiate() as Node3D
		# Which prop it is (game-developer's Breakables looks for "<prop>_broken").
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
static func _pillar(holder: Node3D, body: Node3D, rect: Rect2, shadow: bool = true, paint: StandardMaterial3D = null) -> int:
	if paint == null:
		paint = RoomLook.wall_material()
	var casting := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node in body.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).material_override = paint
		(node as MeshInstance3D).cast_shadow = casting
	var cap := BoxMesh.new()
	var below := body.position.y * 2.0
	cap.size = Vector3(rect.size.x, maxf(PILLAR_HEIGHT - below, 0.01), rect.size.y)
	var top := MeshInstance3D.new()
	top.name = "Column"
	top.mesh = cap
	top.material_override = paint
	top.cast_shadow = casting
	top.position = Vector3(rect.get_center().x, below + cap.size.y * 0.5, rect.get_center().y)
	holder.add_child(top)
	return 1


## Task 27, §5 (the author's bugs/1_columns.png: bare dark bars of every size; the
## walls beside them the model): a column of the Stalin house in the walls' own
## language, up to the walls' top (Arena.WALL_HEIGHT) - a plinth COLUMN_PLINTH_OUT
## wider each side, COLUMN_PLINTH_HIGH high, the walls' dark lower panel darker
## still; the square shaft (the obstacle's rect - its body is the collision) with
## its edges chamfered by COLUMN_CHAMFER, the walls' plaster and brick; a neck and
## a cornice on top. Its body's own box hidden. South of the room's middle cut
## at COLUMN_CUT, the concrete on the cut ("Cut"), no neck nor cornice. Returns 1.
static func _column(holder: Node3D, body: Node3D, rect: Rect2, paint: StandardMaterial3D = null) -> int:
	if paint == null:
		paint = RoomLook.wall_material()
	for node in body.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).visible = false
	var top := Arena.WALL_HEIGHT
	var centre := rect.get_center()
	var column := Node3D.new()
	column.name = "Column"
	column.position = Vector3(centre.x, 0.0, centre.y)
	holder.add_child(column)
	var plinth_size := rect.size + Vector2.ONE * COLUMN_PLINTH_OUT * 2.0
	# (Its base: no junk's plinth, §8g.3, under that name.)
	column.add_child(_column_box("Base", plinth_size, 0.0, COLUMN_PLINTH_HIGH, _plinth_paint(paint)))
	var shaft := MeshInstance3D.new()
	shaft.name = "Shaft"
	shaft.material_override = paint
	column.add_child(shaft)
	if is_cut(rect):
		shaft.mesh = _chamfered_prism(rect.size, COLUMN_CHAMFER, COLUMN_PLINTH_HIGH, COLUMN_CUT)
		var cut := MeshInstance3D.new()
		cut.name = "Cut"
		cut.mesh = _chamfered_prism(rect.size, COLUMN_CHAMFER, COLUMN_CUT, COLUMN_CUT + 0.004)
		cut.material_override = DuctSurfaces.concrete()
		cut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		column.add_child(cut)
		return 1
	shaft.mesh = _chamfered_prism(rect.size, COLUMN_CHAMFER, COLUMN_PLINTH_HIGH, top - COLUMN_CORNICE_HIGH - COLUMN_NECK_HIGH)
	var neck_size := rect.size + Vector2.ONE * COLUMN_NECK_OUT * 2.0
	column.add_child(_column_box("Neck", neck_size, top - COLUMN_CORNICE_HIGH - COLUMN_NECK_HIGH, top - COLUMN_CORNICE_HIGH, paint))
	var cornice_size := rect.size + Vector2.ONE * COLUMN_CORNICE_OUT * 2.0
	column.add_child(_column_box("Cornice", cornice_size, top - COLUMN_CORNICE_HIGH, top, paint))
	return 1


## Whether the column at `rect` is cut (COLUMN_CUT): its middle south of the room's.
static func is_cut(rect: Rect2) -> bool:
	return rect.get_center().y > 0.0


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


## How high the ducts' masses are cut now (MASS_HEIGHT; the next room reads it).
static func mass_height() -> float:
	return maxf(Tuning.f(MASS_KEY, MASS_HEIGHT), 0.3)


## A mass of the ducts (the lead, task 10; §8д.8): the steel between two ducts
## or a concrete duct seen from above in a cut - its sides of the room's walls
## (the duct's riveted sheet, the chamber's concrete) up to mass_height(), on top
## a slab of the house's concrete. (The author after task 12: the dark of the
## cut read as holes in the floor - the mass is solid, only the shaft is a
## hole.) The body stays as it is (nobody goes through, the rivets stop); the
## ducts and who is in them show past it. Returns 1.
static func _duct_wall(holder: Node3D, body: Node3D, rect: Rect2, paint: StandardMaterial3D) -> int:
	for node in body.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).visible = false
	var height := mass_height()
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


## Task 6: a row of the mains of the heating and the water along the longer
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
	var supports := maxi(2, roundi(length / MAINS_STEP) + 1)
	for i in supports:
		var x := -length * 0.5 + 0.15 + (length - 0.3) * float(i) / float(supports - 1)
		# A low saddle: two short legs, the beam the pipes lie on.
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
	return 1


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
		if scene_of(name) == null:
			continue
		var box := bounds_of(name)
		var offset := -length * 0.5 + (float(i) + 0.5) * cell
		var centre := rect.get_center() + (Vector2(offset, 0.0) if along_x else Vector2(0.0, offset))
		# The tables' long side along the row.
		var yaw := 0.0 if (box.size.x >= box.size.z) == along_x else PI * 0.5
		var footprint := Vector2(box.size.x, box.size.z) if yaw == 0.0 else Vector2(box.size.z, box.size.x)
		var room := Vector2(cell, width) if along_x else Vector2(width, cell)
		var scale := minf(room.x * FILL / maxf(footprint.x, 0.001), room.y * FILL / maxf(footprint.y, 0.001))
		scale = minf(scale, minf(ROW_PROPS[name] / maxf(box.size.y, 0.001) * 1.2, top / maxf(box.size.y, 0.001)))
		var prop := scene_of(name).instantiate() as Node3D
		# Which prop it is (game-developer's Breakables looks for "<prop>_broken").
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
		if scene_of(name) == null:
			continue
		var box := bounds_of(name)
		var offset := -length * 0.5 + (float(i) + 0.5) * cell
		var centre := Vector2(offset, 0.0) if along_x else Vector2(0.0, offset)
		var yaw := 0.0 if (box.size.x >= box.size.z) == along_x else PI * 0.5
		var footprint := Vector2(box.size.x, box.size.z) if yaw == 0.0 else Vector2(box.size.z, box.size.x)
		var room := Vector2(cell, width) if along_x else Vector2(width, cell)
		var scale := minf(room.x * FILL / maxf(footprint.x, 0.001), room.y * FILL / maxf(footprint.y, 0.001))
		scale = minf(scale, top / maxf(box.size.y, 0.001))
		if names.size() > 1:
			yaw += deg_to_rad(rng.randf_range(-THINGS_JITTER, THINGS_JITTER))
		var prop := scene_of(name).instantiate() as Node3D
		# Which prop it is (game-developer's Breakables looks for "<prop>_broken").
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


## The scaffolding of the brigade: poles at its corners and every 2 m, planks
## at SCAFFOLD_DECKS, a diagonal brace. Returns 1.
static func _scaffold(holder: Node3D, rect: Rect2) -> int:
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = COLOR_SCAFFOLD
	pole_material.metallic = 0.5
	pole_material.roughness = 0.5
	var plank_material := StandardMaterial3D.new()
	plank_material.albedo_color = COLOR_PLANK
	plank_material.roughness = 0.9
	var top := SCAFFOLD_DECKS[SCAFFOLD_DECKS.size() - 1] + 0.9
	var bays := maxi(1, roundi(rect.size.x / 2.0))
	for i in bays + 1:
		var x := rect.position.x + rect.size.x * float(i) / bays
		for y: float in [rect.position.y + 0.1, rect.end.y - 0.1]:
			var pole := CylinderMesh.new()
			pole.top_radius = SCAFFOLD_POLE
			pole.bottom_radius = SCAFFOLD_POLE
			pole.height = top
			pole.material = pole_material
			var mesh := MeshInstance3D.new()
			mesh.mesh = pole
			mesh.position = Vector3(x, top * 0.5, y)
			holder.add_child(mesh)
	for height in SCAFFOLD_DECKS:
		var plank := BoxMesh.new()
		plank.size = Vector3(rect.size.x, 0.05, rect.size.y - 0.1)
		plank.material = plank_material
		var deck := MeshInstance3D.new()
		deck.mesh = plank
		deck.position = Vector3(rect.get_center().x, height, rect.get_center().y)
		holder.add_child(deck)
	var brace := CylinderMesh.new()
	brace.top_radius = SCAFFOLD_POLE * 0.7
	brace.bottom_radius = SCAFFOLD_POLE * 0.7
	brace.height = Vector2(rect.size.x, SCAFFOLD_DECKS[0]).length()
	brace.material = pole_material
	var diagonal := MeshInstance3D.new()
	diagonal.mesh = brace
	diagonal.position = Vector3(rect.get_center().x, SCAFFOLD_DECKS[0] * 0.5, rect.end.y - 0.1)
	diagonal.rotation.z = atan2(rect.size.x, SCAFFOLD_DECKS[0])
	holder.add_child(diagonal)
	return 1


## The dark flat top of a block of the flats, over its column.
static func _roof(rect: Rect2) -> MeshInstance3D:
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = COLOR_ROOF
	# The critic after 52a780d: the blocks read as a void - the roof has the
	# grain of the walls, a light edge of its cut and a few warm windows of the
	# flats under it.
	var wall := RoomLook.wall_material()
	if wall != null:
		dark.albedo_texture = wall.albedo_texture
		dark.uv1_triplanar = true
		dark.uv1_world_triplanar = true
		dark.uv1_scale = wall.uv1_scale
	var plane := PlaneMesh.new()
	plane.size = rect.size
	plane.material = dark
	var roof := MeshInstance3D.new()
	roof.name = "Roof"
	roof.mesh = plane
	roof.position = Vector3(rect.get_center().x, PILLAR_HEIGHT + 0.01, rect.get_center().y)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var edge := StandardMaterial3D.new()
	edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge.albedo_color = COLOR_ROOF_EDGE
	var half := rect.size * 0.5
	for strip: Array in [
			[Vector2(rect.size.x, ROOF_EDGE), Vector2(0.0, -half.y + ROOF_EDGE * 0.5)],
			[Vector2(rect.size.x, ROOF_EDGE), Vector2(0.0, half.y - ROOF_EDGE * 0.5)],
			[Vector2(ROOF_EDGE, rect.size.y), Vector2(-half.x + ROOF_EDGE * 0.5, 0.0)],
			[Vector2(ROOF_EDGE, rect.size.y), Vector2(half.x - ROOF_EDGE * 0.5, 0.0)]]:
		roof.add_child(_flat_piece(strip[0], strip[1], edge, 0.004))
	var warm := StandardMaterial3D.new()
	warm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	warm.albedo_color = COLOR_ROOF_WINDOW
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(rect)
	var count := clampi(roundi(rect.size.x * rect.size.y / 60.0), 2, 4)
	for i in count:
		var at := Vector2(rng.randf_range(-half.x + 1.5, half.x - 1.5), rng.randf_range(0.0, half.y - 1.5))
		roof.add_child(_flat_piece(Vector2(0.9, 0.55), at, warm, 0.006))
	return roof


static func _flat_piece(size: Vector2, at: Vector2, material: Material, lift: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = material
	var piece := MeshInstance3D.new()
	piece.mesh = plane
	piece.position = Vector3(at.x, lift, at.y)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece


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
		total += int(PROPS[name]["weight"])
	var roll := rng.randi_range(1, total)
	for index in names.size():
		roll -= int(PROPS[names[index]]["weight"])
		if roll <= 0:
			return index
	return names.size() - 1


## The scene of prop `name`, loaded once; null when the model is not there.
static func scene_of(name: String) -> PackedScene:
	if _scenes.has(name):
		return _scenes[name]
	var scene: PackedScene = null
	var path := model_path(name)
	if ResourceLoader.exists(path):
		scene = load(path) as PackedScene
	_scenes[name] = scene
	if scene != null:
		_bounds[name] = _measure(scene)
	return scene


## The box of prop `name` as it is drawn, in the space of its root (the model
## must load: scene_of() is not null).
static func bounds_of(name: String) -> AABB:
	scene_of(name)
	return _bounds.get(name, AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE))


## The box of every mesh of `scene` as it is drawn, in the space of its root.
static func _measure(scene: PackedScene) -> AABB:
	var root := scene.instantiate() as Node3D
	var box := AABB()
	var first := true
	if root != null:
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			var transform := Transform3D.IDENTITY
			var at: Node = mesh
			while at != null and at != root:
				if at is Node3D:
					transform = (at as Node3D).transform * transform
				at = at.get_parent()
			var drawn := transform * mesh.get_aabb()
			box = drawn if first else box.merge(drawn)
			first = false
		root.free()
	if first:
		box = AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE)
	return box
