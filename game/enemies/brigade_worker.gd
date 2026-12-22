## Rules §8у.1 (task 21, idea 5): one of the Brigade's five - task 28, §5: on its
## own model (BrigadeLook: the worker's, the foreman's with its board), its body
## the author's table's (task 28, §3; WORKER_BODY, FOREMAN_BODY) - the foreman,
## the middle one of the chain, the bigger; a red visor (the author, 7 December,
## on its model: «среди врагов единственный без сигнала» - the enemy's red now,
## VISOR_LIT; a quad over its model's slit, BrigadeLook.visor_at). No mind of its
## own: the Brigade walks it to its place in the formation (`goal` at `speed`).
## Its own health a sink - every hit on it goes to the Brigade's one bar (Brigade).
## Not grabbed (on the chain), a thrown one stops on it (§8у.13: and stuns it).
## Task 59.8: its throw of a bottle (BrigadeBillet) the shooter's clip
## (ShooterLook's Crouch_Pull_and_Throw, its arm up and through) on its skeleton.
class_name BrigadeWorker
extends Enemy

## Task 59.8 (the author: «можно брать ту же анимацию что у дальнего боя»): the
## shooter's throw - its model's own clip, put on a worker's skeleton once a model.
const THROW_MODEL := &"shooter"
const THROW_LIBRARY := &"brigade_throw"
const THROW_NAME := "brigade_throw/" + ShooterLook.THROW
static var _kept_throws: Dictionary = {}

const SCENE := "res://enemies/brigade_worker.tscn"
const ROLE := &"brigade_worker"
## Task 28, §3 (the author's table, dev2's numbers): its body - height, radius
## (metres): the worker's, the foreman's. Its look's model sized to them (BrigadeLook).
const WORKER_BODY := Vector2(2.4, 0.6)
const FOREMAN_BODY := Vector2(2.6, 0.75)
## Its body's health: a sink only, never down (the Brigade's bar takes the hits).
const SINK_HP := 1000000.0

## §8у.5, §8у.13: stunned (by a drum's shot or a thrown one).
signal stunned
## A strong blow pushes it this much of an enemy's push (its chain holds it).
const PUSH_SHARE := 0.35
## Task 65.16 (§8у.13): its chain holds it - a push stops once a piece of its chain is drawn
## to this share of its length (BrigadeChain.TORN_SHARE 1.25 tears it).
const HOLD_TUNING: Dictionary[StringName, float] = {&"t2boss/push_stretch": 1.2}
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
## The foreman's: the House's text on its board (task 28, §1; BrigadeBoard).
var board: BrigadeBoard
## §8яд.7: the last drum's shot on it came while it couldn't be stunned (the clang).
var clanged: bool = false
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
	Tuning.f(&"t2boss/push_stretch", HOLD_TUNING[&"t2boss/push_stretch"])  # in F1 from the start
	_size_body()
	_dress_visor()
	_dress_board()
	_dress_throw()


func _max_hp() -> float:
	return SINK_HP


## Its body the table's (task 28, §3), set by _size_body: never the brute's growth.
func _grown_scale() -> float:
	return 1.0


## Its body's capsules (the body's and the hurtbox's own copies: the scene's are
## shared) and its radius the role's: the worker's, the foreman's (task 28, §3).
func _size_body() -> void:
	var body := FOREMAN_BODY if foreman else WORKER_BODY
	body_radius = body.y
	for holder: Node in [self, get_node_or_null(^"Hurtbox")]:
		if holder == null:
			continue
		for child in holder.get_children():
			var shape_node := child as CollisionShape3D
			if shape_node == null or not shape_node.shape is CapsuleShape3D:
				continue
			var capsule := shape_node.shape.duplicate() as CapsuleShape3D
			capsule.height = body.x
			capsule.radius = body.y
			shape_node.shape = capsule
			shape_node.position.y = body.x * 0.5
	if room_nav != null:
		nav = room_nav.with_radius(body_radius + NAV_MARGIN) if body_radius + NAV_MARGIN > room_nav.agent_radius else room_nav


func _knockback_scale() -> float:
	return PUSH_SHARE


func stops_thrown() -> bool:
	return true


## §8яу.42: the Brigade's body - the ladder's «Злые» only.
func is_boss_body() -> bool:
	return true


## Never put back out of walls (EnemyUnstuck): its place is the Brigade's.
func is_fixed_body() -> bool:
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
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_immune_left = maxf(_immune_left - delta, 0.0)
	# Rules §8яа.8 (task 22): an enemy knocked into it by the strong strike stuns it.
	if Enemy.knocked_into(self, body_radius, KNOCK_REACH) != null:
		take_stun()
	_hold_on_chain()
	_light_visor()
	super._physics_process(delta)


## Task 65.16 (§8у.13, the author: «вообще непонятно, можно ли её оттолкнуть? наверное, да»):
## a strong blow pushes it (PUSH_SHARE), but its chain holds it - the push stops once a
## piece of its chain to a neighbour is drawn to `t2boss/push_stretch` of its length: the
## chain is never torn by a push nor drawn out across the room.
func _hold_on_chain() -> void:
	var push := knockback_velocity()
	var brigade := get_parent() as Brigade
	if push == Vector3.ZERO or brigade == null:
		return
	var most := Tuning.f(&"t2boss/push_stretch", HOLD_TUNING[&"t2boss/push_stretch"])
	for chain in brigade.chains:
		var other: Node3D = chain.b if chain.a == self else (chain.a if chain.b == self else null)
		if other == null or not is_instance_valid(other):
			continue
		if chain.span() >= chain.length * most and Enemy.flat(global_position - other.global_position).dot(push) > 0.0:
			clear_knockback()
			return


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


## Task 59.8: the bottle leaves its hand - the shooter's throw through (its arm up
## to through in ShooterLook.THROW_SEC, as the shooter's bottle leaves its hand).
## False with no model or no clip.
func play_throw() -> bool:
	var look := visual.get_node_or_null(^"Look") as CharacterVisual if visual != null else null
	if look == null or not look.has_model() or is_stunned():
		return false
	return look.play_action(THROW_NAME, ShooterLook.THROW_SEC, ShooterLook.ARM_UP, ShooterLook.THROWN_BY)


## The shooter's throw on its look's skeleton (made once a model a process).
func _dress_throw() -> void:
	var look := visual.get_node_or_null(^"Look") as CharacterVisual if visual != null else null
	if look == null or not look.has_model() or look.skeleton == null or look.animation_player == null:
		return
	if look.animation_player.has_animation_library(THROW_LIBRARY):
		return
	var clip: Animation = _kept_throws.get(look.model_name)
	if clip == null:
		var path := ArtModel.character_path(THROW_MODEL)
		if not ResourceLoader.exists(path):
			return
		var player := look.animation_player
		var to_skeleton := player.get_node(player.root_node).get_path_to(look.skeleton)
		clip = MixamoClip.retarget(load(path) as PackedScene, look.skeleton, ArtModel.to_root(look.skeleton, look.model), to_skeleton, MixamoClip.HIPS_HEIGHT, ShooterLook.THROW)
		if clip == null:
			push_warning("art: the shooter's throw %s did not go on the Brigade's %s" % [ShooterLook.THROW, look.model_name])
			return
		clip.loop_mode = Animation.LOOP_NONE
		ArtModel.pin_hips(clip, look.skeleton, look.model, ArtModel.Pin.DRIFT)
		_kept_throws[look.model_name] = clip
	var library := AnimationLibrary.new()
	library.add_animation(ShooterLook.THROW, clip)
	look.animation_player.add_animation_library(THROW_LIBRARY, library)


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


## §8яд.7: the red visor - a quad over its model's slit on its head's bone
## (BrigadeLook.visor_at, visor_size: each model its own), lit or dark (_light_visor).
## The foreman's board's text (task 28, §1): on its model's BoardFace, telling
## its Brigade's plan (its parent's).
func _dress_board() -> void:
	var brigade := get_parent() as Brigade
	var look := visual.get_node_or_null(^"Look") as BrigadeLook if visual != null else null
	if not foreman or brigade == null or look == null or not look.has_model():
		return
	var face := look.find_child("BoardFace", true, false) as Node3D
	if face != null:
		board = BrigadeBoard.dress(face, brigade)


func _dress_visor() -> void:
	var look := visual.get_node_or_null(^"Look") as BrigadeLook if visual != null else null
	if look == null or not look.has_model() or look.skeleton == null:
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
	box.size = look.visor_size() / maxf(look.model_scale, 0.001)
	visor.mesh = box
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = VISOR_LIT
	visor.material_override = glow
	visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visor.position = look.visor_at() / maxf(look.model_scale, 0.001)
	holder.add_child(visor)
