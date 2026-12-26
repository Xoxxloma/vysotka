## The auditorium's look (docs/levels/tier4.md §1.1; its layout PalaceRooms): the stage, the burgundy curtain
## with the programme's hologram lit by the footlights, the boxes opened in the side walls with the holographic
## spectators. The auditorium's own look (RoomLayout.look): RoomLook builds it (build); no class_name.
extends OwnLook

const THEATRE_BOX := preload("res://art/theatre_box.gd")
const WALL_HOLES := preload("res://rooms/wall_holes.gd")
## tier4.md §1.0, the first window: hue 0.94-0.955, saturation 0.40-0.55, brightness
## up to 0.30 - the velvet darker than the walls' silk.
const VELVET := Color(0.22, 0.118, 0.152)
## The curtain: this far off the far wall, its folds this wide and deep, its height.
const CURTAIN_OFF := 0.22
const FOLD := 0.45
const FOLD_DEEP := 0.09
const CURTAIN_HIGH := 3.0
## The render layer of this look's own lights - the footlights' on the curtain, each box's in it - of the scene's free
## ones (CharacterVisual 2, CopyLook 3, DoorBeyond 4): the hall's floor stays unlit by them.
const OWN_LAYER := 5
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
## The stage's boards: a dais this high (under any step: no body of its own), the
## palace's parquet in long boards (its picture this much larger), this shade.
const STAGE_RISE := 0.05
const BOARDS_TILE := 2.0
const BOARDS_LIFT := Color(1.5, 1.45, 1.4)

static var _velvet: StandardMaterial3D
static var _boards: StandardMaterial3D

var _layout: RoomLayout
## The spectators of each box.
var _halls: Array[HoloAudience] = []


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


func _on_enemy_hit(_enemy: Actor, _hit: HitInfo) -> void:
	_clap()


func _on_player_hit(_hit: HitInfo) -> void:
	_clap()


## tier4.md §1.0: the hall claps at a blow at the hero as at a blow at an enemy.
func _clap() -> void:
	for hall in _halls:
		if not hall.is_clapping():
			hall.clap()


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
	curtain.layers = 1 | (1 << (OWN_LAYER - 1))
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(curtain)
	var program := Label3D.new()
	program.name = "Programme"
	program.text = Strings.world(PROGRAM_KEY)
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
		light.light_cull_mask = 1 << (OWN_LAYER - 1)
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
		var file := RoomKit.FLOOR_DIR + PlaceLook.SURFACES["palace_parquet"]
		if ResourceLoader.exists(file):
			_boards.albedo_texture = load(file)
		_boards.albedo_color = BOARDS_LIFT
		_boards.roughness = 0.85
		_boards.uv1_triplanar = true
		_boards.uv1_world_triplanar = true
		_boards.uv1_scale = Vector3.ONE / (PlaceLook.PATCH_TILE * BOARDS_TILE)
	return _boards


## The boxes: one behind each parapet's section, the side wall open there to its top; its spectators on its chairs.
func _boxes(geometry: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		_open_wall(geometry, side)
	for block: Dictionary in PalaceRooms.audience(_layout):
		var at: Vector2 = block["at"]
		var facing: Vector2 = block["facing"]
		var box := THEATRE_BOX.new()
		box.name = "TheatreBox%d" % get_child_count()
		box.wide = PalaceRooms.PARAPET_SECTION
		# The camera looks from the south: the box's north wall is the one it sees.
		box.far = facing.x
		box.seats.assign(block["seats"])
		box.velvet = velvet()
		box.layer = OWN_LAYER
		box.position = Vector3(at.x, 0.0, at.y)
		box.rotation.y = atan2(facing.x, facing.y)
		add_child(box)
		var hall := HoloAudience.new()
		hall.name = "Hall"
		hall.spots.assign(block["seats"])
		hall.seed = int(block["seed"])
		box.add_child(hall)
		_halls.append(hall)


## The side wall on `side` (its body as it was) drawn in pieces between the boxes, its doorways cut through as the
## arena cut them.
func _open_wall(geometry: Node3D, side: float) -> void:
	var wall := geometry.get_node_or_null(NodePath("WallWest" if side < 0.0 else "WallEast")) as Node3D
	if wall == null:
		return
	var material: Material = null
	for node: MeshInstance3D in wall.find_children("*", "MeshInstance3D", false, false):
		material = node.material_override
		node.visible = false
	var half := _layout.size * 0.5
	var cuts: Array[Vector2] = []
	for room in _layout.alcoves:
		if signf(room.get_center().x) == side:
			cuts.append(Vector2(room.position.y, room.end.y))
	cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	cuts.append(Vector2(half.y, half.y))
	var from := -half.y
	for cut in cuts:
		_wall_piece(material, side, from, cut.x)
		from = cut.y


## The side wall's piece from z `from` to `to`, its doorways through it.
func _wall_piece(material: Material, side: float, from: float, to: float) -> void:
	if to - from <= 0.01:
		return
	var middle := (from + to) * 0.5
	var holes: Array[Vector2] = []
	for door in _layout.doors:
		if absf(door.x - side * _layout.size.x * 0.5) < 0.01 and door.y > from and door.y < to:
			# The piece's own x (WALL_HOLES: its face +Z to the room) runs north on the west wall, south on the east.
			holes.append(Vector2((door.y - middle) * side, Door.WIDTH))
	var mesh := MeshInstance3D.new()
	mesh.name = "WallPiece%d" % get_child_count()
	mesh.mesh = WALL_HOLES.mesh(Vector3(to - from, ArenaFrame.WALL_HEIGHT, ArenaFrame.WALL_THICKNESS), holes, Door.HEIGHT)
	mesh.material_override = material
	mesh.position = Vector3(side * (_layout.size.x + ArenaFrame.WALL_THICKNESS) * 0.5, ArenaFrame.WALL_HEIGHT * 0.5, middle)
	mesh.rotation.y = -side * PI * 0.5
	add_child(mesh)
