## Task 51.8 (the author: «при нажатии первый раз появляется вектор ... если действие
## конусом то появляется конус и тд и тп»; the lead's rule, docs/tasks/51_playtest_task50.md):
## the aim of a chamber with a direction (ModuleDb.DIRECTED) - the shot's own shape on
## the floor, in the shot's own metres, while the hero's aim is open (Strike.is_aiming)
## and through the windup of its second press (Strike.is_aimed), redrawn every tick as
## he walks and turns:
##   - «Гиперболоид» (`rail`): the beam's strip, its length and width, through the walls;
##   - «Гарпун» (`harpoon`): the hook's strip, its width, up to the first wall;
##   - «Стриж» (`lunge`): a line to where he lands (by his target, or the blind flight's
##     end) and the ring of his landing's splash there;
##   - «Помеха» (`stun`): its cone.
## (§8яф.4, task 55: the bosses' trophies fire nothing and have no aim.)
## The metres are read by the shot's own functions and knobs (ReachCasts.tuned, hook_reach,
## ModuleEffects._preset_tune, the flights' lunge_run) - no
## number copied here - with the cast's reach of a reflashed chamber (overclock/area) set
## while they are read: the shape never lies. White as the throw's circle; grey with
## «ПОМЕХИ» in a fixer's field (the shot a misfire there). No red, teal, violet or gold.
## A child of ModuleEffects named NODE_NAME, moved by its throws' part (module_throws.gd:
## no circle while it shows). No class_name: preload("res://drum/aim_shape.gd").
## Task 64.4 (the author on build task-60: «керогаз кидается … не вижу аое и цели куда
## я его бросаю»): a second one, MARKS_NAME, draws the marks after the aim (draw_marks) -
## where a thrown thing lands and how wide, while it flies (its circle white, the point
## the hero's teal), the canister's pool's rim while it burns, and a moment's echo of an
## aimed shot's shape (Q fires at the cursor with no aim before it).
extends Node3D

const REACH_CASTS := preload("res://drum/reach_casts.gd")
const OVERCLOCK := preload("res://drum/overclock.gd")
const NODE_NAME := "AimShape"
const MARKS_NAME := "AimMarks"
## The kinds of a shape (shape()["kind"]).
const STRIP := &"strip"
const CONE := &"cone"
const LINES := &"lines"
## Task 64.4: a circle {at, radius (0: none), point (the target's mark at its middle),
## fill (its faint fill; true unless false)}; any mark's `alpha` fades it.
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
## Drawn once under the floor as it is made (engineering.md §7: its shader compiled
## before the first aim, not at it).
const WARM_FRAMES := 2
const WARM_DEPTH := 4.0

var fx: ModuleEffects
var _body: MeshInstance3D
var _mesh: ImmediateMesh
var _word: Label3D
var _shape: Dictionary = {}
## Task 64.4: the marks drawn last (MARKS_NAME's; tests).
var _marks: Array[Dictionary] = []
var _warm: int = WARM_FRAMES
## Vertices of the surface being drawn.
var _drawn: int = 0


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
	_word.text = Strings.of(ModuleEffects.JAMMED_TEXT)
	_word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_word.no_depth_test = true
	_word.pixel_size = 0.008
	_word.font_size = 40
	_word.outline_size = 10
	_word.modulate = ModuleEffects.MARKER_JAMMED
	_word.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_word.visible = false
	add_child(_word)


## One tick (ModuleEffects' throws' part): the shape of the directed chamber under the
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
	var drum := fx._controller.drum
	var chamber := drum.shot_chamber(fx._controller.skip_empty())
	_shape = measure(id, drum.is_overclocked_chamber(chamber))
	var jammed := fx._controller.is_jammed()
	_shape["jammed"] = jammed
	_draw(_shape, ModuleEffects.MARKER_JAMMED if jammed else ChamberFx.FLASH_WHITE)
	_body.visible = true
	_word.visible = jammed
	if jammed:
		var from: Vector3 = _shape["from"]
		var aim: Vector3 = _shape["aim"]
		_word.global_position = from + aim * WORD_AHEAD + Vector3(0.0, WORD_HEIGHT, 0.0)
	return true


## The shape shown now, {} with none (tests, the frames): {module, overclocked, jammed,
## kind, from, aim} and, by its kind, STRIP {length, width}, CONE {reach, half (rad)},
## LINES {points, ring (m; 0 none), targets}.
func shape() -> Dictionary:
	return _shape.duplicate()


func is_shown() -> bool:
	return not _shape.is_empty()


## The shape of `id`'s shot from the hero now by his aim - its metres read as the cast
## reads them, a reflashed (`overclocked`) one's with the cast's reach (overclock/area;
## one overclocked always has none: ModuleEffects.cast).
func measure(id: StringName, overclocked: bool) -> Dictionary:
	var reflashed := overclocked and not ModuleDb.always_overclocked(id)
	var before := fx._cast_reach
	fx._cast_reach = OVERCLOCK.scale(&"overclock/area", id) if reflashed else 1.0
	var out := _measure(id, ModuleEffects._flat(fx._player.global_position))
	fx._cast_reach = before
	out["module"] = id
	out["overclocked"] = reflashed
	return out


func _measure(id: StringName, from: Vector3) -> Dictionary:
	match id:
		REACH_CASTS.RAIL:
			return {"kind": STRIP, "from": from, "aim": REACH_CASTS.aim_of(fx),
				"length": REACH_CASTS.tuned(fx, &"module/rail/length"), "width": REACH_CASTS.tuned(fx, &"module/rail/width")}
		REACH_CASTS.HARPOON:
			var way := REACH_CASTS.aim_of(fx)
			return {"kind": STRIP, "from": from, "aim": way,
				"length": REACH_CASTS.hook_reach(fx, from, way, REACH_CASTS.tuned(fx, &"module/harpoon/reach")),
				"width": REACH_CASTS.tuned(fx, &"module/harpoon/width")}
		&"lunge":
			var run := fx._flights.lunge_run(from, fx._aim())
			var direction: Vector3 = run["direction"]
			var landing: Array[Vector3] = [from, from + direction * float(run["distance"])]
			var whom: Array[Node3D] = []
			if run["target"] != null:
				whom.append(run["target"] as Node3D)
			return {"kind": LINES, "from": from, "aim": direction, "points": landing,
				"ring": fx._preset_tune(&"module/lunge/splash_radius"), "targets": whom}
		&"stun":
			return {"kind": CONE, "from": from, "aim": fx._aim(), "reach": fx._preset_tune(&"module/stun/range"),
				"half": deg_to_rad(fx._preset_tune(&"module/stun/cone_deg")) * 0.5}
	return {}


## The directed chamber whose shape is due now; ModuleDb.NONE: none.
func _due() -> StringName:
	var controller := fx._controller
	if not is_instance_valid(controller) or not fx._preset_numbers() or not controller.is_loop() or not controller.can_act() or not fx._player_alive():
		return ModuleDb.NONE
	var strike := fx._player.get_node_or_null(ModuleEffects.STRIKE_PATH) as Strike
	if strike == null or not (strike.is_aiming() or strike.is_aimed()):
		return ModuleDb.NONE
	var id := controller.drum.module_at(controller.drum.shot_chamber(controller.skip_empty()))
	return id if ModuleDb.DIRECTED.has(id) else ModuleDb.NONE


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


## Task 64.4: `marks` drawn (MARKS_NAME's node) - each a shape of measure() or a RING,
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
	var edge := Color(color, ModuleEffects.MARKER_ALPHA * alpha)
	var fill := Color(color, FILL_ALPHA * alpha)
	if shown.get("kind", &"") == RING:
		var at: Vector3 = shown["at"]
		var radius := float(shown.get("radius", 0.0))
		if radius > 0.0:
			if bool(shown.get("fill", true)):
				_draw_disc(at, radius, fill)
			_arc(at, Vector3.FORWARD, radius, PI, RING_SEGMENTS, edge, RING_EDGE)
		if bool(shown.get("point", false)):
			_draw_point(at, Color(Palette.HERO, ModuleEffects.MARKER_ALPHA * alpha))
		return
	var from: Vector3 = shown["from"]
	var aim: Vector3 = shown["aim"]
	match shown.get("kind", &""):
		STRIP:
			_draw_strip(from, aim, float(shown["length"]), float(shown["width"]), edge, fill)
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


## Task 64.4: the hero's target mark at `at` - a small ring and four ticks, `color` (teal).
func _draw_point(at: Vector3, color: Color) -> void:
	_arc(at, Vector3.FORWARD, POINT_RADIUS, PI, POINT_SEGMENTS, color)
	for turn in 4:
		var way := Vector3.FORWARD.rotated(Vector3.UP, PI * 0.5 * turn)
		_segment(at + way * (POINT_RADIUS + 0.04), at + way * (POINT_RADIUS + 0.04 + POINT_TICK), EDGE, color)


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
	if along.length() < ModuleEffects.POINT_BLANK:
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
	_mesh.surface_add_vertex(Vector3(point.x, point.y + ModuleEffects.TRACE_HEIGHT, point.z))


## A small patch under the floor: seen by nobody, its material's shader compiled.
func _draw_warm() -> void:
	var at := Vector3(0.0, -WARM_DEPTH, 0.0)
	if is_instance_valid(fx) and is_instance_valid(fx._player):
		at += ModuleEffects._flat(fx._player.global_position)
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(at, at + Vector3(0.2, 0.0, 0.0), at + Vector3(0.2, 0.0, 0.2), at + Vector3(0.0, 0.0, 0.2), Color(ChamberFx.FLASH_WHITE, FILL_ALPHA))
	_mesh.surface_end()
