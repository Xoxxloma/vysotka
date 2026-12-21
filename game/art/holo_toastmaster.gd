## Task 105.2 (docs/levels/tier4.md §1.7, assets/characters/holo_people: «тамада с
## бокалом»): the banquet's toastmaster - a hologram over the head table, the cold white
## of HoloPeople, standing; a goblet of the same light in his right hand (the model's
## hands are empty: things go in in Godot). His round: a happy idle with the goblet up
## (Mixamo's «Happy Idle», his idle), now and then a toast's gesture or a drink - Mixamo
## has no raised toast: his gesture and his drink are the toast.
##
## Built facing +Z, his feet at its origin: the room sets it over the table. No class_name:
## preload("res://art/holo_toastmaster.gd").
extends Node3D

const MODEL := "toastmaster"
const IDLE := "toast_happy_idle"
const TURNS: Array[String] = ["toast_gesture", "toast_drinking"]
const HEIGHT := 1.8
## Each clip in his round this long (s); the idle between them.
const IDLE_SEC := Vector2(4.0, 7.0)
const BLEND := 0.4
## The goblet (m): its bowl, its stem, how far past the wrist.
const BOWL := Vector2(0.045, 0.09)
const STEM := 0.08
const GOBLET_FROM_WRIST := 0.09

@export var seed: int = 0

var model: Node3D
var skeleton: Skeleton3D
var player: AnimationPlayer
var goblet: Node3D
var _rng := RandomNumberGenerator.new()
var _left: float = 0.0
var _in_turn: bool = false


func _ready() -> void:
	_rng.seed = hash([seed, &"toastmaster"])
	var path := HoloPeople.DIR % MODEL
	if not ResourceLoader.exists(path):
		return
	model = (load(path) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	var tall := ArtModel.bounds(model).size.y
	if tall > 0.01:
		model.scale = Vector3.ONE * (HEIGHT / tall)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = HoloPeople.material()
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skeleton = ArtModel.skeleton_of(model)
	player = ArtModel.animation_player_of(model)
	if skeleton == null:
		return
	if player == null:
		player = AnimationPlayer.new()
		player.name = "AnimationPlayer"
		model.add_child(player)
	var to_skeleton := player.get_node(player.root_node).get_path_to(skeleton)
	var library := AnimationLibrary.new()
	for clip in [IDLE] + TURNS:
		var clip_path := HoloPeople.ANIMS % clip
		if not ResourceLoader.exists(clip_path):
			continue
		var animation := MixamoClip.retarget(load(clip_path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton)
		if animation != null:
			animation.loop_mode = Animation.LOOP_LINEAR if clip == IDLE else Animation.LOOP_NONE
			library.add_animation(clip, animation)
	player.add_animation_library(&"toast", library)
	_build_goblet()
	if library.has_animation(IDLE):
		player.play("toast/" + IDLE)
		player.seek(_rng.randf() * player.current_animation_length, true)
	_left = _rng.randf_range(IDLE_SEC.x, IDLE_SEC.y)


func _build_goblet() -> void:
	var hand := skeleton.find_bone(MixamoClip.BONE_PREFIX + "RightHand")
	var fore := skeleton.find_bone(MixamoClip.BONE_PREFIX + "RightForeArm")
	if hand < 0 or fore < 0:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "GobletBone"
	attachment.bone_idx = hand
	skeleton.add_child(attachment)
	var wrist := skeleton.get_bone_global_rest(hand)
	var along := (wrist.origin - skeleton.get_bone_global_rest(fore).origin).normalized()
	goblet = Node3D.new()
	goblet.name = "Goblet"
	attachment.add_child(goblet)
	# Past the wrist along the forearm, upright in the hand at rest; in metres.
	var world_scale := (model.scale * ArtModel.to_root(skeleton, model).basis.get_scale()).x
	goblet.transform = wrist.affine_inverse() * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE / world_scale), wrist.origin + along * (GOBLET_FROM_WRIST / world_scale))
	var bowl := CylinderMesh.new()
	bowl.top_radius = BOWL.x
	bowl.bottom_radius = BOWL.x * 0.35
	bowl.height = BOWL.y
	var stem := CylinderMesh.new()
	stem.top_radius = 0.008
	stem.bottom_radius = 0.025
	stem.height = STEM
	for part: Array in [[bowl, STEM + BOWL.y * 0.5], [stem, STEM * 0.5]]:
		var mesh := MeshInstance3D.new()
		mesh.mesh = part[0]
		mesh.material_override = HoloPeople.material()
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.position = Vector3(0.0, float(part[1]), 0.0)
		goblet.add_child(mesh)


func _process(delta: float) -> void:
	if player == null:
		return
	_left -= delta
	if _left > 0.0:
		return
	if _in_turn or TURNS.is_empty():
		_in_turn = false
		if player.has_animation("toast/" + IDLE):
			player.play("toast/" + IDLE, BLEND)
		_left = _rng.randf_range(IDLE_SEC.x, IDLE_SEC.y)
		return
	var turn := "toast/" + TURNS[_rng.randi_range(0, TURNS.size() - 1)]
	if player.has_animation(turn):
		player.play(turn, BLEND)
		_left = player.get_animation(turn).length
		_in_turn = true
	else:
		_left = _rng.randf_range(IDLE_SEC.x, IDLE_SEC.y)
