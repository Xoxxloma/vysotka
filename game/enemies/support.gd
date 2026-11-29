## The support: never attacks. It keeps between `support/keep_min` and
## `support/keep_max` from the target and every `support/heal_interval` heals
## each wounded enemy within `support/heal_radius` (a ring on the floor and a
## beam to everyone healed). It does not heal itself or an enemy the player
## holds. When nobody but supports is left alive in the room it stops backing
## away and stands. Enraged by a glitch, it walks at the target instead of keeping away.
class_name Support
extends Enemy

## A pulse of healing went out; `targets` are the enemies it healed.
signal healed(targets: Array[Enemy])

const TUNING: Dictionary[StringName, float] = {
	&"support/hp": 50.0,
	&"support/speed": 4.9,
	&"support/keep_min": 6.0,
	&"support/keep_max": 9.0,
	&"support/heal": 12.0,
	&"support/heal_interval": 3.0,
	&"support/heal_radius": 6.0,
}
## How far ahead the point it backs away to is chosen.
const RETREAT_STEP := 3.0
## Enraged, it comes this close and stops.
const CLOSE_UP := 1.5
const PULSE_SEC := 0.4
## Its healing: a dull green, no signal colour (red is the danger, not the help).
const COLOR_HEAL := Color(Palette.HEAL, 0.85)
const RING_WIDTH := 0.12
const BEAM_HEIGHT := 1.0

var _heal_in: float = 0.0
var _pulse_left: float = 0.0
var _ring: MeshInstance3D
var _beams: MeshInstance3D
var _beam_mesh: ImmediateMesh


func _init() -> void:
	role = &"support"


func _ready() -> void:
	super._ready()
	if health == null:
		return
	_heal_in = tune(&"support/heal_interval")
	_build_pulse()


func _process(delta: float) -> void:
	if _pulse_left <= 0.0:
		return
	_pulse_left -= delta
	if _pulse_left <= 0.0:
		_ring.visible = false
		_beams.visible = false


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"support/hp")


func _tick(delta: float) -> void:
	_heal_in -= delta
	if _heal_in <= 0.0:
		_heal_in += tune(&"support/heal_interval")
		_pulse()
	if not has_live_target():
		stop()
		return
	var distance := distance_to_target()
	var speed := tune(&"support/speed") * pace()
	if is_enraged():
		if distance > CLOSE_UP:
			walk_to(target.global_position, speed, delta)
			_face_the_way()
		else:
			stop()
		return
	if not has_company():
		stop()
		face(direction_to_target())
	elif distance < tune(&"support/keep_min"):
		walk_to(global_position - direction_to_target() * RETREAT_STEP, speed, delta)
		_face_the_way()
	elif distance > tune(&"support/keep_max"):
		walk_to(target.global_position, speed, delta)
		_face_the_way()
	else:
		stop()
		face(direction_to_target())


## True while an enemy that is not a support is alive in the room (one under its
## spawn mark too): supports left to themselves do not run from the player.
func has_company() -> bool:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if other.role == role:
			continue
		if other.health != null and not other.health.is_dead() and not other.is_queued_for_deletion():
			return true
	return false


## Seconds until the next pulse of healing.
func heal_in() -> float:
	return _heal_in


func _face_the_way() -> void:
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)


## Heals every wounded enemy in reach and shows whom.
func _pulse() -> void:
	var radius := tune(&"support/heal_radius")
	var amount := tune(&"support/heal")
	var targets: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if not other._takes_space() or other.is_held():
			continue
		if other.health.hp >= other.health.max_hp:
			continue
		if flat_distance(other.global_position, global_position) > radius:
			continue
		other.health.heal(amount)
		targets.append(other)
	_show_pulse(targets)
	healed.emit(targets)


func _build_pulse() -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = COLOR_HEAL
	var torus := TorusMesh.new()
	torus.inner_radius = 1.0 - RING_WIDTH
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 4
	torus.material = glow
	_ring = MeshInstance3D.new()
	_ring.name = "HealRing"
	_ring.mesh = torus
	_ring.position = Vector3(0.0, 0.05, 0.0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	_beam_mesh = ImmediateMesh.new()
	_beams = MeshInstance3D.new()
	_beams.name = "HealBeams"
	_beams.mesh = _beam_mesh
	_beams.material_override = glow
	_beams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beams.top_level = true
	_beams.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_beams.visible = false
	add_child(_beams)


func _show_pulse(targets: Array[Enemy]) -> void:
	var radius := tune(&"support/heal_radius")
	_ring.scale = Vector3(radius, 0.3, radius)
	_ring.visible = true
	_beam_mesh.clear_surfaces()
	_beams.visible = not targets.is_empty()
	if not targets.is_empty():
		var from := global_position + Vector3(0.0, BEAM_HEIGHT, 0.0)
		_beam_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
		for other in targets:
			_beam_mesh.surface_add_vertex(from)
			_beam_mesh.surface_add_vertex(other.global_position + Vector3(0.0, BEAM_HEIGHT, 0.0))
		_beam_mesh.surface_end()
		_beams.global_transform = Transform3D.IDENTITY
	_pulse_left = PULSE_SEC
