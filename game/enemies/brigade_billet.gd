## Rules §8ял.8 (task 31, the author's pick «заготовки»): what one of the Brigade's
## workers throws on an arc at the hero's spot. Its red circle (danger)
## t2boss/throw_radius round lies on the floor from the throw - its fill growing
## till it lands, t2boss/throw_warn on. Landed: the hero in the circle takes
## t2boss/throw_damage and a push out of its middle (in a dash he goes through:
## Health dodges, «Встречный» told).
## Task 59.8 (the author on build task-58: «блоки что они бросают непохожи ни на
## гранаты ни на что / можно брать ту же анимацию что у дальнего боя - они бросают
## гранату и горит огонь»): it is the shooter's fire bottle - its model, its burning
## rag and smoke in flight (FireBottle, BottleLook), its burst where it lands
## (BottleBurst, BottleLook.landing, its sound) - and the fire it leaves there
## (BrigadeFire: the shooter's puddle on its knobs, burning the hero alone); the
## worker's throw the shooter's clip (BrigadeWorker.play_throw). Its circle, its
## time, its blow and push - the billet's, as they were. The bottle goes as it
## breaks; its node a moment after (LINGER_SEC), harmless.
class_name BrigadeBillet
extends Node3D

signal landed(struck: bool)

const GROUP := &"brigade_billets"
const TAG := &"brigade_billet"
## The hero's «Горячий цех» (HotBillet) throws a billet of the Brigade's old look:
## its bar (m), its arc's top over the line from the hand to the floor (31.8b), its
## turn in flight (rad a second), its cooling and its steel's colours.
const SIZE := Vector3(0.75, 0.26, 0.26)
const ARC_HEIGHT := 1.8
const SPIN := 7.0
const COOL_SEC := 2.0
const HOT := Color(1.0, 0.62, 0.22)
const COLD := Color(0.24, 0.23, 0.22)
const SHAKE := 0.12
## The circle's outline (as the Trio's chunks, Boss.RING_WIDTH).
const RING_WIDTH := 0.16
## Broken, its node stays this long (the bottle gone, the fire its own), then goes.
const LINGER_SEC := 0.5
## Its fire (task 59.8).
const FIRE := preload("res://enemies/brigade_fire.gd")
## The circle the fire fills with no worker to cut it where walls stand.
const OUTLINE_SEGMENTS := 32

var source: Node3D
## The worker that threw it (the Brigade's; tests: who had a hand free).
var thrower: Node3D
var from: Vector3 = Vector3.ZERO
var at: Vector3 = Vector3.ZERO
var flight: float = 0.8
var radius: float = 1.5
var damage: float = 15.0
var knockback: float = 9.0

var _time: float = 0.0
var _landed: bool = false
var _struck: bool = false
var _telegraph: Telegraph
var _glass: Node3D
var _outline := PackedVector3Array()
var _fire: FirePuddle


## Call before add_child(): from `p_from` (a hand) to the floor at `p_at` in
## `p_flight` seconds, its circle `p_radius`, its blow `p_damage` / `p_knockback`.
func setup(p_source: Node3D, p_from: Vector3, p_at: Vector3, p_flight: float, p_radius: float, p_damage: float, p_knockback: float) -> BrigadeBillet:
	source = p_source
	from = p_from
	at = Vector3(p_at.x, 0.0, p_at.z)
	flight = maxf(p_flight, 0.05)
	radius = p_radius
	damage = p_damage
	knockback = p_knockback
	return self


func _ready() -> void:
	name = "BrigadeBillet"
	add_to_group(GROUP)
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_telegraph = Telegraph.new()
	_telegraph.name = "Telegraph"
	_telegraph.ring_width = RING_WIDTH
	add_child(_telegraph)
	_telegraph.show_circle(at, radius, 0.0)
	# Task 59.8: out of its worker's hand with the shooter's throw.
	if is_instance_valid(thrower) and thrower.has_method(&"play_throw"):
		thrower.call(&"play_throw")
	# The fire's zone: its circle cut where walls stand (as the shooter's).
	var worker := thrower as Enemy
	if worker != null and is_instance_valid(worker) and worker.is_inside_tree():
		_outline = worker.blast_outline(at, radius)
	else:
		for i in OUTLINE_SEGMENTS:
			_outline.append(at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / OUTLINE_SEGMENTS) * radius)
	_glass = Node3D.new()
	_glass.name = "Glass"
	_glass.top_level = true
	_glass.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_glass)
	_dress_bottle(_glass)
	_place_glass()


## The shooter's bottle on `glass` (FireBottle): its model, the rag burning in the
## danger's red, the rag's fire and smoke trailing (BottleLook.trail).
static func _dress_bottle(glass: Node3D) -> void:
	var scene := ObstacleLook.scene_of(FireBottle.MODEL)
	if scene != null:
		var box := ObstacleLook.bounds_of(FireBottle.MODEL)
		var scale := FireBottle.BOTTLE_HEIGHT / maxf(box.size.y, 0.001)
		var model := scene.instantiate() as Node3D
		model.scale = Vector3.ONE * scale
		model.position = -box.get_center() * scale
		glass.add_child(model)
	else:
		var body := CylinderMesh.new()
		body.top_radius = 0.05
		body.bottom_radius = 0.08
		body.height = 0.3
		var dark := StandardMaterial3D.new()
		dark.albedo_color = FireBottle.COLOR_GLASS
		body.material = dark
		var bottle := MeshInstance3D.new()
		bottle.mesh = body
		bottle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass.add_child(bottle)
	var rag := StandardMaterial3D.new()
	rag.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rag.albedo_color = Palette.DANGER
	var flame := SphereMesh.new()
	flame.radius = 0.07
	flame.height = 0.14
	flame.material = rag
	var fire := MeshInstance3D.new()
	fire.name = "Rag"
	fire.mesh = flame
	fire.position = Vector3(0.0, 0.2, 0.0)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.add_child(fire)
	FireBottle.BOTTLE_LOOK.trail(glass)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_time += delta
	if not _landed:
		_telegraph.show_circle(at, radius, clampf(_time / flight, 0.0, 1.0))
		_place_glass()
		if _time >= flight:
			_land()
		return
	if _time - flight >= LINGER_SEC:
		queue_free()


## Where it is on its arc now (a parabola from the hand to the floor).
func point_at(share: float) -> Vector3:
	var t := clampf(share, 0.0, 1.0)
	var line := from.lerp(at, t)
	return line + Vector3(0.0, ARC_HEIGHT * 4.0 * t * (1.0 - t), 0.0)


## True once it has landed (broken, harmless itself; its fire burns on its own).
func is_landed() -> bool:
	return _landed


## It struck the hero as it landed.
func struck() -> bool:
	return _struck


## The bottle in flight (null once it broke).
func bottle() -> Node3D:
	return _glass if is_instance_valid(_glass) else null


## The fire it left (null before it landed or once its fire is gone).
func fire() -> FirePuddle:
	return _fire if is_instance_valid(_fire) else null


func _place_glass() -> void:
	_glass.global_position = point_at(_time / flight)
	_glass.rotation = Vector3(_time * FireBottle.SPIN, _time * FireBottle.SPIN * 0.4, 0.0)


func _land() -> void:
	_landed = true
	_telegraph.clear()
	_glass.queue_free()
	_glass = null
	Events.camera_shake_requested.emit(SHAKE)
	_struck = _strike()
	# Task 59.8: the bottle breaks - its burst, its flash and fire splashed, its
	# sound (Events.bottle_broke), and its fire on the floor where it fell.
	var parent := get_parent()
	if parent != null:
		_fire = FIRE.new().setup(source, at, _outline, radius, FirePuddle.room_of(self)) as FirePuddle
		parent.add_child(_fire)
		BottleBurst.at_point(at, parent)
		FireBottle.BOTTLE_LOOK.landing(parent, at, radius, Shooter.tuned(&"shooter/puddle_sec"))
	landed.emit(_struck)


## The hero within `radius` of its spot: `damage` and a push out of its middle
## (dashing he goes through: Health dodges it). True when it struck him.
func _strike() -> bool:
	if not is_inside_tree():
		return false
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit_any := false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 4):
		var hurtbox := result.get("collider") as Hurtbox
		if hurtbox == null:
			continue
		var away := Vector3(hurtbox.global_position.x - at.x, 0.0, hurtbox.global_position.z - at.z)
		var hit := HitInfo.make(damage, HitInfo.KIND_AREA, source if is_instance_valid(source) else self, away.normalized() if away.length() > 0.01 else Vector3.BACK, knockback, TAG)
		if hurtbox.health != null and hurtbox.health.invulnerable:
			hurtbox.health.note_dodged(hit)
			continue
		hurtbox.take_hit(hit)
		hit_any = true
	return hit_any
