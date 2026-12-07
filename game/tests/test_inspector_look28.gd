## Task 28, §5: the inspector of quality control on its own model (InspectorLook):
## the model loaded at 2.7 m, its body a capsule 2.7 m, radius 0.35; its clips the
## hero's Mixamo ones on its skeleton (the run, the breath, the stamp's uppercut,
## the hurt, the death); the stamp's windup plays the uppercut up to the hand's
## highest point and holds it, then the stamp comes down quick; no primitives on
## the model (its stamp, clipboard and goggles are its own); StampFace on its
## right hand. Without models (art/models 0) the capsule wears the primitives.
extends TestCase

const SOURCE := &"test_inspector_look28"
const PLAYER_SCENE := preload("res://player/player.tscn")
const INSPECTOR_SCENE := preload("res://enemies/inspector.tscn")

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin() -> void:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"inspector_look_room"
	layout.size = Vector2(26.0, 30.0)
	layout.player_spawn = Vector2(0.0, 6.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 6.0)
	add_node(_player)


func _inspector() -> Inspector:
	var inspector := INSPECTOR_SCENE.instantiate() as Inspector
	inspector.setup(_player, _arena.nav)
	inspector.position = Vector3(0.0, 0.0, -3.0)
	add_node(inspector)
	return inspector


func _look(inspector: Inspector) -> InspectorLook:
	return inspector.get_node_or_null(^"Visual/Look") as InspectorLook


func test_its_model_its_size_its_clips() -> bool:
	_begin()
	var inspector := _inspector()
	await frames(2)
	var look := _look(inspector)
	check(look != null, "control: InspectorLook")
	if look == null:
		return true
	if not look.has_model():
		# A clone without LFS has no model to load; with the file there it must.
		check(not ResourceLoader.exists(ArtModel.character_path(&"inspector")), "the model's file is there: it loads")
		return true
	check_eq(look.model_name, &"inspector", "§5 its own model")
	check(absf(look.height - 2.7) < 0.001, "§5 2.7 m tall: %.2f" % look.height)
	var shape := (inspector.get_node(^"CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	check(absf(shape.height - 2.7) < 0.001 and absf(shape.radius - 0.35) < 0.001, "§5 its body 2.7 m, radius 0.35: %.2f, %.2f" % [shape.height, shape.radius])
	check(absf(inspector.body_radius - 0.35) < 0.001, "its body_radius 0.35")
	for clip: String in [InspectorLook.RUN_CLIP, InspectorLook.IDLE_CLIP, InspectorLook.STAMP_CLIP, InspectorLook.HURT_CLIP, InspectorLook.DEATH_CLIP]:
		check(look.animation_player.has_animation("%s/%s" % [InspectorLook.LIBRARY, clip]), "its clip %s on its skeleton" % clip)
	check(look.walk_animation.ends_with(InspectorLook.RUN_CLIP) and look.idle_animation.ends_with(InspectorLook.IDLE_CLIP), "it runs and breathes on them: %s, %s" % [look.walk_animation, look.idle_animation])
	check(look.stamp_top > 0.0 and look.stamp_low > look.stamp_top, "the stamp's top and low found: %.2f, %.2f" % [look.stamp_top, look.stamp_low])
	check(inspector.get_node_or_null(^"Visual/StampBoard") == null and inspector.find_children("*Loupe*", "", true, false).is_empty(), "§5 no primitives on the model")
	var face := look.model.find_child("StampFace", true, false) as Node3D
	check(face != null and face.get_parent() is BoneAttachment3D and (face.get_parent() as BoneAttachment3D).bone_name.ends_with("RightHand"), "StampFace on its right hand")
	return true


func test_the_stamp_raised_then_coming_down() -> bool:
	_begin()
	var inspector := _inspector()
	await frames(2)
	var look := _look(inspector)
	if look == null or not look.has_model():
		check(not ResourceLoader.exists(ArtModel.character_path(&"inspector")), "the model's file is there: it loads")
		return true
	# The windup now.
	inspector.set(&"_period_left", 0.0)
	await physics_frames(2)
	check(inspector.is_stamping(), "control: its windup")
	check_eq(look.mode, InspectorLook.Mode.RAISE, "§5 the windup: the stamp raised")
	check(look.current_action().ends_with(InspectorLook.STAMP_CLIP), "on the uppercut: %s" % look.current_action())
	var waited := 0
	while inspector.is_stamping() and waited < 120:
		await physics_frames(1)
		waited += 1
	await physics_frames(1)
	check_eq(look.mode, InspectorLook.Mode.STRIKE, "§5 the stamp comes down after the windup")
	await seconds(InspectorLook.STRIKE_SEC + InspectorLook.STRIKE_HOLD + 0.2)
	check_eq(look.mode, InspectorLook.Mode.MOVE, "then it moves again")
	return true


func test_without_models_the_capsule_wears_the_primitives() -> bool:
	Tuning.add_modifier(SOURCE, ArtModel.MODELS_KEY, Tuning.Op.SET, 0.0)
	_begin()
	var inspector := _inspector()
	await frames(2)
	check(inspector.get_node_or_null(^"Visual/StampBoard") != null, "the capsule's clipboard stamp")
	# Two lenses: the second's name a generated one (a name taken) - counted by their tubes.
	var lenses := inspector.get_node(^"Visual").get_children().filter(func(node: Node) -> bool: return node is MeshInstance3D and (node as MeshInstance3D).mesh is CylinderMesh)
	check_eq(lenses.size(), 2, "its loupe goggles")
	return true
