## Rules §8г.15 (task 12): running and punching, the legs go on the run's clip
## and the body and the arms on the blow's - layers by bones. A
## SkeletonModifier3D runs after the AnimationPlayer: over whatever the player
## posed it puts the run's own rotations on the bones of the legs, `weight` of
## the way. HeroLook drives it: the clip, its time, the weight.
class_name LegsFromRun
extends SkeletonModifier3D

## The bones the run takes: both legs from the thigh down. The hips stay the
## blow's: the body turns with it, the legs under it.
const BONES: Array[String] = [
	"mixamorig_LeftUpLeg", "mixamorig_LeftLeg", "mixamorig_LeftFoot", "mixamorig_LeftToeBase",
	"mixamorig_RightUpLeg", "mixamorig_RightLeg", "mixamorig_RightFoot", "mixamorig_RightToeBase",
]

## The clip the legs go on (the run or the walk), the second of it, how much (0..1).
var clip: Animation
var time: float = 0.0
var weight: float = 0.0

## A clip -> {bone index: its rotation track}, found once.
var _tracks: Dictionary = {}


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or clip == null or weight <= 0.001:
		return
	var tracks := tracks_of(skeleton, clip)
	var at := fposmod(time, maxf(clip.length, 0.001))
	var amount := clampf(weight, 0.0, 1.0)
	for bone: int in tracks:
		var running := clip.rotation_track_interpolate(tracks[bone], at)
		var posed := skeleton.get_bone_pose_rotation(bone)
		skeleton.set_bone_pose_rotation(bone, posed.slerp(running, amount))


## The rotation tracks of the legs' bones in `of`: bone index -> track.
func tracks_of(skeleton: Skeleton3D, of: Animation) -> Dictionary:
	if _tracks.has(of):
		return _tracks[of]
	var found := {}
	for track in of.get_track_count():
		if of.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone_name := String(of.track_get_path(track).get_concatenated_subnames())
		if BONES.has(bone_name):
			var bone := skeleton.find_bone(bone_name)
			if bone >= 0:
				found[bone] = track
	_tracks[of] = found
	return found
