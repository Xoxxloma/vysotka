## Rules §8у.2, §8у.13 (task 21, idea 5): a piece of the Brigade's chain between
## two of its workers - links of primitives (tori, the bar 0.15 m thick), along
## the line between their hands, sagging when the two stand nearer than its
## length in the formation. Taut (90 % of its length or more) and moving: its
## links glow red (danger) and it strikes the hero it touches - t2boss/chain_damage
## and a push away from it; slack: dark grey, harmless. The dash goes through it
## (the hero's i-frames: Health.invulnerable; «Встречный» told by note_dodged).
## Task 64.13 (the author: «попробуй ослабь цепь бригады да»): the hero bitten by the
## chain - any piece of it, the ring's squeeze too - at most once in t2boss/chain_rehit
## 0.8 s (bite()): he has no i-frames after a hit (player/hurt_invuln 0), and the
## pieces in turn bit him 2-4 times in 0.3-0.8 s (the critic, 63.4).
## §8у.14: stretched past 1.25 of its length it counts torn - grey, harmless.
class_name BrigadeChain
extends Node3D

## A link: its ring's outer radius, its bar's radius (0.15 m thick), the pitch
## of the links along the chain.
const LINK_RADIUS := 0.22
const BAR_RADIUS := 0.075
const PITCH := 0.32
## The hands' height of a worker the chain runs at; the lowest a sag goes.
const HAND_HEIGHT := 1.15
const FLOOR_CLEAR := 0.12
## Taut from this share of its length on.
const TAUT_SHARE := 0.9
## §8у.14 (the critic's: it struck stretched to 18 m): longer than this share of
## its length it counts torn - grey, harmless.
const TORN_SHARE := 1.25
## The hero touched within this (flat) of the chain's line: his body's radius
## and the links'.
const REACH := 0.45 + LINK_RADIUS
## One strike of a piece this often at most; the Brigade's whole chain bites the hero
## once in t2boss/chain_rehit (bite() - the hero has no i-frames after a hit of his own).
const STRIKE_EVERY := 0.5
const TUNING: Dictionary[StringName, float] = {&"t2boss/chain_rehit": 0.8}
const TAG := &"brigade_chain"
const SLACK_COLOR := Color(0.16, 0.17, 0.18)
const MAX_LINKS := 64

## The two it runs between.
var a: Node3D
var b: Node3D
## Its length in the formation (m): taut at TAUT_SHARE of it.
var length: float = 3.0
## Its formation moves (the Brigade says): taut and moving strikes.
var moving: bool = false
## The damage and push of a strike (the Brigade's knobs).
var damage: float = 20.0
var knockback: float = 9.0
## What it strikes for (HitInfo.source).
var source: Node = null
var links: MultiMeshInstance3D
var _taut_material: StandardMaterial3D
var _slack_material: StandardMaterial3D
var _strike_left: float = 0.0
## Task 64.13: the physics frame each Brigade's chain (its source's id) last bit the hero.
static var _bit_at: Dictionary[int, int] = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Task 64.13: `hit` of the chain of `by` (the Brigade) on the hero's `found` - dodged in
## his i-frames (note_dodged), nothing within t2boss/chain_rehit of its last bite, else
## taken. True when it bit.
static func bite(found: Hurtbox, hit: HitInfo, by: Node) -> bool:
	if found.health != null and found.health.invulnerable:
		found.health.note_dodged(hit)
		return false
	var key := by.get_instance_id() if is_instance_valid(by) else 0
	var now := Engine.get_physics_frames()
	if _bit_at.has(key) and float(now - _bit_at[key]) / float(Engine.physics_ticks_per_second) < tuned(&"t2boss/chain_rehit"):
		return false
	_bit_at[key] = now
	found.take_hit(hit)
	return true


func _ready() -> void:
	# Its links laid in the world's space: it stands at the world's origin, not
	# where the Brigade was as it was made (its spawner moves it after).
	top_level = true
	global_transform = Transform3D.IDENTITY
	links = MultiMeshInstance3D.new()
	links.name = "Links"
	var torus := TorusMesh.new()
	torus.outer_radius = LINK_RADIUS
	torus.inner_radius = LINK_RADIUS - BAR_RADIUS * 2.0
	torus.rings = 12
	torus.ring_segments = 8
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = torus
	multimesh.instance_count = MAX_LINKS
	multimesh.visible_instance_count = 0
	links.multimesh = multimesh
	links.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_slack_material = StandardMaterial3D.new()
	_slack_material.albedo_color = SLACK_COLOR
	_slack_material.metallic = 0.6
	_slack_material.roughness = 0.5
	_taut_material = StandardMaterial3D.new()
	_taut_material.albedo_color = Palette.DANGER.darkened(0.3)
	_taut_material.emission_enabled = true
	_taut_material.emission = Palette.DANGER
	_taut_material.emission_energy_multiplier = 2.0
	# §8як.11: the taut chain (a danger) seen through a column too.
	SeeThrough.show_through(_taut_material, Palette.DANGER)
	links.material_override = _slack_material
	add_child(links)


## Its ends at the hands' height.
func ends() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for body in [a, b]:
		var at := (body as Node3D).global_position if is_instance_valid(body) else Vector3.ZERO
		out.append(Vector3(at.x, at.y + HAND_HEIGHT, at.z))
	return out


## The flat distance between its ends.
func span() -> float:
	var at := ends()
	return Vector2(at[0].x - at[1].x, at[0].z - at[1].z).length()


## True when its two stand at TAUT_SHARE of its length or further.
func is_taut() -> bool:
	return span() >= length * TAUT_SHARE


## §8у.14: stretched past TORN_SHARE of its length - torn, it bites no more.
func is_torn() -> bool:
	return span() > length * TORN_SHARE


## No strike of it for `sec` (the ring's squeeze struck already - §8у.14: its
## push must not throw the hero on the taut chain for a second bite).
func rest(sec: float) -> void:
	_strike_left = maxf(_strike_left, sec)


## True while it strikes what it touches: taut and moving, not torn.
func is_biting() -> bool:
	return moving and is_taut() and not is_torn()


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if not is_instance_valid(a) or not is_instance_valid(b):
		return
	_strike_left = maxf(_strike_left - delta, 0.0)
	_lay()
	if is_biting() and _strike_left <= 0.0:
		_strike()


## The links along the line between the ends, a sag when slack.
func _lay() -> void:
	var at := ends()
	var from := at[0]
	var to := at[1]
	var distance := from.distance_to(to)
	var count := clampi(ceili(maxf(distance, length) / PITCH), 2, MAX_LINKS)
	var slack := maxf(length - distance, 0.0)
	var sag := minf(sqrt(slack * maxf(length, 0.01)) * 0.5, HAND_HEIGHT - FLOOR_CLEAR)
	var way := (to - from).normalized() if distance > 0.001 else Vector3.FORWARD
	var multimesh := links.multimesh
	multimesh.visible_instance_count = count
	for index in count:
		var t := (float(index) + 0.5) / float(count)
		var point := from.lerp(to, t)
		point.y -= sag * 4.0 * t * (1.0 - t)
		# A link's ring along the chain, every other one turned a quarter.
		var forward := way
		var side := forward.cross(Vector3.UP)
		if side.length_squared() < 0.0001:
			side = Vector3.RIGHT
		side = side.normalized()
		var up := side.cross(forward).normalized()
		var basis := Basis(forward, up, side) if index % 2 == 0 else Basis(forward, side, -up)
		multimesh.set_instance_transform(index, Transform3D(basis, point))
	links.material_override = _taut_material if is_biting() else _slack_material


## Strikes a hero within REACH of its line (flat), pushing him off it.
func _strike() -> void:
	var at := ends()
	var middle := (at[0] + at[1]) * 0.5
	var shape := SphereShape3D.new()
	shape.radius = span() * 0.5 + REACH
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, middle)
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 4):
		var found := result.get("collider") as Hurtbox
		if found == null:
			continue
		var point := closest(found.global_position)
		var away := Vector3(found.global_position.x - point.x, 0.0, found.global_position.z - point.z)
		if away.length() > REACH:
			continue
		var hit := HitInfo.make(damage, HitInfo.KIND_CONTACT, source, away.normalized() if away.length() > 0.01 else Vector3.BACK, knockback, TAG)
		var dodged := found.health != null and found.health.invulnerable
		if bite(found, hit, source if is_instance_valid(source) else self):
			_strike_left = STRIKE_EVERY
			Events.sfx.emit(&"chain_lash", found.global_position)  # Task 47.7, No. 115.
		elif dodged:
			_strike_left = STRIKE_EVERY


## The point of its (flat) line nearest `point`, at the hands' height.
func closest(point: Vector3) -> Vector3:
	var at := ends()
	var line := Vector2(at[1].x - at[0].x, at[1].z - at[0].z)
	var to := Vector2(point.x - at[0].x, point.z - at[0].z)
	var t := clampf(to.dot(line) / maxf(line.length_squared(), 0.0001), 0.0, 1.0)
	return at[0].lerp(at[1], t)
