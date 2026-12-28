## Rules §8яу.32: «Гиперболоид» (`rail`) seen, only its look: a thin amber beam with a white-hot core, sparks along it, its light
## on the floor over its hit width, a flash at the hero's hand; the core gone in a blink, the glow and trace fade in TRACE_SEC.
## Its amber and kinds of material - reach_fx.gd. No class_name: preload("res://drum/rail_look.gd").
extends RefCounted

const REACH_FX := preload("res://drum/reach_fx.gd")
const WOUNDS_LOOK := preload("res://drum/wounds_look.gd")
## The beam's height over the floor it is shot on: the hero's fists'
## (floor_traces_look.gd's BOLT_HEIGHT); it starts this far out of his centre (his fist).
const HEIGHT := 1.0
const START := 0.45
## Its core: white-hot, this wide, full for CORE_HOLD, then thinning out in CORE_SEC;
## a pale amber round it, this wide, out in twice that.
const CORE_WIDTH := 0.12
const CORE_HOLD := 0.04
const CORE_SEC := 0.12
const CORE_THIN := 0.3
const INNER_WIDTH := 0.28
const INNER_ALPHA := 0.8
## Its glow: amber, this wide, this strong at once, out in TRACE_SEC.
const GLOW_WIDTH := 0.6
const GLOW_ALPHA := 0.5
## The trace on the floor (the rules' trace time): the beam's light over its whole hit
## width and a bright line under the beam; both out in TRACE_SEC.
const TRACE_SEC := 0.35
const TRACE_ALPHA := 0.45
const TRACE_LINE := 0.2
const TRACE_LINE_ALPHA := 0.85
## Sparks off the beam: this many a metre (SPARKS_MIN..SPARKS_MAX), flying up and
## out at up to SPARK_SPEED, out in SPARK_LIFE.
const SPARKS_PER_M := 3.0
const SPARKS_MIN := 8
const SPARKS_MAX := 64
const SPARK_SPEED := 4.5
const SPARK_LIFE := 0.5
## The flash at his hand: amber, short; a white flare there.
const FLASH_ENERGY := 3.0
const FLASH_SEC := 0.16
const FLASH_REACH := 4.5
const MUZZLE_FLARE := 0.8
const MUZZLE_SEC := 0.12
## Where it goes through an enemy (pierce()): a burst and a flare at the beam's height.
const PIERCE_SPARKS := 14
const PIERCE_SPEED := 4.0
const PIERCE_LIFE := 0.4
const PIERCE_FLARE := 0.9
const PIERCE_SEC := 0.14


## The beam from `from` (the hero's place on the floor) to `to` (its end at module/rail/length; only its place on
## the floor counts: the beam runs level at HEIGHT), its trace `width` m wide (module/rail/width), under `parent`
## (the world), as the shot strikes. The holder frees itself when it is all out.
static func spawn(parent: Node, from: Vector3, to: Vector3, width: float) -> Node3D:
	var holder := ChamberFx._timed(parent, TRACE_SEC + SPARK_LIFE + 0.05, "FxRail")
	holder.global_transform = Transform3D.IDENTITY
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var length := maxf(flat.length(), START + 0.1)
	var floor_y := from.y + REACH_FX.FLOOR_Y
	var a := Vector3(from.x, from.y + HEIGHT, from.z) + dir * START
	var b := Vector3(from.x, from.y + HEIGHT, from.z) + dir * length
	var core := REACH_FX.strip(holder, a, b, CORE_WIDTH, REACH_FX.glow(Color(REACH_FX.WHITE_HOT, 1.0)), "Core")
	var inner := REACH_FX.strip(holder, a, b, INNER_WIDTH, REACH_FX.glow(Color(REACH_FX.AMBER_LIGHT, INNER_ALPHA)), "Inner")
	var glow := REACH_FX.strip(holder, a, b, GLOW_WIDTH, REACH_FX.glow(Color(REACH_FX.AMBER, GLOW_ALPHA)), "Glow")
	var fa := Vector3(a.x, floor_y, a.z)
	var fb := Vector3(b.x, floor_y, b.z)
	var trace := REACH_FX.strip(holder, fa, fb, maxf(width, TRACE_LINE), REACH_FX.glow(Color(REACH_FX.AMBER, TRACE_ALPHA)), "Trace", true)
	var line := REACH_FX.strip(holder, fa + Vector3(0.0, 0.004, 0.0), fb + Vector3(0.0, 0.004, 0.0), TRACE_LINE, REACH_FX.glow(Color(REACH_FX.AMBER_LIGHT, TRACE_LINE_ALPHA)), "TraceLine", true)
	var amount := clampi(roundi((length - START) * SPARKS_PER_M), SPARKS_MIN, SPARKS_MAX)
	REACH_FX.sparks_along(holder, a, b, amount, SPARK_SPEED, SPARK_LIFE)
	REACH_FX.flare(holder, a, MUZZLE_FLARE, REACH_FX.WHITE_HOT, MUZZLE_SEC, "Muzzle")
	ChamberFx.flash(parent, Vector3(a.x, from.y, a.z), REACH_FX.AMBER_LIGHT, FLASH_ENERGY, FLASH_SEC, FLASH_REACH)
	var tween := holder.create_tween().set_parallel()
	tween.tween_property(core.material_override, ^"albedo_color:a", 0.0, CORE_SEC).set_delay(CORE_HOLD)
	tween.tween_property(core, ^"scale:x", core.scale.x * CORE_THIN, CORE_SEC).set_delay(CORE_HOLD)
	tween.tween_property(inner.material_override, ^"albedo_color:a", 0.0, CORE_SEC * 2.0).set_delay(CORE_HOLD)
	for faded: MeshInstance3D in [glow, trace, line]:
		tween.tween_property(faded.material_override, ^"albedo_color:a", 0.0, TRACE_SEC).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	return holder


## Where the beam went through an enemy standing at `at` (its place on the floor):
## sparks burst out and a flare at the beam's height, under `parent` (the world).
static func pierce(parent: Node, at: Vector3) -> Node3D:
	var holder := ChamberFx._timed(parent, PIERCE_LIFE + 0.1, "FxRailPierce")
	holder.global_transform = Transform3D.IDENTITY
	var hit := Vector3(at.x, at.y + HEIGHT, at.z)
	REACH_FX.burst(holder, hit, PIERCE_SPARKS, PIERCE_SPEED, PIERCE_LIFE)
	REACH_FX.flare(holder, hit, PIERCE_FLARE, REACH_FX.AMBER_LIGHT, PIERCE_SEC)
	return holder


## Every kind the look draws, drawn once under `holder` (reach_fx.gd's warm()), and the burn it leaves (wounds_look.gd).
static func warm(holder: Node) -> void:
	REACH_FX.warm(holder)
	WOUNDS_LOOK.warm(holder)
