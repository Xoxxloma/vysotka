## Rules §8х.4 with §8х.10 (task 21, idea 7), slice C: the choice on the roof,
## in the world. After the fourth breakthrough the core's fall holds the run
## (StoryDirector: hold_roof) and the roof opens its two ways:
## - north, beyond the fallen core and the spire, the light: the car's
##   headlights (Headlights' beams, the scenes' shape) a warm column up from
##   below the parapet's gap (RoofLightGap), a path to it;
## - south, the hatch the hero came up by: its lid open, the basement's warm
##   light in it and the three's dark shapes down there, a path to it.
## Near each its prompt («удерживай E — в свет», «удерживай E — вниз»); the
## first touch of E lights its path only, held HOLD_SEC (its ring as the
## cutscene's skip) it decides - `decided(end)`: WAKE (the screen floods white)
## or STAY (to the hatch, the dark). No fight, no time, no line; the ending is
## saved (MetaStore.set_ending) before the run is won.
class_name RoofChoice
extends Node

signal decided(end: StringName)
## The first touch of E at a way lit its path.
signal path_lit(end: StringName)

## Where the soak bot (and a test) finds it.
const GROUP := &"roof_choices"
const WAKE := &"wake"
const STAY := &"stay"
const HOLD_SEC := 1.5
## Its prompt within this of a way's spot (flat, m).
const NEAR := 1.8
const PROMPTS: Dictionary[StringName, StringName] = {WAKE: &"CHOICE_LIGHT", STAY: &"CHOICE_DOWN"}
const PROMPT_TEXTS: Dictionary[StringName, String] = {WAKE: "удерживай {interact} — в свет", STAY: "удерживай {interact} — вниз"}
const WARM := Headlights.WARM
## The column: its beams from this far under the roof, this long, this apart.
const COLUMN_BELOW := -7.0
const COLUMN_LENGTH := 18.0
const COLUMN_APART := 1.4
const COLUMN_NEAR := 0.35
const COLUMN_FAR := 1.8
const COLUMN_LIGHT := 2.5
## Its beams this far beyond the parapet (north, m).
const COLUMN_OUT := -1.5
## The paths: from the roof's middle to each spot, faint till touched.
const PATH_WIDTH := 0.9
const PATH_DIM := 0.1
const PATH_LIT := 0.45
## The hatch: its lid's hinge and turn, the light under it, the three's shapes.
const LID_TURN_DEG := -105.0
const HATCH_LIGHT := 2.2
const SHAPES: Array[Vector2] = [Vector2(-0.34, 0.12), Vector2(0.04, -0.22), Vector2(0.36, 0.16)]
const SHAPE_COLOR := Color(0.05, 0.045, 0.04)
const FLOOD_SEC := 1.2
const LAYER := 79

const PATH_CODE := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.82, 0.58, 1.0);
uniform float glow = 0.1;
void fragment() {
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	float ends = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.88, UV.y);
	ALBEDO = color.rgb * glow * pow(side, 1.5) * ends;
}
"""

static var _path_shader: Shader

var hero: Node3D
## The two ways' spots on the roof (the world): WAKE the light's, STAY the hatch's.
var spots: Dictionary[StringName, Vector3] = {}
var opened: bool = false
var chosen: StringName = &""
## The way the hero is at now (&"" none) and how long E is held there.
var at: StringName = &""
var held: float = 0.0
## The ways whose path is lit (first touched).
var lit: Dictionary[StringName, bool] = {}
## Its things in the roof (the column, the paths, the hatch's light), under the arena.
var world: Node3D
var hatch: Node3D
var _paths: Dictionary[StringName, ShaderMaterial] = {}
var _layer: CanvasLayer
var _hint: Label
var _ring: Control
var _flood: ColorRect
var _gamepad: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	_layer = CanvasLayer.new()
	_layer.name = "ChoiceLayer"
	_layer.layer = LAYER
	add_child(_layer)
	_flood = ColorRect.new()
	_flood.name = "Flood"
	_flood.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flood.color = Color(1.0, 1.0, 1.0, 0.0)
	_layer.add_child(_flood)
	_hint = UiStyle.label("", UiStyle.FONT_HEADING, UiStyle.COLOR_TEXT)
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.anchor_left = 0.2
	_hint.anchor_right = 0.8
	_hint.anchor_top = 0.74
	_hint.anchor_bottom = 0.8
	_hint.visible = false
	_layer.add_child(_hint)
	_ring = Control.new()
	_ring.name = "Ring"
	_ring.anchor_left = 0.5
	_ring.anchor_right = 0.5
	_ring.anchor_top = 0.83
	_ring.anchor_bottom = 0.83
	_ring.visible = false
	_ring.draw.connect(_draw_ring)
	_layer.add_child(_ring)


func _input(event: InputEvent) -> void:
	var device := GameHud.device_of(event)
	if device != GameHud.DEVICE_NONE and (device == GameHud.DEVICE_GAMEPAD) != _gamepad:
		_gamepad = device == GameHud.DEVICE_GAMEPAD
		_show_hint()


## Opens the two ways on the roof of `arena` for `p_hero`: `roof_spots`
## (RunDirector.roof_spots: {light, hatch}, the world's).
func begin(p_hero: Node3D, arena: Node3D, roof_spots: Dictionary) -> void:
	hero = p_hero
	spots = {WAKE: roof_spots.get("light", Vector3.ZERO), STAY: roof_spots.get("hatch", Vector3.ZERO)}
	opened = true
	chosen = &""
	lit = {}
	world = Node3D.new()
	world.name = "RoofChoiceWorld"
	if arena != null:
		arena.add_child(world)
	else:
		add_child(world)
	var gap: Node3D = null
	if arena != null:
		gap = arena.find_child(RoofRoom.LIGHT_GAP_NODE, true, false) as Node3D
	_build_column(world.to_local(gap.global_position) if gap != null else world.to_local(spots[WAKE]) + Vector3(0.0, 0.0, -1.0))
	var middle := world.to_local(arena.global_position) if arena != null else Vector3.ZERO
	for end: StringName in [WAKE, STAY]:
		_paths[end] = _build_path(middle, world.to_local(spots[end]))
	hatch = RoofRoom.hatch_of(arena as Arena) if arena is Arena else null
	if hatch != null:
		_open_hatch(hatch)


func is_open() -> bool:
	return opened and chosen.is_empty()


## `end` (WAKE / STAY) chosen at once, as the hero's held E would choose it
## (the soak bot: «вниз» - the run goes on); false while it is not open.
func choose(end: StringName) -> bool:
	if not is_open() or (end != WAKE and end != STAY):
		return false
	_decide(end)
	return true


## The way within NEAR of `point` (&"" none).
func way_at(point: Vector3) -> StringName:
	for end: StringName in [WAKE, STAY]:
		var spot: Vector3 = spots.get(end, Vector3.INF)
		if Vector2(point.x - spot.x, point.z - spot.z).length() <= NEAR:
			return end
	return &""


## The glow of `end`'s path now.
func path_glow(end: StringName) -> float:
	var material: ShaderMaterial = _paths.get(end)
	return float(material.get_shader_parameter(&"glow")) if material != null else 0.0


## The prompt shown now ("" none).
func hint_text() -> String:
	return _hint.text if _hint.visible else ""


func _process(delta: float) -> void:
	if not is_open() or not is_instance_valid(hero):
		return
	var now := way_at(hero.global_position)
	if now != at:
		at = now
		held = 0.0
		_show_hint()
	if at.is_empty():
		return
	if Input.is_action_pressed(&"interact"):
		if held <= 0.0 and not lit.get(at, false):
			lit[at] = true
			(_paths[at] as ShaderMaterial).set_shader_parameter(&"glow", PATH_LIT)
			path_lit.emit(at)
		held += delta
		if held >= HOLD_SEC:
			_decide(at)
	else:
		held = 0.0
	_ring.queue_redraw()


func _show_hint() -> void:
	if at.is_empty() or not is_open():
		_hint.visible = false
		_ring.visible = false
		return
	var text := String(TranslationServer.translate(PROMPTS[at]))
	if text == String(PROMPTS[at]) or text.is_empty():
		text = PROMPT_TEXTS[at]
	_hint.text = Settings.hint(text, _gamepad)
	_hint.visible = true
	_ring.visible = true


## The way taken: the ending saved, the hero still, the screen flooded (white
## into the light, dark down the hatch, the hero to its spot) - then `decided`.
func _decide(end: StringName) -> void:
	chosen = end
	_show_hint()
	_hint.visible = false
	_ring.visible = false
	MetaStore.set_ending(MetaStore.ENDING_WAKE if end == WAKE else MetaStore.ENDING_STAY)
	if is_instance_valid(hero) and hero is Hero:
		(hero as Hero).control_enabled = false
	_flood.color = Color(1.0, 1.0, 1.0, 0.0) if end == WAKE else Color(0.0, 0.0, 0.0, 0.0)
	var flood := create_tween()
	flood.tween_property(_flood, ^"color:a", 1.0, FLOOD_SEC)
	if end == STAY and is_instance_valid(hero):
		var spot: Vector3 = spots[STAY]
		create_tween().tween_property(hero, ^"global_position", Vector3(spot.x, hero.global_position.y, spot.z), FLOOD_SEC * 0.8)
	await flood.finished
	decided.emit(end)


## The flood taken away (the scene that follows covers it).
func end_flood() -> void:
	_flood.color.a = 0.0


## The headlights' column at the gap `gap` (the world root's space): two beams
## up from under the roof beyond the parapet, leaning in a little; a warm light
## over the gap.
func _build_column(gap: Vector3) -> void:
	var column := Node3D.new()
	column.name = "LightColumn"
	world.add_child(column)
	for side: float in [-1.0, 1.0]:
		var from := gap + Vector3(side * COLUMN_APART * 0.5, COLUMN_BELOW, COLUMN_OUT)
		var beam := Headlights.beam(from, Vector3(0.0, 1.0, 0.1), COLUMN_LENGTH, COLUMN_NEAR, COLUMN_FAR, false)
		beam.name = "Beam%d" % column.get_child_count()
		column.add_child(beam)
	var light := OmniLight3D.new()
	light.name = "ColumnLight"
	light.light_color = WARM
	light.light_energy = COLUMN_LIGHT
	light.omni_range = 6.0
	light.position = gap + Vector3(0.0, 1.5, 0.4)
	column.add_child(light)


## A path of warm light on the roof from `from` to `to` (the world root's space).
func _build_path(from: Vector3, to: Vector3) -> ShaderMaterial:
	if _path_shader == null:
		_path_shader = Shader.new()
		_path_shader.code = PATH_CODE
	var way := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var plane := PlaneMesh.new()
	plane.size = Vector2(PATH_WIDTH, maxf(way.length(), 0.1))
	var material := ShaderMaterial.new()
	material.shader = _path_shader
	material.set_shader_parameter(&"color", WARM)
	material.set_shader_parameter(&"glow", PATH_DIM)
	var mesh := MeshInstance3D.new()
	mesh.name = "Path"
	mesh.mesh = plane
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), (from + to) * 0.5 + Vector3(0.0, 0.03, 0.0))
	world.add_child(mesh)
	return material


## The hatch open: its lid turned up on its north edge, the basement's warm
## light in it, the three's dark shapes down there.
func _open_hatch(kit: Node3D) -> void:
	for part_name: String in ["Lid", "Handle"]:
		var part := kit.get_node_or_null(NodePath(part_name)) as Node3D
		if part == null:
			continue
		var hinge := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.35, -0.68))
		part.transform = hinge * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(LID_TURN_DEG)), Vector3.ZERO) * hinge.affine_inverse() * part.transform
	var glow := MeshInstance3D.new()
	glow.name = "HatchGlow"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.26, 1.26)
	glow.mesh = quad
	var warm := StandardMaterial3D.new()
	warm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	warm.albedo_color = WARM * 0.85
	glow.material_override = warm
	glow.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.03, 0.0))
	kit.add_child(glow)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = SHAPE_COLOR
	for spot in SHAPES:
		var head := MeshInstance3D.new()
		head.name = "ShapeHead%d" % SHAPES.find(spot)
		var ball := SphereMesh.new()
		ball.radius = 0.09
		ball.height = 0.14
		head.mesh = ball
		head.material_override = dark
		head.position = Vector3(spot.x, 0.06, spot.y)
		kit.add_child(head)
		var shoulders := MeshInstance3D.new()
		shoulders.name = "ShapeShoulders%d" % SHAPES.find(spot)
		var wide := SphereMesh.new()
		wide.radius = 0.2
		wide.height = 0.08
		shoulders.mesh = wide
		shoulders.material_override = dark
		shoulders.scale = Vector3(1.0, 1.0, 0.55)
		shoulders.position = Vector3(spot.x, 0.045, spot.y + 0.08)
		kit.add_child(shoulders)
	var light := OmniLight3D.new()
	light.name = "HatchLight"
	light.light_color = WARM
	light.light_energy = HATCH_LIGHT
	light.omni_range = 3.0
	light.position = Vector3(0.0, 0.3, 0.0)
	kit.add_child(light)


func _draw_ring() -> void:
	_ring.draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 32, Color(1, 1, 1, 0.25), 2.0)
	if held > 0.0:
		_ring.draw_arc(Vector2.ZERO, 13.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(held / HOLD_SEC, 0.0, 1.0), 32, Color(0.9, 0.92, 0.95), 3.0)
