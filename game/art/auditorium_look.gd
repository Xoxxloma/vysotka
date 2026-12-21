## The auditorium's look (docs/levels/tier4.md §1.1; its layout PalaceRooms): from above
## the footlights' bright line across the top, the curtain's burgundy band over the stage
## behind it, the boxes' rhythm at the sides, the chandeliers' spots on the dark floor.
## - the stage: a strip of the palace's boards, a dais of a few cm (its body unseen);
## - the curtain on the far wall over the stage: burgundy velvet in folds (§1.0's first
##   window, matte, never a line), the evening's programme on it as a hologram (cold
##   white, no contour: CAPTION_T4_PROGRAM), lit from below by the footlights' dim amber
##   - their light on the curtain alone (its own render layer), none on the floor;
## - the boxes: the side walls open behind each parapet's section (the wall's body as
##   it was), a box behind - its velvet back wall and partitions, a dark floor - and the
##   holographic spectators in it (HoloAudience at PalaceRooms.audience, its seats only
##   in the openings), clapping all at once at every blow, at the hero's or an enemy's.
## Built under the room's look by PalaceLook.relight (build). No class_name:
## preload("res://art/auditorium_look.gd").
extends Node3D

## tier4.md §1.0, the first window: hue 0.94-0.955, saturation 0.40-0.55, brightness
## up to 0.30 - the velvet darker than the walls' silk.
const VELVET := Color(0.22, 0.118, 0.152)
## The curtain: this far off the far wall, its folds this wide and deep, its height.
const CURTAIN_OFF := 0.22
const FOLD := 0.45
const FOLD_DEEP := 0.09
const CURTAIN_HIGH := 3.0
## The render layer only the footlights' light reaches (the curtain), of the scene's free
## ones (CharacterVisual 2, CopyLook 3, DoorBeyond 4).
const CURTAIN_LAYER := 5
## The footlights' light up onto the curtain: one every this along them, this strong.
const UPLIGHT_EVERY := 2.5
const UPLIGHT_ENERGY := 3.5
const COLOR_UPLIGHT := Color(1.0, 0.74, 0.5)
## The programme: its letters' size, its brightness, its middle's height.
const PROGRAM_KEY := &"CAPTION_T4_PROGRAM"
const PROGRAM_PIXEL := 0.0052
const PROGRAM_FONT := 48
const PROGRAM_HIGH := 1.6
const COLOR_PROGRAM := Color(0.9, 0.9, 0.89, 0.8)
## A box: how deep behind the wall's face, its opening's top (the frieze's foot).
const BOX_DEEP := 2.7
const OPENING_TOP := ClassicHall.FRIEZE_FROM
const COLOR_BOX_FLOOR := Color(0.07, 0.065, 0.065)
## The stage's boards: a dais this high (under any step: no body of its own), the
## palace's parquet in long boards (its picture this much larger), this shade.
const STAGE_RISE := 0.05
const BOARDS_TILE := 2.0
const BOARDS_LIFT := Color(1.5, 1.45, 1.4)

static var _velvet: StandardMaterial3D
static var _boards: StandardMaterial3D
static var _box_floor: StandardMaterial3D

var _layout: RoomLayout


## Dresses the auditorium `layout` (this node under its room's look; its walls' bodies
## in `geometry`).
func build(layout: RoomLayout, geometry: Node3D) -> void:
	_layout = layout
	_stage(geometry)
	_curtain()
	_boxes(geometry)


func _ready() -> void:
	if not Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.connect(_on_enemy_hit)
	if not Events.player_hit.is_connected(_on_player_hit):
		Events.player_hit.connect(_on_player_hit)


func _on_enemy_hit(_enemy: Node3D, _hit: HitInfo) -> void:
	_clap()


func _on_player_hit(_hit: HitInfo) -> void:
	_clap()


## tier4.md §1.0: the hall claps at a blow at the hero as at a blow at an enemy.
func _clap() -> void:
	for node in get_children():
		if node is HoloAudience and not (node as HoloAudience).is_clapping():
			(node as HoloAudience).clap()


## The stage's body unseen; its boards the palace's parquet, level with the floor.
func _stage(geometry: Node3D) -> void:
	for index in _layout.obstacles.size():
		if _layout.obstacle_kind(index) != PalaceRooms.STAGE:
			continue
		for path: String in ["Obstacle%d" % index]:
			var body := geometry.get_node_or_null(NodePath(path))
			if body != null:
				for mesh in body.find_children("*", "MeshInstance3D", true, false):
					(mesh as MeshInstance3D).visible = false
			var drawn := get_parent().get_node_or_null(NodePath(path))
			if drawn != null:
				drawn.visible = false
	var rect := PalaceRooms.stage(_layout)
	var boards := MeshInstance3D.new()
	boards.name = "StageBoards"
	var box := BoxMesh.new()
	box.size = Vector3(rect.size.x, STAGE_RISE, rect.size.y)
	box.material = stage_boards()
	boards.mesh = box
	boards.position = Vector3(rect.get_center().x, STAGE_RISE * 0.5, rect.get_center().y)
	add_child(boards)


## The curtain over the stage, its programme, the footlights' light on it.
func _curtain() -> void:
	var ends := PalaceRooms.curtain(_layout)
	var from: Vector2 = ends[0]
	var to: Vector2 = ends[1]
	var face := from.y + CURTAIN_OFF
	var curtain := MeshInstance3D.new()
	curtain.name = "Curtain"
	curtain.mesh = _folds(from.x, to.x, face)
	curtain.material_override = velvet()
	curtain.layers = 1 | (1 << (CURTAIN_LAYER - 1))
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(curtain)
	var program := Label3D.new()
	program.name = "Programme"
	program.text = Strings.of(PROGRAM_KEY)
	program.font_size = PROGRAM_FONT
	program.pixel_size = PROGRAM_PIXEL
	program.modulate = COLOR_PROGRAM
	program.outline_size = 0
	program.shaded = false
	program.double_sided = false
	program.position = Vector3((from.x + to.x) * 0.5, PROGRAM_HIGH, face + FOLD_DEEP + 0.04)
	add_child(program)
	var lights := PalaceRooms.footlights(_layout)
	var a: Vector2 = lights[0]
	var b: Vector2 = lights[1]
	var count := maxi(roundi(a.distance_to(b) / UPLIGHT_EVERY), 1)
	for k in count:
		var at := a.lerp(b, (float(k) + 0.5) / count)
		var light := SpotLight3D.new()
		light.name = "Uplight%d" % k
		light.light_color = COLOR_UPLIGHT
		light.light_energy = UPLIGHT_ENERGY
		light.light_cull_mask = 1 << (CURTAIN_LAYER - 1)
		light.spot_range = absf(at.y - face) + CURTAIN_HIGH + 1.0
		light.spot_angle = 40.0
		light.shadow_enabled = false
		light.position = Vector3(at.x, 0.3, at.y)
		light.basis = Basis.looking_at(Vector3(at.x, CURTAIN_HIGH * 0.6, face) - light.position, Vector3.UP)
		add_child(light)


## Vertical folds from `x0` to `x1`, their back on `z` (the curtain's face toward +Z).
static func _folds(x0: float, x1: float, z: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(ceili((x1 - x0) / FOLD * 6.0), 2)
	var columns: Array[Vector3] = []
	for i in steps + 1:
		var x := lerpf(x0, x1, float(i) / steps)
		columns.append(Vector3(x, 0.0, z + FOLD_DEEP * (0.5 + 0.5 * cos(TAU * (x - x0) / FOLD))))
	for i in steps:
		var a := columns[i]
		var b := columns[i + 1]
		for corner: Vector3 in [a, b, a + Vector3.UP * CURTAIN_HIGH, b, b + Vector3.UP * CURTAIN_HIGH, a + Vector3.UP * CURTAIN_HIGH]:
			tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


## The velvet: burgundy, matte, no sheen, no glow; made once.
static func velvet() -> StandardMaterial3D:
	if _velvet == null:
		_velvet = StandardMaterial3D.new()
		_velvet.albedo_color = VELVET
		_velvet.roughness = 1.0
		_velvet.metallic_specular = 0.05
		_velvet.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _velvet


static func stage_boards() -> StandardMaterial3D:
	if _boards == null:
		_boards = StandardMaterial3D.new()
		var file := PlaceLook.FLOOR_DIR + PlaceLook.SURFACES["palace_parquet"]
		if ResourceLoader.exists(file):
			_boards.albedo_texture = load(file)
		_boards.albedo_color = BOARDS_LIFT
		_boards.roughness = 0.85
		_boards.uv1_triplanar = true
		_boards.uv1_world_triplanar = true
		_boards.uv1_scale = Vector3.ONE / (PlaceLook.PATCH_TILE * BOARDS_TILE)
	return _boards


static func box_floor() -> StandardMaterial3D:
	if _box_floor == null:
		_box_floor = StandardMaterial3D.new()
		_box_floor.albedo_color = COLOR_BOX_FLOOR
		_box_floor.roughness = 0.95
	return _box_floor


## The boxes: each parapet's section a box - the side wall opened behind it to the
## frieze, the box's walls and floor beyond, its spectators.
func _boxes(geometry: Node3D) -> void:
	var boxes := PalaceRooms.boxes(_layout)
	var half := _layout.size * 0.5
	var runs: Dictionary[float, Array] = {-1.0: [], 1.0: []}
	for box: Dictionary in boxes:
		var rect: Rect2 = box["rect"]
		var side := -1.0 if rect.get_center().x < 0.0 else 1.0
		(runs[side] as Array).append(Vector2(rect.position.y, rect.end.y))
	for side: float in runs:
		_open_wall(geometry, side, runs[side], half)
		for run: Vector2 in runs[side]:
			_box(side, run, half)
	for block: Dictionary in PalaceRooms.audience(_layout):
		var at: Vector2 = block["at"]
		var facing: Vector2 = block["facing"]
		var side := -1.0 if at.x < 0.0 else 1.0
		var hall := HoloAudience.new()
		hall.name = "Hall%s" % ("West" if side < 0.0 else "East")
		hall.rows = int(block["rows"])
		hall.seats = int(block["seats"])
		hall.seed = int(block["seed"])
		hall.position = Vector3(at.x, 0.0, at.y)
		hall.rotation.y = atan2(facing.x, facing.y)
		# The openings in the hall's own x (turned by its yaw: local x is world -z on the
		# west, +z on the east).
		for run: Vector2 in runs[side]:
			var a := (run.x - at.y) * side
			var b := (run.y - at.y) * side
			hall.runs.append(Vector2(minf(a, b) + HoloAudience.SEAT_STEP * 0.3, maxf(a, b) - HoloAudience.SEAT_STEP * 0.3))
		add_child(hall)


## The side wall on `side` (its body as it was) drawn with its openings `runs` (z from,
## to) cut to OPENING_TOP: its own mesh hidden, its pieces in its material.
func _open_wall(geometry: Node3D, side: float, runs: Array, half: Vector2) -> void:
	var wall := geometry.get_node_or_null(NodePath("WallWest" if side < 0.0 else "WallEast")) as Node3D
	if wall == null:
		return
	var material: Material = null
	for node in wall.find_children("*", "MeshInstance3D", false, false):
		material = (node as MeshInstance3D).material_override
		(node as MeshInstance3D).visible = false
	var x := side * (half.x + Arena.WALL_THICKNESS * 0.5)
	var cuts: Array = runs.duplicate()
	cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var z := -half.y - Arena.WALL_THICKNESS
	for cut: Vector2 in cuts:
		_piece(material, Vector3(x, Arena.WALL_HEIGHT * 0.5, (z + cut.x) * 0.5), Vector3(Arena.WALL_THICKNESS, Arena.WALL_HEIGHT, cut.x - z))
		_piece(material, Vector3(x, (OPENING_TOP + Arena.WALL_HEIGHT) * 0.5, (cut.x + cut.y) * 0.5), Vector3(Arena.WALL_THICKNESS, Arena.WALL_HEIGHT - OPENING_TOP, cut.y - cut.x))
		z = cut.y
	var end := half.y + Arena.WALL_THICKNESS
	_piece(material, Vector3(x, Arena.WALL_HEIGHT * 0.5, (z + end) * 0.5), Vector3(Arena.WALL_THICKNESS, Arena.WALL_HEIGHT, end - z))


func _piece(material: Material, at: Vector3, size: Vector3) -> void:
	if size.z <= 0.01:
		return
	var box := BoxMesh.new()
	box.size = size
	var mesh := MeshInstance3D.new()
	mesh.name = "WallPiece%d" % get_child_count()
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = at
	add_child(mesh)


## A box behind the opening `run` (z from, to) on `side`: its floor, its velvet back
## wall and its two partitions.
func _box(side: float, run: Vector2, half: Vector2) -> void:
	var inner := side * half.x
	var back := side * (half.x + BOX_DEEP)
	var middle := (inner + back) * 0.5
	var floor := MeshInstance3D.new()
	floor.name = "BoxFloor%d" % get_child_count()
	var plane := PlaneMesh.new()
	plane.size = Vector2(BOX_DEEP, run.y - run.x)
	floor.mesh = plane
	floor.material_override = box_floor()
	floor.position = Vector3(middle, 0.01, (run.x + run.y) * 0.5)
	add_child(floor)
	_velvet_piece(Vector3(back + side * 0.05, OPENING_TOP * 0.5, (run.x + run.y) * 0.5), Vector3(0.1, OPENING_TOP, run.y - run.x + 0.2))
	for z: float in [run.x - 0.05, run.y + 0.05]:
		_velvet_piece(Vector3(middle + side * Arena.WALL_THICKNESS * 0.5, OPENING_TOP * 0.5, z), Vector3(BOX_DEEP - Arena.WALL_THICKNESS, OPENING_TOP, 0.1))


func _velvet_piece(at: Vector3, size: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = size
	var mesh := MeshInstance3D.new()
	mesh.name = "BoxVelvet%d" % get_child_count()
	mesh.mesh = box
	mesh.material_override = velvet()
	mesh.position = at
	add_child(mesh)
