## The aim of a chamber with a direction (its ModuleDb row's `directed`): the shot's own shape on the floor, redrawn
## every tick, in metres read from the shot's own functions and knobs so it never lies. White; grey with «ПОМЕХИ» in a
## fixer's field. The bosses' trophies have no aim (§8яф.4). No class_name: preload("res://drum/aim_shape.gd").
extends Node3D

## The aim's node, a child of the hero's effects moved by them every tick.
const NODE_NAME := "AimShape"
## The second node, the marks after a shot (draw_marks): a thrown thing's landing circle while it flies (its point
## the hero's teal), the canister's pool's rim while it burns, a moment's echo of an aimed shot's shape.
const MARKS_NAME := "AimMarks"
## An aimed shot's echo (a mark it leaves where it went) stays this long, fading.
const ECHO_SEC := 0.45
## The kinds of a shape (shape()["kind"]): a module effect's forms (ModuleEffect.Form), the lines.
const STRIP := ModuleEffect.Form.STRIP
const CONE := ModuleEffect.Form.CONE
const LINES := &"lines"
## A circle {at, radius (0: none), point (the target's mark at its middle),
## size (that mark's radius: POINT_RADIUS without it), fill (its faint fill; true unless false)}; any mark's `alpha` fades it.
const RING := &"ring"
## The target's mark of the hero (teal: his own): a small ring and four ticks round it.
const POINT_RADIUS := 0.26
const POINT_TICK := 0.2
const POINT_SEGMENTS := 20
## A mark's circle rim: wider than the live aim's EDGE (it is seen a moment, often far off).
const RING_EDGE := 0.11
## The outline's width inside the shape's edge, a line's width, the fill's share of light.
const EDGE := 0.07
const LINE := 0.12
const FILL_ALPHA := 0.1
## A dark stroke under every white line, this much wider each side, this low under
## it: the white reads on a lit pale floor too (no colour of its own).
const UNDER := 0.035
const UNDER_ALPHA := 0.4
const UNDER_DROP := 0.01
const CONE_SEGMENTS := 24
const RING_SEGMENTS := 40
## «ПОМЕХИ» stands this far along the aim from him, this high.
const WORD_AHEAD := 2.5
const WORD_HEIGHT := 0.6
## Drawn once under the floor as it is made (engineering §11.1: its shader compiled before
## the first aim, not at it).
const WARM_FRAMES := 2
const WARM_DEPTH := 4.0
## §8яд.5б-5в: the outline white, grey with «ПОМЕХИ» in a fixer's field.
const MARKER_ALPHA := 0.85
const MARKER_JAMMED := Palette.GREY
const JAMMED_TEXT := &"DRUM_JAMMED_TEXT"

## Its port, set by the hero's effects: the hero, the drum's controller, and the form of module `id`'s shot now
## ((id, reflashed) -> ModuleEffect.Form, its metres as a cast reads them).
var hero: Hero
var controller: DrumController
var form_of: Callable
var _body: MeshInstance3D
var _mesh: ImmediateMesh
var _word: Label3D
var _shape: Dictionary = {}
## The marks drawn last (MARKS_NAME's; tests).
var _marks: Array[Dictionary] = []
var _warm: int = WARM_FRAMES
## Vertices of the surface being drawn.
var _drawn: int = 0


## An aimed shot's echo: its mark (a shape of measure() or a RING) and its time left of ECHO_SEC.
class Echo:
	extends RefCounted
	var mark: Dictionary = {}
	var left: float = ECHO_SEC

	func _init(p_mark: Dictionary = {}) -> void:
		mark = p_mark

	## Its mark now into `out`, faded by its time left.
	func add_faded(out: Array[Dictionary]) -> void:
		var faded := mark.duplicate()
		faded["alpha"] = clampf(left / ECHO_SEC, 0.0, 1.0)
		out.append(faded)


func _init(p_name: String = NODE_NAME) -> void:
	name = p_name


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mesh = ImmediateMesh.new()
	_body = MeshInstance3D.new()
	_body.name = "Shape"
	_body.mesh = _mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	_body.material_override = material
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.visible = false
	add_child(_body)
	_word = Label3D.new()
	_word.name = "Jammed"
	_word.text = Strings.of(JAMMED_TEXT)
	_word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_word.no_depth_test = true
	_word.pixel_size = 0.008
	_word.font_size = 40
	_word.outline_size = 10
	_word.modulate = MARKER_JAMMED
	_word.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_word.visible = false
	add_child(_word)


## One tick (the hero's effects): the shape of the directed chamber under the
## hammer while its aim is open or its aimed windup runs. True while it shows.
func advance() -> bool:
	var id := _due()
	if id == ModuleDb.NONE:
		_shape = {}
		_word.visible = false
		_body.visible = _warm > 0
		if _warm > 0:
			_warm -= 1
			_draw_warm()
		return false
	_warm = 0
	var drum := controller.drum
	var chamber := drum.shot_chamber()
	_shape = measure(id, drum.is_overclocked_chamber(chamber))
	var jammed := controller.is_jammed()
	_shape["jammed"] = jammed
	_draw(_shape, MARKER_JAMMED if jammed else ChamberFx.FLASH_WHITE)
	_body.visible = true
	_word.visible = jammed
	if jammed:
		var from: Vector3 = _shape["from"]
		var aim: Vector3 = _shape["aim"]
		_word.global_position = from + aim * WORD_AHEAD + Vector3(0.0, WORD_HEIGHT, 0.0)
	return true


## The shape shown now, {} with none (tests, the frames): {module, overclocked, jammed,
## kind, from, aim} and, by its kind, STRIP {length, width, ring (m, at its end; the
## lunge's landing; 0 none)}, CONE {reach, half (rad)}, LINES {points, ring (m; 0 none), targets}.
func shape() -> Dictionary:
	return _shape.duplicate()


func is_shown() -> bool:
	return not _shape.is_empty()


## The shape of `id`'s shot from the hero now by his aim - its effect's form (ModuleEffect.aim_form), its metres
## read as the cast reads them, a reflashed (`overclocked`) one's with the cast's reach (overclock/area; one
## overclocked always has none).
func measure(id: StringName, overclocked: bool) -> Dictionary:
	var reflashed := overclocked and not ModuleDb.always_overclocked(id)
	var out := _shape_of(form_of.call(id, reflashed) as ModuleEffect.Form, Shot.flat(hero.global_position))
	out["module"] = id
	out["overclocked"] = reflashed
	return out


## `form` as drawn from `from`: {kind, from, aim} and its metres; {} for none.
static func _shape_of(form: ModuleEffect.Form, from: Vector3) -> Dictionary:
	if form == null:
		return {}
	if form.kind == CONE:
		return {"kind": CONE, "from": from, "aim": form.aim, "reach": form.reach, "half": form.half}
	var out := {"kind": STRIP, "from": from, "aim": form.aim, "length": form.length, "width": form.width}
	if form.ring > 0.0:
		out["ring"] = form.ring
	return out


## The directed chamber whose shape is due now; ModuleDb.NONE: none. §8ящ: the strong strike
## has no aim - F and Q fire at the cursor at once, so no live shape is due; the marks after a
## shot stay (MARKS_NAME, draw_marks).
func _due() -> StringName:
	return ModuleDb.NONE


# --- the drawing -------------------------------------------------------------------

func _draw(shown: Dictionary, color: Color) -> void:
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_drawn = 0
	_draw_one(shown, color, 1.0)
	if _drawn == 0:
		# Nothing to draw (a lunge with no way and no splash): a surface needs a vertex.
		var from: Vector3 = shown.get("from", shown.get("at", Vector3.ZERO))
		_quad(from, from, from, from, Color(color, 0.0))
	_mesh.surface_end()


## `marks` drawn (MARKS_NAME's node) - each a shape of measure() or a RING,
## faded by its `alpha`; none: hidden (its first frames drawn under the floor).
func draw_marks(marks: Array[Dictionary]) -> void:
	_marks = marks
	if marks.is_empty():
		_body.visible = _warm > 0
		if _warm > 0:
			_warm -= 1
			_draw_warm()
		return
	_warm = 0
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_drawn = 0
	for mark in marks:
		_draw_one(mark, ChamberFx.FLASH_WHITE, float(mark.get("alpha", 1.0)))
	if _drawn == 0:
		_quad(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Color(ChamberFx.FLASH_WHITE, 0.0))
	_mesh.surface_end()
	_body.visible = true


## The marks drawn now (tests, the frames).
func marks() -> Array[Dictionary]:
	return _marks.duplicate()


## One shape or mark into the surface being drawn, `color`, `alpha` its share of light.
func _draw_one(shown: Dictionary, color: Color, alpha: float) -> void:
	var edge := Color(color, MARKER_ALPHA * alpha)
	var fill := Color(color, FILL_ALPHA * alpha)
	if shown.get("kind", &"") == RING:
		var at: Vector3 = shown["at"]
		var radius := float(shown.get("radius", 0.0))
		if radius > 0.0:
			if bool(shown.get("fill", true)):
				_draw_disc(at, radius, fill)
			_arc(at, Vector3.FORWARD, radius, PI, RING_SEGMENTS, edge, RING_EDGE)
		if bool(shown.get("point", false)):
			_draw_point(at, Color(Palette.HERO, MARKER_ALPHA * alpha), float(shown.get("size", POINT_RADIUS)))
		return
	var from: Vector3 = shown["from"]
	var aim: Vector3 = shown["aim"]
	match shown.get("kind", &""):
		STRIP:
			_draw_strip(from, aim, float(shown["length"]), float(shown["width"]), edge, fill)
			if float(shown.get("ring", 0.0)) > 0.0:
				_arc(from + aim * maxf(float(shown["length"]), 0.0), Vector3.FORWARD, float(shown["ring"]), PI, RING_SEGMENTS, edge)
		CONE:
			_draw_cone(from, aim, float(shown["reach"]), float(shown["half"]), edge, fill)
		LINES:
			var points: Array[Vector3] = shown["points"]
			for index in range(1, points.size()):
				_segment(points[index - 1], points[index], LINE, edge)
			if float(shown["ring"]) > 0.0 and not points.is_empty():
				_arc(points[points.size() - 1], Vector3.FORWARD, float(shown["ring"]), PI, RING_SEGMENTS, edge)


## A filled circle round `at`.
func _draw_disc(at: Vector3, radius: float, fill: Color) -> void:
	var previous := Vector3.FORWARD * radius
	for index in range(1, RING_SEGMENTS + 1):
		var next := Vector3.FORWARD.rotated(Vector3.UP, TAU * float(index) / RING_SEGMENTS) * radius
		_vertex(at, fill)
		_vertex(at + previous, fill)
		_vertex(at + next, fill)
		previous = next


## The hero's target mark at `at` - a small ring and four ticks, `color` (teal).
func _draw_point(at: Vector3, color: Color, radius: float) -> void:
	_arc(at, Vector3.FORWARD, radius, PI, POINT_SEGMENTS, color)
	for turn in 4:
		var way := Vector3.FORWARD.rotated(Vector3.UP, PI * 0.5 * turn)
		_segment(at + way * (radius + 0.04), at + way * (radius + 0.04 + POINT_TICK), EDGE, color)


## A strip from `from` along `aim`: its faint fill, its two sides and its far end.
func _draw_strip(from: Vector3, aim: Vector3, length: float, width: float, edge: Color, fill: Color) -> void:
	var side := Vector3(-aim.z, 0.0, aim.x)
	var half := width * 0.5
	var inner := maxf(half - EDGE, 0.0)
	var end := from + aim * maxf(length, 0.0)
	_quad(from - side * half, from + side * half, end + side * half, end - side * half, fill)
	var middle := (half + inner) * 0.5
	for turn: float in [-1.0, 1.0]:
		_segment(from + side * middle * turn, end + side * middle * turn, half - inner, edge)
	var back := aim * minf(EDGE, maxf(length, 0.0)) * 0.5
	_segment(end - side * half - back, end + side * half - back, back.length() * 2.0, edge)


## A cone round `from` along `aim`: its faint fill, its two sides and its rim.
func _draw_cone(from: Vector3, aim: Vector3, reach: float, half: float, edge: Color, fill: Color) -> void:
	var previous := from + aim.rotated(Vector3.UP, -half) * reach
	for index in range(1, CONE_SEGMENTS + 1):
		var next := from + aim.rotated(Vector3.UP, lerpf(-half, half, float(index) / CONE_SEGMENTS)) * reach
		_vertex(from, fill)
		_vertex(previous, fill)
		_vertex(next, fill)
		previous = next
	_arc(from, aim, reach, half, CONE_SEGMENTS, edge)
	if half < PI - 0.01:
		for turn: float in [-1.0, 1.0]:
			_segment(from, from + aim.rotated(Vector3.UP, half * turn) * reach, EDGE, edge)


## The rim of an arc round `centre` about `aim`, `width` (EDGE) wide inside `radius` (`half` PI: a ring).
func _arc(centre: Vector3, aim: Vector3, radius: float, half: float, segments: int, color: Color, width: float = EDGE) -> void:
	var inner := maxf(radius - width, 0.0)
	var dark := Color(0.0, 0.0, 0.0, UNDER_ALPHA * color.a)
	var low := centre - Vector3(0.0, UNDER_DROP, 0.0)
	var previous := aim.rotated(Vector3.UP, -half)
	for index in range(1, segments + 1):
		var next := aim.rotated(Vector3.UP, lerpf(-half, half, float(index) / segments))
		_quad(low + previous * (radius + UNDER), low + next * (radius + UNDER), low + next * maxf(inner - UNDER, 0.0), low + previous * maxf(inner - UNDER, 0.0), dark)
		_quad(centre + previous * radius, centre + next * radius, centre + next * inner, centre + previous * inner, color)
		previous = next


func _segment(from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var along := to - from
	if along.length() < Shot.POINT_BLANK:
		return
	var across := Vector3(-along.z, 0.0, along.x).normalized()
	var side := across * width * 0.5
	var wide := across * (width * 0.5 + UNDER)
	var drop := Vector3(0.0, -UNDER_DROP, 0.0)
	_quad(from - wide + drop, from + wide + drop, to + wide + drop, to - wide + drop, Color(0.0, 0.0, 0.0, UNDER_ALPHA * color.a))
	_quad(from - side, from + side, to + side, to - side, color)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	for point: Vector3 in [a, b, c, a, c, d]:
		_vertex(point, color)


func _vertex(point: Vector3, color: Color) -> void:
	_drawn += 1
	_mesh.surface_set_color(color)
	_mesh.surface_add_vertex(Vector3(point.x, point.y + Shot.TRACES.TRACE_HEIGHT, point.z))


## A small patch under the floor: seen by nobody, its material's shader compiled.
func _draw_warm() -> void:
	var at := Vector3(0.0, -WARM_DEPTH, 0.0)
	if is_instance_valid(hero):
		at += Shot.flat(hero.global_position)
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(at, at + Vector3(0.2, 0.0, 0.0), at + Vector3(0.2, 0.0, 0.2), at + Vector3(0.0, 0.0, 0.2), Color(ChamberFx.FLASH_WHITE, FILL_ALPHA))
	_mesh.surface_end()
