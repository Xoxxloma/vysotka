## The Conductor's standing poses, each a clip of one still pose: a maestro stands straight on both feet, his hands
## alone move. No clip of a living man's idle: its weight goes from leg to leg, and with the hips pinned (the project's
## clips are) the feet skate under him. The poses are his own rest, some bones turned.
## No class_name: preload("res://art/conductor_stance.gd").
extends RefCounted

const STAND := "stand"
const DROOP := "droop"
## Clip -> bone -> degrees ahead of its rest (the bone and all under it), about his own side to side axis. The lean of
## his back is conductor_arms.gd's.
const POSES: Dictionary[String, Dictionary] = {
	STAND: {},
	DROOP: {
		"LeftUpLeg": -13.0, "LeftLeg": 26.0, "LeftFoot": -13.0, "RightUpLeg": -13.0, "RightLeg": 26.0, "RightFoot": -13.0,
		"Neck": 16.0, "Head": 20.0,
	},
}


## The clip of `stance` for `skeleton`, `to_model` its space in the model's, its tracks named through `to_skeleton`.
static func clip_of(stance: String, skeleton: Skeleton3D, to_model: Basis, to_skeleton: NodePath) -> Animation:
	var turned: Dictionary[String, float] = {}
	turned.assign(POSES[stance])
	var clip := Animation.new()
	clip.loop_mode = Animation.LOOP_LINEAR
	var placed: Array[Basis] = []
	for bone in skeleton.get_bone_count():
		var short := skeleton.get_bone_name(bone).trim_prefix(MixamoClip.BONE_PREFIX)
		var parent := skeleton.get_bone_parent(bone)
		var above := placed[parent] if parent >= 0 else Basis.IDENTITY
		var degrees := turned[short] if turned.has(short) else 0.0
		var ahead := to_model.inverse() * Basis(Vector3.RIGHT, deg_to_rad(degrees)) * to_model
		placed.append(ahead * above * skeleton.get_bone_rest(bone).basis.orthonormalized())
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath("%s:%s" % [to_skeleton, skeleton.get_bone_name(bone)]))
		clip.rotation_track_insert_key(track, 0.0, (above.inverse() * placed[bone]).get_rotation_quaternion())
	return clip
