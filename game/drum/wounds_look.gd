## A wound's and a clinging fire's look (drum/wounds.gd) on the body: a few thin pale sparks close to it or tongues of
## fire up it for as long as it lasts, and the loss in small digits by its side each time it bites. The wound's sparks are
## a dull grey-white (in a crowd the bodies and their blows read first; the bar's drop says who bleeds, EnemyHealthBar),
## a fire white and yellow as the chambers' (§8яд.5в); no orange, no red, no teal. No class_name: preload("res://drum/wounds_look.gd").
extends Node3D

## The sign of what eats at the body.
enum Kind { TORN, FIRE }

const REACH_FX := preload("res://drum/reach_fx.gd")
const SPARK := Color(1.0, 1.0, 1.0)
## The wound's sparks, linear: born, going out.
const TORN := Color(0.38, 0.4, 0.43)
const TORN_OUT := Color(0.24, 0.25, 0.27, 0.0)
## One of them, along its flight.
const TORN_SHRED := Vector3(0.03, 0.17, 0.02)
const FLAME := Color(1.0, 0.86, 0.42)
const FLAME_ROOT := ChamberFx.FLAME_CORE
## The middle of the body, m.
const CHEST := 1.0
## The digits: this high over the floor, this far aside of the body (a wound's to the left, a fire's to the right),
## risen by RISE as they go out.
const NUMBER_HIGH := 1.75
const NUMBER_ASIDE := 0.45
const NUMBER_FONT := 64
## A digit's width, m.
const DIGIT_WIDE := 0.36
const NUMBER_RISE := 0.35
const NUMBER_SEC := 0.48
## What is in the air burns out after the last bite.
const OUT_SEC := 0.6
const WARM_DEPTH := 30.0
const WARM_SEC := 0.3

static var _pieces: Dictionary[int, Mesh] = {}
static var _ramps: Dictionary[int, Gradient] = {}
static var _warmed: bool = false

var _body: Actor
var _bits: CPUParticles3D
var _number: Label3D
var _rise: Tween
## Of the loss what the whole digits have not said yet.
var _unsaid: float = 0.0
var _aside: float = 0.0
var _side: float = 1.0


## On `body` from now on.
func stand_on(body: Actor, kind: Kind) -> void:
	_body = body
	var radius := maxf(body.body_radius, 0.3)
	_bits = _torn(radius) if kind == Kind.TORN else _fire(radius)
	add_child(_bits)
	_bits.emitting = true
	_aside = radius + NUMBER_ASIDE
	_side = -1.0 if kind == Kind.TORN else 1.0
	_number = _digits(SPARK if kind == Kind.TORN else FLAME)
	add_child(_number)


## The body lost `amount`: the digits, whole - what they round off is said by the next.
func tell(amount: float) -> void:
	_unsaid += amount
	var whole := roundi(_unsaid)
	if whole <= 0 or not is_inside_tree():
		return
	_unsaid -= float(whole)
	_number.text = str(whole)
	_number.visible = true
	_number.modulate.a = 1.0
	var camera := get_viewport().get_camera_3d()
	var side := camera.global_basis.x if camera != null else Vector3.RIGHT
	_number.position = Vector3(side.x, 0.0, side.z).normalized() * _side * _far_aside() + Vector3(0.0, NUMBER_HIGH, 0.0)
	if _rise != null:
		_rise.kill()
	_rise = create_tween().set_parallel()
	_rise.tween_property(_number, ^"position:y", NUMBER_HIGH + NUMBER_RISE, NUMBER_SEC)
	_rise.tween_property(_number, ^"modulate:a", 0.0, NUMBER_SEC).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)


## How far aside the digits stand: a bleeding body's clear of the marks at its health bar's ends (its drop, a shield).
func _far_aside() -> float:
	var bar := EnemyHealthBar.of(_body) if _body.bleeding else null
	return _aside if bar == null else maxf(_aside, bar.reach() + DIGIT_WIDE * 0.5 * _number.text.length())


## It is over: no new sparks, and gone as the last ones go out.
func go() -> void:
	_bits.emitting = false
	create_tween().tween_callback(queue_free).set_delay(OUT_SEC)


static func _torn(radius: float) -> CPUParticles3D:
	var bits := _emitter(Kind.TORN, radius)
	bits.amount = 8
	bits.lifetime = 0.4
	bits.randomness = 0.6
	bits.emission_ring_inner_radius = radius * 0.8
	bits.direction = Vector3.UP
	bits.spread = 70.0
	bits.initial_velocity_min = 0.7
	bits.initial_velocity_max = 1.4
	bits.gravity = Vector3(0.0, -7.0, 0.0)
	bits.particle_flag_align_y = true
	return bits


static func _fire(radius: float) -> CPUParticles3D:
	var bits := _emitter(Kind.FIRE, radius)
	bits.amount = 22
	bits.lifetime = 0.5
	bits.direction = Vector3.UP
	bits.spread = 12.0
	bits.initial_velocity_min = 0.6
	bits.initial_velocity_max = 1.6
	bits.gravity = Vector3(0.0, 1.5, 0.0)
	return bits


## The bits of `kind` out of a body `radius` wide, round it so that they are not all inside it.
static func _emitter(kind: Kind, radius: float) -> CPUParticles3D:
	var bits := CPUParticles3D.new()
	bits.name = "Bits"
	# None till it is in its place (a new CPUParticles3D emits from the start).
	bits.emitting = false
	bits.local_coords = false
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	bits.emission_ring_axis = Vector3.UP
	bits.emission_ring_radius = radius
	bits.emission_ring_inner_radius = radius * 0.5
	bits.emission_ring_height = 1.1
	bits.scale_amount_min = 0.6
	bits.scale_amount_max = 1.3
	bits.mesh = _piece(kind)
	bits.material_override = REACH_FX.sparks_material()
	bits.color = Color.WHITE
	bits.color_ramp = _ramp(kind)
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bits.position.y = CHEST
	return bits


## A torn shred of light; a tongue wide at its root.
static func _piece(kind: Kind) -> Mesh:
	if not _pieces.has(kind):
		if kind == Kind.TORN:
			var shred := PrismMesh.new()
			shred.size = TORN_SHRED
			_pieces[kind] = shred
		else:
			var tongue := CylinderMesh.new()
			tongue.top_radius = 0.0
			tongue.bottom_radius = 0.075
			tongue.height = 0.36
			tongue.radial_segments = 5
			tongue.rings = 1
			_pieces[kind] = tongue
	return _pieces[kind]


static func _ramp(kind: Kind) -> Gradient:
	if not _ramps.has(kind):
		var ramp := Gradient.new()
		# The sparks' material takes a particle's colour as linear.
		ramp.set_color(0, TORN if kind == Kind.TORN else FLAME_ROOT.srgb_to_linear())
		ramp.set_color(1, TORN_OUT if kind == Kind.TORN else Color(FLAME.srgb_to_linear(), 0.0))
		ramp.add_point(0.3, TORN if kind == Kind.TORN else FLAME.srgb_to_linear())
		_ramps[kind] = ramp
	return _ramps[kind]


static func _digits(tone: Color) -> Label3D:
	var number := Label3D.new()
	number.name = "Loss"
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.no_depth_test = true
	number.font_size = NUMBER_FONT
	number.outline_size = 18
	number.outline_modulate = Color(0.08, 0.08, 0.09)
	number.modulate = tone
	number.pixel_size = 0.01
	number.visible = false
	return number


## Both kinds and the digits drawn once a game under the floor.
static func warm(parent: Node) -> void:
	if _warmed or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	_warmed = true
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.global_position = Vector3.DOWN * WARM_DEPTH
	for bits: CPUParticles3D in [_torn(0.3), _fire(0.3)]:
		holder.add_child(bits)
		bits.emitting = true
	var number := _digits(SPARK)
	number.text = "0123456789"
	number.visible = true
	holder.add_child(number)
	holder.create_tween().tween_callback(holder.queue_free).set_delay(WARM_SEC)
