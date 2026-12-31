## The light over a find the hero is to take: a narrow soft column standing over the furniture and seen faintly through
## the walls, a pale pool on the floor round it, and, while the find is out of the frame, a soft light at the screen's edge toward it
## (art/edge_pointer.gd); of the finds by one place of the edge the nearest shines. Dark while the fight goes on (an elite drops its container in the middle of one), up when the
## room is cleared; it breathes slowly and never blinks. The hero at a door that waits for the finds (rules §8б.13а): each
## one's light swells softly, once. In its find's colour. Its kinds of material are warmed with the
## finds' (FindLook.warm). No class_name: preload it.
extends Node3D

const EDGE_POINTER := preload("res://art/edge_pointer.gd")
const RUN_LIVE := preload("res://run/run_live.gd")
const FindBeam := preload("res://pickups/find_beam_look.gd")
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
## Its answer to a held door's call (Events.rewards_called): brighter and wider this many times at its peak, up over this
## long and whole over this long (s). A call heard while it lasts is not another one: called over and over, it does not
## flicker.
const CALL_GAIN := 1.8
const CALL_WIDE := 1.5
const CALL_UP_SEC := 0.3
const CALL_SEC := 1.4
## Up and out (s), and the edge's light.
const FADE_SEC := 0.7
const EDGE_FADE_SEC := 0.25
## The edge's light: off the edge and along it, and how far in from the edge a find is no longer in plain sight (its
## column cut, the room's line over it), shares of the screen's height; the depth it is drawn at, before the room (m).
const EDGE_SIZE := Vector2(0.2, 0.46)
const EDGE_IN := 0.08
const EDGE_DEPTH := 8.0
## Laid over the room, not added to it: the room shows through and the colour stays itself on a light floor.
const EDGE_ALPHA := 0.7
## What of the find must be in the frame: its hologram's height over the floor (m).
const SEEN_UP := 0.7

static var _soft: GradientTexture2D
static var _shaft: ImageTexture

var color: Color
## Where its light at the edge stands and how far past the edge the find is (px); INF - the find is in plain sight.
var edge_spot := Vector2.ZERO
var edge_past := INF

var _live: RUN_LIVE
var _edge: EDGE_POINTER
var _beams: GroupList
var _column: MeshInstance3D
var _through: MeshInstance3D
var _pool: MeshInstance3D
var _glow: MeshInstance3D
var _outward := Vector2.RIGHT
var _lit := 0.0
var _out := 0.0
var _time := 0.0
## Since the call it answers (s); INF - none.
var _called := INF


func _init(find_color: Color) -> void:
	name = "Beam"
	color = find_color


func _ready() -> void:
	process_priority = 1  # After the camera: the edge's light is pressed to the frame as it is drawn.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_live = get_tree().get_first_node_in_group(Groups.RUN_DIRECTOR) as RUN_LIVE
	_edge = EDGE_POINTER.new(get_tree())
	add_to_group(Groups.FIND_BEAMS)
	_beams = GroupList.new(get_tree(), Groups.FIND_BEAMS)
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
	Events.rewards_called.connect(_on_called)
	_paint()


func _process(delta: float) -> void:
	_time += delta
	_called += delta
	var camera := get_viewport().get_camera_3d()
	if _lit > 0.0 and camera != null:
		_aim_edge(camera)
	var fight := _live != null and _live.state == RUN_LIVE.State.FIGHT
	_lit = move_toward(_lit, 0.0 if fight else 1.0, delta / FADE_SEC)
	_out = move_toward(_out, 1.0 if shines_at_edge() else 0.0, delta / EDGE_FADE_SEC)
	if _out > 0.0 and camera != null:
		_press_glow(camera)
	_paint()


## The column's, the pool's and the edge's materials in `of_color`: each its own kind for the renderer (warm).
static func materials(of_color: Color) -> Array[StandardMaterial3D]:
	var column := _material(of_color, _shaft_texture())
	column.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	column.billboard_keep_scale = true
	var pool := _material(of_color, _soft_texture())
	var edge := _material(of_color, _soft_texture())
	edge.no_depth_test = true
	edge.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	var through := column.duplicate() as StandardMaterial3D
	through.no_depth_test = true
	return [column, pool, edge, through]


## The find is out of plain sight and no nearer one shines at the same place of the edge.
func shines_at_edge() -> bool:
	if edge_past == INF:
		return false
	var reach := EDGE_SIZE.y * _tall()
	for node in _beams.nodes():
		var other := node as FindBeam
		if other != self and other.edge_spot.distance_to(edge_spot) < reach and _is_nearer(other) and other.shines_at_edge():
			return false
	return true


## `other` is nearer the frame; of two as near the first made, so that one of them shines.
func _is_nearer(other: FindBeam) -> bool:
	return other.edge_past < edge_past or (other.edge_past == edge_past and other.get_instance_id() < get_instance_id())


## Where the edge's light belongs now: the edge toward the find and how far past it the find is. The find in plain
## sight: the last place kept, for the light to go out at.
func _aim_edge(camera: Camera3D) -> void:
	edge_past = INF
	var spot := _edge.place(camera, global_position + Vector3.UP * SEEN_UP, _tall() * EDGE_IN)
	if spot == EDGE_POINTER.NOWHERE:
		return
	edge_spot = spot
	edge_past = _edge.aim.distance_to(spot)
	if edge_past > 0.0:
		_outward = (_edge.aim - spot) / edge_past


## The edge's light held on its place of the screen, however the camera moves: its middle on the very edge, half of it
## past the frame.
func _press_glow(camera: Camera3D) -> void:
	var facing := camera.global_basis.orthonormalized()
	var at := camera.project_position(edge_spot + _outward * _tall() * EDGE_IN, EDGE_DEPTH)
	var metre := camera.unproject_position(at + facing.x).distance_to(camera.unproject_position(at))
	var size := EDGE_SIZE * _tall() / metre * lerpf(1.0, CALL_WIDE, _answer())
	# Its short side toward the find; the screen's y goes down, the quad's up.
	var turn := Basis(Vector3.BACK, -_outward.angle())
	_glow.global_transform = Transform3D(facing * turn * Basis.from_scale(Vector3(size.x, size.y, 1.0)), at)


## The screen's height (px).
func _tall() -> float:
	return get_viewport().get_visible_rect().size.y


func _on_called() -> void:
	if _called >= CALL_SEC:
		_called = 0.0


## Its answer to the call now: 0 - none, 1 - its peak.
func _answer() -> float:
	if _called >= CALL_SEC:
		return 0.0
	return smoothstep(0.0, CALL_UP_SEC, _called) * (1.0 - smoothstep(CALL_UP_SEC, CALL_SEC, _called))


func _paint() -> void:
	var bright := _lit * (1.0 - BREATH * (0.5 - 0.5 * cos(_time * TAU / BREATH_SEC))) * lerpf(1.0, CALL_GAIN, _answer())
	var wide := lerpf(1.0, CALL_WIDE, _answer())
	_column.scale.x = wide
	_through.scale.x = wide
	_pool.scale = Vector3(wide, wide, 1.0)
	_show(_column, COLUMN_ALPHA * bright)
	_show(_through, THROUGH_ALPHA * bright)
	_show(_pool, POOL_ALPHA * bright)
	_show(_glow, EDGE_ALPHA * _out * bright)


static func _show(part: MeshInstance3D, alpha: float) -> void:
	part.visible = alpha > 0.0
	(part.material_override as StandardMaterial3D).albedo_color.a = minf(alpha, 1.0)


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
