## The brute's armour (rules §8в.13, task 10; only in the drum's loop, Guards):
## while it holds, the fists (the punches and the strong strike) deal it
## `brute/armor_fist_scale` of their damage. It breaks, never to come back:
## - by a shot of the drum that touched the brute (its damage, push or stun;
##   the cursed blast) - CAUSE_SHOT;
## - by a hazard the hero knocked it into (CAUSE_HAZARD): it touches a
##   switchboard, a pipe, a barrel or a gas cylinder (as they touch a body,
##   EnvTarget.touches) or the point of its body along the push is over the
##   gallery's edge or a pit, while it goes faster than the wall's threshold
##   (§2.15: `enemy/wall_slam_speed` times its knockback scale, 1.5 m/s) on a
##   push of the hero's - even when the hazard does not hurt it (§2.17).
##
## Seen (rules §8г.8, till the plates' models of §8г.7): the plates of the
## stub are hidden - «броня выглядит плохо» - and the armoured brute's body
## shines as steel: its model drawn once more (SkinShell) in a sheen of the
## world's grey, at its edges, on what faces up and in a glint that runs down
## it; without a model, a shell over its capsule. A blow of the fists flashes
## it; broken, the sheen goes out in SHEEN_FADE_SEC. The plates stay, hidden,
## on the bones of the model (their models will take their places) and still
## fly off when it breaks.
class_name BruteArmor
extends Node3D

## Plates on the bones of the model: bone, size (world metres), where from the
## bone (world metres: forward along the brute's facing, up, aside).
const PLATES: Array[Dictionary] = [
	{"bone": "mixamorig_Spine2", "size": Vector3(0.72, 0.5, 0.08), "at": Vector3(0.0, 0.0, 0.34)},
	{"bone": "mixamorig_Spine", "size": Vector3(0.6, 0.32, 0.08), "at": Vector3(0.0, 0.0, 0.32)},
	{"bone": "mixamorig_LeftArm", "size": Vector3(0.4, 0.1, 0.44), "at": Vector3(0.0, 0.22, 0.0)},
	{"bone": "mixamorig_RightArm", "size": Vector3(0.4, 0.1, 0.44), "at": Vector3(0.0, 0.22, 0.0)},
]
## Without a model: the same plates at these heights on the capsule's front (its
## -Z faces the brute's facing, Enemy.face) and shoulders.
const CAPSULE_AT: Array[Vector3] = [Vector3(0.0, 1.35, -0.42), Vector3(0.0, 0.95, -0.42), Vector3(0.42, 1.65, 0.0), Vector3(-0.42, 1.65, 0.0)]
## Steel, the world's grey: no signal colour (§10.8). Lit a little, as the
## upgrade's ring is: on the dark floors of the tier a plain grey read as black
## (the probe at 1600 x 900).
const COLOR := Color(0.64, 0.68, 0.74)
const GLOW := 0.45
## A fist on the plates: they flash this bright for Guards.FLASH_SEC.
const FLASH_GLOW := 3.0
## The edge or a pit is touched by the point of the body this far past it along the push.
const EDGE_REACH := 0.1
## Frames to wait for the model's skeleton (CharacterVisual loads it).
const MODEL_WAIT_FRAMES := 4
## §8г.8: the stub's plates are not shown (their models will be).
const SHOW_PLATES := false
## The sheen: the steel's grey (no signal colour), its strength at the edges, on
## what faces up, in the running glint; a blow of the fists makes it
## SHEEN_FLASH times as bright for Guards.FLASH_SEC; broken, it goes out.
const SHEEN_META := &"brute_sheen"
const SHEEN_EDGE := 0.5
const SHEEN_TOP := 0.1
const SHEEN_GLINT := 0.4
const SHEEN_FLASH := 2.0
const SHEEN_FADE_SEC := 0.3
## Frames to wait for the model before the capsule's shell stands in.
const SHEEN_WAIT_FRAMES := 20
const SHELL_GROW := 0.05
const SHELL_HEIGHT := 2.1
const SHELL_Y := 1.05
const SHEEN_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 steel : source_color = vec4(0.64, 0.68, 0.74, 1.0);
uniform float edge = 0.9;
uniform float top = 0.35;
uniform float glint = 0.6;
uniform float power = 1.0;
varying vec3 world_at;
varying vec3 world_normal;
void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float up = smoothstep(0.35, 0.95, world_normal.y);
	float run = pow(max(sin(TIME * 2.2 - world_at.y * 3.0 + world_at.x * 1.5), 0.0), 14.0);
	ALBEDO = steel.rgb * power * (rim * edge + up * top + run * glint);
}
"""
## Broken: the plates fly off this fast, up and out, and are gone in FLY_SEC.
const FLY_SPEED := 4.0
const FLY_UP := 3.0
const FLY_SEC := 0.7
const GRAVITY := 12.0

var _brute: Enemy
var _intact: bool = true
var _plates: Array[MeshInstance3D] = []
var _flying: Array[Dictionary] = []
var _waited: int = 0
var _on_bones: bool = false
var _material: StandardMaterial3D
var _word: Label3D
var _word_left: float = 0.0
var _flash_left: float = 0.0
var _sheen_material: ShaderMaterial
var _sheen: Array[MeshInstance3D] = []
var _sheen_waited: int = 0
var _fade_left: float = 0.0
static var _sheen_shader: Shader


## Puts the armour on `brute` (in its _ready, its Health there).
static func attach(brute: Enemy) -> BruteArmor:
	var armor := BruteArmor.new()
	armor.name = "Armor"
	armor._brute = brute
	# Under the body that turns to its facing: the capsule's plates turn with it.
	(brute.visual if brute.visual != null else brute).add_child(armor)
	brute.add_guard(armor)
	return armor


func _ready() -> void:
	Guards.register()
	_material = StandardMaterial3D.new()
	_material.albedo_color = COLOR
	_material.metallic = 0.35
	_material.roughness = 0.4
	_material.emission_enabled = true
	_material.emission = COLOR
	_material.emission_energy_multiplier = GLOW
	for i in PLATES.size():
		var plate := MeshInstance3D.new()
		plate.name = "Plate%d" % (i + 1)
		var box := BoxMesh.new()
		box.size = PLATES[i]["size"]
		box.material = _material
		plate.mesh = box
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plate.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		plate.visible = SHOW_PLATES
		# On the bones it is under the model: no mesh of the model's own, no sheen of it.
		plate.set_meta(SkinShell.META, true)
		add_child(plate)
		plate.position = CAPSULE_AT[i]
		_plates.append(plate)
	_sheen_material = ShaderMaterial.new()
	_sheen_material.shader = _shader()
	_sheen_material.set_shader_parameter(&"steel", COLOR)
	_sheen_material.set_shader_parameter(&"edge", SHEEN_EDGE)
	_sheen_material.set_shader_parameter(&"top", SHEEN_TOP)
	_sheen_material.set_shader_parameter(&"glint", SHEEN_GLINT)
	_sheen_material.set_shader_parameter(&"power", 1.0)


func is_intact() -> bool:
	return _intact


## The plates still on it (tests, the probe).
func plates() -> Array[MeshInstance3D]:
	return _plates.filter(func(plate: MeshInstance3D) -> bool: return is_instance_valid(plate))


## The meshes of its sheen (the model's copies, or the capsule's shell).
func sheen() -> Array[MeshInstance3D]:
	return _sheen.filter(func(mesh: MeshInstance3D) -> bool: return is_instance_valid(mesh))


## How bright the sheen is now: 1 as it holds, SHEEN_FLASH on a blow, 0 gone.
func sheen_power() -> float:
	if _sheen_material == null:
		return 0.0
	return float(_sheen_material.get_shader_parameter(&"power"))


## True while the sheen shows (intact, or going out).
func is_shining() -> bool:
	return sheen_power() > 0.0 and sheen().any(func(mesh: MeshInstance3D) -> bool: return mesh.visible)


## True while the plates sit on the bones of the model.
func on_bones() -> bool:
	return _on_bones


## Health.pre_hit of its brute: the fists x `brute/armor_fist_scale` while it
## holds; a shot of the drum breaks it (its own damage whole).
func guard_hit(hit: HitInfo) -> bool:
	if not _intact:
		return true
	if Guards.is_shot(hit):
		break_now(Guards.CAUSE_SHOT)
		return true
	if Guards.is_fist(hit):
		hit.amount *= maxf(Guards.tuned(&"brute/armor_fist_scale"), 0.0)
		_clank()
	return true


## A blow of the fists on the armour: the plates flash, «БРОНЯ» over it (the eye pass of task 10).
func _clank() -> void:
	_flash_left = Guards.FLASH_SEC
	_material.emission_energy_multiplier = FLASH_GLOW
	_sheen_material.set_shader_parameter(&"power", SHEEN_FLASH)
	if not is_instance_valid(_word) and is_instance_valid(_brute):
		_word = Guards.make_word(_brute, Guards.ARMOR_WORD)
	if is_instance_valid(_word):
		_word.text = Guards.word_for(Guards.ARMOR)
		_word.visible = true
	_word_left = Guards.WORD_SEC


## True while «БРОНЯ» stands over it.
func is_word_shown() -> bool:
	return is_instance_valid(_word) and _word.visible


## The word over it now ("" when none stands).
func word_text() -> String:
	return _word.text if is_word_shown() else ""


## Breaks it by `cause`: the plates fly off, Events.guard_broken.
func break_now(cause: StringName) -> void:
	if not _intact:
		return
	_intact = false
	_fly_off()
	_fade_left = SHEEN_FADE_SEC
	if is_instance_valid(_word):
		_word.visible = false
	_word_left = 0.0
	Events.guard_broken.emit(_brute, Guards.ARMOR, cause)


func _process(delta: float) -> void:
	if _intact and not _on_bones and _waited < MODEL_WAIT_FRAMES:
		_waited += 1
		_to_bones()
	if _intact and _sheen.is_empty() and _sheen_waited < SHEEN_WAIT_FRAMES:
		_sheen_waited += 1
		_dress_sheen()
	_keep_sheen()
	_tick_flying(delta)
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		if _flash_left <= 0.0:
			_material.emission_energy_multiplier = GLOW
			if _intact:
				_sheen_material.set_shader_parameter(&"power", 1.0)
	if _fade_left > 0.0:
		_fade_left = maxf(_fade_left - delta, 0.0)
		_sheen_material.set_shader_parameter(&"power", _fade_left / SHEEN_FADE_SEC)
		if _fade_left <= 0.0:
			for mesh in sheen():
				mesh.queue_free()
			_sheen.clear()
	if _word_left > 0.0:
		_word_left = maxf(_word_left - delta, 0.0)
		if _word_left <= 0.0 and is_instance_valid(_word):
			_word.visible = false


func _physics_process(_delta: float) -> void:
	if _intact and is_instance_valid(_brute) and _brute.is_active() and _knocked_into_hazard():
		break_now(Guards.CAUSE_HAZARD)


## §8в.13: on a push of the hero's, faster than the wall's threshold, it touches
## a hazard, or the point of its body along the push is over an edge or a pit.
func _knocked_into_hazard() -> bool:
	var push := _brute.knockback_velocity()
	var threshold := _brute.tune(&"enemy/wall_slam_speed") * _brute.tune(&"brute/knockback_scale")
	if push.length() <= threshold:
		return false
	var by := _brute.pushed_by()
	if by == null or not by.is_in_group(&"player"):
		return false
	for target in EnvTargets.targets(_brute):
		if target.touches(_brute):
			return true
	var arena := get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) as Arena
	if arena == null:
		return false
	# The edge's body holds a walker at its line (Arena: the pit's rail): the
	# point is looked for EDGE_REACH past the body, so a body against it touches.
	var ahead := _brute.global_position + Enemy.flat(push).normalized() * (_brute.body_radius + EDGE_REACH)
	return arena.drop_at(ahead)


## The plates onto the bones of the model, once its skeleton is there.
func _to_bones() -> void:
	if not is_instance_valid(_brute):
		return
	var skeletons: Array[Node] = _brute.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	var forward := _brute.facing if _brute.facing.length_squared() > 0.0001 else Vector3.FORWARD
	var side := forward.cross(Vector3.UP).normalized()
	for i in _plates.size():
		var bone: String = PLATES[i]["bone"]
		if skeleton.find_bone(bone) < 0:
			return
	for i in _plates.size():
		var place := BoneAttachment3D.new()
		place.name = "ArmorOn%d" % (i + 1)
		place.bone_name = PLATES[i]["bone"]
		skeleton.add_child(place)
		var at: Vector3 = PLATES[i]["at"]
		var world := place.global_position + forward * at.z + Vector3.UP * at.y + side * at.x
		var plate := _plates[i]
		plate.reparent(place, false)
		# An orthonormal world basis: the plate keeps its size in metres whatever
		# the skeleton is scaled by; its thickness along the brute's facing.
		plate.global_basis = Basis.looking_at(forward, Vector3.UP)
		plate.global_position = world
	_on_bones = true


## §8г.8: the model in steel's sheen; no model by SHEEN_WAIT_FRAMES - a shell
## over the capsule.
func _dress_sheen() -> void:
	var look := SkinShell.look_of(_brute)
	if look != null and look.has_model():
		_sheen.append_array(SkinShell.over(look.model, _sheen_material, SHEEN_META, "Sheen"))
	if _sheen.is_empty() and _sheen_waited >= SHEEN_WAIT_FRAMES:
		var radius := _brute.body_radius if is_instance_valid(_brute) else 0.5
		var capsule := CapsuleMesh.new()
		capsule.radius = radius + SHELL_GROW
		capsule.height = SHELL_HEIGHT
		var shell := MeshInstance3D.new()
		shell.name = "SheenShell"
		shell.set_meta(SkinShell.META, true)
		shell.set_meta(SHEEN_META, true)
		shell.mesh = capsule
		shell.material_override = _sheen_material
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.position = Vector3(0.0, SHELL_Y, 0.0)
		add_child(shell)
		_sheen.append(shell)


## The toon switch (F-key) dresses every mesh of a model: the sheen keeps its own.
func _keep_sheen() -> void:
	for mesh in _sheen:
		if is_instance_valid(mesh) and mesh.material_override != _sheen_material:
			mesh.material_override = _sheen_material


static func _shader() -> Shader:
	if _sheen_shader == null:
		_sheen_shader = Shader.new()
		_sheen_shader.code = SHEEN_CODE
	return _sheen_shader


## Broken: every plate leaves its bone and flies off.
func _fly_off() -> void:
	var root := get_tree().current_scene if is_inside_tree() and get_tree().current_scene != null else get_parent()
	var centre := _brute.global_position if is_instance_valid(_brute) else global_position
	for plate in plates():
		var at := plate.global_transform
		plate.reparent(root, false)
		plate.global_transform = at
		var out := Enemy.flat(at.origin - centre)
		out = out.normalized() if out.length_squared() > 0.0001 else Vector3.FORWARD
		_flying.append({"plate": plate, "velocity": out * FLY_SPEED + Vector3.UP * FLY_UP, "age": 0.0})
	_plates.clear()


func _tick_flying(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for piece in _flying:
		var plate := piece["plate"] as MeshInstance3D
		if not is_instance_valid(plate):
			continue
		var age: float = piece["age"] + delta
		if age >= FLY_SEC:
			plate.queue_free()
			continue
		var velocity: Vector3 = piece["velocity"]
		velocity.y -= GRAVITY * delta
		plate.global_position += velocity * delta
		plate.rotate_object_local(Vector3.RIGHT, 9.0 * delta)
		plate.scale = Vector3.ONE * clampf((FLY_SEC - age) / FLY_SEC * 2.0, 0.0, 1.0)
		piece["velocity"] = velocity
		piece["age"] = age
		kept.append(piece)
	_flying = kept


func _exit_tree() -> void:
	for piece in _flying:
		var plate := piece["plate"] as MeshInstance3D
		if is_instance_valid(plate):
			plate.queue_free()
	_flying.clear()
