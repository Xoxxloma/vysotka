## Rules §8яе.3 (the author's plan 26, step 11): the look of the Host's copy of
## the hero - his model with another material: a cold white, flat (no texture - no
## teal of his lenses and drum, no hair's colour), the toon's bands and ink kept
## (its own copies of his toon materials: they are shared by every copy of the
## model, AllyLook's lesson). An enemy's: an enemy's spot under it, none of the
## hero's teal ring, outline or see-through silhouette (those are HeroLook's, not
## this). Its punches are his Punch_Combo_1's parts (HeroLook.PUNCHES).
class_name CopyLook
extends CharacterVisual

## The cold white of the copy (art bible §2: not the hero's teal, not the
## glitch's violet; no red - the danger is its spot and its telegraphs).
const COLD_WHITE := Color(0.86, 0.9, 0.96)
## The lead after the frames of slice B: its own render layer - a figure for the
## room's figure lights (RoomLook.FIGURES_ONLY counts it), not for the hero's fist
## glow (DrumLoop's lamp leaves it out): his teal light coloured the flat white
## copy at his side.
const LAYER := 3

## Its own toon copies (tests read them).
var whites: Array[ShaderMaterial] = []


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model():
		return
	for mesh in body_meshes():
		mesh.layers = 1 << (LAYER - 1)
		if mesh.mesh == null:
			continue
		# A mesh's one material over its surfaces (ArtToon's override path) wins
		# over them: it goes white too.
		if mesh.material_override is ShaderMaterial:
			mesh.material_override = _whiten(mesh.material_override as ShaderMaterial)
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
			var white: ShaderMaterial = toon.duplicate() if toon != null else ShaderMaterial.new()
			if toon == null:
				white.shader = ArtToon.TOON_SHADER
			white.set_shader_parameter(&"use_texture", false)
			white.set_shader_parameter(&"albedo_color", COLD_WHITE)
			white.set_shader_parameter(&"keep_hue", 0.0)
			white.set_shader_parameter(&"signal_saturation", 0.0)
			mesh.set_surface_override_material(surface, white)
			ArtToon.adopt(white)
			whites.append(white)


## Its own cold white copy of the toon material `toon`.
func _whiten(toon: ShaderMaterial) -> ShaderMaterial:
	var white := toon.duplicate() as ShaderMaterial
	white.set_shader_parameter(&"use_texture", false)
	white.set_shader_parameter(&"albedo_color", COLD_WHITE)
	white.set_shader_parameter(&"keep_hue", 0.0)
	white.set_shader_parameter(&"signal_saturation", 0.0)
	ArtToon.adopt(white)
	whites.append(white)
	return white


## A blow of its series (0, 1, 2): his Punch_Combo_1's part of it.
func punch(index: int) -> void:
	if not has_model() or not animation_player.has_animation(HeroLook.PUNCH):
		return
	var part: Vector2 = HeroLook.PUNCHES[clampi(index, 0, HeroLook.PUNCHES.size() - 1)]
	play_action(HeroLook.PUNCH, HeroLook.PUNCH_SEC, part.x, part.y)
