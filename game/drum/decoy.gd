## Rules §8яо.1, task 34.1 («Манекен», `decoy`; the author: «не прям манекен, а
## копию типа рекламной, только с моделью героя и монохромную», «сама копия серая и
## типа проекция ГГ»): an active aimed chamber (the throws' aim of task 25 -
## ModuleEffects.THROWN_MODULES). At the aim's point the hero's projection stands:
## his model in his pose of the shot, all grey (no teal - the hero's own -, no red,
## no violet), see-through, a light rim, running scan lines. For `decoy/sec` 4 s
## every enemy within `decoy/radius` 8 m of it has it for its target instead of the
## hero: the shooters and the welders aim at it (their `target`), the melee swing
## at it - its hurtbox on the hero's layer (Layers.PLAYER_HURTBOX: the swings, the
## rivets and the beams find it) over a health that is never hurt. No health: it
## stands its 4 s, then breaks up (FADE_SEC), and each enemy it held has the hero
## again. The bosses (the Trio, the Brigade's workers, the roof's core and
## antennas, the Host) never see it; their retinue does. One that the hero is not
## the target of is let be.
class_name Decoy
extends Node3D

const TUNING: Dictionary[StringName, float] = {
	&"decoy/sec": 4.0,
	&"decoy/radius": 8.0,
}
const GROUP := &"decoys"
## Grey: no teal, no red, no violet (the art bible's signals).
const COLOR := Color(0.6, 0.62, 0.64)
const FADE_SEC := 0.4
## Its body for the blows: the hero's.
const BODY_RADIUS := 0.45
const BODY_HEIGHT := 1.8
const SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 color : source_color = vec4(0.6, 0.62, 0.64, 1.0);
uniform float fade = 1.0;
uniform float glow = 1.4;
void fragment() {
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float scan = 0.55 + 0.45 * step(0.5, fract((FRAGCOORD.y + TIME * 24.0) / 4.0));
	float flicker = 0.9 + 0.1 * sin(TIME * 13.0);
	ALBEDO = color.rgb * glow * (0.22 + 1.5 * rim * rim) * scan * flicker * fade;
	ALPHA = fade;
}
"""
## SHADER made once, kept (the polish tail, engineering §7).
static var _shader: Shader

## The enemies it turned to itself (tests).
var held: Array[Enemy] = []
var health: Health
var hurtbox: Hurtbox
var _hero: Node3D
var _left: float = 0.0
var _fading: float = -1.0
var _material: ShaderMaterial


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The projection of `hero` at `at` (on the floor): in the room's geometry (it goes
## with the room), `parent` with no room.
static func place(parent: Node, hero: Node3D, at: Vector3) -> Decoy:
	var decoy := Decoy.new()
	decoy.name = "Decoy"
	decoy._hero = hero
	var arena := parent.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) if parent.is_inside_tree() else null
	var room := arena.get_node_or_null(^"Geometry") if arena != null else null
	(room if room != null else parent).add_child(decoy)
	decoy.global_position = at
	decoy._build()
	decoy._take()
	return decoy


## True for one it never turns: a boss.
static func ignores(enemy: Enemy) -> bool:
	return enemy is Boss or enemy is BrigadeWorker or enemy is HouseCore or enemy is RoofAntenna or enemy is Host


func _ready() -> void:
	add_to_group(GROUP)
	_left = tuned(&"decoy/sec")


func _physics_process(delta: float) -> void:
	if _fading >= 0.0:
		_fading -= delta
		if _material != null:
			_material.set_shader_parameter(&"fade", clampf(_fading / FADE_SEC, 0.0, 1.0))
		if _fading <= 0.0:
			queue_free()
		return
	_left -= delta
	if _left <= 0.0:
		_end()
		return
	_take()


func _exit_tree() -> void:
	_let_go()


## Every enemy within its reach that has the hero for its target: itself.
func _take() -> void:
	if not is_inside_tree() or not is_instance_valid(_hero):
		return
	var reach := tuned(&"decoy/radius")
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy == null or enemy.target != _hero or ignores(enemy) or enemy.health == null or enemy.health.is_dead():
			continue
		if Enemy.flat_distance(enemy.global_position, global_position) > reach:
			continue
		enemy.target = self
		AttackTokens.release(enemy)
		held.append(enemy)


## Its 4 s over: the hero again for the ones it held; it breaks up.
func _end() -> void:
	Events.sfx.emit(&"decoy_end", global_position)  # Task 47.7b, No. 28.
	_let_go()
	if hurtbox != null:
		hurtbox.set_deferred(&"monitorable", false)
		hurtbox.set_deferred(&"collision_layer", 0)
	_fading = FADE_SEC


func _let_go() -> void:
	for enemy in held:
		if is_instance_valid(enemy) and enemy.target == self:
			enemy.target = _hero if is_instance_valid(_hero) else null
			AttackTokens.release(enemy)
	held.clear()


func _build() -> void:
	health = Health.new()
	health.name = "Health"
	health.invulnerable = true
	add_child(health)
	hurtbox = Hurtbox.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = Layers.PLAYER_HURTBOX
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.health = health
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	shape.shape = capsule
	shape.position = Vector3(0.0, BODY_HEIGHT * 0.5, 0.0)
	hurtbox.add_child(shape)
	add_child(hurtbox)
	_material = ShaderMaterial.new()
	# The polish tail (engineering §7): its shader made once, not compiled on each cast.
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_material.shader = _shader
	_material.set_shader_parameter(&"color", COLOR)
	_dress()


## The hero's model in his pose now, every surface the projection's grey.
func _dress() -> void:
	var look := _hero.get_node_or_null(^"Look") as CharacterVisual if is_instance_valid(_hero) else null
	if look == null or look.model == null:
		return
	var copy := ArtModel.load_scene(ArtModel.character_path(look.model_name))
	if copy == null:
		return
	var body := Node3D.new()
	body.name = "Projection"
	add_child(body)
	body.global_basis = look.global_basis
	body.position = Vector3(0.0, look.global_position.y - _hero.global_position.y, 0.0)
	copy.transform = look.model.transform
	body.add_child(copy)
	var player := ArtModel.animation_player_of(copy)
	if player != null:
		player.stop()
		player.active = false
	var skeletons := copy.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty() and look.skeleton != null:
		_pose(skeletons[0] as Skeleton3D, look.skeleton)
	for node in copy.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = 1 << (CharacterVisual.CHARACTER_LAYER - 1)
		mesh.material_override = _material
		mesh.material_overlay = null
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `copy` in `source`'s pose now (the same model: its bones by name).
static func _pose(copy: Skeleton3D, source: Skeleton3D) -> void:
	for index in source.get_bone_count():
		var bone := copy.find_bone(source.get_bone_name(index))
		if bone < 0:
			continue
		copy.set_bone_pose_position(bone, source.get_bone_pose_position(index))
		copy.set_bone_pose_rotation(bone, source.get_bone_pose_rotation(index))
		copy.set_bone_pose_scale(bone, source.get_bone_pose_scale(index))
