## The stage's floor ruled for a phrase of the orchestra (docs/tasks/122_orchestra_fight.md): the piano's keys, the
## strings' strips, the brass's lanes, the drums' quarters - pale lines with no red of their own, under every telegraph;
## what has just been struck lights up pale for a moment.
## No class_name: preload("res://enemies/conductor_floor_look.gd").
extends MeshInstance3D

## Over the boards and the podium, under the telegraphs (Telegraph.FLOOR_Y).
const HIGH := 0.03
const COLOR := Color(0.86, 0.83, 0.76)
const COLOR_BLACK := Color(0.05, 0.05, 0.06)
const LINE := 0.07
const LINE_ALPHA := 0.55
const BLACK_ALPHA := 0.8
## The ivory of the keys over the boards.
const IVORY_ALPHA := 0.24
## A piano's black keys: after which of its seven white ones each stands; its width and length (shares of a key's).
const BLACK_AFTER: Array[int] = [0, 1, 3, 4, 5]
const OCTAVE := 7
const BLACK_WIDE := 0.5
const BLACK_LONG := 0.42
const FADE_SEC := 0.3
const FLASH_SEC := 0.22
const FLASH_ALPHA := 0.3

static var _paint: StandardMaterial3D

var _shape := ImmediateMesh.new()
## Four corners each, its colour beside.
var _quads: Array[PackedVector3Array] = []
var _colors: Array[Color] = []
var _shown: float = 0.0
var _wanted: float = 0.0
## The outlines struck now, the seconds each still shines.
var _flashes: Array[PackedVector3Array] = []
var _flash_left: Array[float] = []


func _init() -> void:
	name = "FloorLook"
	mesh = _shape
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	material_override = _material()


static func _material() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		_paint.vertex_color_use_as_albedo = true
		_paint.render_priority = -1
	return _paint


# --- the fight's calls -------------------------------------------------------------------------

func rule_keys(stage: Rect2, keys: int) -> void:
	_begin()
	var wide := stage.size.x / keys
	_quad(Rect2(stage.position, stage.size), Color(COLOR, IVORY_ALPHA))
	for index in range(1, keys):
		var x := stage.position.x + wide * index
		_quad(Rect2(x - LINE * 0.5, stage.position.y, LINE, stage.size.y), Color(COLOR, LINE_ALPHA))
		if BLACK_AFTER.has((index - 1) % OCTAVE):
			_quad(Rect2(x - wide * BLACK_WIDE * 0.5, stage.position.y, wide * BLACK_WIDE, stage.size.y * BLACK_LONG), Color(COLOR_BLACK, BLACK_ALPHA))


func rule_strips(stage: Rect2, strips: int) -> void:
	_begin()
	for index in range(1, strips):
		var z := stage.position.y + stage.size.y / strips * index
		_quad(Rect2(stage.position.x, z - LINE * 0.5, stage.size.x, LINE), Color(COLOR, LINE_ALPHA))


func rule_quarters(stage: Rect2) -> void:
	_begin()
	var middle := stage.get_center()
	_quad(Rect2(middle.x - LINE, stage.position.y, LINE * 2.0, stage.size.y), Color(COLOR, LINE_ALPHA))
	_quad(Rect2(stage.position.x, middle.y - LINE, stage.size.x, LINE * 2.0), Color(COLOR, LINE_ALPHA))


## Lines from `podium` to the stage's edge, `lanes` round it.
func rule_lanes(stage: Rect2, podium: Vector3, lanes: int) -> void:
	_begin()
	var edge := PackedVector2Array([
		stage.position, Vector2(stage.end.x, stage.position.y), stage.end, Vector2(stage.position.x, stage.end.y),
	])
	for index in lanes:
		var way := Vector3.RIGHT.rotated(Vector3.UP, -TAU * index / lanes)
		var strip := Telegraph.strip(podium, podium + way * stage.size.length(), LINE)
		var flat := PackedVector2Array()
		for point in strip:
			flat.append(Vector2(point.x, point.z))
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(flat, edge):
			_fan(piece, Color(COLOR, LINE_ALPHA))


func clear() -> void:
	_wanted = 0.0


## What has just been struck (its outline, convex).
func flash(outline: PackedVector3Array) -> void:
	_flashes.append(outline)
	_flash_left.append(FLASH_SEC)


# --- its drawing -------------------------------------------------------------------------------

## The first lines since the floor was cleared take the place of those that fade; the next ones lie over them.
func _begin() -> void:
	if _wanted > 0.0:
		return
	_quads.clear()
	_colors.clear()
	_shown = 0.0
	_wanted = 1.0


func _quad(rect: Rect2, color: Color) -> void:
	_fan(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]), color)


func _fan(flat: PackedVector2Array, color: Color) -> void:
	var points := PackedVector3Array()
	for point in flat:
		points.append(Vector3(point.x, HIGH, point.y))
	_quads.append(points)
	_colors.append(color)


func _process(delta: float) -> void:
	delta *= WorldTime.of(get_parent())
	var was := _shown
	_shown = move_toward(_shown, _wanted, delta / FADE_SEC)
	if _flashes.is_empty() and _shown == was and visible == (_shown > 0.0):
		return
	for index in range(_flashes.size() - 1, -1, -1):
		_flash_left[index] -= delta
		if _flash_left[index] <= 0.0:
			_flashes.remove_at(index)
			_flash_left.remove_at(index)
	_draw()


func _draw() -> void:
	_shape.clear_surfaces()
	visible = _shown > 0.0 or not _flashes.is_empty()
	if not visible:
		return
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	# A surface with no triangle of it is an error: a hair of nothing under the floor.
	_triangles(PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]), Color(COLOR, 0.0))
	if _shown > 0.0:
		for index in _quads.size():
			_triangles(_quads[index], Color(_colors[index], _colors[index].a * _shown))
	for index in _flashes.size():
		_triangles(_flashes[index], Color(COLOR, FLASH_ALPHA * _flash_left[index] / FLASH_SEC))
	_shape.surface_end()


func _triangles(points: PackedVector3Array, color: Color) -> void:
	_shape.surface_set_color(color)
	for index in range(1, points.size() - 1):
		for point: Vector3 in [points[0], points[index], points[index + 1]]:
			_shape.surface_add_vertex(Vector3(point.x, HIGH, point.z))
