## How the hero is found in a crowd (art bible §2, §8яд.5г, §8яд.7): his x-ray through bodies, his silhouette
## line, a bright spot, the ring and the aim's arrow under his feet; none of it calm in the shelter (§8к.7, §8к.10).
extends CharacterVisual

## The hero is never lost in a crowd: where a body stands between him and the camera, his
## silhouette shows through in teal (art bible §2), over the floor's red telegraphs too. A copy
## of each mesh with XRAY_SHADER, drawn only where the scene's depth is nearer than his body and
## (§8яд.5г) not on his own pixels (MASK_REF), so his own parts never lay teal over him.
const XRAY_COLOR := Color(Palette.HERO, 0.9)
const XRAY_PRIORITY := 120
## The x-ray drawn only over his floor by this much (metres).
const XRAY_FLOOR := 0.01
## A floor over his head: no x-ray at all.
const XRAY_NONE := 1000.0
const XRAY_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_back, shadows_disabled;
stencil_mode read, compare_not_equal, 2;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec4 color : source_color = vec4(0.32, 0.78, 0.76, 0.75);
// The floor he stands on (the world's y): what is under it is the floor's to hide.
uniform float floor_y = -1000.0;
void fragment() {
	// The plan 26 A1 sheet: a foot dipping under the floor flickered teal through
	// it - never drawn under his own floor.
	if ((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y < floor_y) {
		discard;
	}
	// Forward+ keeps a reversed depth: nearer is larger. Something nearer than his
	// body here hides him: only there the silhouette is drawn.
	float scene = texture(depth_texture, SCREEN_UV).r;
	if (scene <= FRAGCOORD.z + 0.00002) {
		discard;
	}
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	ALBEDO = color.rgb;
	ALPHA = color.a * (0.55 + 0.45 * rim);
}
"""
## §8яд.5г: in a fight a thin teal line round his silhouette only, no ink inside. His toon is
## followed by MASK_SHADER (his pixels in the stencil, MASK_REF is his alone), then OUTLINE_SHADER,
## an inverted hull OUTLINE_PX wide drawn off his mask, so the line never crosses his body. Both
## in the transparent pass, under the x-ray, over the floor's telegraphs.
const MASK_REF := 2
## §8як.11: under SeeThrough's 117, so the red seen through a column lies after his mask and
## never on his body, and under his line.
const MASK_PRIORITY := 116
const OUTLINE_PRIORITY := 119
const OUTLINE_COLOR := Palette.HERO
const OUTLINE_PX := 2.0
const MASK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
stencil_mode write, compare_always, 2;
void vertex() {
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	// A hair nearer than his drawn body (a reversed depth: nearer is larger), so
	// every pixel of his passes and is marked.
	POSITION.z += 0.0004 * POSITION.w;
}
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
"""
const OUTLINE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled;
stencil_mode read, compare_not_equal, 2;
uniform vec4 line_color : source_color = vec4(0.32, 0.78, 0.76, 1.0);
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
## §8яд.5г: under his feet a thin sharp teal ring with a dark edge (RING_*) and the aim's arrow,
## a small flat triangle at the ring (ARROW_*). The soft spot stays made, hidden.
const RING_RADIUS := 0.62
const RING_WIDTH := 0.05
const RING_EDGE := 0.11
const RING_HEIGHT := 0.03
const RING_EDGE_COLOR := Color(0.02, 0.03, 0.04)
const ARROW_FROM := 0.68
const ARROW_LENGTH := 0.26
const ARROW_WIDTH := 0.2
const ARROW_EDGE := 0.035
const RING_NAME := "HeroRing"
## §8яд.7: the ring and its arrow over the enemies' red telegraphs - in a blow's zone he must see
## where he stands, and red laid over the ring would turn it red-brown. Drawn after the telegraphs
## (priority 0) and under the punches' flashes (PunchMarks, 20), depth test kept. On the characters'
## layer so the floor's decals (cull mask 1) tint none of it.
const RING_PRIORITY := 10
const RING_LAYERS := 1 << (CHARACTER_LAYER - 1)
## His spot is larger and brighter than an enemy's: he is found in the crowd by it.
const HERO_SPOT_RADIUS := 1.0
const HERO_SPOT_STRENGTH := 0.85
const HERO_SPOT_GLOW := 1.4

var _xray: Array[MeshInstance3D] = []
## Their one material (its floor_y follows his floor: _xray_on_floor).
var _xray_material: ShaderMaterial
## §8к.10: calm he wears no outline. His meshes -> what they wore in a fight ([material_override,
## then each surface's]) while they wear ink-less copies; those copies, made once (toon -> copy).
var _inked: Dictionary = {}
var _uninked: Dictionary = {}
## §8яд.5г: his toons' copies with the silhouette line (his toon -> its copy).
var _lined: Dictionary = {}
static var _mask: ShaderMaterial
var _ring: MeshInstance3D


func _ready() -> void:
	spot_radius = maxf(spot_radius, HERO_SPOT_RADIUS)
	spot_strength = maxf(spot_strength, HERO_SPOT_STRENGTH)
	spot_glow = maxf(spot_glow, HERO_SPOT_GLOW)
	super._ready()
	_build_xray()
	_build_ring()
	# §8яд.5г: in a fight his silhouette line from the start.
	_set_outline(true)


## His x-ray drawn only over the floor he stands on; none of it as he leaves through a doorway - the wall hides him.
func _xray_on_floor() -> void:
	if _xray_material == null or host == null:
		return
	var hero := host as Hero
	var leaving := hero != null and hero.way_out.is_on()
	_xray_material.set_shader_parameter(&"floor_y", XRAY_NONE if leaving else host.global_position.y + XRAY_FLOOR)


## Rules §8к.7 (the shelter): no teal spot or ring under him, no aim arrow on the floor (no fight to aim in);
## §8к.10: no outline. Back as they were in a fight room.
func _calm_marks(on: bool) -> void:
	if spot != null:
		spot.visible = not on and _ring == null
	if _ring != null:
		_ring.visible = not on
	_show_arrow(not on)
	_set_outline(not on)


## Rules §8к.10: in the shelter no teal outline on him - no line, no inner ink (as the allies,
## §8к.6) and no teal silhouette. §8яд.5г: in a fight his silhouette line (_lined_copy) and the
## x-ray only where something not his hides him. The teal of his lenses and drum is paint and
## stays. His toon materials are shared with the crowd; he wears copies, so a hero freed calm (a
## test) does not leave the next one without his look.
func _set_outline(on: bool) -> void:
	for ghost in _xray:
		ghost.visible = on
	if not has_model():
		return
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or _xray.has(mesh):
			continue
		if not _inked.has(mesh):
			var kept: Array = [mesh.material_override]
			for surface in mesh.mesh.get_surface_count():
				kept.append(mesh.get_surface_override_material(surface))
			_inked[mesh] = kept
		var worn: Array = _inked[mesh]
		var whole: Material = worn[0]
		mesh.material_override = _lined_copy(whole) if on else _without_ink(whole)
		for surface in mesh.mesh.get_surface_count():
			var material: Material = worn[surface + 1] if surface + 1 < worn.size() else null
			mesh.set_surface_override_material(surface, _lined_copy(material) if on else _without_ink(material))
	if not Tuning.value_changed.is_connected(_on_tuning):
		Tuning.value_changed.connect(_on_tuning)


## His toon material without its ink line and inner ink (its copy, made once);
## anything else as it is. The figures' key light as it is now.
func _without_ink(material: Material) -> Material:
	var toon := material as ShaderMaterial
	if toon == null or toon.shader != ArtToon.TOON_SHADER:
		return material
	if not _uninked.has(toon):
		var copy := toon.duplicate() as ShaderMaterial
		copy.next_pass = null
		copy.set_shader_parameter(&"ink_rim", 0.0)
		_uninked[toon] = copy
	var bare: ShaderMaterial = _uninked[toon]
	bare.set_shader_parameter(&"key_energy", Tuning.f(ArtToon.KEY_ENERGY_KEY, ArtToon.KEY_ENERGY))
	return bare


## §8яд.5г: his toon material with the silhouette line - no ink inside (no inner
## edges, no strokes of the paint), then his mask, then the line (its copy, made
## once); anything else as it is.
func _lined_copy(material: Material) -> Material:
	var toon := material as ShaderMaterial
	if toon == null or toon.shader != ArtToon.TOON_SHADER:
		return material
	if not _lined.has(toon):
		var copy := toon.duplicate() as ShaderMaterial
		copy.set_shader_parameter(&"ink_rim", 0.0)
		copy.set_shader_parameter(&"ink_lines", 0.0)
		copy.next_pass = silhouette_passes()
		_lined[toon] = copy
	var lined: ShaderMaterial = _lined[toon]
	lined.set_shader_parameter(&"key_energy", Tuning.f(ArtToon.KEY_ENERGY_KEY, ArtToon.KEY_ENERGY))
	return lined


## His mask then his line (MASK_SHADER -> OUTLINE_SHADER), made once for every hero.
static func silhouette_passes() -> ShaderMaterial:
	if _mask == null:
		var mask_shader := Shader.new()
		mask_shader.code = MASK_SHADER
		_mask = ShaderMaterial.new()
		_mask.shader = mask_shader
		_mask.render_priority = MASK_PRIORITY
		var line_shader := Shader.new()
		line_shader.code = OUTLINE_SHADER
		var line := ShaderMaterial.new()
		line.shader = line_shader
		line.render_priority = OUTLINE_PRIORITY
		line.set_shader_parameter(&"line_color", OUTLINE_COLOR)
		line.set_shader_parameter(&"width_px", OUTLINE_PX)
		_mask.next_pass = line
	return _mask


## The figures' key (light/figure_key, F1) live on his copies too.
func _on_tuning(key: StringName, value: float) -> void:
	if key == ArtToon.KEY_ENERGY_KEY:
		for copy: ShaderMaterial in _uninked.values() + _lined.values():
			copy.set_shader_parameter(&"key_energy", value)


## §8к.10: his outline drawn now - the ink line on his toon materials and his
## see-through silhouette shown.
func is_outlined() -> bool:
	if not has_model():
		return false
	for ghost in _xray:
		if not ghost.visible:
			return false
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or _xray.has(mesh):
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER and toon.next_pass != silhouette_passes():
				return false
	return true


func _show_arrow(shown: bool) -> void:
	var arrow := host.get_node_or_null(DashVanish.ARROW) as Node3D if host != null else null
	if arrow != null:
		arrow.visible = shown


## The silhouette through the crowd: a copy of every mesh of the model, on the
## same skeleton, drawn only where something hides him.
func _build_xray() -> void:
	if not has_model():
		return
	var shader := Shader.new()
	shader.code = XRAY_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"color", XRAY_COLOR)
	material.render_priority = XRAY_PRIORITY
	_xray_material = material
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var ghost := mesh.duplicate() as MeshInstance3D
		ghost.name = "%sXray" % mesh.name
		ghost.material_override = material
		ghost.material_overlay = null
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.get_parent().add_child(ghost)
		ghost.transform = mesh.transform
		_xray.append(ghost)


## §8яд.5г: the ring under his feet (with his model: the capsule keeps its spot-less look and the
## old arrow) and the aim's arrow at it; the spot hidden.
func _build_ring() -> void:
	if not has_model() or host == null:
		return
	_ring = MeshInstance3D.new()
	_ring.name = RING_NAME
	var mesh := ArrayMesh.new()
	_add_band(mesh, RING_EDGE, 0.0, _flat_material(RING_EDGE_COLOR, RING_PRIORITY))
	_add_band(mesh, RING_WIDTH, 0.004, _flat_material(Palette.HERO, RING_PRIORITY + 1))
	_ring.mesh = mesh
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.layers = RING_LAYERS
	_ring.position = Vector3(0.0, RING_HEIGHT, 0.0)
	# Under the host a frame later (its children are still being set up) by the look's own call:
	# freed before it, the call goes with it and the ring is freed too (PREDELETE), not orphaned.
	_attach_ring.call_deferred()
	if spot != null:
		spot.visible = false
	var arrow := host.get_node_or_null(DashVanish.ARROW) as MeshInstance3D
	if arrow != null:
		var tip := ArrayMesh.new()
		_add_arrow(tip, ARROW_EDGE, 0.0, _flat_material(RING_EDGE_COLOR, RING_PRIORITY))
		_add_arrow(tip, 0.0, 0.006, _flat_material(Palette.HERO, RING_PRIORITY + 1))
		arrow.mesh = tip
		arrow.material_override = null
		arrow.layers = RING_LAYERS
		arrow.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, RING_HEIGHT + 0.005, 0.0))


func _attach_ring() -> void:
	if is_instance_valid(_ring) and _ring.get_parent() == null and is_instance_valid(host) \
			and not host.is_queued_for_deletion():
		host.add_child(_ring)


func _notification(what: int) -> void:
	# Freed before its ring was under the host: the ring too (no one else has it).
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ring) and _ring.get_parent() == null:
		_ring.free()
		_ring = null


## The ring under his feet (tests); null without his model.
func ring() -> MeshInstance3D:
	return _ring


## A flat unshaded colour in the transparent pass at `priority` (RING_PRIORITY:
## over the telegraphs), solid (alpha 1), the depth test kept.
static func _flat_material(colour: Color, priority: int) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(colour, 1.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = priority
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


## A flat band round his feet, `width` wide at RING_RADIUS, `lift` over the ring.
static func _add_band(mesh: ArrayMesh, width: float, lift: float, material: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 96
	for step in steps:
		var a := TAU * float(step) / float(steps)
		var b := TAU * float(step + 1) / float(steps)
		var inner_a := Vector3(cos(a), 0.0, sin(a)) * (RING_RADIUS - width * 0.5) + Vector3(0.0, lift, 0.0)
		var outer_a := Vector3(cos(a), 0.0, sin(a)) * (RING_RADIUS + width * 0.5) + Vector3(0.0, lift, 0.0)
		var inner_b := Vector3(cos(b), 0.0, sin(b)) * (RING_RADIUS - width * 0.5) + Vector3(0.0, lift, 0.0)
		var outer_b := Vector3(cos(b), 0.0, sin(b)) * (RING_RADIUS + width * 0.5) + Vector3(0.0, lift, 0.0)
		for corner: Vector3 in [inner_a, outer_a, outer_b, inner_a, outer_b, inner_b]:
			tool.add_vertex(corner)
	tool.set_material(material)
	tool.commit(mesh)


## A flat triangle at the ring, its tip ARROW_LENGTH out along -Z (the aim's
## forward on AimPivot), grown by `grow` (its dark edge), `lift` over the floor.
static func _add_arrow(mesh: ArrayMesh, grow: float, lift: float, material: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3(0.0, lift, 0.0)
	tool.add_vertex(Vector3(ARROW_WIDTH * 0.5 + grow, 0.0, -(ARROW_FROM - grow)) + up)
	tool.add_vertex(Vector3(0.0, 0.0, -(ARROW_FROM + ARROW_LENGTH + grow * 1.6)) + up)
	tool.add_vertex(Vector3(-ARROW_WIDTH * 0.5 - grow, 0.0, -(ARROW_FROM - grow)) + up)
	tool.set_material(material)
	tool.commit(mesh)


## The copies that draw his silhouette through the crowd.
func xray_meshes() -> Array[MeshInstance3D]:
	return _xray
