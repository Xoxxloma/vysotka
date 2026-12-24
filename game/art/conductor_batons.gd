## The Conductor's six batons (tools/models/conductor_arms.py): each one's upper third burns or is dark - the fight's
## first sign: they burn - he is dangerous, they are out - hit him. The burning part is a little thicker than the
## stick, brighter to its end, a faint narrow glow along it: no ball at the end, it stays a baton. No red line on a
## baton: one that is out must read dark. The order of the six: conductor_arms.gd's.
extends RefCounted

const LETTERS := "LR"
## The burning part: its thickness x the dark one's - about two pixels of the game's screen, grown out of the stick
## with no step; the glow's width along it (m of his file), how far it goes past the part's ends (its lengths), its
## strength.
const BURN_WIDTH := 1.6
const GLOW_WIDTH := 0.055
const GLOW_LONG := 1.5
const GLOW_STRENGTH := 0.45
## The burning part's length in his file (tools/models/conductor.py's TIP_LEN).
const BURN_LENGTH := 0.2
const BURN_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 color : source_color;
uniform float width = 1.6;
varying float along;
void vertex() {
	along = clamp(VERTEX.y / 0.2, 0.0, 1.0);
	VERTEX.xz *= mix(1.0, width, smoothstep(0.0, 0.5, along));
}
void fragment() {
	// Red to its very end: a paler tip would be lost on the light floor.
	ALBEDO = mix(color.rgb * 0.45, color.rgb * 1.15, smoothstep(0.0, 0.7, along));
}
"""
## A strip along the baton, turned round it to the eye.
const GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color;
void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 across = cross(MODEL_MATRIX[1].xyz, INV_VIEW_MATRIX[3].xyz - centre);
	across = across / max(length(across), 0.0001) * length(MODEL_MATRIX[0].xyz);
	vec3 at = centre + MODEL_MATRIX[1].xyz * VERTEX.y + across * VERTEX.x;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}
void fragment() {
	vec2 off = abs(UV * 2.0 - 1.0);
	float side = 1.0 - off.x;
	ALBEDO = color.rgb;
	ALPHA = color.a * side * side * (1.0 - smoothstep(0.1, 1.0, off.y));
}
"""
const ROD_OUT := Color(0.2, 0.2, 0.215)
const TIP_OUT := Color(0.045, 0.045, 0.05)
## The broken half of the last baton: its length (m), how it falls (s, m).
const STUMP := 0.45
const SHARD_SEC := 0.5

var rods: Array[MeshInstance3D] = []
var tips: Array[MeshInstance3D] = []
var glows: Array[MeshInstance3D] = []
var lit: Array[bool] = []

## The batons' materials, made once and kept (docs/engineering.md §11.1).
static var _materials: Dictionary[StringName, Material] = {}
static var _strip: QuadMesh


## The batons of `model` (his scene); false without the six.
func build(model: Node3D, pairs: Array[String], layers: int) -> bool:
	for pair in pairs:
		for letter in LETTERS:
			var rod := model.find_child("Baton" + pair + letter, true, false) as MeshInstance3D
			var tip := model.find_child("Tip" + pair + letter, true, false) as MeshInstance3D
			if rod == null or tip == null:
				return false
			rod.material_override = _material(&"rod")
			rods.append(rod)
			tips.append(tip)
			glows.append(_glow(tip, layers))
	return true


func show_lit(burning: Array[bool]) -> void:
	lit = burning.duplicate()
	for index in tips.size():
		tips[index].material_override = _material(&"light" if lit[index] else &"out")
		glows[index].visible = lit[index]


## The baton `index` snaps: its end falls, the stump stays in the hand.
func snap(index: int) -> void:
	if index >= rods.size() or not rods[index].is_inside_tree():
		return
	var rod := rods[index]
	var shard := MeshInstance3D.new()
	var stick := CylinderMesh.new()
	stick.top_radius = 0.007
	stick.bottom_radius = 0.008
	stick.height = 0.2
	stick.radial_segments = 6
	stick.material = _material(&"rod")
	shard.mesh = stick
	shard.layers = rod.layers
	shard.top_level = true
	rod.add_child(shard)
	shard.global_transform = rod.global_transform.translated_local(Vector3(0.0, 0.38, 0.0))
	tips[index].visible = false
	rod.scale.y = STUMP
	var fall := shard.create_tween().set_parallel()
	fall.tween_property(shard, ^"global_position:y", 0.02, SHARD_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(shard, ^"rotation:z", shard.rotation.z + TAU, SHARD_SEC)


func _glow(tip: MeshInstance3D, layers: int) -> MeshInstance3D:
	if _strip == null:
		_strip = QuadMesh.new()
	var glow := MeshInstance3D.new()
	glow.name = "Glow"
	glow.mesh = _strip
	glow.material_override = _material(&"glow")
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.layers = layers
	glow.extra_cull_margin = BURN_LENGTH
	# Beside the tip under the baton: the burning part's thickness is no matter of the glow's.
	tip.get_parent().add_child(glow)
	glow.position = tip.position + Vector3(0.0, BURN_LENGTH * 0.5, 0.0)
	glow.scale = Vector3(GLOW_WIDTH, BURN_LENGTH * GLOW_LONG, 1.0)
	return glow


static func _material(id: StringName) -> Material:
	if _materials.is_empty():
		_materials[&"rod"] = _flat(ROD_OUT)
		_materials[&"out"] = _flat(TIP_OUT)
		var burning := _shaded(BURN_SHADER, Palette.DANGER)
		burning.set_shader_parameter(&"width", BURN_WIDTH)
		_materials[&"light"] = burning
		_materials[&"glow"] = _shaded(GLOW_SHADER, Color(Palette.DANGER, GLOW_STRENGTH))
	return _materials[id]


static func _flat(colour: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = colour
	out.roughness = 0.8
	return out


static func _shaded(code: String, color: Color) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = Shader.new()
	out.shader.code = code
	out.set_shader_parameter(&"color", color)
	return out
