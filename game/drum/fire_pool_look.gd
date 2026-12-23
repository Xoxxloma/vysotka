## The look of «Керогаз»'s pool (rules §8яб.8 with §8яд.5в): the dark oil on the floor under a white-yellow flame on
## noise (ChamberFx.flame_disc), faded with the pool's last moments. No class_name:
## preload("res://drum/fire_pool_look.gd").
extends RefCounted

## The oil's share of light.
const OIL_ALPHA := 0.45


## One pool's look: its oil's and its flame's materials.
class Pool:
	extends RefCounted

	var oil: StandardMaterial3D
	var flame: ShaderMaterial

	## The oil (`Floor`) and the flame, `radius` m, put under `zone`.
	static func dress(zone: Node3D, radius: float) -> Pool:
		var look := Pool.new()
		var disc := CylinderMesh.new()
		disc.top_radius = radius
		disc.bottom_radius = radius
		disc.height = 0.04
		disc.radial_segments = 32
		look.oil = StandardMaterial3D.new()
		look.oil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.oil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.oil.albedo_color = Color(ChamberFx.OIL, OIL_ALPHA)
		var floor_mark := MeshInstance3D.new()
		floor_mark.name = "Floor"
		floor_mark.mesh = disc
		floor_mark.material_override = look.oil
		floor_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(floor_mark)
		var flame_disc := ChamberFx.flame_disc(radius)
		look.flame = flame_disc.material_override as ShaderMaterial
		zone.add_child(flame_disc)
		return look

	## Its last moments: `left` s of `fade_sec` left, it fades.
	func fade(left: float, fade_sec: float) -> void:
		oil.albedo_color.a = OIL_ALPHA * left / fade_sec
		if flame != null:
			flame.set_shader_parameter(&"fade", left / fade_sec)
