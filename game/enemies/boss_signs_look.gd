## The Trio's signs (art bible §2.7): the word and the line over her head; the amber of the Housekeeper's light on
## the concierge's shield, on her shield's wave (an armband) and on her keys while it stands - no signal colour.
extends RefCounted

const SPEECH_LABEL := preload("res://art/speech_label.gd")
## Her line this high over the floor (m).
const LINE_HEIGHT := 4.8


## The word over her head: her persona's name, the glitch's.
static func word_label() -> Label3D:
	var word := Label3D.new()
	word.name = "Word"
	word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	word.no_depth_test = true
	word.font_size = 64
	word.outline_size = 12
	word.pixel_size = 0.01
	word.position = Vector3(0.0, 3.9, 0.0)
	return word


## Her line over the word (§7а.6), hidden till she speaks.
static func line_label() -> Label3D:
	return SPEECH_LABEL.make(LINE_HEIGHT)


## Her line over `at`, where she stands, in the view.
static func place_line(line: Label3D, at: Vector3) -> void:
	SPEECH_LABEL.place(line, at + Vector3.UP * LINE_HEIGHT)


## The amber band round a creep of her shield's wave.
static func armband() -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.36
	ring.outer_radius = 0.46
	var amber := StandardMaterial3D.new()
	amber.albedo_color = EliteShield.AMBER
	amber.emission_enabled = true
	amber.emission = EliteShield.AMBER
	amber.emission_energy_multiplier = 1.5
	ring.material = amber
	var band := MeshInstance3D.new()
	band.name = "Armband"
	band.mesh = ring
	band.position = Vector3(0.0, 1.25, 0.0)
	band.scale = Vector3(1.0, 0.4, 1.0)
	return band


## Her shield's dome, `radius` round her.
static func shield_dome(radius: float) -> MeshInstance3D:
	var dome := SphereMesh.new()
	dome.radius = radius
	dome.height = 3.4
	var amber := StandardMaterial3D.new()
	amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amber.albedo_color = Color(EliteShield.AMBER, EliteShield.ALPHA)
	amber.cull_mode = BaseMaterial3D.CULL_DISABLED
	dome.material = amber
	var shield := MeshInstance3D.new()
	shield.name = "Shield"
	shield.mesh = dome
	shield.position = Vector3(0.0, 1.5, 0.0)
	shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shield


## The glow over her keys while her shield stands.
static func keys_glow() -> StandardMaterial3D:
	var amber := StandardMaterial3D.new()
	amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amber.albedo_color = Color(EliteShield.AMBER, 0.6)
	return amber
