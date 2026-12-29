## The aim of a chamber with a direction (its ModuleDb row's `directed`): the shot's own shape on the floor, redrawn
## every tick, in metres read from the shot's own functions and knobs so it never lies. White; grey with «ПОМЕХИ» in a
## fixer's field. The bosses' trophies have no aim (§8яф.4). No class_name: preload("res://drum/aim_shape.gd").
extends Node3D

const PEN := preload("res://drum/aim_pen_look.gd")
const RINGS := preload("res://drum/aim_rings_look.gd")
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
## size (that mark's radius: RINGS.POINT_RADIUS without it), fill (its faint fill; true unless false)}; any mark's
## `alpha` fades it.
const RING := &"ring"
## «ПОМЕХИ» stands this far along the aim from him, this high.
const WORD_AHEAD := 2.5
const WORD_HEIGHT := 0.6
## Drawn once under the floor as it is made (engineering §11.1: its shader compiled before
## the first aim, not at it).
const WARM_FRAMES := 2
const WARM_DEPTH := 4.0
## §8яд.5б-5в: the outline white, grey with «ПОМЕХИ» in a fixer's field.
const MARKER_JAMMED := Palette.GREY
const JAMMED_TEXT := &"DRUM_JAMMED_TEXT"

## Its port, set by the hero's effects: the hero, the drum's controller, and the form of module `id`'s shot now
## ((id, reflashed) -> ModuleEffect.Form, its metres as a cast reads them).
var hero: Hero
var controller: DrumController
var form_of: Callable
var _body: MeshInstance3D
var _pen: PEN
## The RING marks (draw_marks).
var _rings: RINGS
var _word: Label3D
var _shape: Dictionary = {}
## The marks drawn last (MARKS_NAME's; tests).
var _marks: Array[Dictionary] = []
var _warm: int = WARM_FRAMES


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
	_pen = PEN.new()
	_body = MeshInstance3D.new()
	_body.name = "Shape"
	_body.mesh = _pen.mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	_body.material_override = material
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.visible = false
	add_child(_body)
	_rings = RINGS.new(self, material)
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
	_pen.begin()
	_draw_one(shown, color, 1.0)
	_pen.end(shown["from"])


## `marks` drawn (MARKS_NAME's node) - each a shape of measure(), drawn anew, or a RING, moved (RINGS) - faded by
## its `alpha`; none: hidden (its first frames drawn under the floor).
func draw_marks(marks: Array[Dictionary]) -> void:
	_marks = marks
	var rings: Array[Dictionary] = []
	var shapes: Array[Dictionary] = []
	for mark in marks:
		var into := rings if mark.get("kind", &"") == RING else shapes
		into.append(mark)
	_rings.stand(rings)
	if marks.is_empty():
		_body.visible = _warm > 0
		if _warm > 0:
			_warm -= 1
			_draw_warm()
		return
	_warm = 0
	_body.visible = not shapes.is_empty()
	if shapes.is_empty():
		return
	_pen.begin()
	for shape_shown in shapes:
		_draw_one(shape_shown, ChamberFx.FLASH_WHITE, float(shape_shown.get("alpha", 1.0)))
	_pen.end()


## The marks drawn now (tests, the frames).
func marks() -> Array[Dictionary]:
	return _marks.duplicate()


## One shape into the surface being drawn, `color`, `alpha` its share of light.
func _draw_one(shown: Dictionary, color: Color, alpha: float) -> void:
	var edge := Color(color, PEN.LINE_ALPHA * alpha)
	var fill := Color(color, PEN.FILL_ALPHA * alpha)
	var from: Vector3 = shown["from"]
	var aim: Vector3 = shown["aim"]
	match shown.get("kind", &""):
		STRIP:
			_pen.strip(from, aim, float(shown["length"]), float(shown["width"]), edge, fill)
			if float(shown.get("ring", 0.0)) > 0.0:
				_pen.ring(from + aim * maxf(float(shown["length"]), 0.0), float(shown["ring"]), edge)
		CONE:
			_pen.cone(from, aim, float(shown["reach"]), float(shown["half"]), edge, fill)
		LINES:
			var points: Array[Vector3] = shown["points"]
			for index in range(1, points.size()):
				_pen.segment(points[index - 1], points[index], PEN.LINE, edge)
			if float(shown["ring"]) > 0.0 and not points.is_empty():
				_pen.ring(points[points.size() - 1], float(shown["ring"]), edge)


## A small patch under the floor: seen by nobody, its material's shader compiled.
func _draw_warm() -> void:
	var at := Vector3(0.0, -WARM_DEPTH, 0.0)
	if is_instance_valid(hero):
		at += Shot.flat(hero.global_position)
	_pen.begin()
	_pen.quad(at, at + Vector3(0.2, 0.0, 0.0), at + Vector3(0.2, 0.0, 0.2), at + Vector3(0.0, 0.0, 0.2), Color(ChamberFx.FLASH_WHITE, PEN.FILL_ALPHA))
	_pen.end()
