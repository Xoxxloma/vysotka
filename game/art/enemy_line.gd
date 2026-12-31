## An enemy's red outline as the hero's (§8яд.5г, §8як.13; art bible §2): MASK_SHADER marks every enemy's pixels REF, then
## LINE_SHADER draws an inverted hull only off the mask - the line never crosses its own body nor another enemy's.
## Put on by CharacterVisual, again by ArtToon after a mode's change.
class_name EnemyLine
extends RefCounted

const REF := 8
## Draw order: column mark 115 < masks 116 < red through a column 117 < this line 118 < the hero's teal line 119, x-ray 120.
const MASK_PRIORITY := 116
const LINE_PRIORITY := 118
const COLOR := Palette.DANGER
const WIDTH_PX := HeroLook.OUTLINE_PX
const MASK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
stencil_mode write, compare_always, 8;
void vertex() {
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	// A hair nearer than its drawn body (a reversed depth): every pixel of it passes.
	POSITION.z += 0.0004 * POSITION.w;
}
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
"""
const LINE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled;
stencil_mode read, compare_not_equal, 8;
uniform vec4 line_color : source_color = vec4(0.95, 0.13, 0.1, 1.0);
uniform float width_px = 2.0;
void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 view_normal = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec2 on_screen = (PROJECTION_MATRIX * vec4(view_normal, 0.0)).xy * VIEWPORT_SIZE;
	float length_px = length(on_screen);
	if (length_px > 1e-5) {
		clip.xy += on_screen / length_px * width_px * 2.0 / VIEWPORT_SIZE * clip.w;
	}
	POSITION = clip;
}
void fragment() {
	ALBEDO = line_color.rgb;
	ALPHA = line_color.a;
}
"""

static var _passes: ShaderMaterial
## A toon's lined copy (every enemy of the model alike) is kept in the toon's
## metadata (as ArtToon keeps a toon in its source's): it goes with the model.
const META_LINED := &"enemy_lined"
## The toons lined (their ids) -> the toon, weak (held, every toon and copy met stayed for the run with
## its pictures) - for drop() to put each back.
static var _lined: Dictionary = {}
## The cache's size at its last sweep of the gone ones.
static var _swept_at: int = 16


## Its mask then its line, one for every enemy.
static func passes() -> ShaderMaterial:
	if _passes == null:
		_passes = passes_of(COLOR, REF)
	return _passes


## The same pair for a figure that is no enemy: its line in `colour`, its pixels marked `ref`. The caller keeps it.
static func passes_of(colour: Color, ref: int) -> ShaderMaterial:
	var made := _pass(MASK_SHADER, ref, MASK_PRIORITY)
	var line := _pass(LINE_SHADER, ref, LINE_PRIORITY)
	line.set_shader_parameter(&"line_color", colour)
	line.set_shader_parameter(&"width_px", WIDTH_PX)
	made.next_pass = line
	return made


static func _pass(code: String, ref: int, priority: int) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = Shader.new()
	made.shader.code = code.replace(", %d;" % REF, ", %d;" % ref)
	made.render_priority = priority
	return made


## `material` (a toon) lined: its copy with no ink inside, then passes(); made
## once a toon, its key light kept by ArtToon (adopt). Anything else as it is.
static func lined(material: Material) -> Material:
	var toon := material as ShaderMaterial
	if toon == null or toon.shader != ArtToon.TOON_SHADER:
		return material
	if toon.next_pass == passes():
		return toon
	if toon.has_meta(META_LINED):
		return toon.get_meta(META_LINED)
	var copy := toon.duplicate() as ShaderMaterial
	copy.set_shader_parameter(&"ink_rim", 0.0)
	copy.set_shader_parameter(&"ink_lines", 0.0)
	copy.next_pass = passes()
	ArtToon.adopt(copy)
	toon.set_meta(META_LINED, copy)
	if _lined.size() >= _swept_at * 2:
		for key: int in _lined.keys():
			if (_lined[key] as WeakRef).get_ref() == null:
				_lined.erase(key)
		_swept_at = maxi(_lined.size(), 16)
	_lined[toon.get_instance_id()] = weakref(toon)
	return copy


## The toons lined and still there.
static func toons() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for ref: WeakRef in _lined.values():
		var toon := ref.get_ref() as ShaderMaterial
		if toon != null:
			out.append(toon)
	return out


## An enemy's `model` lined (its meshes but the see-through copies): every
## surface its toon's lined copy. Kept on it for ArtToon to put back after a mode.
static func apply(model: Node3D) -> void:
	if model == null:
		return
	model.set_meta(ArtToon.META_AFTER, Callable(EnemyLine, &"apply"))
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or String(mesh.name).ends_with("Xray"):
			continue
		if mesh.material_override != null:
			mesh.material_override = lined(mesh.material_override)
			continue
		for surface in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(surface, lined(mesh.get_active_material(surface)))


## The dead are no danger (as §8як.11's copies): `model` back to its toons
## without the line, and no more after a mode's change.
static func drop(model: Node3D) -> void:
	if model == null:
		return
	model.remove_meta(ArtToon.META_AFTER)
	var back := {}
	for toon in toons():
		back[toon.get_meta(META_LINED)] = toon
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or String(mesh.name).ends_with("Xray"):
			continue
		if back.has(mesh.material_override):
			mesh.material_override = back[mesh.material_override]
			continue
		for surface in mesh.mesh.get_surface_count():
			var worn := mesh.get_surface_override_material(surface)
			if back.has(worn):
				mesh.set_surface_override_material(surface, back[worn])


## True when `model` is lined (every toon surface of it).
static func is_lined(model: Node3D) -> bool:
	if model == null:
		return false
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or String(mesh.name).ends_with("Xray"):
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER and toon.next_pass != passes():
				return false
	return true
