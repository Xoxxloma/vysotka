## Rules §8яе.3: the look of the Host's copy of the hero - his model in a flat cold white, the toon's bands
## and ink kept (its own toon copies: they are shared by every copy of the model). An enemy's: an enemy's spot,
## none of the hero's teal ring, outline or see-through. Its punches are his (HeroLook.PUNCHES).
class_name CopyLook
extends CharacterVisual

## The cold white of the copy (art bible §2: not the hero's teal, not the
## glitch's static; no red - the danger is its spot and its telegraphs).
const COLD_WHITE := Color(0.86, 0.9, 0.96)
## Its own render layer - a figure for the room's figure lights (RoomLook.FIGURES_ONLY counts it), not for
## the hero's fist glow (DrumLoop's lamp leaves it out): his teal light would colour the flat white copy.
const LAYER := Layers.RENDER_COPY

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
