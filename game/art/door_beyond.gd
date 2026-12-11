## Rules §8б.19 (task 47.4, the author: «двери… сейчас просто чёрные дыры»): what an
## open doorway cut through the wall (Arena._cut_doorways, Door.through) shows - the
## way it leads, its light and its depth: the stairs a flight going up under a cold
## light; the ventilation the ducts' way out, its grate swung up and the duct's
## dark tin behind it, a weak light far in; the flats a flat's corridor, its padded door open
## into it, a mat, warm light; any other door the house's own corridor. Built in the
## door's frame (+Z into the room, the wall's inner face at z 0): through the wall's
## WALL metres, then DEEP more past it, its roof level with the wall's top and dark
## as the wall's cut. Its surfaces stand on LAYER alone and its lamps light LAYER
## alone: nothing of the room is lit from it (the author on rooms burnt white).
## Ready models only, no new art; no colour of a signal.
extends RefCounted

const LAYER := 4
const WALL := 1.0
const DEEP := 2.4
const WIDE := 3.2
const TOP := 3.0
const COLOR_CONCRETE := Color(0.4, 0.4, 0.42)
const COLOR_BAND := Color(0.22, 0.33, 0.28)
const COLOR_WHITEWASH := Color(0.62, 0.62, 0.58)
const COLOR_STEP := Color(0.55, 0.55, 0.56)
const COLOR_RAIL := Color(0.3, 0.3, 0.32)
const COLOR_PARQUET := Color(0.33, 0.23, 0.15)
const COLOR_WALLPAPER := Color(0.5, 0.41, 0.3)
const COLOR_MAT := Color(0.27, 0.2, 0.15)
const COLOR_DUCT := Color(0.15, 0.16, 0.18)
const COLOR_STEEL := Color(0.3, 0.31, 0.33)
const COLOR_ROOF := Color(0.035, 0.035, 0.045)
const LIGHT_COLD := Color(0.78, 0.84, 0.95)
const LIGHT_WARM := Color(1.0, 0.72, 0.42)
const LIGHT_PLAIN := Color(0.86, 0.87, 0.9)
## The band of paint up a stairwell's and a corridor's walls.
const BAND := 1.2
## The ventilation's way out as the ducts' (DoorLook): its grate's size; taken off,
## its foot GRATE_LEAN out from the duct's side; the duct a little narrower than the doorway.
## DoorLook's own numbers (GRATE_*), as numbers: it preloads this file.
const GRATE_HEIGHT := 1.8
const GRATE_BAR := 0.07
const GRATE_SLATS := 8
const GRATE_LEAN := 0.35
## The duct's inside: the ducts' tin this much darker.
const TIN_DARK := 0.4
const DUCT_WIDE := 2.2
const STEPS := 7
const STEP_RISE := 0.2
const STEP_RUN := 0.32
## The padded door's model and how far it stands open into the corridor.
const LEAF_MODEL := "door_communal_worn"
const LEAF_OPEN_DEG := 70.0


## The way beyond a door of `kind` (Door.KIND_*), on LAYER.
static func build(kind: StringName) -> Node3D:
	var root := Node3D.new()
	root.name = "Beyond_%s" % String(kind).capitalize()
	match kind:
		Door.KIND_STAIRS:
			_shell(root, COLOR_CONCRETE, COLOR_BAND, COLOR_WHITEWASH)
			_stairs(root)
			_lamp(root, LIGHT_COLD, 2.4, Vector3(0.3, 2.5, -WALL - 1.0))
		Door.KIND_VENT:
			_vent(root)
		Door.KIND_FLATS:
			_shell(root, COLOR_PARQUET, COLOR_WALLPAPER, COLOR_WALLPAPER)
			_flat(root)
			_lamp(root, LIGHT_WARM, 2.2, Vector3(0.4, 2.4, -WALL - 1.1))
		_:
			_shell(root, COLOR_CONCRETE, COLOR_BAND, COLOR_WHITEWASH)
			_lamp(root, LIGHT_WARM if kind == Door.KIND_REST else LIGHT_PLAIN, 1.6, Vector3(0.0, 2.5, -WALL - 1.0))
	for node in root.find_children("*", "VisualInstance3D", true, false):
		if node is Light3D:
			continue
		(node as VisualInstance3D).layers = 1 << (LAYER - 1)
		if node is GeometryInstance3D:
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## The space past the wall: its floor, its two walls (a band of paint below), its
## far wall and its roof.
static func _shell(root: Node3D, floor_colour: Color, band: Color, upper: Color) -> void:
	var middle := -WALL - DEEP * 0.5
	root.add_child(_box("Floor", Vector3(WIDE, 0.1, DEEP), floor_colour, Vector3(0.0, -0.05, middle)))
	for side: float in [-1.0, 1.0]:
		var x := side * (WIDE * 0.5 + 0.05)
		root.add_child(_box("Band", Vector3(0.1, BAND, DEEP), band, Vector3(x, BAND * 0.5, middle)))
		root.add_child(_box("Side", Vector3(0.1, TOP - BAND, DEEP), upper, Vector3(x, BAND + (TOP - BAND) * 0.5, middle)))
	root.add_child(_box("Back", Vector3(WIDE + 0.2, BAND, 0.1), band, Vector3(0.0, BAND * 0.5, -WALL - DEEP - 0.05)))
	root.add_child(_box("BackUpper", Vector3(WIDE + 0.2, TOP - BAND, 0.1), upper, Vector3(0.0, BAND + (TOP - BAND) * 0.5, -WALL - DEEP - 0.05)))
	root.add_child(_roof())


## Its roof: level with the wall's top, as dark as the wall's cut seen from above.
static func _roof() -> MeshInstance3D:
	var roof := _box("Roof", Vector3(WIDE + 0.2, 0.1, DEEP + 0.1), COLOR_ROOF, Vector3(0.0, TOP - 0.05, -WALL - DEEP * 0.5))
	return roof


## The flight going up away from the room, from just past the wall, a rail along it.
static func _stairs(root: Node3D) -> void:
	for i in STEPS:
		var rise := STEP_RISE * float(i + 1)
		root.add_child(_box("Step%d" % i, Vector3(WIDE - 0.4, rise, STEP_RUN), COLOR_STEP, Vector3(0.0, rise * 0.5, -WALL - 0.1 - STEP_RUN * (float(i) + 0.5))))
	var run := STEP_RUN * STEPS
	var rail := _box("Rail", Vector3(0.05, 0.05, sqrt(run * run + pow(STEP_RISE * STEPS, 2.0))), COLOR_RAIL, Vector3(-WIDE * 0.5 + 0.35, 0.95 + STEP_RISE * STEPS * 0.5, -WALL - 0.1 - run * 0.5))
	rail.rotation.x = atan2(STEP_RISE * STEPS, run)
	root.add_child(rail)
	for i in 3:
		var at := float(i) / 2.0
		root.add_child(_box("Post%d" % i, Vector3(0.04, 0.95, 0.04), COLOR_RAIL, Vector3(-WIDE * 0.5 + 0.35, STEP_RISE * STEPS * at + 0.475, -WALL - 0.1 - run * at)))


## The ventilation (§8б.19; the author on the frames, «вентиляция выглядит
## странно»): the way out the player knows from the ducts (DoorLook._dress_grate) -
## the duct's sheet steel over the doorway's top - its grate taken off and leant
## against the duct's side (swung up into the room it hid the duct from the game's
## camera), the duct's dark tin on through the wall and past it, a weak cold light
## far in.
static func _vent(root: Node3D) -> void:
	var sheet := _box("Sheet", Vector3(Door.WIDTH, Door.HEIGHT - GRATE_HEIGHT, 0.1), COLOR_DUCT, Vector3(0.0, GRATE_HEIGHT + (Door.HEIGHT - GRATE_HEIGHT) * 0.5, 0.05))
	sheet.material_override = DuctSurfaces.duct_wall()
	root.add_child(sheet)
	var long := WALL + DEEP
	var tin := DuctSurfaces.duct_wall().duplicate() as StandardMaterial3D
	tin.albedo_color *= Color(TIN_DARK, TIN_DARK, TIN_DARK)
	for part: Array in [["DuctFloor", Vector3(DUCT_WIDE, 0.04, long), Vector3(0.0, 0.02, -long * 0.5)],
			["DuctTop", Vector3(DUCT_WIDE + 0.1, 0.05, long), Vector3(0.0, GRATE_HEIGHT + 0.025, -long * 0.5)],
			["DuctLeft", Vector3(0.05, GRATE_HEIGHT, long), Vector3(-DUCT_WIDE * 0.5 - 0.025, GRATE_HEIGHT * 0.5, -long * 0.5)],
			["DuctRight", Vector3(0.05, GRATE_HEIGHT, long), Vector3(DUCT_WIDE * 0.5 + 0.025, GRATE_HEIGHT * 0.5, -long * 0.5)],
			["DuctBack", Vector3(DUCT_WIDE, GRATE_HEIGHT, 0.05), Vector3(0.0, GRATE_HEIGHT * 0.5, -long)]]:
		var face := _box(part[0], part[1], COLOR_DUCT, part[2])
		face.material_override = tin
		root.add_child(face)
	var grate := Node3D.new()
	grate.name = "Grate"
	# Along the duct's left side, its foot out from it, its top against the tin.
	grate.position = Vector3(-DUCT_WIDE * 0.5 + 0.06, GRATE_HEIGHT, -long * 0.55)
	grate.rotation = Vector3(-asin(GRATE_LEAN / GRATE_HEIGHT), PI * 0.5, 0.0)
	var half := Door.WIDTH * 0.5
	for x: float in [-half + GRATE_BAR * 0.5, half - GRATE_BAR * 0.5]:
		grate.add_child(_box("Bar", Vector3(GRATE_BAR, GRATE_HEIGHT, GRATE_BAR), COLOR_STEEL, Vector3(x, -GRATE_HEIGHT * 0.5, 0.0)))
	for y: float in [-GRATE_BAR * 0.5, -GRATE_HEIGHT + GRATE_BAR * 0.5]:
		grate.add_child(_box("Rail", Vector3(Door.WIDTH, GRATE_BAR, GRATE_BAR), COLOR_STEEL, Vector3(0.0, y, 0.0)))
	for i in GRATE_SLATS:
		var slat := _box("Slat%d" % i, Vector3(Door.WIDTH - GRATE_BAR * 2.0, 0.05, 0.12), COLOR_STEEL, Vector3(0.0, -GRATE_HEIGHT * (float(i) + 0.5) / GRATE_SLATS, 0.0))
		slat.rotation.x = deg_to_rad(40.0)
		grate.add_child(slat)
	root.add_child(grate)
	root.add_child(_roof())
	_lamp(root, LIGHT_COLD, 0.9, Vector3(0.2, GRATE_HEIGHT * 0.6, -WALL - 1.0))


## A flat's corridor: its padded door open into it on its hinge at the wall's back
## face, a mat on the floor before it.
static func _flat(root: Node3D) -> void:
	root.add_child(_box("Mat", Vector3(1.4, 0.03, 0.8), COLOR_MAT, Vector3(0.2, 0.015, -WALL - 0.75)))
	var hinge := Node3D.new()
	hinge.name = "Hinge"
	hinge.position = Vector3(-Door.WIDTH * 0.5 + 0.05, 0.0, -WALL)
	hinge.rotation.y = deg_to_rad(LEAF_OPEN_DEG)
	var scene := ObstacleLook.scene_of(LEAF_MODEL)
	var width := Door.WIDTH - 0.3
	if scene != null:
		var box := ObstacleLook.bounds_of(LEAF_MODEL)
		var leaf := scene.instantiate() as Node3D
		var fit := Vector3(width / maxf(box.size.x, 0.001), Door.HEIGHT / maxf(box.size.y, 0.001), 0.1 / maxf(box.size.z, 0.001))
		leaf.scale = fit
		leaf.position = Vector3(width * 0.5 - box.get_center().x * fit.x, -box.position.y * fit.y, -box.get_center().z * fit.z)
		hinge.add_child(leaf)
	else:
		hinge.add_child(_box("Leaf", Vector3(width, Door.HEIGHT, 0.08), COLOR_MAT, Vector3(width * 0.5, Door.HEIGHT * 0.5, 0.0)))
	root.add_child(hinge)


## A lamp beyond the doorway lighting LAYER alone.
static func _lamp(root: Node3D, colour: Color, energy: float, at: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.light_color = colour
	lamp.light_energy = energy
	lamp.omni_range = 3.6
	lamp.shadow_enabled = false
	lamp.light_cull_mask = 1 << (LAYER - 1)
	lamp.position = at
	root.add_child(lamp)


static func _box(box_name: String, size: Vector3, colour: Color, at: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	mesh.material = material
	var node := MeshInstance3D.new()
	node.name = box_name
	node.mesh = mesh
	node.position = at
	return node
