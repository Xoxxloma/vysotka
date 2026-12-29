## The look of boiling water on the floor (WaterPuddle): the cook's (§7а.12) boils all over, its edge a broad froth -
## where it burns the hero; «Термоконтур»'s (§8яф.13), harmless to him, is the same water calmer - paler and thinner, a
## few bubbles, a soft edge with no froth, less steam. One shader, one material a kind, one steam material.
## No class_name: preload("res://enemies/boil_look.gd").
extends RefCounted

const COOK := &"boil"
const HERO := &"thermo"
const SHADER := preload("res://enemies/fx/boil.gdshader")
## Under all else that is seen through: the red zones of the blows (Telegraph, 0), the bars, the oil and the flame of a fire
## (FirePoolLook, from -6). Over the flood's water alone (flood.gd).
const PRIORITY := -7
const SETS: Dictionary[StringName, Dictionary] = {
	COOK: {&"body_color": Color(0.27, 0.34, 0.42, 0.72), &"foam_color": Color(0.75, 0.81, 0.89, 0.9),
		&"bubbles": 0.95, &"calm": 0.0, &"rim": 0.2, &"soft": 0.03},
	HERO: {&"body_color": Color(0.37, 0.44, 0.52, 0.58), &"foam_color": Color(0.75, 0.81, 0.89, 0.75),
		&"bubbles": 0.75, &"calm": 0.85, &"rim": 0.0, &"soft": 0.15},
}
## The steam is soft wisps turned to the camera: round balls read from above as flat white circles.
const COLOR_STEAM := Color(0.8, 0.86, 0.95, 0.36)
const STEAM_SIZE := 0.75
const STEAM_SEC := 1.3
## Steam by size (§8ян.8: big puddles as thick): puffs a square metre, never fewer than STEAM_LEAST.
const STEAM_PER_M2: Dictionary[StringName, float] = {COOK: 2.6, HERO: 1.3}
const STEAM_LEAST := 6

static var _materials: Dictionary[StringName, ShaderMaterial] = {}
static var _steam_material: StandardMaterial3D


## The water of `kind` (COOK, HERO): made once, shared.
static func water(kind: StringName) -> ShaderMaterial:
	if not _materials.has(kind):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		made.render_priority = PRIORITY
		for key: StringName in SETS[kind]:
			made.set_shader_parameter(key, SETS[kind][key])
		_materials[kind] = made
	return _materials[kind]


## The steam's material, one for all.
static func steam_material() -> StandardMaterial3D:
	if _steam_material == null:
		_steam_material = ChamberFx.soft_smoke()
	return _steam_material


## The steam off a puddle of `kind`, `radius` m across its half: pale puffs rising from all of it.
static func steam(kind: StringName, radius: float) -> CPUParticles3D:
	var puffs := CPUParticles3D.new()
	puffs.name = "Steam"
	puffs.mesh = ChamberFx.soft_puff(STEAM_SIZE)
	puffs.material_override = steam_material()
	puffs.angle_max = 180.0
	puffs.angular_velocity_min = -40.0
	puffs.angular_velocity_max = 40.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.6))
	grow.add_point(Vector2(1.0, 1.5))
	puffs.scale_amount_curve = grow
	puffs.amount = maxi(STEAM_LEAST, roundi(STEAM_PER_M2[kind] * PI * radius * radius))
	puffs.lifetime = STEAM_SEC
	# Born just over the water, in a flat layer: none under its surface.
	puffs.position = Vector3(0.0, 0.15, 0.0)
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	puffs.emission_box_extents = Vector3(radius * 0.6, 0.02, radius * 0.6)
	puffs.direction = Vector3.UP
	puffs.spread = 15.0
	puffs.gravity = Vector3(0.0, 0.6, 0.0)
	puffs.initial_velocity_min = 0.6
	puffs.initial_velocity_max = 1.1
	puffs.scale_amount_min = 0.6
	puffs.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(COLOR_STEAM, 0.0), COLOR_STEAM, Color(COLOR_STEAM, 0.0)])
	puffs.color_ramp = fade
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puffs
