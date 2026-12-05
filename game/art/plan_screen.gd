## Rules §8к.4 (task 16): a screen of the plan on the teacher's desk - the wall
## monitor (wall_monitor) standing on it, its glass showing the plan the game
## draws: the frame of the house (its stepped tiers, its spire, its floors) and
## the routes up it, amber on black, no word. Seed 1 the house from the front with
## a route climbing it; seed 2 a floor's plan, its rooms and a route through
## them; others one of the two. Its foot at its node, its face to +Z. PlaceLook
## puts it from the decor "plan_screen" (Basement.PLAN_SCREENS).
class_name PlanScreen
extends Node3D

const GROUP := &"plan_screens"
const MODEL := "wall_monitor"
## The glass of the monitor (the wall monitor of NeonKits): its middle this much
## of the model's height over the model's middle, its size in the model's height.
const GLASS_RAISE := 0.21
const GLASS_SIZE := Vector2(0.56, 0.47)
const PIXELS := Vector2i(192, 160)
## The plan's amber (art bible §2.7: the world's technology), a dim one for the
## frame and the full one for the routes.
const AMBER := Color(1.0, 0.62, 0.25)
const DIM := 0.45
## The glass glows a little in the dark of the shelter.
const GLOW := 0.6

static var _pictures: Dictionary[int, ImageTexture] = {}

var plan: int = 1
var _glass: MeshInstance3D


## A screen `height` m high (the monitor's model), showing the plan of `p_seed`.
static func make(height: float, p_seed: int) -> PlanScreen:
	var screen := PlanScreen.new()
	screen.name = "PlanScreen"
	screen.plan = p_seed
	screen._build(height)
	return screen


func _ready() -> void:
	add_to_group(GROUP)


## The glass with the plan on it.
func glass() -> MeshInstance3D:
	return _glass


## The plan's picture (for tests: amber on black).
func picture() -> Texture2D:
	return picture_of(plan)


func _build(height: float) -> void:
	var scene := ObstacleLook.scene_of(MODEL)
	var box := ObstacleLook.bounds_of(MODEL) if scene != null else AABB(Vector3(-0.3, -0.475, -0.25), Vector3(0.6, 0.95, 0.5))
	var scale := height / maxf(box.size.y, 0.001)
	if scene != null:
		var model := scene.instantiate() as Node3D
		model.name = "Monitor"
		model.scale = Vector3.ONE * scale
		model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
		add_child(model)
	var quad := QuadMesh.new()
	quad.size = GLASS_SIZE * height
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = picture_of(plan)
	material.emission_enabled = true
	material.emission_texture = material.albedo_texture
	material.emission_energy_multiplier = GLOW
	quad.material = material
	_glass = MeshInstance3D.new()
	_glass.name = "Glass"
	_glass.mesh = quad
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.position = Vector3(0.0, height * (0.5 + GLASS_RAISE), box.size.z * scale * 0.5 + 0.01)
	add_child(_glass)


## The picture of plan `p_seed`, drawn once.
static func picture_of(p_seed: int) -> ImageTexture:
	if not _pictures.has(p_seed):
		var image := Image.create(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGB8)
		image.fill(Color.BLACK)
		if posmod(p_seed, 2) == 1:
			_draw_house(image)
		else:
			_draw_floor(image)
		_pictures[p_seed] = ImageTexture.create_from_image(image)
	return _pictures[p_seed]


## The house from the front: its tiers stepping in, the floors' lines, the
## spire; a route from the ground in at its foot and up its stairs to the top.
static func _draw_house(image: Image) -> void:
	var dim := AMBER * DIM
	var ground := PIXELS.y - 10
	var middle := PIXELS.x / 2
	# [half width, from y, to y] of each tier, the widest at the ground.
	var tiers: Array = [[74, ground, 112], [56, 112, 80], [38, 80, 54], [22, 54, 34], [10, 34, 22]]
	for tier: Array in tiers:
		var half: int = tier[0]
		var bottom: int = tier[1]
		var top: int = tier[2]
		_rect(image, middle - half, top, middle + half, bottom, AMBER)
		var y := bottom - 6
		while y > top + 2:
			_line(image, Vector2i(middle - half, y), Vector2i(middle + half, y), dim)
			y -= 6
		var x := middle - half + 8
		while x < middle + half - 4:
			_line(image, Vector2i(x, top), Vector2i(x, bottom), dim, 3)
			x += 8
	_line(image, Vector2i(middle, 22), Vector2i(middle, 4), AMBER)
	_line(image, Vector2i(0, ground), Vector2i(PIXELS.x - 1, ground), dim)
	# The route: from outside at the ground, in at the foot, zigzag up the tiers.
	var route: Array[Vector2i] = [
		Vector2i(6, ground), Vector2i(middle - 66, ground - 4), Vector2i(middle - 40, ground - 22),
		Vector2i(middle + 30, ground - 34), Vector2i(middle - 24, 76), Vector2i(middle + 22, 60),
		Vector2i(middle - 12, 44), Vector2i(middle + 6, 30), Vector2i(middle, 24),
	]
	_route(image, route)


## A floor's plan: its outer wall, the rooms in a grid with their doors, the
## corridor; a route through the rooms to the far end, a mark at it.
static func _draw_floor(image: Image) -> void:
	var dim := AMBER * DIM
	var left := 12
	var top := 14
	var right := PIXELS.x - 12
	var bottom := PIXELS.y - 14
	_rect(image, left, top, right, bottom, AMBER)
	var corridor_top := top + (bottom - top) / 2 - 8
	var corridor_bottom := corridor_top + 16
	_line(image, Vector2i(left, corridor_top), Vector2i(right, corridor_top), AMBER)
	_line(image, Vector2i(left, corridor_bottom), Vector2i(right, corridor_bottom), AMBER)
	var rooms := 6
	var step := (right - left) / rooms
	for i in range(1, rooms):
		var x := left + step * i
		# The walls between the rooms, a door's gap in each by the corridor.
		_line(image, Vector2i(x, top), Vector2i(x, corridor_top - 8), dim)
		_line(image, Vector2i(x + (step / 3 if i % 2 == 0 else 0), corridor_bottom + 8), Vector2i(x, bottom), dim)
	var route: Array[Vector2i] = [
		Vector2i(left - 6, corridor_top + 8), Vector2i(left + step / 2, corridor_top + 8),
		Vector2i(left + step / 2, top + 18), Vector2i(left + step * 2 + step / 2, top + 18),
		Vector2i(left + step * 2 + step / 2, corridor_top + 8), Vector2i(left + step * 4, corridor_top + 8),
		Vector2i(left + step * 4, bottom - 16), Vector2i(right - step / 2, bottom - 16),
	]
	_route(image, route)


## A route: a dashed line, two pixels wide, a small square at each turn, a
## ring at its end.
static func _route(image: Image, points: Array[Vector2i]) -> void:
	for i in points.size() - 1:
		_line(image, points[i], points[i + 1], AMBER, 4, 2)
		_dot(image, points[i], 1)
	var end := points[points.size() - 1]
	_rect(image, end.x - 4, end.y - 4, end.x + 4, end.y + 4, AMBER)
	_dot(image, end, 1)


static func _rect(image: Image, x0: int, y0: int, x1: int, y1: int, colour: Color) -> void:
	_line(image, Vector2i(x0, y0), Vector2i(x1, y0), colour)
	_line(image, Vector2i(x1, y0), Vector2i(x1, y1), colour)
	_line(image, Vector2i(x1, y1), Vector2i(x0, y1), colour)
	_line(image, Vector2i(x0, y1), Vector2i(x0, y0), colour)


static func _dot(image: Image, at: Vector2i, radius: int) -> void:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			_put(image, at + Vector2i(dx, dy), AMBER)


## A line from `a` to `b` (Bresenham); `dash` > 0: drawn `dash` pixels, left
## out as many; `width` 2: a pixel more below it.
static func _line(image: Image, a: Vector2i, b: Vector2i, colour: Color, dash: int = 0, width: int = 1) -> void:
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var error := dx + dy
	var at := a
	var count := 0
	while true:
		if dash <= 0 or (count / dash) % 2 == 0:
			_put(image, at, colour)
			if width > 1:
				_put(image, at + Vector2i(0, 1), colour)
				_put(image, at + Vector2i(1, 0), colour)
		count += 1
		if at == b:
			break
		var twice := error * 2
		if twice >= dy:
			error += dy
			at.x += sx
		if twice <= dx:
			error += dx
			at.y += sy


static func _put(image: Image, at: Vector2i, colour: Color) -> void:
	if at.x >= 0 and at.y >= 0 and at.x < image.get_width() and at.y < image.get_height():
		image.set_pixelv(at, colour)
