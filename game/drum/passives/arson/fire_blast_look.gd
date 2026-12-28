## The blast of a pool of «Керогаз» as it burns out (rules §8яяг): a gulp of flame, its light on the floor, the dash
## blasts' ring and dust, tongues thrown out, a scorch left. The chambers' white-yellow heat (§8яд.5в: no orange). No class_name:
## preload("res://drum/passives/arson/fire_blast_look.gd").
extends RefCounted

const RING := preload("res://art/dash_blast_look.gd")
const POOL_LOOK := preload("res://drum/fire_pool_look.gd")
const TONGUES := 46
const TONGUE_SEC := 0.5
## The pool's own tongues shooting up as it goes: this share of the blast's radius out, this many times as high, from
## this burn to none.
const GULP_OUT := 0.75
const GULP_UP := 1.5
const GULP_BURN := 1.5
const SCORCH_SEC := 2.5
const SHAKE := 0.2
const HOT := ChamberFx.FLAME_CORE
const BODY := Color(ChamberFx.HEAT, 0.95)

static var _material: StandardMaterial3D


static func blast(parent: Node, at: Vector3, radius: float) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	ChamberFx.floor_mark(parent, at, radius * 0.85, SCORCH_SEC, "FxFireScorch", ChamberFx.scorch_texture())
	RING.kinetic(parent, at, radius)
	ChamberFx.flash(parent, at, BODY, 9.0, 0.3, radius * 2.4)
	ChamberFx.sparks_burst(parent, at + Vector3(0.0, 0.4, 0.0), 24, 7.0, 0.6)
	_tongues(parent, at, radius)
	Events.camera_shake_requested.emit(SHAKE)


## Flame thrown up and out over the blast's circle, gone in a moment.
static func _tongues(parent: Node, at: Vector3, radius: float) -> void:
	var holder := Node3D.new()
	holder.name = "FxFireBlast"
	parent.add_child(holder)
	holder.create_tween().tween_callback(holder.queue_free).set_delay(TONGUE_SEC + 0.2)
	holder.global_position = Vector3(at.x, ChamberFx.FLOOR_Y + 0.2, at.z)
	var flames := CPUParticles3D.new()
	flames.name = "Flames"
	flames.emitting = false
	flames.one_shot = true
	flames.explosiveness = 0.95
	flames.amount = TONGUES
	flames.lifetime = TONGUE_SEC
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = radius * 0.35
	flames.direction = Vector3.UP
	flames.spread = 75.0
	flames.initial_velocity_min = radius * 1.2
	flames.initial_velocity_max = radius * 2.6
	flames.damping_min = radius
	flames.damping_max = radius * 2.0
	flames.gravity = Vector3(0.0, 2.0, 0.0)
	flames.scale_amount_min = 0.7
	flames.scale_amount_max = 1.5
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.1))
	flames.scale_amount_curve = shrink
	flames.mesh = ChamberFx.soft_puff(0.9)
	flames.material_override = _flame_material()
	var ramp := Gradient.new()
	ramp.set_color(0, HOT)
	ramp.set_color(1, Color(ChamberFx.OIL, 0.0))
	ramp.add_point(0.5, BODY)
	ramp.add_point(0.75, Color(BODY.darkened(0.55), 0.5))
	flames.color_ramp = ramp
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(flames)
	flames.emitting = true
	var gulp := POOL_LOOK.Pool.new()
	gulp.stand_tongues(holder, radius * GULP_OUT)
	holder.scale.y = GULP_UP
	var sink := func(burn: float) -> void: gulp.tongues.set_shader_parameter(&"burn", burn)
	holder.create_tween().tween_method(sink, GULP_BURN, 0.0, TONGUE_SEC)


## The soft smoke's kind, one for all, under the enemies' red marks as the pool is.
static func _flame_material() -> StandardMaterial3D:
	if _material == null:
		_material = ChamberFx.soft_smoke().duplicate() as StandardMaterial3D
		_material.render_priority = POOL_LOOK.TONGUE_PRIORITY
	return _material
