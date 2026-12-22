## Task 58 (rules §8яу.40, «Ложь» at psychosis 80+): a false zone - a red zone of
## a blow that never comes (the game's node in GROUP, drawn red as any zone) - is
## told by its contour: round its red rim a band of the glitch's look (task 57:
## running black-and-white static between two thin steady white lines), a dark
## backing under it so it reads on the kitchen's light tiles. With the screen's
## glitches off (`psychosis/screen_glitch` 0, §8н.15б) the contour stands still:
## white dashes on the dark backing, nothing runs.
##
## A watcher: each frame it gives every node of GROUP that has none its contour (a
## child of the zone: it goes with it). The zone's shape - its `outline` (world
## points on the floor, a polygon) when it has one, else a circle of its `radius`
## round it; its `life` (seconds left) fades the contour over its last FADE_SEC.
## One shared material for every contour (warm(): drawn once before a fight needs
## it, engineering §7); the grain's power the static's (StaticLook.set_power).
## No class_name: preload("res://art/lie_look.gd").
extends Node

const STATIC := preload("res://art/static_look.gd")
## The game's false zones (psychosis_ladder.gd, game-developer).
const GROUP := &"lie_zones"
const CONTOUR_NAME := "LieContour"
## The band round the zone's edge, m out from it: the dark backing from BACK_IN
## to BACK_OUT; the static from STRIPE_IN to STRIPE_OUT (outside the red rim,
## which lies inside the edge: Telegraph.ring_width).
const BACK_IN := -0.02
const BACK_OUT := 0.3
const STRIPE_IN := 0.04
const STRIPE_OUT := 0.19
## Over the zone's red (Telegraph.FLOOR_Y) and drawn after it.
const FLOOR_Y := 0.046
const PRIORITY := 2
const SEGMENTS := 64
## Still dashes (the glitches off): a dash and its gap this long, m.
const DASH := 0.32
const BACKING := 0.72
const FADE_SEC := 0.25
const GLITCH_KEY := &"psychosis/screen_glitch"

const CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float power : hint_range(0.0, 1.0) = 0.25;
uniform float cell = 2.0;
// 1: the screen's glitches off - still white dashes, nothing runs.
uniform float still = 0.0;
uniform float dash = 0.32;
uniform float backing = 0.72;
uniform float stripe_from = 0.2;
uniform float stripe_to = 0.65;
uniform vec3 white : source_color = vec3(0.9, 0.93, 0.98);
uniform vec3 black : source_color = vec3(0.025, 0.03, 0.045);
instance uniform float fade = 1.0;
""" + STATIC.GLSL + """
void fragment() {
	// UV.y across the band (0 inside, 1 outside), UV.x along it in metres.
	float v = UV.y;
	float px = max(fwidth(v), 0.0001);
	float in_stripe = step(stripe_from, v) * step(v, stripe_to);
	float line = max(1.0 - smoothstep(px * 0.4, px * 1.4, abs(v - stripe_from)),
			1.0 - smoothstep(px * 0.4, px * 1.4, abs(v - stripe_to)));
	vec2 at = FRAGCOORD.xy * (900.0 / VIEWPORT_SIZE.y);
	float w = static_world(static_grain(at / cell, TIME, power), power);
	vec3 colour = mix(mix(black, white, w), white, line);
	float shown = max(in_stripe, line);
	if (still > 0.5) {
		float mid = (stripe_from + stripe_to) * 0.5;
		float half_width = (stripe_to - stripe_from) * 0.3;
		shown = step(abs(v - mid), half_width) * step(0.45, fract(UV.x / dash));
		colour = white;
	}
	float rim = backing * smoothstep(0.0, 0.12, v) * (1.0 - smoothstep(0.75, 1.0, v));
	ALBEDO = mix(black, colour, shown);
	ALPHA = max(shown, rim) * clamp(fade, 0.0, 1.0);
}
"""

static var _material: ShaderMaterial
static var _warmed: bool = false


## Every contour's material (made once, kept).
static func material() -> ShaderMaterial:
	if _material == null:
		var shader := Shader.new()
		shader.code = CODE
		_material = ShaderMaterial.new()
		_material.shader = shader
		_material.render_priority = PRIORITY
		var across := BACK_OUT - BACK_IN
		_material.set_shader_parameter(&"stripe_from", (STRIPE_IN - BACK_IN) / across)
		_material.set_shader_parameter(&"stripe_to", (STRIPE_OUT - BACK_IN) / across)
		_material.set_shader_parameter(&"dash", DASH)
		_material.set_shader_parameter(&"backing", BACKING)
		_material.set_shader_parameter(&"cell", STATIC.CELL)
		_material.set_shader_parameter(&"white", STATIC.WHITE)
		_material.set_shader_parameter(&"black", STATIC.BLACK)
	return _material


## True when the screen's glitches are off (the contour still).
static func still() -> bool:
	return Tuning.f(GLITCH_KEY, PsychosisLoop.TUNING[GLITCH_KEY]) <= 0.0


func _ready() -> void:
	name = "LieLook"


func _process(_delta: float) -> void:
	if not is_inside_tree():
		return
	if not _warmed:
		_warm_by_camera()
	var zones := get_tree().get_nodes_in_group(GROUP)
	if zones.is_empty():
		return
	var shared := material()
	shared.set_shader_parameter(&"power", STATIC.power())
	shared.set_shader_parameter(&"still", 1.0 if still() else 0.0)
	for zone in zones:
		var node := zone as Node3D
		if node == null:
			continue
		var contour := node.get_node_or_null(CONTOUR_NAME) as MeshInstance3D
		if contour == null:
			contour = contour_of(node)
			if contour == null:
				continue
			node.add_child(contour)
		_fade(node, contour)


## `zone`'s contour, built (null: it has no shape yet).
static func contour_of(zone: Node3D) -> MeshInstance3D:
	var outline := shape_of(zone)
	if outline.size() < 3:
		return null
	var contour := MeshInstance3D.new()
	contour.name = CONTOUR_NAME
	contour.mesh = band_mesh(outline)
	contour.material_override = material()
	contour.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Its points are the world's (the zone's outline): drawn where they lie.
	contour.top_level = true
	contour.transform = Transform3D.IDENTITY
	return contour


## `zone`'s edge on the floor, world points round it: its `outline` when it has
## one (3 points or more), else a circle of its `radius`.
static func shape_of(zone: Node3D) -> PackedVector3Array:
	var outline: Variant = zone.get(&"outline")
	if outline is PackedVector3Array and (outline as PackedVector3Array).size() >= 3:
		return outline
	var radius := float(zone.get(&"radius")) if zone.get(&"radius") != null else 0.0
	var out := PackedVector3Array()
	if radius <= 0.0 or not zone.is_inside_tree():
		return out
	var centre := zone.global_position
	for i in SEGMENTS:
		var angle := TAU * float(i) / SEGMENTS
		out.append(Vector3(centre.x + cos(angle) * radius, 0.0, centre.z + sin(angle) * radius))
	return out


## The band round a closed `outline` (world points on the floor, either way
## round): from BACK_IN to BACK_OUT off its edge; UV.y across (0 inside), UV.x
## along in metres.
static func band_mesh(outline: PackedVector3Array) -> ArrayMesh:
	var count := outline.size()
	var twice_area := 0.0
	for i in count:
		var a := outline[i]
		var b := outline[(i + 1) % count]
		twice_area += a.x * b.z - b.x * a.z
	# Outward: away from the inside, whichever way the points run.
	var turn := -1.0 if twice_area > 0.0 else 1.0
	var inner := PackedVector3Array()
	var outer := PackedVector3Array()
	var along := PackedFloat32Array()
	var run := 0.0
	for i in count + 1:
		var point := outline[i % count]
		var before := outline[(i - 1 + count) % count]
		var after := outline[(i + 1) % count]
		var normal := _out_of(before, point, turn) + _out_of(point, after, turn)
		normal = normal.normalized() if normal.length_squared() > 0.0001 else _out_of(point, after, turn)
		if i > 0:
			run += Vector2(point.x - outline[i - 1].x, point.z - outline[i - 1].z).length()
		var at := Vector3(point.x, FLOOR_Y, point.z)
		inner.append(at + normal * BACK_IN)
		outer.append(at + normal * BACK_OUT)
		along.append(run)
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in count:
		for corner: Array in [[inner, i, 0.0], [outer, i, 1.0], [outer, i + 1, 1.0], [inner, i, 0.0], [outer, i + 1, 1.0], [inner, i + 1, 0.0]]:
			var side: PackedVector3Array = corner[0]
			var index: int = corner[1]
			vertices.append(side[index])
			uvs.append(Vector2(along[index], float(corner[2])))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The outward normal of the side from `a` to `b` on the floor.
static func _out_of(a: Vector3, b: Vector3, turn: float) -> Vector3:
	var side := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if side.length_squared() < 0.000001:
		return Vector3.ZERO
	return side.normalized().cross(Vector3.UP) * turn


## The contour fades over the zone's last FADE_SEC: its `life` less its `age`
## (seconds it has stood; none - `life` is what is left).
static func _fade(zone: Node3D, contour: MeshInstance3D) -> void:
	var life: Variant = zone.get(&"life")
	var age: Variant = zone.get(&"age")
	var fade := 1.0
	if life is float or life is int:
		var left := float(life) - (float(age) if age is float or age is int else 0.0)
		fade = clampf(left / FADE_SEC, 0.0, 1.0)
	contour.set_instance_shader_parameter(&"fade", fade)


## Once a ladder stands (a run's start), the material warmed before the camera.
func _warm_by_camera() -> void:
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	if camera == null or get_tree().get_first_node_in_group(Groups.PSYCHOSIS_LADDER) == null:
		return
	warm(self, camera.global_position - camera.global_basis.z * 4.0)


## A run's start: the contour's material drawn once, nearly unseen, for a couple of
## frames at `at` under `parent` (its shader made before a fight needs it).
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or parent == null or not parent.is_inside_tree():
		return
	_warmed = true
	var ring := PackedVector3Array()
	for i in 6:
		var angle := TAU * float(i) / 6.0
		ring.append(at + Vector3(cos(angle), 0.0, sin(angle)) * 0.01)
	var dot := MeshInstance3D.new()
	dot.name = "LieWarm"
	dot.mesh = band_mesh(ring)
	dot.material_override = material()
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dot.top_level = true
	parent.add_child(dot)
	# Its points on the floor's height: lifted to `at`'s.
	dot.global_position = Vector3(0.0, at.y - FLOOR_Y, 0.0)
	dot.set_instance_shader_parameter(&"fade", 0.01)
	var tree := parent.get_tree()
	for i in 2:
		await tree.process_frame
	if is_instance_valid(dot):
		dot.queue_free()
