## Task 57 (the author's pick, variant D, 14 December 2026: «возьмем Д»; put to
## work with batch 58): the look of the glitch and psychosis - running
## black-and-white static (white noise) in a steady thin white contour, instead
## of violet. The contour never flickers and keeps the shape of an arc, of teeth,
## of a mark; captions and numbers are a steady cold white (Palette.GLITCH_PALE).
## Art bible §2: the static is the glitch's and psychosis' alone.
##
## The interface: a canvas that wears ui_material() (wear()) turns whatever it
## draws in KEY into static - the share of its alpha (a modulate's fade, a
## translucent fill) kept - and the anti-aliased edge of that drawing (an arc's,
## a polyline's, a flat box's border) into the steady white line: the contour
## needs no drawing of its own. A thin line (3 px and less) is all edge - a
## white line. KEY is never seen: a canvas that draws it without the material is
## a bug (StaticLook tests).
##
## The world: picture_material() - a picture's shape (its alpha) filled with
## static, its edge the white line, a dark rim outside it (it reads on a light
## tile, as the aim's white lines do); GLSL - the grain for every other shader of
## a glitch (the phantom's body, the Housekeeper's noise, holograms, neon, the
## monitors' ripple).
##
## The grain grows with psychosis (power: contrast and pace, 9 to 26 changes a
## second); set_power() moves every shared material. The breakdown's static is a
## calmer one (breakdown_material(): slower, softer, a band running down it), as
## the author's sheet asked; the screen's glitches off (§8н.15б) it is a steady
## white frame instead (PsychosisLoop).
##
## The materials are made once and shared: warm() draws each once at a run's
## start (engineering.md §7: a shader compiled in a fight costs a frame).
## No class_name: preload("res://art/static_look.gd").
extends RefCounted

## The colour a static material turns into static (pure green: worn by nothing
## else, and no signal's hue if a test reads it).
const KEY := Color(0.0, 1.0, 0.0)
## The static's white (its contour, its light grain) and its black.
const WHITE := Palette.GLITCH
const BLACK := Palette.GLITCH_DEEP
## The grain's cell, px of the 1600 x 900 screen.
const CELL := 2.0
## Psychosis at which the grain is at its harshest.
const POWER_TOP := 100.0
## The power at no psychosis: a calm grain still runs.
const POWER_FLOOR := 0.25
## The dark rim round the world's static (its alpha).
const BACKING := 0.7
const NAME_WARM := "StaticWarm"
const WARM_FRAMES := 2

## The grain: the static's hash and a grain at a cell and a time, harsher and
## faster with `power` (0..1). For every shader of the glitch.
const GLSL := """
float static_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}
// 0..1 at grain cell `at` (a whole number a cell), a band of light rolling down it.
float static_grain(vec2 at, float time, float harsh) {
	float n = static_hash(vec3(floor(at), floor(time * mix(9.0, 26.0, harsh))));
	return clamp(n + sin(at.y * 0.17 - time * mix(4.0, 11.0, harsh)) * 0.14 * harsh, 0.0, 1.0);
}
// The world's black and white, mostly white (a phantom's body, a glow): 0..1.
float static_world(float n, float harsh) {
	return clamp((n - 0.42) * mix(1.6, 3.0, harsh) + 0.5, 0.0, 1.0);
}
"""

const UI_CODE := """
shader_type canvas_item;
uniform float power : hint_range(0.0, 1.0) = 0.25;
// 1: the breakdown's static - slower, softer, a band running down it.
uniform float calm = 0.0;
uniform float cell = 2.0;
uniform vec3 white : source_color = vec3(0.9, 0.93, 0.98);
uniform vec3 black : source_color = vec3(0.025, 0.03, 0.045);
""" + GLSL + """
void fragment() {
	vec4 c = COLOR;
	// KEY (pure green), at any brightness and alpha: static.
	if (c.g > 0.004 && c.r < 0.15 * c.g && c.b < 0.15 * c.g) {
		// The 1600 x 900 screen's pixels, whatever the window.
		vec2 at = FRAGCOORD.xy * (900.0 * SCREEN_PIXEL_SIZE.y);
		float lines = 0.78 + 0.22 * step(0.5, fract(at.y / (2.0 * cell)));
		float w;
		if (calm > 0.5) {
			float n = static_hash(vec3(floor(at / cell), floor(TIME * 7.0)));
			float band = 0.5 + 0.5 * sin(at.y * 0.02 - TIME * 3.0);
			w = (0.3 + 0.45 * n + 0.12 * band) * lines;
		} else {
			float n = static_grain(at / cell, TIME, power);
			w = clamp((n - 0.5) * mix(0.55, 2.2, power) + 0.64, 0.12, 1.0) * lines;
		}
		// The anti-aliased edge (its alpha falls across a pixel): the steady line.
		float edge = fwidth(c.a);
		float contour = smoothstep(0.08, 0.3, edge) * (1.0 - calm);
		vec3 grain = mix(black, white, w);
		COLOR = vec4(mix(grain, white, contour) * c.g, mix(c.a, clamp(c.a + edge, 0.0, 1.0), contour));
	}
}
"""

## A billboard picture (Sprite3D's geometry, its modulate in COLOR): its shape
## static, its edge the white line, a dark rim outside; over everything (the
## mark over the hero).
const PICTURE_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float power : hint_range(0.0, 1.0) = 0.25;
uniform float cell = 2.0;
uniform float backing = 0.7;
uniform vec3 white : source_color = vec3(0.9, 0.93, 0.98);
uniform vec3 black : source_color = vec3(0.025, 0.03, 0.045);
""" + GLSL + """
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	float a = texture(picture, UV).a;
	// The picture blurred (a smaller mip): where the dark rim lies.
	float around = textureLod(picture, UV, 3.0).a;
	float edge = max(fwidth(a), 0.001);
	float contour = 1.0 - smoothstep(edge * 0.6, edge * 1.6, abs(a - 0.5));
	float inside = smoothstep(0.5, 0.6, a);
	vec2 at = FRAGCOORD.xy * (900.0 / VIEWPORT_SIZE.y);
	float w = static_world(static_grain(at / cell, TIME, power), power);
	vec3 colour = mix(mix(black, white, w), white, contour);
	float shown = max(inside, contour);
	float rim = smoothstep(0.02, 0.2, around) * (1.0 - shown) * backing;
	ALBEDO = mix(black, colour, shown);
	ALPHA = max(shown, rim) * COLOR.a;
}
"""

## A body (a mesh): static over it - full, or its white grains only over the
## body's own dark (`white_only`: a phantom, its red spot and eyes seen through) -
## and its silhouette the white line (where it turns away from the eye).
const BODY_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform float power : hint_range(0.0, 1.0) = 0.25;
uniform float cell = 2.0;
uniform float fill = 1.0;
uniform float white_only = 0.0;
// How far the surface turns from the eye (1 - |N.V|) where the line begins.
uniform float line = 0.62;
uniform vec3 white : source_color = vec3(0.9, 0.93, 0.98);
uniform vec3 black : source_color = vec3(0.025, 0.03, 0.045);
""" + GLSL + """
void fragment() {
	float turned = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float contour = smoothstep(line, line + 0.12, turned);
	vec2 at = FRAGCOORD.xy * (900.0 / VIEWPORT_SIZE.y);
	float w = static_world(static_grain(at / cell, TIME, power), power);
	ALBEDO = mix(mix(black, white, w), white, contour);
	ALPHA = clamp(max(contour, fill * mix(1.0, w, white_only)), 0.0, 1.0);
}
"""
## The phantom's body: its white grains over its own dark at this share.
const PHANTOM_FILL := 0.75
## «Рассинхрон» (rules §8яф.18, task 58): an enemy out of sync - torn bands of
## static running over its body (as over the Trio's in her change, §8г.17) in its
## silhouette's steady white line; `left` (an instance's: seconds it stays out)
## fades it over its last second. Not a phantom's whole sprinkle: bands that come
## and go, ten heights a metre, a new throw twelve times a second.
const DESYNC_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
instance uniform float left = 1.0;
uniform float power : hint_range(0.0, 1.0) = 0.6;
uniform float cell = 2.0;
uniform float bands = 10.0;
uniform float cover = 0.5;
uniform float line = 0.62;
uniform vec3 white : source_color = vec3(0.9, 0.93, 0.98);
uniform vec3 black : source_color = vec3(0.025, 0.03, 0.045);
""" + GLSL + """
varying float world_y;
void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float turned = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float contour = smoothstep(line, line + 0.12, turned);
	float tick = floor(TIME * 12.0);
	float band = step(1.0 - cover, static_hash(vec3(floor(world_y * bands), tick, 5.0)));
	vec2 at = FRAGCOORD.xy * (900.0 / VIEWPORT_SIZE.y);
	float w = static_world(static_grain(at / cell, TIME, power), power);
	ALBEDO = mix(mix(black, white, w), white, contour);
	ALPHA = clamp(max(contour, band * 0.9), 0.0, 1.0) * clamp(left, 0.0, 1.0);
}
"""

static var _ui: ShaderMaterial
static var _breakdown: ShaderMaterial
static var _body: ShaderMaterial
static var _phantom: ShaderMaterial
static var _body_shader: Shader
static var _desync: ShaderMaterial
static var _warmed: bool = false
static var _pictures: Dictionary[Texture2D, ShaderMaterial] = {}
static var _picture_shader: Shader
static var _power: float = POWER_FLOOR


## The interface's static: one material, shared by every canvas that wears it.
static func ui_material() -> ShaderMaterial:
	if _ui == null:
		_ui = _canvas_material(false)
	return _ui


## The breakdown's calmer static (PsychosisLoop's fill over the world).
static func breakdown_material() -> ShaderMaterial:
	if _breakdown == null:
		_breakdown = _canvas_material(true)
	return _breakdown


static func _canvas_material(calm: bool) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = UI_CODE
	var made := ShaderMaterial.new()
	made.shader = shader
	made.set_shader_parameter(&"calm", 1.0 if calm else 0.0)
	made.set_shader_parameter(&"power", _power)
	made.set_shader_parameter(&"cell", CELL)
	made.set_shader_parameter(&"white", WHITE)
	made.set_shader_parameter(&"black", BLACK)
	return made


## `canvas` draws its KEY as static from now on (a canvas with a material of its
## own keeps it: none of the game's static-drawing canvases has one).
static func wear(canvas: CanvasItem) -> void:
	if canvas != null and canvas.material == null:
		canvas.material = ui_material()


## True when `canvas` turns its KEY into static.
static func wears(canvas: CanvasItem) -> bool:
	return canvas != null and canvas.material != null and (canvas.material == _ui or canvas.material == _breakdown)


## The world's static of `texture`'s shape (one material a picture).
static func picture_material(texture: Texture2D) -> ShaderMaterial:
	if texture == null:
		return null
	if _pictures.has(texture):
		return _pictures[texture]
	if _picture_shader == null:
		_picture_shader = Shader.new()
		_picture_shader.code = PICTURE_CODE
	var made := ShaderMaterial.new()
	made.shader = _picture_shader
	made.set_shader_parameter(&"picture", texture)
	made.set_shader_parameter(&"power", _power)
	made.set_shader_parameter(&"cell", CELL)
	made.set_shader_parameter(&"backing", BACKING)
	made.set_shader_parameter(&"white", WHITE)
	made.set_shader_parameter(&"black", BLACK)
	_pictures[texture] = made
	return made


## A body in static (the fists' ball of an overclocked chamber next).
static func body_material() -> ShaderMaterial:
	if _body == null:
		_body = _body_made(1.0, false)
	return _body


## A phantom's body (rules §8в.12): its white grains over its own dark, its
## silhouette the white line; its red spot, eyes and outline the enemy's.
static func phantom_material() -> ShaderMaterial:
	if _phantom == null:
		_phantom = _body_made(PHANTOM_FILL, true)
	return _phantom


static func _body_made(fill: float, white_only: bool) -> ShaderMaterial:
	if _body_shader == null:
		_body_shader = Shader.new()
		_body_shader.code = BODY_CODE
	var made := ShaderMaterial.new()
	made.shader = _body_shader
	made.set_shader_parameter(&"power", _power)
	made.set_shader_parameter(&"cell", CELL)
	made.set_shader_parameter(&"fill", fill)
	made.set_shader_parameter(&"white_only", 1.0 if white_only else 0.0)
	made.set_shader_parameter(&"white", WHITE)
	made.set_shader_parameter(&"black", BLACK)
	return made


## «Рассинхрон»'s mark on an enemy's body (one material; its fade an instance's
## `left`: GeometryInstance3D.set_instance_shader_parameter).
static func desync_material() -> ShaderMaterial:
	if _desync == null:
		var shader := Shader.new()
		shader.code = DESYNC_CODE
		_desync = ShaderMaterial.new()
		_desync.shader = shader
		_desync.set_shader_parameter(&"cell", CELL)
		_desync.set_shader_parameter(&"white", WHITE)
		_desync.set_shader_parameter(&"black", BLACK)
	return _desync


## The grain's power at `psychosis` (0..100): calm at nought, harshest at the top.
static func power_of(psychosis: float) -> float:
	return lerpf(POWER_FLOOR, 1.0, clampf(psychosis / POWER_TOP, 0.0, 1.0))


## Every shared static at `psychosis`' power.
static func set_power(psychosis: float) -> void:
	var power := power_of(psychosis)
	if is_equal_approx(power, _power):
		return
	_power = power
	for made: ShaderMaterial in [_ui, _body, _phantom] + _pictures.values():
		if made != null:
			made.set_shader_parameter(&"power", power)


## The shared statics' power now.
static func power() -> float:
	return _power


## A run's start: each shared static drawn once, nearly unseen, for WARM_FRAMES
## frames under `parent` (a canvas layer's child and a sprite at `at`), so its
## shader is made before a fight needs it.
static func warm(parent: Node, at: Vector3, pictures: Array[Texture2D] = []) -> void:
	if _warmed or parent == null or not parent.is_inside_tree():
		return
	_warmed = true
	var holder := Node3D.new()
	holder.name = NAME_WARM
	parent.add_child(holder)
	var layer := CanvasLayer.new()
	layer.layer = -100
	holder.add_child(layer)
	for made: ShaderMaterial in [ui_material(), breakdown_material()]:
		var dot := ColorRect.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.size = Vector2(2.0, 2.0)
		dot.color = Color(KEY, 0.01)
		dot.material = made
		layer.add_child(dot)
	for made: ShaderMaterial in [body_material(), phantom_material(), desync_material()]:
		var ball := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.005
		sphere.height = 0.01
		sphere.radial_segments = 4
		sphere.rings = 2
		ball.mesh = sphere
		ball.material_override = made
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ball)
		ball.global_position = at
	for texture in pictures:
		var sprite := Sprite3D.new()
		sprite.texture = texture
		sprite.pixel_size = 0.0001
		sprite.modulate = Color(1.0, 1.0, 1.0, 0.01)
		sprite.material_override = picture_material(texture)
		holder.add_child(sprite)
		sprite.global_position = at
	var tree := parent.get_tree()
	for i in WARM_FRAMES:
		await tree.process_frame
	if is_instance_valid(holder):
		holder.queue_free()
