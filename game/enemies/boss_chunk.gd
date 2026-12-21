## A chunk of plaster off the ceiling in the Triple-Faced's collapse (rules
## §7а.4, the cleaner): first, for `shadow_sec`, the red telegraph of where it
## falls (§7а.2: an outline and its growing fill - it is about to strike) and
## the dust off the ceiling, then it falls - `damage` on whoever is within `radius`, the hero
## (the creeps only while `enemy/friendly_fire` is on - task 110: off), not her - and lies
## for `block_sec` as an obstacle: bodies,
## routes and her charge stop at it (RoomLayout.blocks). The debris of task 5's
## props, no signal colour; the dust grey. §8ян.8 (task 33.10, the author:
## «камни, которые падают с потолка, должны исчезать достаточно быстро»):
## `block_sec` 2 s (boss/cleaner/collapse_block), then it crumbles to dust in
## CRUMBLE_SEC - no body, no block, out of its group at once; the node goes
## when its dust has settled.
class_name BossChunk
extends Node3D

const GROUP := &"boss_chunks"
const TAG := &"chunk"
const FLOOR_Y := 0.03
const FALL_FROM := 3.2
const FALL_SEC := 0.15
## The debris of task 5 it is: a heap for a small one, a bigger heap or a slab
## for a big one (from BIG_FROM m of radius); it lies as a block of its footprint,
## its height growing with it.
const SMALL_MODELS: Array[String] = ["rubble_pile"]
const BIG_MODELS: Array[String] = ["building_pile", "slab_collapsed"]
const BIG_FROM := 1.1
const FOOTPRINT := 1.6
const HEIGHT_PER_RADIUS := 0.5
const COLOR_DUST := Color(0.7, 0.68, 0.64, 0.5)
const COLOR_STAND_IN := Color(0.62, 0.6, 0.56)
const SHAKE := 0.15
## §8ян.8: it sinks and shrinks to dust this long once its time is up.
const CRUMBLE_SEC := 0.3
## Her telegraph's outline (Boss.RING_WIDTH).
const RING_WIDTH := 0.2
## Rules §8в.16: a body under it as it lands is set out of its footprint - the
## widest body looked for (her 0.85 m), the ways tried, the gap to the stone.
const SET_OUT_REACH := 0.9
const SET_OUT_WAYS := 16
const SET_OUT_GAP := 0.05
## QA's seed 86: no way out free at the square's edge (chunks lying round) - the
## ways looked for this much further out, step by step, before the nearest one.
const SET_OUT_FURTHER: Array[float] = [0.5, 1.0, 1.5, 2.0]

enum Phase { SHADOW, FALLING, LYING, CRUMBLING, GONE_OFF }

var source: Node3D
var at: Vector3 = Vector3.ZERO
var shadow_sec: float = 0.6
var damage: float = 15.0
var radius: float = 0.8
var block_sec: float = 5.0

var _phase: Phase = Phase.SHADOW
var _time: float = 0.0
var _telegraph: Telegraph
var _dust: CPUParticles3D
var _piece: Node3D
var _arena: Arena
var _rect: Rect2 = Rect2()


## Call before add_child() (under the room's geometry or the scene): a chunk
## falling on `p_at` after `p_shadow` seconds of its shadow.
func setup(p_source: Node3D, p_at: Vector3, p_shadow: float, p_damage: float, p_radius: float, p_block: float) -> BossChunk:
	source = p_source
	at = Vector3(p_at.x, 0.0, p_at.z)
	shadow_sec = p_shadow
	damage = p_damage
	radius = p_radius
	block_sec = p_block
	return self


func _ready() -> void:
	name = "BossChunk"
	add_to_group(GROUP)
	top_level = true
	global_position = at
	_telegraph = Telegraph.new()
	_telegraph.name = "Telegraph"
	_telegraph.ring_width = RING_WIDTH
	add_child(_telegraph)
	_telegraph.show_circle(at, radius, 0.0)
	_dust = _make_dust()
	add_child(_dust)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_time += delta
	match _phase:
		Phase.SHADOW:
			_telegraph.show_circle(at, radius, clampf(_time / maxf(shadow_sec, 0.01), 0.0, 1.0))
			# It falls in the last FALL_SEC of its telegraph (the author: quicker).
			if _time >= maxf(shadow_sec - FALL_SEC, 0.0):
				_phase = Phase.FALLING
				_time = 0.0
				_piece = _make_piece()
				add_child(_piece)
		Phase.FALLING:
			_telegraph.show_circle(at, radius, clampf((shadow_sec - FALL_SEC + _time) / maxf(shadow_sec, 0.01), 0.0, 1.0))
			var share := clampf(_time / FALL_SEC, 0.0, 1.0)
			_piece.position.y = lerpf(FALL_FROM, 0.0, share * share)
			if _time >= FALL_SEC:
				_land()
		Phase.LYING:
			if _time >= block_sec:
				_crumble()
		Phase.CRUMBLING:
			var share := clampf(_time / CRUMBLE_SEC, 0.0, 1.0)
			if _piece != null:
				_piece.scale = Vector3(1.0 - share * 0.4, maxf(1.0 - share, 0.01), 1.0 - share * 0.4)
				_piece.visible = share < 1.0
			if _time >= CRUMBLE_SEC + _dust.lifetime:
				queue_free()


func _exit_tree() -> void:
	_unblock()


## True once it has fallen and lies in the way.
func is_lying() -> bool:
	return _phase == Phase.LYING


## True while only its shadow is on the floor (nothing falls yet).
func in_shadow() -> bool:
	return _phase == Phase.SHADOW


## Task 79.3: its shadow out, no fall (her run's way, BossRuns.clear_way); none past its shadow.
func call_off() -> void:
	if _phase == Phase.SHADOW:
		_phase = Phase.GONE_OFF
		_telegraph.clear()
		queue_free()


func _land() -> void:
	Events.sfx.emit(&"chunk_land", global_position)  # Task 47.7, No. 99.
	_phase = Phase.LYING
	_time = 0.0
	_piece.position.y = 0.0
	_telegraph.clear()
	# The dust it raises where it lands.
	_dust.position = Vector3(0.0, 0.2, 0.0)
	_dust.direction = Vector3.UP
	_dust.gravity = Vector3(0.0, 0.5, 0.0)
	_dust.restart()
	Events.camera_shake_requested.emit(SHAKE)
	_strike()
	_set_out()
	_block()


## §8ян.8: its time up - no body, no block, out of the chunks; dust off it as
## it sinks (CRUMBLE_SEC).
func _crumble() -> void:
	Events.sfx.emit(&"chunk_crumble", global_position)  # Task 47.7, No. 100.
	_phase = Phase.CRUMBLING
	_time = 0.0
	remove_from_group(GROUP)
	var body := get_node_or_null(^"Body")
	if body != null:
		body.queue_free()
	_unblock()
	_dust.position = Vector3(0.0, _height() * 0.5, 0.0)
	_dust.direction = Vector3.UP
	_dust.gravity = Vector3(0.0, -1.0, 0.0)
	_dust.emission_box_extents = Vector3(_side() * 0.5, _height() * 0.5, _side() * 0.5)
	_dust.amount = 28
	_dust.restart()


## True once it is crumbling to dust (§8ян.8): no longer in the way.
func is_crumbling() -> bool:
	return _phase == Phase.CRUMBLING


## `damage` on the hero within `radius` (and the creeps while enemy/friendly_fire is on), not on her.
func _strike() -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
	query.collision_mask = Layers.PLAYER_HURTBOX | (Layers.ENEMY_HURTBOX if Tuning.f(&"enemy/friendly_fire", Enemy.BASE_TUNING[&"enemy/friendly_fire"]) > 0.0 else 0)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var hurtbox := result.get("collider") as Hurtbox
		if hurtbox == null or (is_instance_valid(source) and hurtbox.get_parent() == source):
			continue
		var away := Vector3(hurtbox.global_position.x - at.x, 0.0, hurtbox.global_position.z - at.z)
		hurtbox.take_hit(HitInfo.make(damage, HitInfo.KIND_AREA, source if is_instance_valid(source) else self, away.normalized() if away.length() > 0.01 else Vector3.FORWARD, 0.0, TAG))


## Rules §8в.16 (the author: the hero stuck in the stone): whoever stands where
## it lands - the hero under an aimed one, a creep, she - is set out of its
## footprint first, at the nearest free place along one of SET_OUT_WAYS, not
## shut in the block it becomes.
func _set_out() -> void:
	var half := _side() * 0.5
	var shape := BoxShape3D.new()
	shape.size = Vector3(_side() + 2.0 * SET_OUT_REACH, 2.0, _side() + 2.0 * SET_OUT_REACH)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
	query.collision_mask = Layers.PLAYER_BODY | Layers.ENEMY_BODY
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var space := get_world_3d().direct_space_state
	var bodies: Array[CharacterBody3D] = []
	for result: Dictionary in space.intersect_shape(query, 32):
		var found := result.get("collider") as CharacterBody3D
		if found != null and not bodies.has(found):
			bodies.append(found)
	# QA's seed 86: his body off PLAYER_BODY (a dash's end held by a body near, a
	# flight) is under it all the same - the hero found by his place, not his layer.
	var hero := get_tree().get_first_node_in_group(&"player") as CharacterBody3D
	if hero != null and not bodies.has(hero):
		bodies.append(hero)
	for body in bodies:
		var reach := half + _radius_of(body) + SET_OUT_GAP
		var offset := Vector2(body.global_position.x - at.x, body.global_position.z - at.z)
		if absf(offset.x) >= reach or absf(offset.y) >= reach:
			continue
		var to := _way_out(offset, reach, _radius_of(body), body, space)
		body.global_position = Vector3(at.x + to.x, body.global_position.y, at.z + to.y)
		body.velocity = Vector3.ZERO


## The nearest place out of the square of half-side `reach` round its spot from
## `offset` (both from its centre): of SET_OUT_WAYS directions, the shortest way
## to a place free for a circle of `radius` - in the room and clear of the walls,
## columns and the chunks lying; none free at the square's edge, further out
## (SET_OUT_FURTHER, QA's seed 86); the shortest of all when none is free at all.
func _way_out(offset: Vector2, reach: float, radius: float, body: CharacterBody3D, space: PhysicsDirectSpaceState3D) -> Vector2:
	var first := _ways(offset, reach)
	var found := _free_way(first, radius, body, space)
	if found.is_finite():
		return found
	for further in SET_OUT_FURTHER:
		found = _free_way(_ways(offset, reach + further), radius, body, space)
		if found.is_finite():
			return found
	# QA's seed 6 (boss_lobby, abdfe88): none free even further (a corner, the
	# family's things, chunks lying) - she was set into a thing. The nav's open
	# cell for the body's radius nearest a way out, out of this square.
	found = _nav_way(first, reach, radius)
	return found if found.is_finite() else first[0]


## Of `ways` (from its centre), the nav's open cell for `radius` nearest each,
## the first out of the square of half-side `reach`; INF when there is none.
func _nav_way(ways: Array[Vector2], reach: float, radius: float) -> Vector2:
	var arena := get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) as Arena
	if arena == null or arena.nav == null:
		return Vector2.INF
	var nav := arena.nav.with_radius(radius + Enemy.NAV_MARGIN)
	for way in ways:
		var local := arena.to_local(Vector3(at.x + way.x, 0.0, at.z + way.y))
		var open := nav.nearest_open(Vector2(local.x, local.z))
		var back := arena.to_global(Vector3(open.x, 0.0, open.y))
		var out := Vector2(back.x - at.x, back.z - at.z)
		if absf(out.x) >= reach - 0.01 or absf(out.y) >= reach - 0.01:
			return out
	return Vector2.INF


## SET_OUT_WAYS places on the square of half-side `reach`, nearest `offset` first.
func _ways(offset: Vector2, reach: float) -> Array[Vector2]:
	var ways: Array[Vector2] = []
	for k in SET_OUT_WAYS:
		var direction := Vector2.from_angle(TAU * float(k) / float(SET_OUT_WAYS))
		var along := INF
		if absf(direction.x) > 0.001:
			along = minf(along, (reach - signf(direction.x) * offset.x) / absf(direction.x))
		if absf(direction.y) > 0.001:
			along = minf(along, (reach - signf(direction.y) * offset.y) / absf(direction.y))
		ways.append(offset + direction * maxf(along, 0.0))
	ways.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(offset) < b.distance_squared_to(offset))
	return ways


## The first of `ways` free for a circle of `radius`; INF when none is.
func _free_way(ways: Array[Vector2], radius: float, body: CharacterBody3D, space: PhysicsDirectSpaceState3D) -> Vector2:
	var probe := SphereShape3D.new()
	probe.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.collision_mask = Layers.WORLD
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [body.get_rid()]
	var arena := get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) as Arena
	for way in ways:
		var spot := Vector3(at.x + way.x, 0.0, at.z + way.y)
		if arena != null and arena.layout != null:
			var local := arena.to_local(spot)
			if not arena.layout.is_free(Vector2(local.x, local.z), radius):
				continue
		query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * (radius + 0.3))
		if space.intersect_shape(query, 1).is_empty():
			return way
	return Vector2.INF


## The radius of a body: an enemy's own, the hero's capsule.
func _radius_of(body: CharacterBody3D) -> float:
	if body is Enemy:
		return (body as Enemy).body_radius
	for child in body.get_children():
		var collision := child as CollisionShape3D
		if collision != null and collision.shape is CapsuleShape3D:
			return (collision.shape as CapsuleShape3D).radius
	return SET_OUT_REACH


## It lies in the way: a body of WORLD, and a block of the room for the routes.
func _block() -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(_side(), _height(), _side())
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, _height() * 0.5, 0.0)
	body.add_child(collision)
	add_child(body)
	_arena = get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) as Arena
	if _arena != null and _arena.layout != null:
		var local := _arena.to_local(at)
		_rect = Rect2(Vector2(local.x, local.z) - Vector2(_side(), _side()) * 0.5, Vector2(_side(), _side()))
		_arena.layout.blocks.append(_rect)
		if _arena.nav != null:
			_arena.nav.open(_rect)


func _unblock() -> void:
	if _arena != null and is_instance_valid(_arena) and _arena.layout != null and _rect.has_area():
		_arena.layout.blocks.erase(_rect)
		if _arena.nav != null:
			_arena.nav.open(_rect)
		_rect = Rect2()


## The side of its footprint and its height, by its size.
func _side() -> float:
	return radius * FOOTPRINT


func _height() -> float:
	return clampf(radius * HEIGHT_PER_RADIUS, 0.25, 0.8)


## The debris of task 5 (a heap, a slab), turned at random; a grey box while
## there is none.
func _make_piece() -> Node3D:
	var holder := Node3D.new()
	holder.name = "Piece"
	holder.position.y = FALL_FROM
	var models := BIG_MODELS if radius >= BIG_FROM else SMALL_MODELS
	var name_of := models[absi(hash(at)) % models.size()]
	var scene := ObstacleLook.scene_of(name_of)
	if scene != null:
		var model := scene.instantiate() as Node3D
		var box := ObstacleLook.bounds_of(name_of)
		var scale := minf(_side() / maxf(maxf(box.size.x, box.size.z), 0.01), _height() * 1.6 / maxf(box.size.y, 0.01))
		var turn := Node3D.new()
		turn.rotation.y = float(absi(hash(at * 3.0)) % 360) * PI / 180.0
		model.scale = Vector3.ONE * scale
		model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
		turn.add_child(model)
		holder.add_child(turn)
		return holder
	var block := BoxMesh.new()
	block.size = Vector3(_side(), _height(), _side())
	var grey := StandardMaterial3D.new()
	grey.albedo_color = COLOR_STAND_IN
	block.material = grey
	var mesh := MeshInstance3D.new()
	mesh.mesh = block
	mesh.position.y = _height() * 0.5
	holder.add_child(mesh)
	return holder


## The dust off the ceiling over its spot, and again where it lands.
func _make_dust() -> CPUParticles3D:
	var mote := SphereMesh.new()
	mote.radius = 0.05
	mote.height = 0.1
	mote.radial_segments = 6
	mote.rings = 3
	var grey := StandardMaterial3D.new()
	grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grey.vertex_color_use_as_albedo = true
	mote.material = grey
	var dust := CPUParticles3D.new()
	dust.name = "Dust"
	dust.mesh = mote
	dust.amount = 18
	dust.lifetime = 0.8
	dust.position = Vector3(0.0, FALL_FROM, 0.0)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(radius * 0.5, 0.05, radius * 0.5)
	dust.direction = Vector3.DOWN
	dust.spread = 20.0
	dust.gravity = Vector3(0.0, -4.0, 0.0)
	dust.initial_velocity_min = 0.5
	dust.initial_velocity_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0, COLOR_DUST)
	fade.set_color(1, Color(COLOR_DUST, 0.0))
	dust.color_ramp = fade
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dust
