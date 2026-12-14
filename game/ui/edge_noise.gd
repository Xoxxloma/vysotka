## Task 58 (rules §8яу.40, «Ложь» at psychosis 80+): static on the screen's edges -
## the glitch's running black-and-white grain (task 57, static_look.gd's) in a band
## `ladder/vignette` of the screen's width (0.12) round all four sides, dense at the
## edge, thinning inward, its inner edge torn (each strip of rows or columns its own
## reach, thrown anew a dozen times a second). It comes and goes over FADE_SEC as
## the ladder's step reaches «Ложь» and leaves it. The author on the dark edges of
## the first sheet (14 December 2026): «будто никакой разницы на скринах / мне
## кажется там просто нужны помехи» - the black and white grain reads on the
## kitchen's light tiles and on the workshops' dark floor alike.
##
## With the screen's glitches off (`psychosis/screen_glitch` 0, §8н.15б) a thin
## steady white frame round the edge instead, as the breakdown's
## (PsychosisLoop.FRAME_WIDTH, FRAME_ALPHA).
##
## Drawn in the world, not over it: a quad over the whole screen (its corners put
## straight in clip space) in the transparent pass before everything else
## transparent (the lowest render priority) - so the enemies' red outlines
## (EnemyLine, priority 118), their red zones and the hero's lines draw over the
## static; the interface (canvas layers) after the whole world. Its node anywhere in
## the tree (PsychosisArc keeps it). No class_name: preload("res://ui/edge_noise.gd").
extends MeshInstance3D

const STATIC := preload("res://art/static_look.gd")
const TUNING: Dictionary[StringName, float] = {&"ladder/vignette": 0.12}
## «Ложь»: the ladder's fourth step.
const STEP := 4
## The grain's cover at the edge and at the band's inner side (alpha).
const EDGE_COVER := 0.92
const INNER_COVER := 0.5
## Its inner edge torn: strips this many px of the 1600 x 900 screen, each
## reaching TORN_MIN..1 of the band, thrown TORN_RATE times a second.
const TORN_STRIP := 6.0
const TORN_MIN := 0.45
const TORN_RATE := 12.0
const FADE_SEC := 0.6
const LOOK_SEC := 0.5
const GLITCH_KEY := &"psychosis/screen_glitch"
## Drawn this many frames unseen once a ladder stands (its shader made then).
const WARM_FRAMES := 2

const CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float width = 0.12;
uniform float power : hint_range(0.0, 1.0) = 0.25;
uniform float cell = 2.0;
// 1: the screen's glitches off - the steady white frame.
uniform float still = 0.0;
uniform float frame_px = 10.0;
uniform float frame_alpha = 0.85;
uniform float edge_cover = 0.92;
uniform float inner_cover = 0.5;
uniform float torn_strip = 6.0;
uniform float torn_min = 0.45;
uniform float torn_rate = 12.0;
uniform vec3 white : source_color = vec3(0.9, 0.93, 0.98);
uniform vec3 black : source_color = vec3(0.025, 0.03, 0.045);
instance uniform float strength = 0.0;
""" + STATIC.GLSL + """
void vertex() {
	// The quad's corners (-1..1) are the screen's.
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}
void fragment() {
	// The 1600 x 900 screen's pixels, whatever the window.
	float unit = 900.0 / VIEWPORT_SIZE.y;
	vec2 at = FRAGCOORD.xy * unit;
	vec2 screen = VIEWPORT_SIZE * unit;
	float left = at.x;
	float right = screen.x - at.x;
	float top = at.y;
	float bottom = screen.y - at.y;
	float near = min(min(left, right), min(top, bottom));
	float shown = clamp(strength, 0.0, 1.0);
	if (still > 0.5) {
		ALBEDO = white;
		ALPHA = step(near, frame_px) * frame_alpha * shown;
	} else {
		float band = width * screen.x;
		// The side it is nearest to: its strips run along that side.
		float side = min(left, right) < min(top, bottom) ? (left < right ? 0.0 : 1.0) : (top < bottom ? 2.0 : 3.0);
		float along = side < 1.5 ? at.y : at.x;
		float strip = floor(along / torn_strip);
		float reach = band * mix(torn_min, 1.0, static_hash(vec3(strip, side, floor(TIME * torn_rate))));
		float depth = near / max(reach, 1.0);
		float inside = step(depth, 1.0);
		float n = static_grain(at / cell, TIME, power);
		// Harsh black and white: it reads on light tiles and dark floors alike.
		float w = clamp((n - 0.5) * 3.0 + 0.5, 0.0, 1.0);
		float lines = 0.82 + 0.18 * step(0.5, fract(at.y / (2.0 * cell)));
		ALBEDO = mix(black, white, w * lines);
		ALPHA = inside * mix(edge_cover, inner_cover, clamp(depth, 0.0, 1.0)) * shown;
	}
}
"""

static var _material: ShaderMaterial

## How strong now, 0..1 (its fade).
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
		_material.set_shader_parameter(&"cell", STATIC.CELL)
		_material.set_shader_parameter(&"white", STATIC.WHITE)
		_material.set_shader_parameter(&"black", STATIC.BLACK)
		_material.set_shader_parameter(&"frame_px", float(PsychosisLoop.FRAME_WIDTH))
		_material.set_shader_parameter(&"frame_alpha", PsychosisLoop.FRAME_ALPHA)
		_material.set_shader_parameter(&"edge_cover", EDGE_COVER)
		_material.set_shader_parameter(&"inner_cover", INNER_COVER)
		_material.set_shader_parameter(&"torn_strip", TORN_STRIP)
		_material.set_shader_parameter(&"torn_min", TORN_MIN)
		_material.set_shader_parameter(&"torn_rate", TORN_RATE)
	return _material


## The band's width, a share of the screen's width.
static func width() -> float:
	return clampf(Tuning.f(&"ladder/vignette", TUNING[&"ladder/vignette"]), 0.0, 0.5)


## True when the screen's glitches are off (the still frame instead).
static func still() -> bool:
	return Tuning.f(GLITCH_KEY, PsychosisLoop.TUNING[GLITCH_KEY]) <= 0.0


func _init() -> void:
	name = "EdgeNoise"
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
		var shared := material()
		shared.set_shader_parameter(&"width", width())
		shared.set_shader_parameter(&"power", STATIC.power())
		shared.set_shader_parameter(&"still", 1.0 if still() else 0.0)
		set_instance_shader_parameter(&"strength", strength)


## True while the edges' static (or the still frame) shows.
func is_on() -> bool:
	return visible and strength > 0.0
