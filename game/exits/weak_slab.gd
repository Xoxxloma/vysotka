## Weak slab in the floor: the second way off a floor. `exit/slab_hits` bullets
## of the player break it, then a step into the hole is the way down.
##
## Only bullets count, like on a loudspeaker: people are struck, the house is
## shot. A swing or a dash passes it by and earns no ammo. It never stops
## anybody from walking, whole or broken. It knows no rules: its owner
## (ExitDirector) listens to the two signals.
##
## Placement: the root sits on the floor in the middle of a 2 x 2 m cell.
class_name WeakSlab
extends Node3D

## The last bullet landed: there is a hole now. Emitted once.
signal broken
## The player's body stands in the hole. Emitted on every entry after the slab
## broke, and right after `broken` when the player was standing there already.
signal entered

const GROUP := &"exits"
## The only place the default lives.
const TUNING: Dictionary[StringName, float] = {
	&"exit/slab_hits": 3.0,
}
## Bullets fly level at WeaponBase.ATTACK_HEIGHT, so what they hit is a column
## over the slab, not the floor itself.
const HURT_RADIUS := 0.8
const HURT_HEIGHT := 1.4
const HOLE_RADIUS := 0.85
## The body is in the hole when its centre is this close to the middle of the cell.
const STEP_IN_RADIUS := 0.7
## Radius of the player's body capsule.
const BODY_RADIUS := 0.4
const ZONE_HEIGHT := 2.0
const CRACK_COUNT := 11
## Cracks seen on an untouched slab; the rest open up hit by hit.
const CRACKS_AT_START := 4
const CRACK_WIDTH := 0.05
const CRACK_SEED := 7
const GLOW_CALM := 1.6
const GLOW_HIT := 7.0
const GLOW_BROKEN := 3.0
const LIGHT_CALM := 0.8
const LIGHT_BROKEN := 2.5
const HIT_FLASH_SEC := 0.18

## The area bullets look for. Created in _ready().
var hurtbox: Hurtbox

var _hits: int = 0
var _broken: bool = false
var _flash_left: float = 0.0
var _glow_material: StandardMaterial3D
var _crack_mesh: ImmediateMesh
## Every crack as a broken line from the middle of the slab outwards.
var _crack_lines: Array[PackedVector3Array] = []

@onready var _cracks: MeshInstance3D = $Cracks
@onready var _hole: MeshInstance3D = $Hole
@onready var _rim: MeshInstance3D = $Rim
@onready var _light: OmniLight3D = $Light
@onready var _dust: CPUParticles3D = $Dust
@onready var _step_zone: Area3D = $StepZone


## Counts the player's bullets and nothing else. It is in
## WeaponBase.SCENERY_GROUP: a round that finds an enemy on its line leaves the
## slab alone (see Gun.try_fire).
class SlabHurtbox:
	extends Hurtbox

	func take_hit(hit: HitInfo) -> bool:
		if collision_layer == 0 or hit == null or hit.kind != HitInfo.KIND_BULLET:
			return false
		hit_received.emit(hit)
		return true


func _ready() -> void:
	add_to_group(GROUP)
	# Fixed to the floor and redrawn in place: interpolation would only smear it.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hits_to_break()
	_glow_material = StandardMaterial3D.new()
	_glow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow_material.albedo_color = Color(0.02, 0.05, 0.03)
	_glow_material.emission_enabled = true
	_glow_material.emission = Lift.EXIT_COLOR
	_glow_material.emission_energy_multiplier = GLOW_CALM
	_crack_mesh = ImmediateMesh.new()
	_cracks.mesh = _crack_mesh
	_cracks.material_override = _glow_material
	_rim.material_override = _glow_material
	_light.light_color = Lift.EXIT_COLOR
	_light.light_energy = LIGHT_CALM
	_hole.visible = false
	_rim.visible = false
	_make_crack_lines()
	_draw_cracks()
	_build_hurtbox()
	_step_zone.collision_layer = 0
	_step_zone.collision_mask = Layers.PLAYER_BODY
	_step_zone.monitorable = false
	var zone_shape := CylinderShape3D.new()
	# An area sees a body as soon as their shapes touch.
	zone_shape.radius = STEP_IN_RADIUS - BODY_RADIUS
	zone_shape.height = ZONE_HEIGHT
	var zone_collider := CollisionShape3D.new()
	zone_collider.shape = zone_shape
	zone_collider.position = Vector3(0.0, ZONE_HEIGHT * 0.5, 0.0)
	_step_zone.add_child(zone_collider)
	_step_zone.body_entered.connect(_on_step_zone_entered)
	set_physics_process(false)


func is_broken() -> bool:
	return _broken


## Bullets taken so far.
func hits_taken() -> int:
	return _hits


## `exit/slab_hits`, at least 1.
func hits_to_break() -> int:
	return maxi(roundi(Tuning.f(&"exit/slab_hits", TUNING[&"exit/slab_hits"])), 1)


func _physics_process(delta: float) -> void:
	_flash_left -= delta
	if _flash_left <= 0.0:
		_flash_left = 0.0
		set_physics_process(false)
	_show_glow()


func _on_bullet_received(_hit: HitInfo) -> void:
	if _broken:
		return
	_hits += 1
	_flash_left = HIT_FLASH_SEC
	set_physics_process(true)
	_dust.restart()
	_dust.emitting = true
	if _hits < hits_to_break():
		_draw_cracks()
		_show_glow()
		return
	_broken = true
	# Off the layer: from now on bullets fly over the hole.
	hurtbox.collision_layer = 0
	_show_broken()
	broken.emit()
	if _step_zone.has_overlapping_bodies():
		entered.emit()


func _on_step_zone_entered(_body: Node3D) -> void:
	if _broken:
		entered.emit()


func _build_hurtbox() -> void:
	var own := SlabHurtbox.new()
	own.name = "Hurtbox"
	own.collision_layer = Layers.ENEMY_HURTBOX
	own.collision_mask = 0
	own.monitoring = false
	own.position = Vector3(0.0, HURT_HEIGHT * 0.5, 0.0)
	var shape := CylinderShape3D.new()
	shape.radius = HURT_RADIUS
	shape.height = HURT_HEIGHT
	var collider := CollisionShape3D.new()
	collider.shape = shape
	own.add_child(collider)
	own.add_to_group(WeaponBase.SCENERY_GROUP)
	own.hit_received.connect(_on_bullet_received)
	add_child(own)
	hurtbox = own


# --- looks -----------------------------------------------------------------------

## The same cracks on every slab and in every run: broken lines from near the
## middle to the edge of the cell.
func _make_crack_lines() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = CRACK_SEED
	for i in CRACK_COUNT:
		var angle := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / CRACK_COUNT
		var reach := rng.randf_range(0.55, 0.95)
		var line := PackedVector3Array()
		var steps := 4
		for step in steps + 1:
			var along := lerpf(0.08, reach, float(step) / steps)
			var bend := angle + rng.randf_range(-0.22, 0.22) * (1.0 if step > 0 else 0.0)
			line.append(Vector3(cos(bend), 0.0, sin(bend)) * along)
		_crack_lines.append(line)
	# Neighbours in the list are far apart on the slab, so the first few cracks
	# already reach every side.
	var order: Array[PackedVector3Array] = []
	for i in CRACK_COUNT:
		order.append(_crack_lines[(i * 4) % CRACK_COUNT])
	_crack_lines = order


## As many cracks as the hits taken call for, each a strip lying on the floor.
func _draw_cracks() -> void:
	var share := clampf(float(_hits) / float(hits_to_break()), 0.0, 1.0)
	var shown := roundi(lerpf(CRACKS_AT_START, CRACK_COUNT, share))
	_crack_mesh.clear_surfaces()
	_crack_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_crack_mesh.surface_set_normal(Vector3.UP)
	for i in mini(shown, _crack_lines.size()):
		var line := _crack_lines[i]
		for at in line.size() - 1:
			var from := line[at]
			var to := line[at + 1]
			var across := (to - from).cross(Vector3.UP).normalized() * CRACK_WIDTH * 0.5
			for point: Vector3 in [from - across, from + across, to + across, from - across, to + across, to - across]:
				_crack_mesh.surface_add_vertex(point)
	_crack_mesh.surface_end()


## Brighter for a moment after every bullet.
func _show_glow() -> void:
	var calm := GLOW_BROKEN if _broken else GLOW_CALM
	var flash := clampf(_flash_left / HIT_FLASH_SEC, 0.0, 1.0)
	_glow_material.emission_energy_multiplier = lerpf(calm, GLOW_HIT, flash)
	_light.light_energy = lerpf(LIGHT_BROKEN if _broken else LIGHT_CALM, LIGHT_BROKEN * 2.0, flash)


## A dark hole with a green edge; what is left of the slab stays cracked around it.
func _show_broken() -> void:
	_draw_cracks()
	_hole.visible = true
	_rim.visible = true
	_show_glow()
