## Rules §8яф.18 (task 56): «Горячий цех»'s billet - the hero's. A phantom he killed
## throws it at the nearest real enemy: a hot bar of steel on an arc, `flight` s;
## landed, every enemy within `radius` of its spot takes `damage` × the fists'
## damage scale as it lands (§8яф.8) and a push of `push` out of its middle - the
## hero's blow (PlayerDamage), tagged TAG; then it lies cooling and goes.
## The Brigade's billet's bar, arc and spin (BrigadeBillet) with no red circle on the
## floor: red is the enemies' and the danger's to the hero - this one is his, it must
## not read as theirs (task 58): white-hot (HOT, not the Brigade's orange), a trail
## of white sparks behind it, a thin cold white ring of its blow's `radius` on the
## floor where it lands (the hero's chambers' aim is cold white), white sparks as it
## lands; cooling to grey. Its materials kept for the game (warm()). Never the hero.
class_name HotBillet
extends Node3D

signal landed(hits: int)

const GROUP := &"hot_billets"
const TAG := &"hot_shop"
## It leaves the phantom at its hands' height.
const FROM_HEIGHT := 1.2
## White-hot steel (no red, not the Brigade's orange); its glow lit (emission energy).
const HOT := Color(1.0, 0.92, 0.72)
const GLOW_HOT := 3.2
## Its ring on the floor: cold white over a dark ink (read on a light floor and a
## dark one), this wide (m), just over the floor; its opacity flying, at the landing.
const RING := Color(0.9, 0.92, 0.96)
const RING_INK := Color(0.04, 0.045, 0.06)
const RING_WIDTH := 0.09
const RING_INK_WIDTH := 0.2
const RING_Y := 0.04
const RING_ALPHA := 0.55
## Its trail's sparks a second; as it lands.
const TRAIL_RATE := 40
const LAND_SPARKS := 16

var hero: Node
var from: Vector3 = Vector3.ZERO
var at: Vector3 = Vector3.ZERO
var flight: float = 0.6
var radius: float = 2.0
var damage: float = 70.0
var push: float = 8.0

var _time: float = 0.0
var _landed: bool = false
var _hits: int = 0
var _bar: MeshInstance3D
var _glow: StandardMaterial3D
var _trail: CPUParticles3D
var _ring: Node3D
var _spin_axis: Vector3 = Vector3.RIGHT
## Its materials kept for the game: each kind's shader stays compiled between the
## billets (engineering §7.1: no compile in the middle of a fight) - the hot steel,
## the trail's sparks, the ring and its ink.
static var _kept: StandardMaterial3D
static var _trail_look: StandardMaterial3D
static var _ring_look: StandardMaterial3D
static var _ink_look: StandardMaterial3D
static var _warmed: bool = false


## Call before add_child(): from `p_from` (where the phantom fell) to the floor at
## `p_at` in `p_flight` s; `p_damage` and `p_push` to all within `p_radius` of it.
func setup(p_hero: Node, p_from: Vector3, p_at: Vector3, p_flight: float, p_radius: float, p_damage: float, p_push: float) -> HotBillet:
	hero = p_hero
	from = Vector3(p_from.x, FROM_HEIGHT, p_from.z)
	at = Vector3(p_at.x, 0.0, p_at.z)
	flight = maxf(p_flight, 0.05)
	radius = p_radius
	damage = p_damage
	push = p_push
	return self


func _ready() -> void:
	name = "HotBillet"
	add_to_group(GROUP)
	top_level = true
	global_transform = Transform3D.IDENTITY
	_glow = hot_material().duplicate() as StandardMaterial3D
	_bar = _bar_mesh(_glow)
	add_child(_bar)
	_trail = _trail_sparks()
	_bar.add_child(_trail)
	_ring = _floor_ring(radius)
	add_child(_ring)
	_ring.global_position = Vector3(at.x, RING_Y, at.z)
	_set_ring(RING_ALPHA * 0.4)
	var way := Vector3(at.x - from.x, 0.0, at.z - from.z)
	if way.length_squared() > 0.0001:
		_spin_axis = way.normalized().cross(Vector3.UP).normalized()
	_place_bar()


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_time += delta
	if not _landed:
		_place_bar()
		# Its ring comes up as it nears its spot.
		_set_ring(RING_ALPHA * lerpf(0.4, 1.0, clampf(_time / flight, 0.0, 1.0)))
		if _time >= flight:
			_land()
		return
	var cooled := clampf((_time - flight) / BrigadeBillet.COOL_SEC, 0.0, 1.0)
	_glow.albedo_color = HOT.lerp(BrigadeBillet.COLD, cooled)
	_glow.emission = HOT.lerp(BrigadeBillet.COLD, cooled)
	_glow.emission_energy_multiplier = lerpf(GLOW_HOT, 0.0, cooled)
	# The ring goes in its first half second.
	_set_ring(RING_ALPHA * (1.0 - clampf((_time - flight) / 0.5, 0.0, 1.0)))
	if cooled >= 1.0:
		queue_free()


## Where it is on its arc now (a parabola from the phantom to the floor).
func point_at(share: float) -> Vector3:
	var t := clampf(share, 0.0, 1.0)
	var line := from.lerp(at + Vector3(0.0, BrigadeBillet.SIZE.y * 0.5, 0.0), t)
	return line + Vector3(0.0, BrigadeBillet.ARC_HEIGHT * 4.0 * t * (1.0 - t), 0.0)


## True once it has landed (lying, cooling, harmless).
func is_landed() -> bool:
	return _landed


## The enemies it struck as it landed.
func hits() -> int:
	return _hits


func _place_bar() -> void:
	_bar.global_position = point_at(_time / flight)
	if not _landed:
		_bar.global_basis = Basis(_spin_axis, BrigadeBillet.SPIN * _time)


func _land() -> void:
	Events.sfx.emit(&"hot_bar_land", at)
	_landed = true
	_bar.global_position = at + Vector3(0.0, BrigadeBillet.SIZE.y * 0.5, 0.0)
	# Lying flat, along the way it flew.
	_bar.global_basis = Basis(Vector3.UP, atan2(_spin_axis.x, _spin_axis.z))
	_trail.emitting = false
	if is_inside_tree():
		ChamberFx.sparks_burst(get_parent(), at + Vector3(0.0, 0.3, 0.0), LAND_SPARKS, 4.0, 0.45)
	_hits = _strike()
	landed.emit(_hits)


## Every enemy within `radius` of its spot: `damage` × the fists' damage scale now
## and a push out of its middle, as the hero's blow. How many it struck.
func _strike() -> int:
	if not is_inside_tree():
		return 0
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
	query.collision_mask = Layers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var struck: Array[Hurtbox] = []
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var hurtbox := result.get("collider") as Hurtbox
		if hurtbox != null and not struck.has(hurtbox):
			struck.append(hurtbox)
	var count := 0
	for hurtbox in struck:
		var away := Vector3(hurtbox.global_position.x - at.x, 0.0, hurtbox.global_position.z - at.z)
		var hit := PlayerDamage.hit(damage * Trophies.fist_scale(), HitInfo.KIND_DRUM, hero if is_instance_valid(hero) else null, away.normalized() if away.length() > 0.01 else Vector3.BACK, push, TAG)
		if hurtbox.take_hit(hit):
			count += 1
	return count


## The hot steel (white-hot, glowing), kept for the game; a billet wears its copy.
static func hot_material() -> StandardMaterial3D:
	if _kept == null:
		_kept = StandardMaterial3D.new()
		_kept.albedo_color = HOT
		_kept.emission_enabled = true
		_kept.emission = HOT
		_kept.emission_energy_multiplier = GLOW_HOT
	return _kept


static func _bar_mesh(material: StandardMaterial3D) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = BrigadeBillet.SIZE
	var bar := MeshInstance3D.new()
	bar.name = "Bar"
	bar.mesh = box
	bar.material_override = material
	bar.top_level = true
	return bar


## Its trail: white-hot sparks left in the air behind it (the world's, not the bar's).
static func _trail_sparks() -> CPUParticles3D:
	if _trail_look == null:
		_trail_look = ChamberFx._particle_material()
	var sparks := CPUParticles3D.new()
	sparks.name = "Trail"
	sparks.local_coords = false
	sparks.amount = maxi(roundi(TRAIL_RATE * 0.35), 1)
	sparks.lifetime = 0.35
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = 0.2
	sparks.initial_velocity_max = 0.9
	sparks.gravity = Vector3(0.0, -3.0, 0.0)
	var dot := BoxMesh.new()
	dot.size = Vector3(0.06, 0.06, 0.06)
	sparks.mesh = dot
	sparks.material_override = _trail_look
	var ramp := Gradient.new()
	ramp.set_color(0, Color(ChamberFx.SPARK, 1.0))
	ramp.set_color(1, Color(ChamberFx.STATIC, 0.0))
	sparks.color_ramp = ramp
	sparks.emitting = true
	return sparks


## Its ring on the floor: a thin cold white ring of `size` over a wider dark ink.
static func _floor_ring(size: float) -> Node3D:
	if _ring_look == null:
		_ring_look = ChamberFx._unshaded(RING)
		_ring_look.no_depth_test = false
		_ring_look.render_priority = 1
		_ink_look = ChamberFx._unshaded(RING_INK)
	var ring := Node3D.new()
	ring.name = "Ring"
	ring.top_level = true
	for part: Array in [[_ink_look, RING_INK_WIDTH, "Ink"], [_ring_look, RING_WIDTH, "Line"]]:
		var mesh := MeshInstance3D.new()
		mesh.name = part[2]
		mesh.mesh = ChamberFx._ring_mesh(size + float(part[1]) * 0.5, float(part[1]))
		mesh.scale = Vector3(1.0, 0.02, 1.0)
		mesh.material_override = part[0]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.add_child(mesh)
	return ring


## The ring's opacity (0..1): each part's own, its materials shared.
func _set_ring(alpha: float) -> void:
	if _ring == null:
		return
	for part in _ring.get_children():
		(part as GeometryInstance3D).transparency = 1.0 - clampf(alpha, 0.0, 1.0)


## Engineering §7 (task 58): the billet's materials - its hot steel, its trail, its
## ring and the ring's ink, half seen as they are in flight - drawn once a game under
## the floor at `at` under `parent` (a fighting room's build: RunDirector's warm-up),
## the first billet no long frame.
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or parent == null or not parent.is_inside_tree():
		return
	_warmed = true
	var holder := Node3D.new()
	holder.name = "BilletWarmup"
	holder.top_level = true
	parent.add_child(holder)
	holder.global_position = at + Vector3(0.0, -4.0, 0.0)
	var bar := _bar_mesh(hot_material())
	bar.top_level = false
	holder.add_child(bar)
	var trail := _trail_sparks()
	trail.local_coords = true
	trail.explosiveness = 1.0
	holder.add_child(trail)
	var ring := _floor_ring(0.3)
	ring.top_level = false
	holder.add_child(ring)
	for part in ring.get_children():
		(part as GeometryInstance3D).transparency = 0.5
	parent.get_tree().create_timer(0.2, true, false, true).timeout.connect(holder.queue_free)
