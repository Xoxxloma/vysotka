## Task 77.6 (docs/tasks/77_playtest_task76.md; the author: «проп охлаждения в игре увы
## смотрится плохо, толи жидкость внутри не видна толи ее и нет и она запеклась на этапе 3д -
## но все такие же водопроводные трубы»): the coolant's liquid. Its model (Meshy) has none -
## its glass tubes are a light grey painted into its picture (one opaque mesh, no glass, no
## inner part). KitItem.liquid puts this on such a model: each surface with a picture drawn by
## coolant.gdshader - its tubes dark glass round a liquid glowing amber (the author, 18 December
## 2026: «янтарной»; tier3.md §4), its bubbles rising, a slow pulse along; its steel as before. One material a picture and
## strength, made once and kept (engineering §7: no shader built in a fight).
extends RefCounted

const SHADER := preload("res://art/coolant.gdshader")
## The liquid's light: the world's amber of technology (the author, 18 December 2026, task 77.6:
## «янтарной», was cold white; art bible §2.7) - the neon's, one amber for the world's tech.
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
