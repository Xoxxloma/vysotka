## The Brigade's signs: the caption over the foreman (§8у.13) and the star's circle on the floor (red: danger, seen
## through a column too, §8як.11).
extends RefCounted


## The caption, hidden till the foreman speaks; it follows him on its own (top level).
static func line_label(color: Color) -> Label3D:
	var line := Label3D.new()
	line.name = "Line"
	line.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	line.no_depth_test = true
	line.font_size = 52
	line.outline_size = 12
	line.pixel_size = 0.01
	line.modulate = color
	line.visible = false
	line.top_level = true
	return line


## §8у.13: the star's telegraph - its circle of `radius` on the floor at the middle while the foreman walks there.
static func star_telegraph(radius: float) -> MeshInstance3D:
	var telegraph := MeshInstance3D.new()
	telegraph.name = "StarTelegraph"
	var ring := TorusMesh.new()
	ring.inner_radius = radius - 0.08
	ring.outer_radius = radius + 0.08
	ring.rings = 48
	ring.ring_segments = 4
	telegraph.mesh = ring
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Palette.DANGER
	SeeThrough.show_through(glow, Palette.DANGER)
	telegraph.material_override = glow
	telegraph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	telegraph.top_level = true
	return telegraph
