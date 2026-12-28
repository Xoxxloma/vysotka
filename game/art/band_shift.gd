## A phantom's look, «Плохой сигнал» (art bible §2): a dark faceted body cut across the trunk, the arms and the legs into
## bands that stand a little aside of one another, each cut a strip of running static; the whole head the same static, two
## eyes in it. A signal is somebody's: an enemy's (ENEMY) is a dark body, black-and-white static, red eyes and line; one of
## the hero's is its negative, told apart by its body: light, in a muted colour of its own (muted()), the static dark
## on it, the eyes and the line that colour whole. No static on the bands themselves. When its picture jumps (PhantomStutter) the bands
## are thrown further apart.
## The shift is the picture's: the body, its blows and its spot on the floor stay. The model comes cut
## (tools/models/phantom_bands.py): UV2 a band with the place in it and the band's side, TANGENT the limb's axis, COLOR the
## head's own axes. Every pass over the body - its mask, red line, silhouette behind a column, a hit's flash - wears the
## same shift (twin()).
## No class_name: preload("res://art/band_shift.gd").
extends RefCounted

const STATIC := preload("res://art/static_look.gd")

## The body's cold dark grey (a creep is black iron, the hero dark cloth in a teal line), its facets by its own light.
const BODY := Color(0.32, 0.345, 0.395)
const KEY_ENERGY := 0.85
## A cut's strip of static, px of the 1600 x 900 screen (a figure is about 110 px high there): two of the grain's cells.
const CUT_PX := 4.0
## How far a band stands aside, and how far a jump throws it (m).
const CALM := 0.03
const THROW := 0.09
const EYE_GLOW := 3.2
## An own signal's figure over the enemy's: its body's colour whole, its facets in clear steps, the shaded ones lit a
## little (an enemy's are dark), less of its static dark.
const OWN: Dictionary[StringName, Variant] = {
	&"keep_hue": 1.0,
	&"signal_glow": 0.0,
	&"key_color": Color(1.0, 0.95, 0.86),
	&"key_energy": 1.15,
	&"band_mid": 0.3,
	&"own_light": 0.17,
	&"grain_from": 0.36,
	&"eye_glow": 2.2,
}
## Its body's saturation and value to its colour's: muted, the hero is the first the eye finds.
const OWN_MUTED := Vector2(0.85, 0.75)
## Its static's dark: its own colour at this share.
const OWN_DARK := 0.16
## Whose signal: an enemy's; any other colour is its bearer's own.
const ENEMY := Palette.DANGER
## The silhouette's mark of the hero's ones (EnemyLine.passes_of; the hero 2, a column 4, an enemy 8).
const OWN_REF := 16
## The brightness of a dead one's cuts and head.
const DEAD_WHITE := 0.5
const SEED := &"band_seed"
## On a mesh: a jump's throw now (its share 0..1, the number of the jump).
const JOLT := &"band_jolt"
## On a mesh: SIGNAL its head runs; STILL it stands whole, its head dark (a breakdown); GONE the static stands, its eyes out.
const LIVE := &"band_live"
const SIGNAL := 1.0
const STILL := 0.0
const GONE := -1.0

const GLSL := """
instance uniform float band_seed = 0.0;
instance uniform float band_live = 1.0;
instance uniform vec2 band_jolt = vec2(0.0);
uniform float band_calm = 0.03;
uniform float band_throw = 0.13;
float band_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973) + 0.37);
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}
float band_offset(vec2 mark, float away) {
	if (abs(band_live) < 0.5) {
		return 0.0;
	}
	float way = band_hash(vec3(band_jolt.y, band_seed, 3.0)) < 0.5 ? -1.0 : 1.0;
	float far = mix(0.45, 1.0, band_hash(vec3(floor(mark.x), band_jolt.y, band_seed + 7.0)));
	return mark.y * (away + way * far * band_throw * band_jolt.x);
}
// Across the limb's own axis and the main camera's look (in the shadows' passes too), in the mesh's own space.
vec3 band_move(vec2 mark, vec3 axis, mat4 model, mat4 camera) {
	mat3 own = mat3(model);
	vec3 across = cross(normalize(own * axis), camera[2].xyz);
	across /= max(length(across), 0.4);
	return (across * band_offset(mark, band_calm)) * own / dot(own[0], own[0]);
}
"""
const MOVE := "VERTEX += band_move(UV2, TANGENT, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);"

## Large flat facets: the triangle's own normal in the toon's light.
const FACET := """
	vec3 round_normal = NORMAL;
	vec3 flat_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(flat_normal, round_normal) < 0.0 ? -flat_normal : flat_normal;
"""
## The toon's last lines on a phantom: the cuts and the head in one static, the eyes, over its grey.
const PAINT_UNIFORMS := """
uniform float cut_px = 4.0;
uniform float power = 0.25;
uniform float cell = 2.0;
uniform float eye_glow = 3.0;
uniform float dead_white = 0.5;
uniform float own_light = 0.0;
uniform float grain_from = 0.46;
uniform vec3 eye_at = vec3(0.14, 0.73, 0.8);
uniform float eye_size = 0.1;
uniform vec3 white : source_color = vec3(0.9, 0.93, 0.98);
uniform vec3 black : source_color = vec3(0.025, 0.03, 0.045);
uniform vec3 eyes : source_color = vec3(0.95, 0.13, 0.1);
"""
const PAINT := """
	float band = floor(UV2.x);
	float unit = VIEWPORT_SIZE.y / 900.0;
	float running = band_live > 0.5 ? TIME : 7.3;
	float w = smoothstep(grain_from, grain_from + 0.1, static_grain(FRAGCOORD.xy / unit / cell, running, power));
	vec3 grain = mix(black, white * (band_live < -0.5 ? dead_white : 1.0), w);
	if (band > 5.5 && band < 6.5) {
		EMISSION = abs(band_live) > 0.5 ? grain : black;
		float eye = length(vec3(abs(COLOR.r - 0.5), COLOR.gb) - eye_at);
		if (band_live > -0.5 && eye < eye_size * 1.6) {
			EMISSION = eye < eye_size ? eyes * eye_glow : black;
		}
		ALBEDO = vec3(0.0);
	} else if (!FRONT_FACING) {
		// The section a shift lays open: the cut's own static.
		EMISSION = grain;
		ALBEDO = vec3(0.0);
	} else {
		// The rim of the cup under each cut; at most a part of its band when a limb points at the eye.
		float place = 1.0 - fract(UV2.x) - 0.01;
		float step_px = max(length(vec2(dFdx(UV2.x), dFdy(UV2.x))), 1e-5);
		float wide = min(cut_px * unit, 0.4 / step_px);
		float cut = 1.0 - smoothstep(wide - 0.5, wide + 0.5, place / step_px);
		EMISSION = mix(EMISSION + ALBEDO * own_light, grain, cut);
		ALBEDO *= 1.0 - cut;
	}
"""
const FLASH_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 colour : source_color = vec4(1.0);
void fragment() {
	ALBEDO = colour.rgb;
	ALPHA = colour.a;
}
"""

## Whose signal -> its body.
static var _bodies: Dictionary[Color, ShaderMaterial] = {}
static var _dead: ShaderMaterial
static var _shaders: Dictionary[String, Shader] = {}
## A pass, a flash's flat colour -> its shifted twin.
static var _twins: Dictionary[Material, ShaderMaterial] = {}
static var _flashes: Dictionary[Color, ShaderMaterial] = {}


## The body of a phantom of `own` signal: the toon in its grey with the cuts and the head, then its mask and its line in
## `own`, all shifted.
static func body_material(own: Color = ENEMY) -> ShaderMaterial:
	if not _bodies.has(own):
		var made := _body_made(own)
		made.next_pass = twin(EnemyLine.passes() if own == ENEMY else EnemyLine.passes_of(own, OWN_REF))
		_bodies[own] = made
	return _bodies[own]


## Its body's: muted.
static func muted(own: Color) -> Color:
	return Color.from_hsv(own.h, own.s * OWN_MUTED.x, own.v * OWN_MUTED.y)


## The dead one's: no danger, no red line.
static func dead_material() -> ShaderMaterial:
	if _dead == null:
		_dead = _body_made(ENEMY)
	return _dead


static func _body_made(own: Color) -> ShaderMaterial:
	var code := ArtToon.TOON_SHADER.code
	code = code.replace("void fragment() {", PAINT_UNIFORMS + STATIC.GLSL + "void fragment() {" + FACET)
	code = code.replace("\tROUGHNESS = 1.0;", PAINT + "\tROUGHNESS = 1.0;")
	var made := ShaderMaterial.new()
	made.shader = _shifted(code)
	made.set_shader_parameter(&"use_texture", false)
	made.set_shader_parameter(&"albedo_color", BODY)
	made.set_shader_parameter(&"key_energy", KEY_ENERGY)
	made.set_shader_parameter(&"cut_px", CUT_PX)
	made.set_shader_parameter(&"eye_glow", EYE_GLOW)
	made.set_shader_parameter(&"dead_white", DEAD_WHITE)
	made.set_shader_parameter(&"eyes", own)
	made.set_shader_parameter(&"white", STATIC.WHITE)
	made.set_shader_parameter(&"black", STATIC.BLACK)
	made.set_shader_parameter(&"cell", STATIC.CELL)
	made.set_shader_parameter(&"power", STATIC.power())
	if own != ENEMY:
		for key in OWN:
			made.set_shader_parameter(key, OWN[key])
		made.set_shader_parameter(&"albedo_color", muted(own))
		made.set_shader_parameter(&"eyes", own)
		made.set_shader_parameter(&"white", own)
		made.set_shader_parameter(&"black", Color(own * OWN_DARK, 1.0))
	_measure(made)
	return made


static func _measure(made: ShaderMaterial) -> void:
	made.set_shader_parameter(&"band_calm", CALM)
	made.set_shader_parameter(&"band_throw", THROW)


## Its head's grain at the shared statics' power (StaticLook.set_power).
static func set_power(power: float) -> void:
	var all: Array[ShaderMaterial] = _bodies.values()
	if _dead != null:
		all.append(_dead)
	for made in all:
		var now: float = made.get_shader_parameter(&"power")
		if not is_equal_approx(now, power):
			made.set_shader_parameter(&"power", power)


## `material` (and its next passes) with the bands' shift: one twin a material (one a colour for a flash's flat one), kept.
static func twin(material: Material) -> Material:
	if material == null:
		return null
	if material is BaseMaterial3D:
		return _flash((material as BaseMaterial3D).albedo_color)
	if _twins.has(material):
		return _twins[material]
	var source := material as ShaderMaterial
	var made := ShaderMaterial.new()
	made.shader = _shifted(source.shader.code)
	for uniform: Dictionary in source.shader.get_shader_uniform_list():
		var named: StringName = uniform["name"]
		made.set_shader_parameter(named, source.get_shader_parameter(named))
	_measure(made)
	made.render_priority = source.render_priority
	if source.next_pass != null:
		made.next_pass = twin(source.next_pass)
	_twins[material] = made
	return made


static func _flash(colour: Color) -> ShaderMaterial:
	if not _flashes.has(colour):
		var made := ShaderMaterial.new()
		made.shader = _shifted(FLASH_CODE)
		made.set_shader_parameter(&"colour", colour)
		_measure(made)
		_flashes[colour] = made
	return _flashes[colour]


static func _shifted(code: String) -> Shader:
	if not _shaders.has(code):
		var shader := Shader.new()
		if code.contains("void vertex() {"):
			shader.code = code.replace("void vertex() {", GLSL + "void vertex() {\n\t" + MOVE)
		else:
			shader.code = code.replace("void fragment() {", GLSL + "void vertex() {\n\t" + MOVE + "\n}\nvoid fragment() {")
		_shaders[code] = shader
	return _shaders[code]


## The meshes of `model` dressed in `own` signal, each phantom thrown by its own `own_seed`: its body's and its
## silhouette's copies.
static func dress(model: Node3D, own_seed: float, own: Color = ENEMY) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or SkinShell.is_shell(mesh):
			continue
		mesh.material_override = twin(SeeThrough.body_pass()) if SeeThrough.is_copy(mesh) else body_material(own)
		mesh.set_instance_shader_parameter(SEED, own_seed)
		out.append(mesh)
	return out


## Every mesh of `meshes` at `live` (SIGNAL, STILL, GONE).
static func set_live(meshes: Array[MeshInstance3D], live: float) -> void:
	for mesh in meshes:
		if is_instance_valid(mesh):
			mesh.set_instance_shader_parameter(LIVE, live)


## The bands of `meshes` thrown by `share` (0: back in their places), each jump of its own `number`.
static func jolt(meshes: Array[MeshInstance3D], share: float, number: int) -> void:
	for mesh in meshes:
		if is_instance_valid(mesh):
			mesh.set_instance_shader_parameter(JOLT, Vector2(share, float(number % 997)))
