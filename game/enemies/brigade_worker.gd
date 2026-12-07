## Rules §8у.1 (task 21, idea 5): one of the Brigade's five - the brute's model
## at 0.8 of its size in steel grey (the foreman, the middle one of the chain, at
## the brute's own), a red visor (the author, 7 December, on its model: «среди
## врагов единственный без сигнала» - the enemy's red now, VISOR_LIT). No mind of its
## own: the Brigade walks it to its place in the formation (`goal` at `speed`).
## Its own health a sink - every hit on it goes to the Brigade's one bar (Brigade).
## Not grabbed (on the chain), a thrown one stops on it (§8у.13: and stuns it).
class_name BrigadeWorker
extends Enemy

const SCENE := "res://enemies/brigade_worker.tscn"
const ROLE := &"brigade_worker"
## The worker's size of a brute's; the foreman's.
const WORKER_SCALE := 0.8
const FOREMAN_SCALE := 1.0
## Steel grey: the toon's tint and grey (no hue of the model's own kept).
const STEEL := Color(0.62, 0.66, 0.7)
## Its body's health: a sink only, never down (the Brigade's bar takes the hits).
const SINK_HP := 1000000.0

## §8у.5, §8у.13: stunned (by a drum's shot or a thrown one).
signal stunned
## A strong blow pushes it this much of an enemy's push (its chain holds it).
const PUSH_SHARE := 0.35
## The visor: a strip over its eyes on its head's bone (metres; its head's frame).
const VISOR_SIZE := Vector3(0.26, 0.06, 0.08)
const VISOR_AT := Vector3(0.0, 0.07, 0.13)
## Rules §8яд.7 (the critic's check of the Brigade): while it can't be stunned
## (stunned, then t2boss/stun_immune), its red visor dark grey; lit again as it
## may be. A drum's shot on it then - a dull clang (AudioDirector, `clanged`).
const VISOR_DARK := Color(0.2, 0.21, 0.22)
## Its visor lit: the enemy's red (Palette.DANGER).
const VISOR_LIT := Palette.DANGER

## The middle one of the chain, bigger.
var foreman: bool = false
## Where its formation wants it and how fast it may walk there (m/s).
var goal: Vector3 = Vector3.ZERO
var speed: float = 0.0
## Where its formation has it look (flat; Enemy.face); its walk's way while none.
var look_at_way: Vector3 = Vector3.ZERO
var visor: MeshInstance3D
## §8яд.7: the last drum's shot on it came while it couldn't be stunned (the clang).
var clanged: bool = false
var _steel: Array[ShaderMaterial] = []
var _immune_left: float = 0.0
## §8у.14: its way round a thing to its place (_aim).
const ROUND_REPATH_SEC := 0.25
const ROUND_REPATH_MOVED := 0.5
const ROUND_WAYPOINT_NEAR := 0.3
## Its body for the paths: a little under its own (pressed to a thing it still
## stands free), no less than this.
const ROUND_SLACK := 0.1
const ROUND_BODY_MIN := 0.3
var _round_path := PackedVector3Array()
var _round_goal := Vector3.INF
var _round_left: float = 0.0
## §8у.14 (QA, seed 21804): the hero standing between it and its place - it
## walks round him (his body, its own and this room between), not into him.
const HERO_BODY := 0.4
const HERO_ROOM := 0.2


func _init() -> void:
	role = ROLE
	separation_enabled = false


func _ready() -> void:
	super._ready()
	# On one chain they pass through each other (their places cross as the
	# formation turns); the hero and the walls still stop them.
	collision_mask &= ~Layers.ENEMY_BODY
	goal = global_position
	_paint()


func _max_hp() -> float:
	return SINK_HP


func _grown_scale() -> float:
	return Tuning.f(&"brute/scale", 1.2) * (FOREMAN_SCALE if foreman else WORKER_SCALE)


func _knockback_scale() -> float:
	return PUSH_SHARE


func can_be_grabbed() -> bool:
	return false


func stops_thrown() -> bool:
	return true


## §8яа.8: a knocked body this near beyond the two bodies stuns it.
const KNOCK_REACH := 0.3


## §8у.13: only a drum's shot stuns it this way (Enemy.stun after its strike);
## a strong blow only pushes it; a thrown one stuns it through the Brigade.
func stun(_seconds: float) -> void:
	if _last_kind == HitInfo.KIND_DRUM:
		take_stun()


## Stunned t2boss/stun_sec, then t2boss/stun_immune not; false when it may not be.
func take_stun() -> bool:
	if _immune_left > 0.0 or is_stunned() or health == null or health.is_dead():
		return false
	super.stun(Brigade.tuned(&"t2boss/stun_sec"))
	if not is_stunned():
		return false
	_immune_left = Brigade.tuned(&"t2boss/stun_sec") + Brigade.tuned(&"t2boss/stun_immune")
	stunned.emit()
	return true


## §8яд.7: a stun would take now (not stunned, not in its immunity, alive).
func can_be_stunned() -> bool:
	return _immune_left <= 0.0 and not is_stunned() and health != null and not health.is_dead()


## §8яд.7: a drum's shot on it marks whether it could be stunned as it landed -
## before the shot's own stun (Enemy.stun comes after its strike).
func _on_hit_taken(hit: HitInfo) -> void:
	super._on_hit_taken(hit)
	clanged = hit != null and hit.kind == HitInfo.KIND_DRUM and not can_be_stunned()


func _physics_process(delta: float) -> void:
	_immune_left = maxf(_immune_left - delta, 0.0)
	# Rules §8яа.8 (task 22): an enemy knocked into it by the strong strike stuns it.
	if Enemy.knocked_into(self, body_radius, KNOCK_REACH) != null:
		take_stun()
	_light_visor()
	super._physics_process(delta)


## §8яд.7: red while it may be stunned, dark grey while not.
func _light_visor() -> void:
	if visor == null:
		return
	var glow := visor.material_override as StandardMaterial3D
	var colour := VISOR_LIT if can_be_stunned() else VISOR_DARK
	if glow != null and glow.albedo_color != colour:
		glow.albedo_color = colour


## §8у.8: down - its death's pose, standing still (not dead: the Brigade waits
## for the next run).
func fall_down() -> void:
	speed = 0.0
	goal = global_position
	set_physics_process(false)
	# Down, it stops nobody (the critic's and QA's soak: the five fallen in the
	# hall, bodies the room's paths knew nothing of, walled the hero off its
	# last Stakhanovite) and takes no blow.
	collision_layer = 0
	collision_mask = 0
	if hurtbox != null:
		hurtbox.collision_layer = 0
	var look := visual.get_node_or_null(^"Look") as CharacterVisual if visual != null else null
	if look != null and look.has_model() and not look.death_animation.is_empty():
		look.call(&"play_action", look.death_animation)


## Its body's health topped up again (after a hit the Brigade took).
func refill() -> void:
	if health != null:
		health.hp = health.max_hp


## §8у.14: where it walks now - its place, or, the straight way there blocked by
## a thing of the room (from the formation before), the next point of the way
## round it (the room's paths for its body, found again every ROUND_REPATH_SEC or as
## its place moves on).
func _aim(delta: float) -> Vector3:
	if nav == null:
		return goal
	# Blocked: by a thin body's measure (pressed to a thing it is not); the way
	# round for its own body.
	var thin := nav.with_radius(maxf(body_radius * 0.5, ROUND_BODY_MIN))
	if thin.is_walkable_line(global_position, goal):
		_round_path.clear()
		return _round_hero(goal, thin)
	var own := nav.with_radius(maxf(body_radius - ROUND_SLACK, ROUND_BODY_MIN))
	_round_left -= delta
	if _round_path.is_empty() or _round_left <= 0.0 or _round_goal.distance_to(goal) > ROUND_REPATH_MOVED:
		_round_path = own.find_path(global_position, goal)
		_round_goal = goal
		_round_left = ROUND_REPATH_SEC
	while not _round_path.is_empty() and Vector2(_round_path[0].x - global_position.x, _round_path[0].z - global_position.z).length() < ROUND_WAYPOINT_NEAR:
		_round_path.remove_at(0)
	return _round_hero(_round_path[0] if not _round_path.is_empty() else goal, thin)


## `aim`, or - the hero standing on the straight way to it (and not on it) - a
## point beside him, on the side it is on (the other one when a thing is there):
## from there its way to `aim` passes him.
func _round_hero(aim: Vector3, open: RoomNav) -> Vector3:
	if not is_instance_valid(target):
		return aim
	var from := Vector2(global_position.x, global_position.z)
	var to := Vector2(aim.x, aim.z)
	var hero := Vector2(target.global_position.x, target.global_position.z)
	var clear := HERO_BODY + body_radius + HERO_ROOM
	var line := to - from
	if line.length_squared() < 0.0001 or to.distance_to(hero) <= clear:
		return aim
	var t := (hero - from).dot(line) / line.length_squared()
	if t <= 0.0 or t >= 1.0:
		return aim
	var nearest := from + line * t
	if nearest.distance_to(hero) >= clear:
		return aim
	var side := nearest - hero
	if side.length() < 0.05:
		side = Vector2(-line.y, line.x)
	side = side.normalized()
	for turn: float in [1.0, -1.0]:
		var beside := hero + side * turn * (clear + 0.05)
		var point := Vector3(beside.x, global_position.y, beside.y)
		if open.is_walkable_line(global_position, point):
			return point
	return aim


func _tick(delta: float) -> void:
	var aim := _aim(delta)
	var to := aim - global_position
	to.y = 0.0
	var reach := speed * delta
	if to.length() <= maxf(reach, 0.001) or delta <= 0.0:
		move_velocity = to / maxf(delta, 0.001) if to.length() > 0.001 else Vector3.ZERO
	else:
		move_velocity = to.normalized() * speed
	var look := look_at_way if look_at_way.length_squared() > 0.0001 else Vector3(move_velocity.x, 0.0, move_velocity.z)
	if look.length_squared() > 0.0001:
		face(look)


## Steel grey over the brute's colours (its toon materials duplicated: they are
## shared by every brute), the red visor on its head.
func _paint() -> void:
	var look := visual.get_node_or_null(^"Look") as CharacterVisual if visual != null else null
	if look == null or not look.has_model():
		return
	for mesh in look.body_meshes():
		if mesh.material_override is ShaderMaterial:
			mesh.material_override = _steel_of(mesh.material_override as ShaderMaterial)
			continue
		for surface in mesh.get_surface_override_material_count():
			var material := mesh.get_active_material(surface) as ShaderMaterial
			if material != null:
				mesh.set_surface_override_material(surface, _steel_of(material))
	if look.skeleton == null:
		return
	var head := look.skeleton.find_bone(MixamoClip.BONE_PREFIX + "Head")
	if head < 0:
		return
	var holder := BoneAttachment3D.new()
	holder.name = "VisorBone"
	holder.bone_idx = head
	look.skeleton.add_child(holder)
	visor = MeshInstance3D.new()
	visor.name = "Visor"
	var box := BoxMesh.new()
	box.size = VISOR_SIZE / maxf(look.model_scale, 0.001)
	visor.mesh = box
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = VISOR_LIT
	visor.material_override = glow
	visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visor.position = VISOR_AT / maxf(look.model_scale, 0.001)
	holder.add_child(visor)


## A steel copy of a toon `material` (following the toon's knobs, ArtToon.adopt).
func _steel_of(material: ShaderMaterial) -> ShaderMaterial:
	var copy := material.duplicate() as ShaderMaterial
	# Its own steel, not the brute's dark skin under it (a robot of one metal).
	copy.set_shader_parameter(&"use_texture", false)
	copy.set_shader_parameter(&"albedo_color", STEEL)
	copy.set_shader_parameter(&"keep_hue", 0.0)
	copy.set_shader_parameter(&"grey_tint", Vector3(STEEL.r, STEEL.g, STEEL.b))
	# The brute's red no longer its signal: the amber visor is.
	copy.set_shader_parameter(&"signal_glow", 0.0)
	ArtToon.adopt(copy)
	_steel.append(copy)
	return copy
