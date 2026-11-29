## The brute's stance (rules, section 7, D-038): a bar of `brute/stance_max` over
## the brute that the hero's heavy answers fill. The finisher of a series adds
## `brute/stance_finisher`, the strike out of a dash `brute/stance_dash`, an
## enemy thrown into the brute `brute/stance_thrown`, a slam into a wall
## `brute/stance_wall`, a module `brute/stance_module` (once per shot of the
## drum, however many ticks its effect has). Ordinary punches add nothing.
##
## Full: the brute is stunned `brute/stance_stun` seconds and takes
## `brute/stance_damage_scale` times the damage meanwhile; the stance starts
## over at 0 and does not fill until the stun is over (no chain of breaks).
## With nothing added for `brute/stance_decay_delay` seconds it melts by
## `brute/stance_decay` a second.
##
## Hangs under the brute (brute.tscn). It only listens: to the brute's Health,
## to Events.throw_hit, Events.wall_slammed and Events.drum_fired; it stuns the
## brute through Enemy.stun() and scales the damage through Health.pre_hit.
##
## The bar: dark, filled with the brute's own red (art bible: red is for the
## enemies), over his head, turned to the camera; hidden while empty.
class_name BruteStance
extends Node3D

## The one place where the defaults of the stance keys live.
const TUNING: Dictionary[StringName, float] = {
	&"brute/stance_max": 100.0,
	&"brute/stance_finisher": 50.0,
	&"brute/stance_thrown": 50.0,
	&"brute/stance_dash": 30.0,
	&"brute/stance_wall": 30.0,
	&"brute/stance_module": 40.0,
	&"brute/stance_stun": 2.0,
	&"brute/stance_damage_scale": 1.5,
	&"brute/stance_decay_delay": 3.0,
	&"brute/stance_decay": 20.0,
}
const BAR_SIZE := Vector2(1.3, 0.14)
const BAR_HEIGHT := 2.75
const BAR_BACK := Color(0.04, 0.04, 0.06, 0.85)
const BAR_FILL := Color(0.62, 0.08, 0.08)
## The bar of a broken stance: the brute is open, the bar flashes white.
const BAR_BROKEN := Color(0.92, 0.93, 0.95)
const BREAK_SHAKE := 0.5
## Why the stance grew (last_reason).
const REASON_FINISHER := &"finisher"
const REASON_DASH := &"dash"
const REASON_THROWN := &"thrown"
const REASON_WALL := &"wall"
const REASON_MODULE := &"module"

## 0..brute/stance_max.
var stance: float = 0.0
## What added to the stance last; empty before the first time.
var last_reason: StringName = &""

var _brute: Enemy
var _since_gain: float = INF
var _broken_left: float = 0.0
## The drum fired since the module last counted: its effect may count once.
var _module_ready: bool = true
var _back: MeshInstance3D
var _fill: MeshInstance3D
var _fill_material: StandardMaterial3D


func _ready() -> void:
	for key: StringName in TUNING:
		tune(key)
	_brute = get_parent() as Enemy
	if _brute == null:
		push_error("BruteStance must hang under an Enemy")
		return
	_build_bar()
	Events.throw_hit.connect(_on_throw_hit)
	Events.wall_slammed.connect(_on_wall_slammed)
	Events.drum_fired.connect(_on_drum_fired)
	# The brute's Health is ready once the brute is: wire it on the next frame.
	_wire_health.call_deferred()


func _exit_tree() -> void:
	for connection: Array in [[Events.throw_hit, _on_throw_hit], [Events.wall_slammed, _on_wall_slammed], [Events.drum_fired, _on_drum_fired]]:
		var bus_signal: Signal = connection[0]
		if bus_signal.is_connected(connection[1]):
			bus_signal.disconnect(connection[1])


func _physics_process(delta: float) -> void:
	_since_gain += delta
	_broken_left = maxf(_broken_left - delta, 0.0)
	if stance > 0.0 and _since_gain >= tune(&"brute/stance_decay_delay"):
		stance = maxf(stance - tune(&"brute/stance_decay") * delta, 0.0)
	_refresh_bar()


func tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Share of the bar that is full, 0..1.
func fill() -> float:
	var top := tune(&"brute/stance_max")
	return clampf(stance / top, 0.0, 1.0) if top > 0.0 else 0.0


## True while the brute is open after its stance broke: it takes more damage.
func is_broken() -> bool:
	return _broken_left > 0.0


## Adds `amount` for `reason`; a full bar breaks the stance. Nothing on a dead
## brute, nothing while a break keeps him stunned (rules §7: no chain of breaks).
func add(amount: float, reason: StringName) -> void:
	if amount <= 0.0 or is_broken() or _brute == null or _brute.health == null or _brute.health.is_dead():
		return
	_since_gain = 0.0
	last_reason = reason
	stance += amount
	if stance >= tune(&"brute/stance_max"):
		_break()
	_refresh_bar()


func _break() -> void:
	stance = 0.0
	_broken_left = tune(&"brute/stance_stun")
	_brute.stun(_broken_left)
	Events.camera_shake_requested.emit(BREAK_SHAKE)


func _wire_health() -> void:
	if _brute == null or _brute.health == null:
		return
	_brute.health.damaged.connect(_on_damaged)
	var before := _brute.health.pre_hit
	_brute.health.pre_hit = func(hit: HitInfo) -> bool:
		# A broken stance: the damage is scaled, then whatever the brute had decides.
		if is_broken():
			hit.amount *= tune(&"brute/stance_damage_scale")
		if before.is_valid():
			return before.call(hit)
		return true


func _on_damaged(hit: HitInfo) -> void:
	# The damage of a wall slam carries the kind of the push: it counts once, by Events.wall_slammed.
	if hit == null or hit.tag == Enemy.WALL_TAG:
		return
	if hit.kind == HitInfo.KIND_MELEE and hit.tag == Fists.FINISHER_TAG:
		add(tune(&"brute/stance_finisher"), REASON_FINISHER)
	elif hit.kind == HitInfo.KIND_MELEE and hit.tag == Fists.DASH_STRIKE_TAG:
		add(tune(&"brute/stance_dash"), REASON_DASH)
	elif hit.kind == HitInfo.KIND_DRUM and _module_ready:
		_module_ready = false
		add(tune(&"brute/stance_module"), REASON_MODULE)


func _on_throw_hit(victim: Node3D, _thrown: Node3D) -> void:
	if victim == _brute:
		add(tune(&"brute/stance_thrown"), REASON_THROWN)


func _on_wall_slammed(enemy: Node3D, _hit: HitInfo) -> void:
	if enemy == _brute:
		add(tune(&"brute/stance_wall"), REASON_WALL)


func _on_drum_fired(_result: Dictionary) -> void:
	_module_ready = true


func _build_bar() -> void:
	_back = _bar_quad("StanceBack", BAR_SIZE, BAR_BACK, 0)
	_fill_material = StandardMaterial3D.new()
	_fill = _bar_quad("StanceFill", BAR_SIZE, BAR_FILL, 1)
	_refresh_bar()


func _bar_quad(quad_name: String, size: Vector2, color: Color, priority: int) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = priority
	material.albedo_color = color
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = material
	var quad := MeshInstance3D.new()
	quad.name = quad_name
	quad.mesh = mesh
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.position = Vector3(0.0, BAR_HEIGHT, 0.0)
	add_child(quad)
	return quad


func _refresh_bar() -> void:
	if _fill == null:
		return
	var shown := stance > 0.0 or is_broken()
	_back.visible = shown
	_fill.visible = shown
	var share := 1.0 if is_broken() else fill()
	var mesh := _fill.mesh as QuadMesh
	mesh.size = Vector2(BAR_SIZE.x * share, BAR_SIZE.y)
	# Billboarded: the offset to the left edge is along the camera's right.
	mesh.center_offset = Vector3(-BAR_SIZE.x * (1.0 - share) * 0.5, 0.0, 0.0)
	(mesh.material as StandardMaterial3D).albedo_color = BAR_BROKEN if is_broken() else BAR_FILL
