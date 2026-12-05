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
## Seen (rules §8г.7, the author: «пластины отдельно да», «с ржавчиной»): five
## riveted steel plates of their own model (PLATES_MODEL, 90c1e0e) on the bones
## of the brute - the chest and the belly on its spine, the shoulders' pads on
## its arms, the bracer on its left forearm (the right is the piston); sized by
## the brute's shoulders. A blow of the fists flashes them; broken, they come
## off the bones and fly as wreckage, lie, and are gone in FLY_SEC. Without
## the brute's model the plates sit on its capsule; without the plates' model,
## grey boards stand in.
class_name BruteArmor
extends Node3D

const PLATES_MODEL := "res://art/characters/brute/armor/plates.glb"
## Each plate: the node of PLATES_MODEL, its bone, where on it (world metres:
## forward along the brute's facing, up, out from the brute's middle; along:
## the share of the way to `to`, a bone further down the limb).
const PLATES: Array[Dictionary] = [
	{"node": "plate_chest", "bone": "mixamorig_Spine2", "forward": 0.3, "up": 0.08, "out": 0.0},
	{"node": "plate_belly", "bone": "mixamorig_Spine1", "forward": 0.3, "up": -0.05, "out": 0.0},
	{"node": "plate_shoulder_r", "bone": "mixamorig_RightArm", "forward": 0.0, "up": 0.1, "out": 0.06},
	{"node": "plate_shoulder_l", "bone": "mixamorig_LeftArm", "forward": 0.0, "up": 0.1, "out": 0.06},
	{"node": "plate_forearm_l", "bone": "mixamorig_LeftForeArm", "to": "mixamorig_LeftHand", "along": 0.5, "forward": 0.0, "up": 0.0, "out": 0.08},
]
## The plates' model is this wide across its shoulders' pads; on a brute it is
## FIT times the span of its arms' bones.
const MODEL_SPAN := 0.66
const FIT := 1.15
## Without a model: the plates at these heights on the capsule's front (its -Z
## faces the brute's facing, Enemy.face) and shoulders, this big.
const CAPSULE_AT: Array[Vector3] = [Vector3(0.0, 1.35, -0.42), Vector3(0.0, 0.95, -0.42), Vector3(-0.42, 1.65, 0.0), Vector3(0.42, 1.65, 0.0), Vector3(0.5, 1.0, -0.1)]
const CAPSULE_SCALE := 1.6
## The plates' steel read from the camera above in the tier's dark (the concept:
## grey steel, brown rust; the lead: steel reads by its glints, not a fill): its
## picture a little lighter, a metal, and a cold grey rim at its edges (Fresnel,
## no signal colour) so a plate shows on the dark floor by its edge.
const BRIGHT := 1.1
const METALLIC := 0.6
const ROUGHNESS := 0.45
const RIM := Color(0.62, 0.64, 0.66)
const STEEL_META := &"armor_steel"
const RIM_POWER := 3.0
const RIM_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 rim : source_color = vec4(0.62, 0.64, 0.66, 1.0);
uniform float power = 3.0;
void fragment() {
	ALBEDO = rim.rgb * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power);
}
"""
## A stand-in board without the plates' model (no signal colour, §10.8).
const COLOR := Color(0.64, 0.68, 0.74)
const BOARD := Vector3(0.4, 0.3, 0.06)
## A blow of the fists: the plates flash white for Guards.FLASH_SEC.
const FLASH := Color(1.0, 1.0, 1.0, 0.55)
## The edge or a pit is touched by the point of the body this far past it along the push.
const EDGE_REACH := 0.1
## Frames to wait for the model's skeleton (CharacterVisual loads it).
const MODEL_WAIT_FRAMES := 20
## Broken: the plates fly off this fast, up and out, fall, lie, and are gone in
## FLY_SEC, fading over its last FADE_SEC (the lead: 3-4 s).
const FLY_SPEED := 4.0
const FLY_UP := 3.0
const FLY_SEC := 3.5
const FADE_SEC := 0.5
const GRAVITY := 12.0
const SPIN := 9.0
const FLOOR_Y := 0.05

static var _model_scene: PackedScene
static var _rim: ShaderMaterial

var _brute: Enemy
var _intact: bool = true
var _plates: Array[Node3D] = []
var _flying: Array[Dictionary] = []
var _waited: int = 0
var _on_bones: bool = false
var _on_capsule: bool = false
var _flash: StandardMaterial3D
var _word: Label3D
var _word_left: float = 0.0
var _flash_left: float = 0.0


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
	_flash = StandardMaterial3D.new()
	_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash.albedo_color = FLASH
	for entry: Dictionary in PLATES:
		var plate := _plate(String(entry["node"]))
		plate.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(plate)
		_plates.append(plate)
		plate.visible = false


func is_intact() -> bool:
	return _intact


## The plates still on it (tests, the probe).
func plates() -> Array[Node3D]:
	return _plates.filter(func(plate: Node3D) -> bool: return is_instance_valid(plate))


## Rules §8г.7: the sheen of 8a's stand-in is gone with the plates' model.
func sheen() -> Array[MeshInstance3D]:
	return [] as Array[MeshInstance3D]


func is_shining() -> bool:
	return false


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
	_overlay(_flash)
	if not is_instance_valid(_word) and is_instance_valid(_brute):
		_word = Guards.make_word(_brute, Strings.of(Guards.ARMOR_WORD))
	if is_instance_valid(_word):
		_word.text = Guards.word_for(Guards.ARMOR)
		_word.visible = true
	_word_left = Guards.WORD_SEC


## True while the plates flash.
func is_flashing() -> bool:
	return _flash_left > 0.0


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
	_flash_left = 0.0
	_overlay(null)
	_fly_off()
	if is_instance_valid(_word):
		_word.visible = false
	_word_left = 0.0
	Events.guard_broken.emit(_brute, Guards.ARMOR, cause)


func _process(delta: float) -> void:
	if _intact and not _on_bones and not _on_capsule:
		_waited += 1
		_to_bones()
		if not _on_bones and _waited >= MODEL_WAIT_FRAMES:
			_to_capsule()
	if _intact:
		_keep_steel()
	_tick_flying(delta)
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		if _flash_left <= 0.0:
			_overlay(null)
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


## The plate `name` of PLATES_MODEL (its origin in its middle, facing +Z), or a
## grey board without the model.
func _plate(name: String) -> Node3D:
	if _model_scene == null and ResourceLoader.exists(PLATES_MODEL):
		_model_scene = load(PLATES_MODEL) as PackedScene
	if _model_scene != null:
		var model := _model_scene.instantiate()
		var found := model.find_child(name, true, false) as Node3D
		if found != null:
			var plate := Node3D.new()
			plate.name = name
			var piece := found.duplicate() as Node3D
			piece.transform = Transform3D.IDENTITY
			plate.add_child(piece)
			for node in plate.find_children("*", "MeshInstance3D", true, false):
				_steel(node as MeshInstance3D)
			if piece is MeshInstance3D:
				_steel(piece as MeshInstance3D)
			model.free()
			return plate
		model.free()
	var board := MeshInstance3D.new()
	board.name = name
	var box := BoxMesh.new()
	box.size = BOARD
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR
	steel.metallic = 0.4
	steel.roughness = 0.5
	box.material = steel
	board.mesh = box
	return board


## Its steel a little lighter, a metal with its cold rim, its rust's picture kept.
static func _steel(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null:
		return
	for surface in mesh.mesh.get_surface_count():
		var source := mesh.get_active_material(surface) as BaseMaterial3D
		var steel := StandardMaterial3D.new()
		if source != null:
			steel.albedo_texture = source.albedo_texture
			steel.albedo_color = source.albedo_color
		steel.albedo_color = Color(steel.albedo_color.r * BRIGHT, steel.albedo_color.g * BRIGHT, steel.albedo_color.b * BRIGHT, 1.0)
		steel.metallic = METALLIC
		steel.roughness = ROUGHNESS
		steel.next_pass = _rim_material()
		mesh.set_surface_override_material(surface, steel)
	var kept: Array[Material] = []
	for surface in mesh.mesh.get_surface_count():
		kept.append(mesh.get_surface_override_material(surface))
	mesh.set_meta(STEEL_META, kept)


## The toon switch (F-key) dresses every mesh under the model, the plates on
## its bones too: they keep their steel (as the phantom's rims keep theirs).
func _keep_steel() -> void:
	for plate in plates():
		for node in plate.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if not mesh.has_meta(STEEL_META):
				continue
			var kept: Array = mesh.get_meta(STEEL_META)
			for surface in mini(kept.size(), mesh.mesh.get_surface_count()):
				if mesh.get_surface_override_material(surface) != kept[surface]:
					mesh.set_surface_override_material(surface, kept[surface])


static func _rim_material() -> ShaderMaterial:
	if _rim == null:
		var shader := Shader.new()
		shader.code = RIM_CODE
		_rim = ShaderMaterial.new()
		_rim.shader = shader
		_rim.set_shader_parameter(&"rim", RIM)
		_rim.set_shader_parameter(&"power", RIM_POWER)
	return _rim


## The plates onto the bones of the model, once its skeleton is there: each at
## its place on its bone in the brute's frame, sized by its shoulders.
func _to_bones() -> void:
	if not is_instance_valid(_brute):
		return
	var skeletons: Array[Node] = _brute.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	for entry: Dictionary in PLATES:
		if skeleton.find_bone(String(entry["bone"])) < 0:
			return
	var right := _bone_at(skeleton, "mixamorig_RightArm")
	var left := _bone_at(skeleton, "mixamorig_LeftArm")
	var size := maxf(right.distance_to(left), 0.2) / MODEL_SPAN * FIT
	# Where the model looks, from its own foot to its toes (the brute's `facing`
	# is not set yet when it comes, its arms' sides are no sure guide).
	var forward := Vector3.FORWARD
	if skeleton.find_bone("mixamorig_LeftToeBase") >= 0 and skeleton.find_bone("mixamorig_LeftFoot") >= 0:
		var toes := _bone_at(skeleton, "mixamorig_LeftToeBase") - _bone_at(skeleton, "mixamorig_LeftFoot")
		toes.y = 0.0
		if toes.length_squared() > 0.0001:
			forward = toes.normalized()
	var middle := (right + left) * 0.5
	# The model looks along +Z: its +Z to the brute's facing, its +Y up.
	var turn := Basis.looking_at(-forward, Vector3.UP)
	for i in PLATES.size():
		var entry: Dictionary = PLATES[i]
		var bone := String(entry["bone"])
		var at := _bone_at(skeleton, bone)
		var basis := turn
		if entry.has("to"):
			var to := _bone_at(skeleton, String(entry["to"]))
			at = at.lerp(to, float(entry.get("along", 0.5)))
			# A bracer runs along its limb: its +Y up the arm.
			var up_arm := (at - to).normalized()
			if up_arm.length_squared() > 0.0001:
				var side := up_arm.cross(forward).normalized()
				basis = Basis(side, up_arm, side.cross(up_arm).normalized())
		var out := Vector3(at.x - middle.x, 0.0, at.z - middle.z)
		out = out.normalized() if out.length_squared() > 0.0001 else Vector3.ZERO
		var place := BoneAttachment3D.new()
		place.name = "ArmorOn%d" % (i + 1)
		place.bone_name = bone
		skeleton.add_child(place)
		var plate := _plates[i]
		plate.reparent(place, false)
		plate.global_transform = Transform3D(basis.scaled(Vector3.ONE * size), at + forward * float(entry["forward"]) * size + Vector3.UP * float(entry["up"]) * size + out * float(entry["out"]) * size)
		plate.visible = true
		# On the characters' layer and culled as the body (the spot painted them,
		# the floor's fill lit them; test_character_visual).
		var look := SkinShell.look_of(_brute)
		if look != null:
			for node in plate.find_children("*", "MeshInstance3D", true, false):
				look.adopt(node as MeshInstance3D)
			if plate is MeshInstance3D:
				look.adopt(plate as MeshInstance3D)
	_on_bones = true


static func _bone_at(skeleton: Skeleton3D, bone: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin


## No model: the plates on the capsule.
func _to_capsule() -> void:
	for i in _plates.size():
		_plates[i].position = CAPSULE_AT[i]
		_plates[i].scale = Vector3.ONE * CAPSULE_SCALE
		_plates[i].visible = true
	_on_capsule = true


## The flash over every mesh of the plates (null: none).
func _overlay(material: Material) -> void:
	for plate in plates():
		for node in plate.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).material_overlay = material
		if plate is MeshInstance3D:
			(plate as MeshInstance3D).material_overlay = material


## Broken: every plate leaves its bone and flies off.
func _fly_off() -> void:
	# The wreckage lies in the room (the arena; else beside the brute), never on it.
	var root: Node = get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) if is_inside_tree() else null
	if root == null and is_instance_valid(_brute) and _brute.get_parent() != null:
		root = _brute.get_parent()
	if root == null:
		root = get_tree().root
	var centre := _brute.global_position if is_instance_valid(_brute) else global_position
	for plate in plates():
		var at := plate.global_transform
		plate.reparent(root, false)
		plate.global_transform = at
		plate.visible = true
		var out := Enemy.flat(at.origin - centre)
		out = out.normalized() if out.length_squared() > 0.0001 else Vector3.FORWARD
		_flying.append({"plate": plate, "velocity": out * FLY_SPEED + Vector3.UP * FLY_UP, "age": 0.0, "scale": at.basis.get_scale().x})
	_plates.clear()


func _tick_flying(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for piece in _flying:
		if not is_instance_valid(piece["plate"]):
			continue
		var plate := piece["plate"] as Node3D
		var age: float = piece["age"] + delta
		if age >= FLY_SEC:
			plate.queue_free()
			continue
		var velocity: Vector3 = piece["velocity"]
		if plate.global_position.y > FLOOR_Y or velocity.y > 0.0:
			velocity.y -= GRAVITY * delta
			plate.global_position += velocity * delta
			plate.rotate_object_local(Vector3.RIGHT, SPIN * delta)
			if plate.global_position.y <= FLOOR_Y:
				plate.global_position.y = FLOOR_Y
				velocity = Vector3.ZERO
		var fade := clampf((FLY_SEC - age) / FADE_SEC, 0.0, 1.0)
		var size: float = piece["scale"]
		var basis := plate.global_transform.basis.orthonormalized().scaled(Vector3.ONE * size * fade)
		plate.global_transform = Transform3D(basis, plate.global_position)
		piece["velocity"] = velocity
		piece["age"] = age
		kept.append(piece)
	_flying = kept


## The plates flying (tests, the probe).
func flying() -> int:
	return _flying.size()


func _exit_tree() -> void:
	for piece in _flying:
		if is_instance_valid(piece["plate"]):
			(piece["plate"] as Node3D).queue_free()
	_flying.clear()
