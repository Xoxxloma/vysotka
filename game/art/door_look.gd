## A door of the run in the look of the gutted flat (D-037): while the door is
## closed, a pair of worn iron leaves (the models of the workers' tier) fills
## its doorway; once it opens they are gone and the doorway stands dark - the
## author (task 10, the polish backlog): not the white of a lit panel - its
## sign («ОТДЫХ», «БОЙ», «ДАЛЬШЕ») over it as before. It only draws: the door,
## its trigger and its sign are the Door's own. Hangs under the Door it dresses.
## Rules §8г.20: in the ventilation's places (RoomLayout.EXIT_GRATE) no flat's
## door - the duct goes on through the wall behind a steel grate: its frame and
## slats in the lower GRATE_HEIGHT of the doorway, the duct's sheet steel over
## it; open, the grate swings up into the room and the duct's dark stands there.
## Rules §8к.5 (task 16): the shelter's way out (RoomLayout.EXIT_BLAST) is the
## blast door with the crew's lock (door_blast) - its thick concrete frame sunk in
## the wall, only its face out; the door's own frame and panel hidden. It does
## not open: E at it leads up (BasementTalk), the room changes.
class_name DoorLook
extends Node3D

const NAME := "Look"
## The models of the leaves, by the door's place in the room: worn, then wrecked.
const MODELS: Array[String] = ["door_iron_worn", "door_iron_wrecked"]
## The leaves stand just in front of the lit panel of the door.
const LEAF_DEPTH := 0.12
const LEAF_FRONT := 0.18
## The dark of an open doorway, just in front of the door's panel.
const DARK_FRONT := 0.19
const COLOR_DARK := Color(0.03, 0.03, 0.04)

var door: Door
var _leaves: Node3D
var _dark: MeshInstance3D
## Task 6 (§8а.5): what is beyond a doorway of the tier's ways up, by its kind.
var _ways: Dictionary[StringName, Node3D] = {}

const STEP_COUNT := 7
const STEP_RISE := 0.2
const STEP_RUN := 0.32
const COLOR_STEP := Color(0.58, 0.58, 0.6)
const COLOR_BOARD := Color(0.48, 0.49, 0.52)
const COLOR_DUCT := Color(0.06, 0.06, 0.07)
const COLOR_FLAT_LIGHT := Color(1.0, 0.72, 0.42)
const COLOR_STAIR_LIGHT := Color(0.85, 0.88, 0.92)
const VENT_HOLE := Vector2(1.4, 1.0)
const GRATE_HEIGHT := 1.8
const GRATE_SLATS := 8
const GRATE_BAR := 0.07
const GRATE_OPEN_DEG := 75.0
const COLOR_GRATE := Color(0.36, 0.38, 0.41)
## §8к.5: the blast door's model, its height with the frame, its face this far
## out of the wall (the rest of its frame in the wall).
const BLAST_MODEL := "door_blast"
const BLAST_HEIGHT := 2.3
const BLAST_FRONT := 0.16
## The crew's lock: its indicator a dim amber dot over the keypad (its place in
## the model's units from its middle) and its glow on the door.
const LOCK_AT := Vector3(0.05, 0.25, 0.0)
const LOCK_LIGHT := 0.6
const LOCK_REACH := 1.6

var _grate: bool = false
var _blast: bool = false


## Dresses `door`, the `index`-th door of its room, as `exit_look`
## (RoomLayout.EXIT_*). False, and nothing added, without the models (a grate
## needs none).
static func dress(door: Door, index: int, exit_look: StringName = RoomLayout.EXIT_DOOR) -> bool:
	if exit_look == RoomLayout.EXIT_GRATE:
		_dress_grate(door)
		return true
	if exit_look == RoomLayout.EXIT_BLAST and _dress_blast(door):
		return true
	var model := MODELS[index % MODELS.size()]
	var scene := ObstacleLook.scene_of(model)
	if scene == null:
		return false
	var look := DoorLook.new()
	look.name = NAME
	look.door = door
	look._leaves = Node3D.new()
	look._leaves.name = "Leaves"
	look.add_child(look._leaves)
	look._dark = _dark_doorway()
	look.add_child(look._dark)
	var box := ObstacleLook.bounds_of(model)
	var width := Door.WIDTH * 0.5
	var size := Vector3(width / maxf(box.size.x, 0.001), Door.HEIGHT / maxf(box.size.y, 0.001), LEAF_DEPTH / maxf(box.size.z, 0.001))
	# Two leaves meeting in the middle, the same way round (a mirrored one turns
	# its faces inside out and goes dark).
	for side: float in [-1.0, 1.0]:
		var leaf := scene.instantiate() as Node3D
		leaf.name = "LeafLeft" if side < 0.0 else "LeafRight"
		leaf.scale = size
		leaf.position = Vector3(
			side * width * 0.5 - box.get_center().x * size.x,
			-box.position.y * size.y,
			LEAF_FRONT + LEAF_DEPTH * 0.5 - box.get_center().z * size.z
		)
		look._leaves.add_child(leaf)
	door.add_child(look)
	look._update()
	return true


## §8к.5: the blast door in the wall (false, nothing added, without its model).
static func _dress_blast(door: Door) -> bool:
	var scene := ObstacleLook.scene_of(BLAST_MODEL)
	if scene == null:
		return false
	var look := DoorLook.new()
	look.name = NAME
	look.door = door
	look._blast = true
	var box := ObstacleLook.bounds_of(BLAST_MODEL)
	var scale := BLAST_HEIGHT / maxf(box.size.y, 0.001)
	var model := scene.instantiate() as Node3D
	model.name = "Blast"
	model.scale = Vector3.ONE * scale
	# Its middle on the door's, its foot on the floor, its face BLAST_FRONT out.
	model.position = Vector3(-box.get_center().x * scale, -box.position.y * scale, BLAST_FRONT - box.end.z * scale)
	look._leaves = model
	look.add_child(model)
	# The lock's amber indicator (art bible §2.7: the world's technology).
	var at := Vector3(LOCK_AT.x * scale, BLAST_HEIGHT * 0.5 + LOCK_AT.y * scale, BLAST_FRONT)
	var dot := MeshInstance3D.new()
	dot.name = "LockIndicator"
	var bead := SphereMesh.new()
	bead.radius = 0.025
	bead.height = 0.05
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = NeonLook.AMBER
	bead.material = lit
	dot.mesh = bead
	dot.position = at
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.add_child(dot)
	var glow := OmniLight3D.new()
	glow.name = "LockLight"
	glow.light_color = NeonLook.AMBER
	glow.light_energy = LOCK_LIGHT
	glow.omni_range = LOCK_REACH
	glow.light_specular = 0.1
	glow.position = at + Vector3(0.0, 0.0, 0.3)
	look.add_child(glow)
	# The door's own frame and lit panel would stand round it: its frame is the wall's.
	for part: String in ["Frame", "Panel"]:
		var node := door.get_node_or_null(part) as Node3D
		if node != null:
			node.visible = false
	door.add_child(look)
	return true


## §8г.20: the duct's grate in the doorway, sheet steel over it.
static func _dress_grate(door: Door) -> void:
	var look := DoorLook.new()
	look.name = NAME
	look.door = door
	look._grate = true
	var steel := _matte(COLOR_GRATE)
	var sheet := _block(Vector3(Door.WIDTH, Door.HEIGHT - GRATE_HEIGHT, 0.1), DuctSurfaces.duct_wall(), Vector3(0.0, GRATE_HEIGHT + (Door.HEIGHT - GRATE_HEIGHT) * 0.5, LEAF_FRONT))
	sheet.name = "Sheet"
	look.add_child(sheet)
	# The grate hangs from the top of its opening: swung up, it opens.
	look._leaves = Node3D.new()
	look._leaves.name = "Grate"
	look._leaves.position = Vector3(0.0, GRATE_HEIGHT, LEAF_FRONT + 0.04)
	look.add_child(look._leaves)
	var half := Door.WIDTH * 0.5
	for x: float in [-half + GRATE_BAR * 0.5, half - GRATE_BAR * 0.5]:
		look._leaves.add_child(_block(Vector3(GRATE_BAR, GRATE_HEIGHT, GRATE_BAR), steel, Vector3(x, -GRATE_HEIGHT * 0.5, 0.0)))
	for y: float in [-GRATE_BAR * 0.5, -GRATE_HEIGHT + GRATE_BAR * 0.5]:
		look._leaves.add_child(_block(Vector3(Door.WIDTH, GRATE_BAR, GRATE_BAR), steel, Vector3(0.0, y, 0.0)))
	for i in GRATE_SLATS:
		var slat := _block(Vector3(Door.WIDTH - GRATE_BAR * 2.0, 0.05, 0.12), steel, Vector3(0.0, -GRATE_HEIGHT * (float(i) + 0.5) / GRATE_SLATS, 0.0))
		slat.rotation.x = deg_to_rad(40.0)
		look._leaves.add_child(slat)
	look._dark = _dark_doorway(Vector2(Door.WIDTH, GRATE_HEIGHT))
	look.add_child(look._dark)
	door.add_child(look)
	look._update()


func _process(_delta: float) -> void:
	_update()


## True while the leaves stand in the doorway (a grate: while it is down).
func is_shut() -> bool:
	if _grate:
		return is_instance_valid(door) and not door.is_open()
	return _leaves.visible


## True for a duct's grate (§8г.20), false for a flat's door.
func is_grate() -> bool:
	return _grate


## True for the shelter's blast door (§8к.5).
func is_blast() -> bool:
	return _blast


## True while the open doorway stands dark (a door of the run; a way up has its own).
func is_dark() -> bool:
	return _dark != null and _dark.visible


## The dark of an open doorway: a quad as big as it (or `size`, at the floor), unlit.
static func _dark_doorway(size: Vector2 = Vector2(Door.WIDTH, Door.HEIGHT)) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COLOR_DARK
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	var dark := MeshInstance3D.new()
	dark.name = "Dark"
	dark.mesh = quad
	dark.position = Vector3(0.0, size.y * 0.5, DARK_FRONT)
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dark.visible = false
	return dark


func _update() -> void:
	if not is_instance_valid(door) or _blast:
		return
	if _grate:
		_leaves.rotation.x = -deg_to_rad(GRATE_OPEN_DEG) if door.is_open() else 0.0
	else:
		_leaves.visible = not door.is_open()
	if _dark != null:
		# §8г.20 (Q-28): a duct's grate opens on the duct's dark wherever it
		# leads - its sign says where; no way of the building beyond it.
		_dark.visible = door.is_open() and (_grate or not door.is_path())
	if _grate:
		return
	for kind in _ways:
		_ways[kind].visible = door.is_path() and door.kind == kind
	if door.is_path() and not _ways.has(door.kind):
		var way := _way(door.kind)
		_ways[door.kind] = way
		add_child(way)


## The part of the building beyond a doorway of the way `kind` (§8а.5), in the
## door's frame (+Z into the room, the wall behind):
## - the stairs: a flight going up away from the room, a rail, a cold dim light;
## - the ventilation: the doorway boarded up but for the hole of a duct at the
##   floor, its grille hanging open, the dark of the duct beyond;
## - the flats: a padded door of a flat ajar, warm light beyond it.
func _way(kind: StringName) -> Node3D:
	var way := Node3D.new()
	way.name = "Way_%s" % String(kind).capitalize()
	match kind:
		Door.KIND_STAIRS:
			# The flight seen through the doorway: the edges of its steps rising
			# and narrowing up into the dark, a rail along its side, a cold light.
			var stone := _matte(COLOR_STEP)
			for i in STEP_COUNT:
				var width := lerpf(Door.WIDTH - 0.2, Door.WIDTH * 0.5, float(i) / STEP_COUNT)
				way.add_child(_block(Vector3(width, 0.07, 0.05), stone, Vector3(0.0, 0.12 + i * (Door.HEIGHT - 0.35) / STEP_COUNT, 0.22)))
			var rail := _block(Vector3(0.05, Door.HEIGHT * 0.95, 0.04), _matte(Color(0.32, 0.32, 0.34)), Vector3(Door.WIDTH * 0.32, Door.HEIGHT * 0.5, 0.24))
			rail.rotation.z = deg_to_rad(-12.0)
			way.add_child(rail)
			way.add_child(_lamp(COLOR_STAIR_LIGHT, 2.0, Vector3(0.0, 2.2, 0.6)))
		Door.KIND_VENT:
			var board := _matte(COLOR_BOARD)
			var side := (Door.WIDTH - VENT_HOLE.x) * 0.5
			way.add_child(_block(Vector3(side, Door.HEIGHT, 0.08), board, Vector3(-VENT_HOLE.x * 0.5 - side * 0.5, Door.HEIGHT * 0.5, 0.2)))
			way.add_child(_block(Vector3(side, Door.HEIGHT, 0.08), board, Vector3(VENT_HOLE.x * 0.5 + side * 0.5, Door.HEIGHT * 0.5, 0.2)))
			way.add_child(_block(Vector3(VENT_HOLE.x, Door.HEIGHT - VENT_HOLE.y, 0.08), board, Vector3(0.0, VENT_HOLE.y + (Door.HEIGHT - VENT_HOLE.y) * 0.5, 0.2)))
			way.add_child(_block(Vector3(VENT_HOLE.x, VENT_HOLE.y, 1.0), _matte(COLOR_DUCT), Vector3(0.0, VENT_HOLE.y * 0.5, -0.35)))
			# The grille, torn open: hanging from its top edge.
			var grille := Node3D.new()
			grille.name = "Grille"
			grille.position = Vector3(0.0, VENT_HOLE.y, 0.27)
			grille.rotation.x = deg_to_rad(-70.0)
			var steel := _matte(Color(0.3, 0.31, 0.33))
			for i in 7:
				grille.add_child(_block(Vector3(0.04, VENT_HOLE.y, 0.03), steel, Vector3(-VENT_HOLE.x * 0.5 + VENT_HOLE.x * (i + 0.5) / 7.0, -VENT_HOLE.y * 0.5, 0.0)))
			grille.add_child(_block(Vector3(VENT_HOLE.x, 0.05, 0.04), steel, Vector3(0.0, -VENT_HOLE.y, 0.0)))
			way.add_child(grille)
		_:
			var leaf_scene := ObstacleLook.scene_of("door_communal_worn")
			var hinge := Node3D.new()
			hinge.name = "Leaf"
			hinge.position = Vector3(-Door.WIDTH * 0.5 + 0.1, 0.0, 0.1)
			hinge.rotation.y = deg_to_rad(-65.0)
			if leaf_scene != null:
				var box := ObstacleLook.bounds_of("door_communal_worn")
				var leaf := leaf_scene.instantiate() as Node3D
				var size := Vector3((Door.WIDTH - 0.3) / maxf(box.size.x, 0.001), Door.HEIGHT / maxf(box.size.y, 0.001), 0.1 / maxf(box.size.z, 0.001))
				leaf.scale = size
				leaf.position = Vector3((Door.WIDTH - 0.3) * 0.5 - box.get_center().x * size.x, -box.position.y * size.y, -box.get_center().z * size.z)
				hinge.add_child(leaf)
			else:
				hinge.add_child(_block(Vector3(Door.WIDTH - 0.3, Door.HEIGHT, 0.08), _matte(Color(0.3, 0.22, 0.18)), Vector3((Door.WIDTH - 0.3) * 0.5, Door.HEIGHT * 0.5, 0.0)))
			way.add_child(hinge)
			way.add_child(_lamp(COLOR_FLAT_LIGHT, 2.8, Vector3(0.3, 1.6, -0.5)))
	return way


static func _matte(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	return material


static func _block(size: Vector3, material: Material, at: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var block := MeshInstance3D.new()
	block.mesh = mesh
	block.position = at
	return block


static func _lamp(colour: Color, energy: float, at: Vector3) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = 3.5
	light.light_specular = 0.1
	light.position = at
	return light
