## Task 58 (rules §8яу.40, «Ложь» at psychosis 80+): the screen's edges darken,
## a band `ladder/vignette` of the screen's width (0.12) round all four sides,
## darkest at the very edge, none at its inner side; it comes and goes over
## FADE_SEC as the ladder's step reaches «Ложь» and leaves it.
##
## Drawn in the world, not over it: a quad over the whole screen (its corners
## put straight in clip space) in the transparent pass before everything else
## transparent (the lowest render priority) - so the enemies' red outlines
## (EnemyLine, priority 118), their red zones and the hero's lines draw over the
## dark (a shooter at the edge is never in the dark), the bodies and the floor
## under it; the interface (canvas layers) after the whole world.
## Its node anywhere in the tree (PsychosisArc keeps it). No class_name:
## preload("res://ui/edge_dark.gd").
extends MeshInstance3D

const TUNING: Dictionary[StringName, float] = {&"ladder/vignette": 0.12}
## «Ложь»: the ladder's fourth step.
const STEP := 4
## The dark's alpha at the edge itself; its colour.
const DARKEST := 0.9
const SHADE := Color(0.008, 0.01, 0.016)
const FADE_SEC := 0.6
const LOOK_SEC := 0.5
## Drawn this many frames unseen once a ladder stands (its shader made then).
const WARM_FRAMES := 2

const CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float width = 0.12;
uniform float darkest = 0.8;
uniform vec3 shade : source_color = vec3(0.008, 0.01, 0.016);
instance uniform float strength = 0.0;
void vertex() {
	// The quad's corners (-1..1) are the screen's.
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}
void fragment() {
	vec2 px = SCREEN_UV * VIEWPORT_SIZE;
	float band = max(width * VIEWPORT_SIZE.x, 1.0);
	float near = min(min(px.x, VIEWPORT_SIZE.x - px.x), min(px.y, VIEWPORT_SIZE.y - px.y));
	float k = 1.0 - clamp(near / band, 0.0, 1.0);
	ALBEDO = shade;
	ALPHA = darkest * k * k * (3.0 - 2.0 * k) * clamp(strength, 0.0, 1.0);
}
"""

static var _material: ShaderMaterial

## How dark now, 0..1 (its fade).
var strength: float = 0.0
var _ladder: Node
var _look_wait: float = 0.0
var _warm_left: int = -1


## The shared material (made once).
static func material() -> ShaderMaterial:
	if _material == null:
		var shader := Shader.new()
		shader.code = CODE
		_material = ShaderMaterial.new()
		_material.shader = shader
		_material.render_priority = RenderingServer.MATERIAL_RENDER_PRIORITY_MIN
		_material.set_shader_parameter(&"darkest", DARKEST)
		_material.set_shader_parameter(&"shade", SHADE)
	return _material


## The band's width, a share of the screen's width.
static func width() -> float:
	return clampf(Tuning.f(&"ladder/vignette", TUNING[&"ladder/vignette"]), 0.0, 0.5)


func _init() -> void:
	name = "EdgeDark"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mesh = quad
	material_override = material()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Never culled: it is drawn wherever the camera looks.
	extra_cull_margin = 16384.0
	top_level = true
	visible = false


func _process(delta: float) -> void:
	_look_wait -= delta
	if _look_wait <= 0.0 or (_ladder != null and not is_instance_valid(_ladder)):
		_look_wait = LOOK_SEC
		_ladder = PsychosisBar.ladder_of(get_tree()) if is_inside_tree() else null
		if _ladder != null and _warm_left < 0:
			_warm_left = WARM_FRAMES
	var target := 1.0 if PsychosisBar.step_of(_ladder) >= STEP else 0.0
	strength = move_toward(strength, target, delta / FADE_SEC)
	if _warm_left > 0:
		_warm_left -= 1
	visible = strength > 0.0 or _warm_left > 0
	if visible:
		material().set_shader_parameter(&"width", width())
		set_instance_shader_parameter(&"strength", strength)


## True while the edges are dark (any part of it).
func is_dark() -> bool:
	return visible and strength > 0.0
