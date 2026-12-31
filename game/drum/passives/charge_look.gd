## A recharge given back, seen on the hero (rules §8яяг): the drum on his arm flashes white and spits a few
## sparks; what it was given by sends white sparks to it. No class_name: preload("res://drum/passives/charge_look.gd").
extends RefCounted

const REACH_FX := preload("res://drum/reach_fx.gd")
const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const SIZE := 1.9
const FLASH_SEC := 0.3
const SPARKS := 18
const SPARK_SPEED := 4.5
const LIFE := 0.45
## The sparks of one struck on their way to the drum.
const FLY_SPARKS := 7
const FLY_SEC := 0.3
const FLY_SPREAD := 5.0
const FROM_HIGH := 1.1
## White as they go out too: no amber in a chamber's effects (§8яд.5в).
const GONE := Color(0.7, 0.7, 0.72, 0.0)

static var _ramp: Gradient


static func flash(hero: Hero) -> void:
	var holder := Node3D.new()
	holder.name = "ChargeFlash"
	hero.add_child(holder)
	holder.global_position = _drum_of(hero)
	REACH_FX.flare(holder, holder.global_position, SIZE, Color.WHITE, FLASH_SEC)
	REACH_FX.burst(holder, holder.global_position, SPARKS, SPARK_SPEED, LIFE).color_ramp = _white()
	holder.create_tween().tween_callback(holder.queue_free).set_delay(LIFE)


## Sparks from the body at `at` to the drum of `hero`, under `parent`.
static func fly(parent: Node, at: Vector3, hero: Hero) -> void:
	_stream(parent, at + Vector3.UP * FROM_HIGH, _drum_of(hero))


## Sparks from `hero` to the body at `at`: the blow meant for him goes there.
static func pass_on(parent: Node, hero: Hero, at: Vector3) -> void:
	_stream(parent, hero.global_position + Vector3.UP * FROM_HIGH, at + Vector3.UP * FROM_HIGH)


static func _stream(parent: Node, from: Vector3, to: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "ChargeFly"
	parent.add_child(holder)
	var way := to - from
	var speed := way.length() / FLY_SEC
	var sparks := REACH_FX.burst(holder, from, FLY_SPARKS, speed, FLY_SEC)
	sparks.direction = way.normalized()
	sparks.spread = FLY_SPREAD
	sparks.initial_velocity_min = speed * 0.8
	sparks.gravity = Vector3.ZERO
	sparks.color_ramp = _white()
	holder.create_tween().tween_callback(holder.queue_free).set_delay(FLY_SEC + 0.1)


static func _drum_of(hero: Hero) -> Vector3:
	return FISTS_LOOK.bone_at(hero, SkinShell.look_of(hero), DrumArm.BONE)


static func _white() -> Gradient:
	if _ramp == null:
		_ramp = Gradient.new()
		_ramp.set_color(0, Color.WHITE)
		_ramp.set_color(1, GONE)
	return _ramp
