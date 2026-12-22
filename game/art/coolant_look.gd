## The coolant's liquid: its Meshy model has none (its tubes are painted grey, one opaque mesh). KitItem.liquid
## redraws each pictured surface with coolant.gdshader - dark glass tubes round a glowing amber liquid
## (tier3.md §4), rising bubbles, a slow pulse; one material per picture and strength, kept (engineering §11).
extends RefCounted

const SHADER := preload("res://art/coolant.gdshader")
## The liquid's light: the world's amber of technology (art bible §2.7), the neon's.
const LIQUID := NeonLook.AMBER

static var _made: Dictionary = {}


## Every surface of `model` with a picture drawn as glass tubes of a glowing liquid,
## `energy` strong; the count of them.
static func apply(model: Node3D, energy: float) -> int:
	var count := 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null or material.albedo_texture == null:
				continue
			mesh.set_surface_override_material(surface, material_of(material, energy))
			count += 1
	return count


## The liquid's material for a prop's `material` (its picture and colour), `energy` strong.
static func material_of(material: StandardMaterial3D, energy: float) -> ShaderMaterial:
	var key := [material.albedo_texture, material.albedo_color, energy]
	if not _made.has(key):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter(&"albedo_tex", material.albedo_texture)
		made.set_shader_parameter(&"tint", material.albedo_color)
		made.set_shader_parameter(&"liquid", LIQUID)
		made.set_shader_parameter(&"glow", energy)
		_made[key] = made
	return _made[key]
