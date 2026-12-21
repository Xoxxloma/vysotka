## Rules §8ф.3 with the critic's §8ф.7 (task 21, idea 6): the core's red beam.
## Its telegraph a thin red line `roof/beam_warn` 1 s where it begins; then it
## sweeps `roof/beam_arc` 90° of the roof in `roof/beam_sweep` 3 s, `roof/beam_width`
## 0.8 m wide, cut by the first thing it meets (cover holds it). Whoever it
## crosses takes `roof/beam_damage` 30, once a sweep - the hero; the enemies only
## while `enemy/friendly_fire` is on (task 110: off); never the core's own antennas. The dash
## goes through it (he is untouchable in it, §1).
class_name RoofBeam
extends Node3D

const GROUP := &"roof_beams"
const TAG := &"roof_beam"
const LENGTH := 22.0
## From the core's middle the beam begins this far out (its own body).
const FROM := 1.2
const HEIGHT := 0.5
const LINE_WIDTH := 0.08
const COLOR_BEAM := Color(0.95, 0.13, 0.1, 0.85)
const SECTOR_STEPS := 12

enum Phase { WARN, SWEEP, DONE }

var phase: Phase = Phase.WARN
var core: HouseCore
var centre: Vector3 = Vector3.ZERO
## The yaw it begins at (its direction (sin, 0, cos)) and the signed arc it turns.
var start: float = 0.0
var sweep: float = 0.0
## Whom it struck this sweep (tests): their instance ids.
var struck: Array[int] = []
var _warn: float = 1.0
var _sweep_sec: float = 3.0
var _width: float = 0.8
var _age: float = 0.0
var _angle: float = 0.0
var _telegraph: Telegraph
var _beam: MeshInstance3D


func setup(p_core: HouseCore, p_centre: Vector3, p_start: float, p_sweep: float) -> void:
	core = p_core
	centre = Vector3(p_centre.x, 0.0, p_centre.z)
	start = p_start
	sweep = p_sweep
	_angle = start
	_warn = maxf(p_core.tune(&"roof/beam_warn"), 0.0)
	_sweep_sec = maxf(p_core.tune(&"roof/beam_sweep"), 0.05)
	_width = maxf(p_core.tune(&"roof/beam_width"), 0.05)


func _ready() -> void:
	add_to_group(GROUP)
	top_level = true
	_telegraph = Telegraph.new()
	_telegraph.name = "Telegraph"
	add_child(_telegraph)
	_beam = MeshInstance3D.new()
	_beam.name = "Beam"
	var bar := BoxMesh.new()
	bar.size = Vector3(_width, 0.22, 1.0)
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	red.albedo_color = COLOR_BEAM
	# §8як.11: the beam seen through a column too.
	SeeThrough.show_through(red, COLOR_BEAM)
	bar.material = red
	_beam.mesh = bar
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	add_child(_beam)
	var reach := _reach(start)
	_telegraph.show_line(centre + _dir(start) * FROM, centre + _dir(start) * reach, LINE_WIDTH, 0.9)


func is_warning() -> bool:
	return phase == Phase.WARN


func is_sweeping() -> bool:
	return phase == Phase.SWEEP


## The yaw it points at now.
func angle() -> float:
	return _angle


## The part of the roof it has still to cross (world XZ polygon): the bot keeps out.
func sector() -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(centre.x, centre.z)])
	var from := _angle
	var left := start + sweep - _angle
	for step in SECTOR_STEPS + 1:
		var yaw := from + left * float(step) / float(SECTOR_STEPS)
		var point := centre + _dir(yaw) * LENGTH
		out.append(Vector2(point.x, point.z))
	return out


## The wedge it crosses in the next `seconds` (from where it points now, or
## from where it begins in its telegraph), grown by its half width: the soak
## bot's strip to be out of; and the seconds till it begins to cross it.
func ahead(seconds: float) -> PackedVector2Array:
	var speed := sweep / _sweep_sec
	var from := _angle
	var to := clampf(_angle + speed * seconds, minf(start, start + sweep), maxf(start, start + sweep))
	var out := PackedVector2Array()
	var back := _dir(from - PI * 0.5 * signf(sweep)) * (_width * 0.5 + 0.4)
	out.append(Vector2(centre.x + back.x, centre.z + back.z))
	for step in 7:
		var yaw := lerpf(from, to, float(step) / 6.0)
		var point := centre + _dir(yaw) * LENGTH
		out.append(Vector2(point.x, point.z))
	var far_back := centre + _dir(from) * LENGTH + back
	out.insert(1, Vector2(far_back.x, far_back.z))
	return out


## Seconds till it strikes: its telegraph's left, 0 while it sweeps.
func strike_left() -> float:
	return maxf(_warn - _age, 0.0) if phase == Phase.WARN else 0.0


func cancel() -> void:
	phase = Phase.DONE
	queue_free()


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if phase == Phase.DONE:
		return
	if not is_instance_valid(core) or core.is_fallen():
		cancel()
		return
	_age += delta
	if phase == Phase.WARN:
		if _age < _warn:
			return
		phase = Phase.SWEEP
		_age = 0.0
		_telegraph.clear()
		# Task 47.7 (No. 126): its crackle while it sweeps (gone with it).
		Events.sfx_loop.emit(&"core_beam_loop", self, true)
		_beam.visible = true
	var share := clampf(_age / _sweep_sec, 0.0, 1.0)
	_angle = start + sweep * share
	var reach := _reach(_angle)
	_place_beam(reach)
	_strike(reach)
	if share >= 1.0:
		cancel()


## How far it reaches along `yaw`: the first thing in its way (cover), else LENGTH.
func _reach(yaw: float) -> float:
	if not is_inside_tree():
		return LENGTH
	var from := centre + _dir(yaw) * FROM + Vector3(0.0, HEIGHT, 0.0)
	var to := centre + _dir(yaw) * LENGTH + Vector3(0.0, HEIGHT, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return LENGTH
	return FROM + from.distance_to(hit["position"])


func _place_beam(reach: float) -> void:
	var dir := _dir(_angle)
	var length := maxf(reach - FROM, 0.1)
	_beam.scale = Vector3(1.0, 1.0, length)
	_beam.global_transform = Transform3D(Basis(Vector3.UP, _angle), centre + dir * (FROM + length * 0.5) + Vector3(0.0, HEIGHT, 0.0))
	_beam.scale = Vector3(1.0, 1.0, length)


## The hurtboxes under it now, struck once a sweep each (not the core's own).
func _strike(reach: float) -> void:
	var length := maxf(reach - FROM, 0.1)
	var shape := BoxShape3D.new()
	shape.size = Vector3(_width, 2.4, length)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(Vector3.UP, _angle), centre + _dir(_angle) * (FROM + length * 0.5) + Vector3(0.0, 1.0, 0.0))
	query.collision_mask = Layers.PLAYER_HURTBOX | (Layers.ENEMY_HURTBOX if Tuning.f(&"enemy/friendly_fire", Enemy.BASE_TUNING[&"enemy/friendly_fire"]) > 0.0 else 0)  # Task 110.
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 32):
		var collider: Variant = result.get("collider")
		if collider is not Hurtbox:
			continue
		var box: Hurtbox = collider
		var owner_node := box.get_parent()
		if owner_node is RoofAntenna or owner_node is HouseCore:
			continue
		var id := box.get_instance_id()
		if struck.has(id):
			continue
		var across := _dir(_angle + PI * 0.5 * signf(sweep))
		# §8яу.42: read as it strikes - «Злые» come in its telegraph count (HouseCore.DEALT).
		if box.take_hit(HitInfo.make(core.tune(&"roof/beam_damage"), HitInfo.KIND_AREA, core, across, 0.0, TAG)):
			struck.append(id)
			Events.sfx.emit(&"beam_hit", box.global_position)  # Task 47.7, No. 127.


static func _dir(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))
