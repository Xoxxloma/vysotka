## The Conductor's six batons (tools/models/conductor_arms.py) and the red lights at their ends - the fight's
## first sign: they burn - he is dangerous, they are out - hit him. A burning light is larger than the model's
## tip and wears a halo: from the game's camera the tip alone is two or three pixels. No red line on a baton:
## one that is out must read dark. The order of the six: conductor_arms.gd's.
extends RefCounted

const LETTERS := "LR"
## A burning light: the tip's size x this, its red's strength, the halo's width (m) and strength.
const LIGHT_SCALE := Vector3(6.6, 2.0, 6.6)
const LIGHT_ENERGY := 2.6
const HALO := 0.6
const HALO_STRENGTH := 0.75
const HALO_PIXELS := 64
const ROD_OUT := Color(0.2, 0.2, 0.215)
const TIP_OUT := Color(0.045, 0.045, 0.05)
## The broken half of the last baton: its length (m), how it falls (s, m).
const STUMP := 0.45
const SHARD_SEC := 0.5

var rods: Array[MeshInstance3D] = []
var tips: Array[MeshInstance3D] = []
var halos: Array[MeshInstance3D] = []
var lit: Array[bool] = []

## The batons' materials, made once and kept (docs/engineering.md §11.1).
static var _materials: Dictionary[StringName, Material] = {}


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
			halos.append(_halo(tip, layers))
	return true


func show_lit(burning: Array[bool]) -> void:
	lit = burning.duplicate()
	for index in tips.size():
		tips[index].material_override = _material(&"light" if lit[index] else &"out")
		tips[index].scale = LIGHT_SCALE if lit[index] else Vector3.ONE
		halos[index].visible = lit[index]


## The baton `index` snaps: its end falls, the stump stays in the hand.
func snap(index: int) -> void:
	if index >= rods.size() or not rods[index].is_inside_tree():
		return
	var rod := rods[index]
	var shard := MeshInstance3D.new()
	var stick := CylinderMesh.new()
	stick.top_radius = 0.004
	stick.bottom_radius = 0.006
	stick.height = 0.2
	stick.radial_segments = 6
	stick.material = _material(&"rod")
	shard.mesh = stick
	shard.layers = rod.layers
	shard.top_level = true
	rod.add_child(shard)
	shard.global_transform = Transform3D(rod.global_basis.orthonormalized(), rod.to_global(Vector3(0.0, 0.38, 0.0)))
	tips[index].visible = false
	rod.scale.y = STUMP
	var fall := shard.create_tween().set_parallel()
	fall.tween_property(shard, ^"global_position:y", 0.02, SHARD_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(shard, ^"rotation:z", shard.rotation.z + TAU, SHARD_SEC)


func _halo(tip: MeshInstance3D, layers: int) -> MeshInstance3D:
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * HALO
	halo.mesh = quad
	halo.material_override = _material(&"halo")
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.layers = layers
	# Beside the tip under the baton: the light's size is no matter of the halo's.
	tip.get_parent().add_child(halo)
	halo.position = tip.position + Vector3(0.0, 0.04, 0.0)
	return halo


static func _material(id: StringName) -> Material:
	if _materials.is_empty():
		_materials[&"rod"] = _flat(ROD_OUT)
		_materials[&"out"] = _flat(TIP_OUT)
		var light := _flat(Palette.DANGER)
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.emission_enabled = true
		light.emission = Palette.DANGER
		light.emission_energy_multiplier = LIGHT_ENERGY
		_materials[&"light"] = light
		_materials[&"halo"] = _halo_material()
	return _materials[id]


static func _flat(colour: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = colour
	out.roughness = 0.8
	return out


static func _halo_material() -> StandardMaterial3D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.15, 0.45, 1.0])
	gradient.colors = PackedColorArray([
		Color.WHITE, Color(1.0, 1.0, 1.0, 0.55), Color(1.0, 1.0, 1.0, 0.14), Color(1.0, 1.0, 1.0, 0.0),
	])
	var picture := GradientTexture2D.new()
	picture.gradient = gradient
	picture.width = HALO_PIXELS
	picture.height = HALO_PIXELS
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.0, 0.5)
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	out.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	out.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	out.albedo_texture = picture
	out.albedo_color = Color(Palette.DANGER, HALO_STRENGTH)
	out.disable_receive_shadows = true
	return out
