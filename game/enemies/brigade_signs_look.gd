## The Brigade's signs: the caption over the foreman (§8у.13) and the star's circle on the floor (red: danger, seen
## through a column too, §8як.11).
extends RefCounted

const SPEECH_LABEL := preload("res://art/speech_label.gd")
## The foreman's head over the floor and the caption over it (m).
const HEAD := 2.6
const OVER := 1.3


## The caption, hidden till the foreman speaks; it follows him on its own (top level).
static func line_label(color: Color) -> Label3D:
	var line := SPEECH_LABEL.make(0.0)
	line.modulate = color
	line.top_level = true
	return line


## `line` over the head of the foreman standing at `feet`; with no room there under his feet.
static func place_line(line: Label3D, feet: Vector3) -> void:
	SPEECH_LABEL.place_clear(line, feet + Vector3.UP * HEAD, OVER, feet)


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
