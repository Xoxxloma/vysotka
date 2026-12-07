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
## The plan 26 A1 sheet (the author: the hero's feet walking back): the hips'
## height goes with the legs, their clip's own - the blow's stance crouches, a
## walk's legs stand straighter, and under the stance's hips its feet went 5 cm
## into the floor (the x-ray drew them teal through it). The hips' place on the
## floor and their turn stay the blow's: the body turns with it, the legs under it.
const HIPS := "mixamorig_Hips"
## A clip -> its hips' position track (-1 with none), found once.
var _hips_tracks: Dictionary = {}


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
	_lift_hips(skeleton, at, amount)


## The hips' height (along the world's up in their parent's space) from the
## legs' clip, `amount` of the way; their place across the floor kept.
func _lift_hips(skeleton: Skeleton3D, at: float, amount: float) -> void:
	var hips := skeleton.find_bone(HIPS)
	var track := hips_track_of(clip)
	if hips < 0 or track < 0:
		return
	var parent := skeleton.get_bone_parent(hips)
	var to_parent := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	var up := (to_parent.inverse() * (skeleton.global_basis.inverse() * Vector3.UP))
	if up.length() < 0.0001:
		return
	up = up.normalized()
	var posed := skeleton.get_bone_pose_position(hips)
	var walking := clip.position_track_interpolate(track, at)
	skeleton.set_bone_pose_position(hips, posed + up * (walking - posed).dot(up) * amount)


## The hips' position track of `of`; -1 with none.
func hips_track_of(of: Animation) -> int:
	if _hips_tracks.has(of):
		return _hips_tracks[of]
	var found := -1
	for track in of.get_track_count():
		if of.track_get_type(track) == Animation.TYPE_POSITION_3D and String(of.track_get_path(track).get_concatenated_subnames()) == HIPS:
			found = track
			break
	_hips_tracks[of] = found
	return found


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
