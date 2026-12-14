## A puddle the Triple-Faced left (rules §7а): her cleaner's water, her cook's
## boiling water (task 7). One that burns (burns()) hurts the hero standing in
## it every so often and steams (§7а.2: steam and bubbling, not red; red is for
## what is about to strike). The colour of dull water: no signal colour (§10.8).
## Rules §8щ.2 (task 21, «Термоконтур»): the hero's boiling water - one that
## burns the enemies in it, never him (burns_enemies). Task 56 (§8яф.13, the
## author: «дели урон лужи в секунду на всех врагов в луже и все»): his puddle
## deals its damage of a tick once, in equal parts among those standing in it then
## (divided()); hers burns each whole, as ever.
class_name WaterPuddle
extends Node3D

const GROUP := &"water_puddles"
const FLOOR_Y := 0.025
const COLOR_WATER := Color(0.3, 0.34, 0.38, 0.6)
## Wet (the cleaner's zones, §7а.4): the shine of a wet floor, not blue - light
## glints round its edge and a slow ripple over it, so it reads as lying water,
## not as a shadow of what is about to fall.
const COLOR_WET := Color(0.16, 0.17, 0.18, 0.6)
const COLOR_GLINT := Color(0.82, 0.83, 0.85, 0.55)
const RIPPLE_SEC := 1.6
## Boiling: paler water, and the steam off it.
## Task 47.5 (the author: «некоторые пятна… просто белые круги; у нас есть же
## структура воды»): every puddle the game's water (art/water.gdshader, the
## flood's: ripples and glints), its edge soft - one material a kind, made once;
## the boiling one murky, not the pale disc it was.
const COLOR_BOIL := Color(0.43, 0.43, 0.41, 0.74)
const WATER := preload("res://art/water.gdshader")
## A puddle's soft edge: this share of its radius fades (art/water.gdshader).
const EDGE := 0.18
## 47.5: the steam ragged wisps over the water - the drum's soft puffs (ChamberFx:
## lumpy-edged, turned, growing); at 0.6 its balls read from above as flat white
## circles (the author's «просто белые круги»).
const COLOR_STEAM := Color(0.88, 0.89, 0.9, 0.4)
## The wet zone's edge: its glint ring this wide, its ripple's (47.5: «обводку
## можно делать не такой жирной»).
const GLINT_WIDTH := 0.035
const RIPPLE_WIDTH := 0.022
## The steam by its size (§8ян.8, task 33.10: the cook's puddles 1.5 m - the
## steam as thick over them): puffs a square metre, never fewer than STEAM_LEAST.
const STEAM_PER_M2 := 4.5
const STEAM_LEAST := 14

var centre: Vector3 = Vector3.ZERO
var radius: float = 2.0
var source: Node

var _left: float = 0.0
## A burning one: its damage, how often, its tag (0: it hurts nobody).
var _damage: float = 0.0
var _every: float = 0.5
var _tag: StringName = &""
## Whose hurtboxes it burns: the hero's (hers), the enemies' (his trophy's).
var _mask: int = Layers.PLAYER_HURTBOX
## Its damage of a tick is one portion for all it burns then (§8яф.13); false: each whole.
var _divided: bool = false
var _next: float = 0.0
## A wet zone slows whoever walks in it to this share (1: no slow).
var _slow: float = 1.0
var _ripple: MeshInstance3D
var _ripple_time: float = 0.0
## The water of each kind (wet, boiling, plain): one material each, made once.
static var _waters: Dictionary[StringName, ShaderMaterial] = {}
static var _ripples: NoiseTexture2D
static var _steam_look: StandardMaterial3D
## Task 47: the water and the steam drawn once this game (warm).
static var _warmed: bool = false


## Call before add_child(): a puddle of `p_radius` at `p_centre` for `seconds`.
func setup(p_source: Node, p_centre: Vector3, p_radius: float, seconds: float) -> WaterPuddle:
	source = p_source
	centre = Vector3(p_centre.x, 0.0, p_centre.z)
	radius = p_radius
	_left = seconds
	return self


## Call before add_child(): it burns the hero standing in it, `damage` every
## `every` seconds, tagged `tag`.
func burns(damage: float, every: float, tag: StringName) -> WaterPuddle:
	_damage = damage
	_every = maxf(every, 0.05)
	_tag = tag
	return self


## Call before add_child(): it burns the enemies standing in it (never the
## hero), `damage` every `every` seconds, as the hero's blow (PlayerDamage) of
## `source`, tagged `tag` (§8щ.2).
func burns_enemies(damage: float, every: float, tag: StringName) -> WaterPuddle:
	burns(damage, every, tag)
	_mask = Layers.ENEMY_HURTBOX
	return self


## Call before add_child(): its `damage` of a tick is dealt once, in equal parts
## among the living it burns then - one in it takes it all, five a fifth each
## (§8яф.13); a tick with nobody in it is lost.
func divided() -> WaterPuddle:
	_divided = true
	return self


## True for one that burns the enemies (the hero's).
func burns_enemies_only() -> bool:
	return _mask == Layers.ENEMY_HURTBOX


## Call before add_child(): a wet zone of the cleaner's, slowing to `slow`.
func wets(slow: float) -> WaterPuddle:
	_slow = clampf(slow, 0.05, 1.0)
	return self


## True for a wet zone (it slows).
func is_wet() -> bool:
	return _slow < 1.0


func slow_factor() -> float:
	return _slow


func _ready() -> void:
	name = "WaterPuddle"
	add_to_group(GROUP)
	top_level = true
	global_position = Vector3(centre.x, FLOOR_Y, centre.z)
	# Task 47.7 (Nos. 92, 96): the mop's wet spots slap as they spread; a hot one
	# bubbles and steams while it lies (gone with it).
	if is_wet():
		Events.sfx.emit(&"wet_spots_slap", global_position)
	elif _damage > 0.0:
		Events.sfx_loop.emit(&"boil_puddle_loop", self, true)
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.01
	disc.radial_segments = 32
	var mesh := MeshInstance3D.new()
	mesh.name = "Water"
	mesh.mesh = disc
	mesh.material_override = water_of(&"wet" if is_wet() else (&"boil" if _damage > 0.0 else &"water"))
	mesh.set_instance_shader_parameter(&"puddle_radius", radius)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	if _damage > 0.0 and not is_wet():
		add_child(_steam())
	if is_wet():
		add_child(_ring("Glint", radius, GLINT_WIDTH, COLOR_GLINT))
		_ripple = _ring("Ripple", radius, RIPPLE_WIDTH, COLOR_GLINT)
		add_child(_ripple)


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	if _ripple == null:
		return
	# A slow ripple from the middle out to the edge, fading.
	_ripple_time = fmod(_ripple_time + delta, RIPPLE_SEC)
	var share := _ripple_time / RIPPLE_SEC
	var grown := lerpf(0.2, 0.95, share)
	_ripple.scale = Vector3(grown, 1.0, grown)
	(_ripple.material_override as StandardMaterial3D).albedo_color = Color(COLOR_GLINT, COLOR_GLINT.a * (1.0 - share))


## Task 47 (engineering §7; a window's probe: a material kind's first draw cost
## 30-190 ms, get_rid() alone did not spare it): the water (art/water.gdshader) and
## the steam's soft puffs - the concierge's keys' trail the same kind - drawn once
## a game under `parent` at `at` (under the floor: a fighting room's build,
## RunDirector's warm-up), the Trio's first puddle and throw no long frame.
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or parent == null or not parent.is_inside_tree():
		return
	_warmed = true
	var holder := Node3D.new()
	holder.name = "WaterWarmup"
	holder.top_level = true
	parent.add_child(holder)
	holder.global_position = at + Vector3(0.0, -4.0, 0.0)
	var disc := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 0.05
	shape.bottom_radius = 0.05
	shape.height = 0.01
	disc.mesh = shape
	disc.material_override = water_of(&"boil")
	holder.add_child(disc)
	if _steam_look == null:
		_steam_look = ChamberFx._soft_smoke()
	# Drawn as particles are (their own way to the card), all at once.
	var puffs := CPUParticles3D.new()
	puffs.name = "Steam"
	puffs.mesh = ChamberFx._soft_puff(0.05)
	puffs.material_override = _steam_look
	puffs.amount = 2
	puffs.explosiveness = 1.0
	puffs.emitting = true
	holder.add_child(puffs)
	parent.get_tree().create_timer(0.2, true, false, true).timeout.connect(holder.queue_free)


## Task 47.5: the water of `kind` (&"wet", &"boil", &"water") - the game's water
## (art/water.gdshader) in its colour, its edge soft; one a kind, shared.
static func water_of(kind: StringName) -> ShaderMaterial:
	if _waters.has(kind):
		return _waters[kind]
	if _ripples == null:
		# The flood's ripples (§8ям.9): a seamless noise as a normal map.
		var noise := FastNoiseLite.new()
		noise.frequency = 0.04
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_ripples = NoiseTexture2D.new()
		_ripples.width = 256
		_ripples.height = 256
		_ripples.seamless = true
		_ripples.as_normal_map = true
		_ripples.bump_strength = 6.0
		_ripples.noise = noise
	var water := ShaderMaterial.new()
	water.shader = WATER
	water.set_shader_parameter(&"water_color", {&"wet": COLOR_WET, &"boil": COLOR_BOIL}.get(kind, COLOR_WATER))
	water.set_shader_parameter(&"ripples", _ripples)
	water.set_shader_parameter(&"edge", EDGE)
	# A puddle's ripples finer than the flood's floor (a few metres across), deeper
	# and their glints sharper - a small disc reads as water by them.
	water.set_shader_parameter(&"scale", 0.45)
	water.set_shader_parameter(&"normal_depth", 1.4)
	water.set_shader_parameter(&"roughness", 0.04)
	_waters[kind] = water
	return water


## A thin light ring of `ring_radius`, `width` wide, on the water.
func _ring(ring_name: String, ring_radius: float, width: float, colour: Color) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = maxf(ring_radius - width, 0.01)
	ring.outer_radius = ring_radius
	ring.rings = 40
	ring.ring_segments = 6
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.albedo_color = colour
	var mesh := MeshInstance3D.new()
	mesh.name = ring_name
	mesh.mesh = ring
	mesh.material_override = light
	mesh.position.y = 0.01
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	if _damage <= 0.0:
		return
	_next -= delta
	if _next > 0.0:
		return
	var burnt := false
	var boxes := _hurtboxes_in()
	var damage := _damage
	if _divided:
		# One portion for all the living in it now (a dead one's hurtbox takes no part).
		boxes = boxes.filter(func(box: Hurtbox) -> bool: return box.health != null and not box.health.is_dead())
		damage = _damage / float(maxi(boxes.size(), 1))
	for hurtbox in boxes:
		var to := Vector3(hurtbox.global_position.x - centre.x, 0.0, hurtbox.global_position.z - centre.z)
		var away := to.normalized() if to.length() > 0.01 else Vector3.FORWARD
		if burns_enemies_only():
			hurtbox.take_hit(PlayerDamage.hit(damage, HitInfo.KIND_AREA, source, away, 0.0, _tag))
		else:
			hurtbox.take_hit(HitInfo.make(damage, HitInfo.KIND_AREA, source if is_instance_valid(source) else self, away, 0.0, _tag))
		burnt = true
	if burnt:
		_next = _every


## The hurtboxes it burns (the hero's; the enemies' for his) standing in it.
func _hurtboxes_in() -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(centre.x, 1.0, centre.z))
	query.collision_mask = _mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var collider: Variant = result.get("collider")
		if collider is Hurtbox:
			out.append(collider as Hurtbox)
	return out


## The steam and the bubbles off boiling water: pale puffs rising from all of it.
func _steam() -> CPUParticles3D:
	# 47.5: the drum's soft puffs turned to the camera (one material for all).
	if _steam_look == null:
		_steam_look = ChamberFx._soft_smoke()
	var steam := CPUParticles3D.new()
	steam.name = "Steam"
	steam.mesh = ChamberFx._soft_puff(0.42)
	steam.material_override = _steam_look
	steam.angle_max = 180.0
	steam.angular_velocity_min = -40.0
	steam.angular_velocity_max = 40.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.6))
	grow.add_point(Vector2(1.0, 1.5))
	steam.scale_amount_curve = grow
	steam.amount = maxi(STEAM_LEAST, roundi(STEAM_PER_M2 * PI * radius * radius))
	steam.lifetime = 0.9
	# Born just over the water, in a flat layer: none under its surface.
	steam.position = Vector3(0.0, 0.15, 0.0)
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	steam.emission_box_extents = Vector3(radius * 0.6, 0.02, radius * 0.6)
	steam.direction = Vector3.UP
	steam.spread = 15.0
	steam.gravity = Vector3(0.0, 0.6, 0.0)
	steam.initial_velocity_min = 0.4
	steam.initial_velocity_max = 0.9
	steam.scale_amount_min = 0.6
	steam.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, COLOR_STEAM)
	fade.set_color(1, Color(COLOR_STEAM, 0.0))
	steam.color_ramp = fade
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return steam


## Seconds it stays.
func left() -> float:
	return maxf(_left, 0.0)


## True when `point` (any height) stands in it.
func holds(point: Vector3) -> bool:
	return Vector2(point.x - centre.x, point.z - centre.z).length() <= radius


## The puddles of the scene `node` is in, not going.
static func all(node: Node) -> Array[WaterPuddle]:
	var out: Array[WaterPuddle] = []
	if node == null or not node.is_inside_tree():
		return out
	for found in node.get_tree().get_nodes_in_group(GROUP):
		if found is WaterPuddle and not found.is_queued_for_deletion():
			out.append(found as WaterPuddle)
	return out
