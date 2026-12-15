## Rules §8як.11 (the author, on the critic's proposal; the spirit of the hero's
## see-through silhouette, §8яд.5г, the stencil of 4.7): what is behind a column
## shows through it, the column itself unchanged.
## - A column writes COLUMN_REF in the stencil where it is drawn (column_mask(),
##   its meshes' overlay: COLUMN_MASK_PRIORITY, before the hero's mask).
## - An enemy's warning on the floor (Telegraph: every zone, ring and path; the
##   red warnings of their own, zone_pass_of()) gets a second pass with no depth
##   test, only on the column's pixels and only where the column is nearer than
##   the zone (the part of it in front of the column is drawn once): its fill
##   paler, its rim the full red.
## - An enemy behind a column: a red silhouette there (body copies of its model,
##   add_body_copies(): as the hero's x-ray copies).
## The hero in front of a column writes his own mask over it (HeroLook, 2): no
## red on him; his teal lines after the red (RED_PRIORITY under his line's).
class_name SeeThrough
extends RefCounted

const COLUMN_REF := 4
const COLUMN_MASK_PRIORITY := 115
const RED_PRIORITY := 117
## The zone's fill behind a column, of its own alpha; its rim (an alpha of
## RIM_FROM and over) as it is.
const FILL_SCALE := 0.8
const RIM_FROM := 0.6
const BODY_COLOR := Color(Palette.DANGER, 0.85)
## The suffix of an enemy's body copies (the tools and the tests pass over
## meshes named so, as over the hero's x-ray).
const COPY_SUFFIX := "BehindXray"

const COLUMN_MASK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
stencil_mode write, compare_always, 4;
void vertex() {
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	// A hair nearer than the column drawn (a reversed depth): its own pixels pass.
	POSITION.z += 0.0002 * POSITION.w;
}
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
"""
const ZONE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled;
stencil_mode read, compare_equal, 4;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform float fill_scale = 0.8;
uniform float rim_from = 0.6;
uniform bool use_color = false;
uniform vec4 color : source_color = vec4(0.95, 0.13, 0.1, 0.5);
void fragment() {
	// Forward+ keeps a reversed depth: the column nearer than the zone here.
	float scene = texture(depth_texture, SCREEN_UV).r;
	if (scene <= FRAGCOORD.z + 0.00002) {
		discard;
	}
	vec4 own = use_color ? color : COLOR;
	ALBEDO = own.rgb;
	ALPHA = own.a >= rim_from ? own.a : own.a * fill_scale;
}
"""
const BODY_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_back, shadows_disabled;
stencil_mode read, compare_equal, 4;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec4 color : source_color = vec4(0.95, 0.13, 0.1, 0.85);
void fragment() {
	float scene = texture(depth_texture, SCREEN_UV).r;
	if (scene <= FRAGCOORD.z + 0.00002) {
		discard;
	}
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	ALBEDO = color.rgb;
	ALPHA = color.a * (0.45 + 0.55 * rim);
}
"""

static var _column_mask: ShaderMaterial
static var _zone_pass: ShaderMaterial
static var _body_pass: ShaderMaterial
static var _shaders: Dictionary = {}


static func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		var shader := Shader.new()
		shader.code = code
		_shaders[code] = shader
	return _shaders[code]


## The column's stencil mark (one for every column).
static func column_mask() -> ShaderMaterial:
	if _column_mask == null:
		_column_mask = ShaderMaterial.new()
		_column_mask.shader = _shader(COLUMN_MASK_SHADER)
		_column_mask.render_priority = COLUMN_MASK_PRIORITY
	return _column_mask


## The meshes of a column (`root`'s) marked: their overlay the column's mask.
static func mark_column(root: Node3D) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = column_mask()
	if root is MeshInstance3D:
		(root as MeshInstance3D).material_overlay = column_mask()


## The second pass of a warning drawn in vertex colours (Telegraph).
static func zone_pass() -> ShaderMaterial:
	if _zone_pass == null:
		_zone_pass = ShaderMaterial.new()
		_zone_pass.shader = _shader(ZONE_SHADER)
		_zone_pass.render_priority = RED_PRIORITY
		_zone_pass.set_shader_parameter(&"fill_scale", FILL_SCALE)
		_zone_pass.set_shader_parameter(&"rim_from", RIM_FROM)
	return _zone_pass


## The second pass of a warning of one colour `colour` (its own material's).
static func zone_pass_of(colour: Color) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = _shader(ZONE_SHADER)
	made.render_priority = RED_PRIORITY
	made.set_shader_parameter(&"fill_scale", FILL_SCALE)
	made.set_shader_parameter(&"rim_from", RIM_FROM)
	made.set_shader_parameter(&"use_color", true)
	made.set_shader_parameter(&"color", colour)
	return made


## A red warning of its own (not a Telegraph: the Brigade's star and chain, a
## beam, a spawn mark) seen through a column too, in `colour`.
static func show_through(material: Material, colour: Color) -> void:
	chain(material, zone_pass_of(colour))


## `pass` at the end of `material`'s chain of passes (once).
static func chain(material: Material, extra: Material) -> void:
	if material == null or extra == null:
		return
	var at := material
	while at.next_pass != null:
		if at.next_pass == extra:
			return
		at = at.next_pass
	at.next_pass = extra


## The enemy's silhouette behind a column (one for every enemy).
static func body_pass() -> ShaderMaterial:
	if _body_pass == null:
		_body_pass = ShaderMaterial.new()
		_body_pass.shader = _shader(BODY_SHADER)
		_body_pass.render_priority = RED_PRIORITY
		_body_pass.set_shader_parameter(&"color", BODY_COLOR)
	return _body_pass


## True for a see-through copy (add_body_copies()'s, and the hero's x-ray ghost):
## a look laid over an enemy's meshes passes over these - task 30.2: a shock
## worker's growing red on its copies drew its body again over itself, the
## doubled red the author took for the red seen through a column.
static func is_copy(node: Node) -> bool:
	return node != null and String(node.name).ends_with("Xray")


## The copies of add_body_copies() off `model` (the enemy died).
static func drop_body_copies(model: Node3D) -> void:
	if model == null:
		return
	for node in model.find_children("*" + COPY_SUFFIX, "MeshInstance3D", true, false):
		node.queue_free()


## An enemy's `model`: a copy of each of its meshes on the same skeleton, drawn
## only behind a column (body_pass); the copies made once.
static func add_body_copies(model: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if model == null:
		return out
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if String(mesh.name).ends_with("Xray") or mesh.mesh == null:
			continue
		var copy := mesh.duplicate() as MeshInstance3D
		copy.name = "%s%s" % [mesh.name, COPY_SUFFIX]
		copy.material_override = body_pass()
		copy.material_overlay = null
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for child in copy.get_children():
			child.queue_free()
		mesh.get_parent().add_child(copy)
		copy.transform = mesh.transform
		out.append(copy)
	return out
