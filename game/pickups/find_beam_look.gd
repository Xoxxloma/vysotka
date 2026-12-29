## The light over a find the hero is to take: a narrow soft column standing over the furniture and seen faintly through
## the walls, a pale pool on the floor round it, and, while the find is out of the frame, a soft light at the screen's edge toward it
## (art/edge_pointer.gd). Dark while the fight goes on (an elite drops its container in the middle of one), up when the
## room is cleared; it breathes slowly and never blinks. In its find's colour. Its kinds of material are warmed with the
## finds' (FindLook.warm). No class_name: preload it.
extends Node3D

const EDGE_POINTER := preload("res://art/edge_pointer.gd")
const RUN_LIVE := preload("res://run/run_live.gd")
## The column (m): tall, so its upper part shows over a cupboard the find lies behind.
const HEIGHT := 6.0
const WIDTH := 1.1
const COLUMN_ALPHA := 0.6
## The same column drawn over whatever hides it.
const THROUGH_ALPHA := 0.22
const POOL_SIZE := 3.4
const POOL_ALPHA := 0.34
const POOL_UP := 0.03
## Its breath: this share of the light off and on, over this long (s).
const BREATH := 0.14
const BREATH_SEC := 2.8
## Up and out (s), and the edge's light.
const FADE_SEC := 0.7
const EDGE_FADE_SEC := 0.25
## The edge's light: off the edge and along it, and how far in from the edge a find is no longer in plain sight (its
## column cut, the room's line over it), shares of the screen's height; the depth it is drawn at, before the room (m).
const EDGE_SIZE := Vector2(0.2, 0.46)
const EDGE_IN := 0.08
const EDGE_DEPTH := 8.0
const EDGE_ALPHA := 1.0
## What of the find must be in the frame: its hologram's height over the floor (m).
const SEEN_UP := 0.7

static var _soft: GradientTexture2D
static var _shaft: ImageTexture

var color: Color

var _live: RUN_LIVE
var _edge: EDGE_POINTER
var _column: MeshInstance3D
var _through: MeshInstance3D
var _pool: MeshInstance3D
var _glow: MeshInstance3D
var _lit := 0.0
var _out := 0.0
var _time := 0.0


func _init(find_color: Color) -> void:
	name = "Beam"
	color = find_color


func _ready() -> void:
	process_priority = 1  # After the camera: the edge's light is pressed to the frame as it is drawn.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_live = get_tree().get_first_node_in_group(Groups.RUN_DIRECTOR) as RUN_LIVE
	_edge = EDGE_POINTER.new(get_tree())
	var kinds := materials(color)
	_column = _quad("Column", Vector2(WIDTH, HEIGHT), kinds[0])
	_column.position.y = HEIGHT * 0.5
	_through = _quad("Through", Vector2(WIDTH, HEIGHT), kinds[3])
	_through.position = _column.position
	_pool = _quad("Pool", Vector2.ONE * POOL_SIZE, kinds[1])
	_pool.rotation.x = -PI * 0.5
	_pool.position.y = POOL_UP
	_glow = _quad("Edge", Vector2.ONE, kinds[2])
	_glow.top_level = true
	_paint()


func _process(delta: float) -> void:
	_time += delta
	var away := _lit > 0.0 and _place_edge()
	var fight := _live != null and _live.state == RUN_LIVE.State.FIGHT
	_lit = move_toward(_lit, 0.0 if fight else 1.0, delta / FADE_SEC)
	_out = move_toward(_out, 1.0 if away else 0.0, delta / EDGE_FADE_SEC)
	_paint()


## The column's, the pool's and the edge's materials in `of_color`: each its own kind for the renderer (warm).
static func materials(of_color: Color) -> Array[StandardMaterial3D]:
	var column := _material(of_color, _shaft_texture())
	column.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	var pool := _material(of_color, _soft_texture())
	var edge := _material(of_color, _soft_texture())
	edge.no_depth_test = true
	var through := column.duplicate() as StandardMaterial3D
	through.no_depth_test = true
	return [column, pool, edge, through]


## The edge's light pressed to the screen's edge toward the find; false while the find is in the frame, the light left
## where it was to go out there.
func _place_edge() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var tall := get_viewport().get_visible_rect().size.y
	var spot := _edge.place(camera, global_position + Vector3.UP * SEEN_UP, tall * EDGE_IN)
	if spot == EDGE_POINTER.NOWHERE:
		return false
	var facing := camera.global_basis.orthonormalized()
	var out := (_edge.aim - spot).normalized()
	# Its middle on the very edge: half of it is past the frame.
	var at := camera.project_position(spot + out * tall * EDGE_IN, EDGE_DEPTH)
	var metre := camera.unproject_position(at + facing.x).distance_to(camera.unproject_position(at))
	var size := EDGE_SIZE * tall / metre
	# Its short side toward the find; the screen's y goes down, the quad's up.
	var turn := Basis(Vector3.BACK, -out.angle())
	_glow.global_transform = Transform3D(facing * turn * Basis.from_scale(Vector3(size.x, size.y, 1.0)), at)
	return true


func _paint() -> void:
	var breath := 1.0 - BREATH * (0.5 - 0.5 * cos(_time * TAU / BREATH_SEC))
	_show(_column, COLUMN_ALPHA * _lit * breath)
	_show(_through, THROUGH_ALPHA * _lit * breath)
	_show(_pool, POOL_ALPHA * _lit * breath)
	_show(_glow, EDGE_ALPHA * _lit * _out * breath)


static func _show(part: MeshInstance3D, alpha: float) -> void:
	part.visible = alpha > 0.0
	(part.material_override as StandardMaterial3D).albedo_color.a = alpha


func _quad(part_name: String, size: Vector2, material: Material) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


## Light added to what is behind it, with none of the room's fog on it.
static func _material(of_color: Color, picture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_fog = true
	material.albedo_color = of_color
	material.albedo_texture = picture
	return material


## A round soft light, white on clear.
static func _soft_texture() -> GradientTexture2D:
	if _soft == null:
		var fall := Gradient.new()
		fall.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		fall.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = fall
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
	return _soft


## The column's picture, white on clear: a thin bright middle in a soft body; faint at its foot, where the find and its
## hologram stand, full over them, gone at its top.
static func _shaft_texture() -> ImageTexture:
	if _shaft != null:
		return _shaft
	var size := Vector2i(48, 96)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		var up := 1.0 - (y + 0.5) / size.y
		var along := lerpf(0.3, 1.0, smoothstep(0.1, 0.26, up)) * smoothstep(0.0, 0.03, up) * (1.0 - smoothstep(0.4, 1.0, up))
		for x in size.x:
			var off := absf((x + 0.5) / size.x - 0.5) * 2.0
			var across := (0.55 * exp(-pow(off / 0.42, 2.0)) + 0.45 * exp(-pow(off / 0.14, 2.0))) * (1.0 - smoothstep(0.8, 1.0, off))
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, along * across))
	_shaft = ImageTexture.create_from_image(image)
	return _shaft
