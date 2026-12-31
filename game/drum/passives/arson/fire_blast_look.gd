## The blast of a pool of «Керогаз» as it burns out (rules §8яяг): a gulp of flame, its light on the floor, the dash
## blasts' ring and dust, tongues thrown out, a scorch left; and a tongue of the same flame gone over the air from one
## body to another (leap). The chambers' white-yellow heat (§8яд.5в: no orange). No class_name:
## preload("res://drum/passives/arson/fire_blast_look.gd").
extends RefCounted

const RING := preload("res://art/dash_blast_look.gd")
const POOL_LOOK := preload("res://drum/fire_pool_look.gd")
const BODY_FIRE := preload("res://drum/wounds_look.gd")
const TONGUES := 46
const TONGUE_SEC := 0.5
## The pool's own tongues shooting up as it goes: this share of the blast's radius out, this many times as high, from
## this burn to none.
const GULP_OUT := 0.75
const GULP_UP := 1.5
const GULP_BURN := 1.5
const SCORCH_SEC := 2.5
const SHAKE := 0.2
## A leap: its puffs, how long one burns, the tongue's width and a puff's, its height at both ends, how much higher midway, m.
const LEAP_PUFFS := 60
const LEAP_BURN := 0.32
const LEAP_WIDE := 0.1
const LEAP_SIZE := 0.45
const LEAP_LOW := 0.7
const LEAP_ARC := 0.5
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


## A tongue of flame gone over the air from `from` to `to` (on the floor) in `seconds`, burning out along its way.
static func leap(parent: Node, from: Vector3, to: Vector3, seconds: float) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var holder := Node3D.new()
	holder.name = "FxFireLeap"
	# It appears in place: interpolation would smear it from the origin.
	holder.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(holder)
	var fly := func(share: float) -> void:
		holder.global_position = from.lerp(to, share) + Vector3.UP * (LEAP_LOW + LEAP_ARC * sin(share * PI))
	fly.call(0.0)
	var flames := _flames(LEAP_PUFFS, LEAP_BURN, LEAP_SIZE, BODY_FIRE.FLAME.srgb_to_linear())
	flames.emission_sphere_radius = LEAP_WIDE
	flames.direction = Vector3.UP
	flames.spread = 30.0
	flames.initial_velocity_min = 0.4
	flames.initial_velocity_max = 1.2
	holder.add_child(flames)
	flames.emitting = true
	var way := holder.create_tween()
	way.tween_method(fly, 0.0, 1.0, seconds)
	way.tween_property(flames, ^"emitting", false, 0.0)
	way.tween_callback(holder.queue_free).set_delay(LEAP_BURN + 0.1)


## Flame thrown up and out over the blast's circle, gone in a moment.
static func _tongues(parent: Node, at: Vector3, radius: float) -> void:
	var holder := Node3D.new()
	holder.name = "FxFireBlast"
	parent.add_child(holder)
	holder.create_tween().tween_callback(holder.queue_free).set_delay(TONGUE_SEC + 0.2)
	holder.global_position = Vector3(at.x, ChamberFx.FLOOR_Y + 0.2, at.z)
	var flames := _flames(TONGUES, TONGUE_SEC, 0.9, BODY)
	flames.one_shot = true
	flames.explosiveness = 0.95
	flames.emission_sphere_radius = radius * 0.35
	flames.direction = Vector3.UP
	flames.spread = 75.0
	flames.initial_velocity_min = radius * 1.2
	flames.initial_velocity_max = radius * 2.6
	flames.damping_min = radius
	flames.damping_max = radius * 2.0
	holder.add_child(flames)
	flames.emitting = true
	var gulp := POOL_LOOK.Pool.new()
	gulp.stand_tongues(holder, radius * GULP_OUT)
	holder.scale.y = GULP_UP
	var sink := func(burn: float) -> void: gulp.tongues.set_shader_parameter(&"burn", burn)
	holder.create_tween().tween_method(sink, GULP_BURN, 0.0, TONGUE_SEC)


## `amount` puffs of flame `size` m wide out of a ball, each burning out in `seconds` through `heat`; still till it is
## told to emit.
static func _flames(amount: int, seconds: float, size: float, heat: Color) -> CPUParticles3D:
	var flames := CPUParticles3D.new()
	flames.name = "Flames"
	flames.emitting = false
	flames.amount = amount
	flames.lifetime = seconds
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.gravity = Vector3(0.0, 2.0, 0.0)
	flames.scale_amount_min = 0.7
	flames.scale_amount_max = 1.5
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.1))
	flames.scale_amount_curve = shrink
	flames.mesh = ChamberFx.soft_puff(size)
	flames.material_override = _flame_material()
	var ramp := Gradient.new()
	ramp.set_color(0, HOT)
	ramp.set_color(1, Color(ChamberFx.OIL, 0.0))
	ramp.add_point(0.5, heat)
	ramp.add_point(0.75, Color(heat.darkened(0.55), 0.5))
	flames.color_ramp = ramp
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return flames


## The soft smoke's kind, one for all, under the enemies' red marks as the pool is.
static func _flame_material() -> StandardMaterial3D:
	if _material == null:
		_material = ChamberFx.soft_smoke().duplicate() as StandardMaterial3D
		_material.render_priority = POOL_LOOK.TONGUE_PRIORITY
	return _material
