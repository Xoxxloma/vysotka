## Rules §8х.10 (task 21, idea 7; the critic's review): the doctor's car's
## headlights - warm beams of one shape wherever the car is: forward over the
## yard in the scenes «Перед делом», «Кузов» and «Время», up from below the
## parapet on the roof (the choice's light, slice C), so the column is known as
## their car. A beam is a cone of light (an additive warm glow, brightest at the
## lamp, gone at its far end, soft at its sides) with a spot light along it.
## Warm is the reality (§8х.2): no red, teal or violet.
class_name Headlights
extends RefCounted

const WARM := Color(1.0, 0.82, 0.58)
## The glow of a beam's cone (its colour times this, at the lamp).
const GLOW := 0.32
## A lamp's spot light: energy, its cone's half angle (degrees).
const LIGHT_ENERGY := 7.0
const LIGHT_ANGLE := 22.0
const LAMP_SIZE := Vector3(0.08, 0.16, 0.26)

const BEAM_CODE := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.82, 0.58, 1.0);
uniform float glow = 0.32;
varying float along;
void vertex() {
	// CylinderMesh: v from its top (the lamp) to its bottom (the far end).
	along = UV.y;
}
void fragment() {
	float side = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	float fade = pow(1.0 - clamp(along, 0.0, 1.0), 1.4);
	ALBEDO = color.rgb * glow * side * fade;
}
"""

static var _beam_shader: Shader


## One beam: from `from` along `direction` (the world's, any length) `length`
## metres, `near` wide at the lamp and `far` at its end; with its spot light
## (`light` false: the cone alone). A Node3D to add anywhere: its transform
## is laid in the space of the parent it is added to (`from`, `direction`
## there too).
static func beam(from: Vector3, direction: Vector3, length: float, near: float = 0.12, far: float = 1.5, light: bool = true) -> Node3D:
	var way := direction.normalized()
	var root := Node3D.new()
	root.name = "Beam"
	if _beam_shader == null:
		_beam_shader = Shader.new()
		_beam_shader.code = BEAM_CODE
	var cone := CylinderMesh.new()
	cone.top_radius = near
	cone.bottom_radius = far
	cone.height = length
	cone.radial_segments = 24
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var material := ShaderMaterial.new()
	material.shader = _beam_shader
	material.set_shader_parameter(&"color", WARM)
	material.set_shader_parameter(&"glow", GLOW)
	var mesh := MeshInstance3D.new()
	mesh.name = "Cone"
	mesh.mesh = cone
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Its top (+y) at the lamp: +y the way back.
	mesh.transform = Transform3D(_basis_with_y(-way), from + way * length * 0.5)
	root.add_child(mesh)
	if light:
		var spot := SpotLight3D.new()
		spot.name = "Light"
		spot.light_color = WARM
		spot.light_energy = LIGHT_ENERGY
		spot.spot_range = length * 1.6
		spot.spot_angle = LIGHT_ANGLE
		spot.shadow_enabled = true
		# The yard's, not the figures' (they stood white in it): as the rooms' lamps.
		spot.light_cull_mask = RoomLook.PLAIN_LAMP_CULL
		# A spot shines along its -z.
		spot.transform = Transform3D(_basis_with_z(-way), from)
		root.add_child(spot)
	return root


## The car's pair: two lamps `apart` metres apart at `nose` (the car's front,
## in its parent's space), shining along `forward` (flat) a little down.
static func pair(nose: Vector3, forward: Vector3, apart: float, length: float = 9.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Headlights"
	var ahead := Vector3(forward.x, 0.0, forward.z).normalized()
	var side := Vector3.UP.cross(ahead).normalized()
	var down := (ahead + Vector3.DOWN * 0.12).normalized()
	for sign: float in [-1.0, 1.0]:
		var at := nose + side * apart * 0.5 * sign
		var lamp := MeshInstance3D.new()
		lamp.name = "Lamp"
		var box := BoxMesh.new()
		box.size = LAMP_SIZE
		lamp.mesh = box
		var lit := StandardMaterial3D.new()
		lit.albedo_color = WARM
		lit.emission_enabled = true
		lit.emission = WARM
		lit.emission_energy_multiplier = 4.0
		lamp.material_override = lit
		lamp.transform = Transform3D(_basis_with_z(ahead), at)
		root.add_child(lamp)
		root.add_child(beam(at + ahead * 0.05, down, length))
	return root


## The glow of every beam under `root` (a day's sun washes them out: fainter).
static func set_glow(root: Node, glow: float) -> void:
	if root == null:
		return
	for cone in root.find_children("Cone", "MeshInstance3D", true, false):
		var material := (cone as MeshInstance3D).material_override as ShaderMaterial
		if material != null:
			material.set_shader_parameter(&"glow", glow)


static func _basis_with_y(y: Vector3) -> Basis:
	var up := y.normalized()
	var other := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := other.cross(up).normalized()
	return Basis(x, up, x.cross(up).normalized())


static func _basis_with_z(z: Vector3) -> Basis:
	var back := z.normalized()
	var other := Vector3.UP if absf(back.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var x := other.cross(back).normalized()
	return Basis(x, back.cross(x).normalized(), back)
