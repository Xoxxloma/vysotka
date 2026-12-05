## MixamoClip on a skeleton standing turned in its own space (game-developer2's
## find on the creep: its armature made Z-up): each skeleton's frame read off its
## rest, the blow's second found along the skeleton's own front, not the space's +Z.
extends TestCase

const HOOK := "res://art/characters/hero/anims/mixamo/hook.fbx"


func _model(character: StringName) -> Node3D:
	var model := ArtModel.load_scene(ArtModel.character_path(character))
	if model != null:
		add_node(model)
	return model


func test_the_frames_of_the_hero_and_the_creep() -> bool:
	var hero := _model(&"hero")
	var creep := _model(&"creep_blades")
	if hero == null or creep == null:
		return true
	var hero_skeleton := ArtModel.skeleton_of(hero)
	var creep_skeleton := ArtModel.skeleton_of(creep)
	# Upright in their models: the identity exactly, their clips as before the
	# frames came (his rest's lean of a few degrees is no turn - it tilted the
	# boss's hand and her knives with it).
	check(MixamoClip.frame_of(hero_skeleton, ArtModel.to_root(hero_skeleton, hero)) == Basis.IDENTITY, "the hero stands along his model's axes")
	var own := MixamoClip.frame_of(creep_skeleton)
	check(own.y == Vector3(0.0, 0.0, -1.0), "the creep's skeleton is turned in its own space: up %s" % own.y)
	check(MixamoClip.frame_of(creep_skeleton, ArtModel.to_root(creep_skeleton, creep)) == Basis.IDENTITY, "and stands along its model's axes")
	return true


## A blow put on the creep: its second found where the fist is out in front of
## its chest along its own front (it was 0.00 along the space's +Z).
func test_a_blow_on_the_creep_lands_ahead_of_it() -> bool:
	var creep := _model(&"creep_blades")
	if creep == null or not ResourceLoader.exists(HOOK):
		return true
	var skeleton := ArtModel.skeleton_of(creep)
	var player := ArtModel.animation_player_of(creep)
	var to_skeleton := player.get_node(player.root_node).get_path_to(skeleton)
	var clip := MixamoClip.retarget(load(HOOK), skeleton, ArtModel.to_root(skeleton, creep), to_skeleton)
	check(clip != null, "the hook on the creep")
	if clip == null:
		return true
	var hit := MixamoClip.impact_of(clip, skeleton)
	check(hit > 0.1 and hit < clip.length - 0.1, "its blow inside the clip: %.2f of %.2f s" % [hit, clip.length])
	var poses := MixamoClip.pose_at(clip, skeleton, hit)
	var front := MixamoClip.frame_of(skeleton).z
	var chest: Vector3 = (poses[skeleton.find_bone("mixamorig_Spine2")] as Transform3D).origin
	var best := -INF
	for hand: String in ["mixamorig_LeftHand", "mixamorig_RightHand"]:
		best = maxf(best, ((poses[skeleton.find_bone(hand)] as Transform3D).origin - chest).dot(front))
	check(best > 0.15, "the fist out in front of its chest along its own front: %.2f" % best)
	return true
