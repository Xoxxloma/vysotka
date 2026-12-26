## Rules §8г.16: a Mixamo clip put on another skeleton by bone name, each bone's turn away from its
## own rest laid over the target's rest bent to the source's (T onto A); skeletons standing turned
## are brought into one frame (frame_of). Also the blow's second, mirroring and the feet's pace.
class_name MixamoClip
extends RefCounted

const BONE_PREFIX := "mixamorig_"
## planted_pace's band: x the hips' rest height (1.4 cm on a 0.95 m hip).
const PLANTED_BAND := 0.015
const HIPS := "mixamorig_Hips"
enum { HIPS_NONE, HIPS_HEIGHT, HIPS_ALL }
## The bone each bone points to at rest (its direction), where it has one.
const POINTS_TO: Dictionary[String, String] = {
	"Spine": "Spine1", "Spine1": "Spine2", "Spine2": "Neck", "Neck": "Head", "Head": "HeadTop_End",
	"LeftShoulder": "LeftArm", "LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "LeftHand": "LeftHandMiddle1",
	"RightShoulder": "RightArm", "RightArm": "RightForeArm", "RightForeArm": "RightHand", "RightHand": "RightHandMiddle1",
	"LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "LeftFoot": "LeftToeBase", "LeftToeBase": "LeftToe_End",
	"RightUpLeg": "RightLeg", "RightLeg": "RightFoot", "RightFoot": "RightToeBase", "RightToeBase": "RightToe_End",
}
## A bone's direction when its POINTS_TO bone is not in both skeletons - the first of these that
## is. Meshy's allies have no HandMiddle1, only HandMiddle4: without it their hands got no turn
## from the A pose onto the T and spun off their forearms in the clips.
const POINTS_TO_ELSE: Dictionary[String, Array] = {
	"LeftHand": ["LeftHandMiddle2", "LeftHandMiddle3", "LeftHandMiddle4", "LeftHandIndex1"],
	"RightHand": ["RightHandMiddle2", "RightHandMiddle3", "RightHandMiddle4", "RightHandIndex1"],
}
const SAMPLE_FPS := 30.0
const CHEST := "Spine2"
const HANDS: Array[String] = ["LeftHand", "RightHand"]
const ELBOWS: Array[String] = ["LeftForeArm", "RightForeArm"]


## The clip of `scene` (its longest, or the one named `clip_name` - a model's
## own clip borrowed by another) on `target`, its tracks at
## `to_skeleton` (the path from the target's AnimationPlayer root to its
## skeleton); null without a clip or a skeleton in it.
static func retarget(scene: PackedScene, target: Skeleton3D, target_to_model: Transform3D, to_skeleton: NodePath, hips: int = HIPS_NONE, clip_name: String = "") -> Animation:
	if scene == null or target == null:
		return null
	var root := scene.instantiate() as Node3D
	var source := ArtModel.skeleton_of(root)
	var player := ArtModel.animation_player_of(root)
	var clip: Animation = null
	if player != null:
		if not clip_name.is_empty():
			clip = player.get_animation(clip_name) if player.has_animation(clip_name) else null
		else:
			for each in player.get_animation_list():
				var found := player.get_animation(each)
				if clip == null or found.length > clip.length:
					clip = found
	var out: Animation = null
	if source != null and clip != null:
		var source_to_model := _to_root(source, root)
		# The source's frame turned onto the target's.
		var onto := frame_of(target, target_to_model) * frame_of(source, source_to_model).transposed()
		var source_to_target := Transform3D(onto, Vector3.ZERO) * source_to_model
		out = _retarget(source, source_to_target, clip, target, target_to_model, to_skeleton)
		if hips != HIPS_NONE:
			_hips_motion(out, source, source_to_target, clip, target, target_to_model, to_skeleton, hips)
	root.free()
	return out


## The second of `clip` (put on `skeleton` by retarget()) a blow lands: the hand
## (`elbow`: the elbow) of either side furthest out along `reach` from the chest
## - `reach` in the skeleton's own frame (x its left, y its up, z its front).
static func impact_of(clip: Animation, skeleton: Skeleton3D, elbow: bool = false, reach: Vector3 = Vector3.BACK) -> float:
	var front := frame_of(skeleton) * reach.normalized()
	var chest := skeleton.find_bone(BONE_PREFIX + CHEST)
	var ends: Array[int] = []
	for bone_name in (ELBOWS if elbow else HANDS):
		var bone := skeleton.find_bone(BONE_PREFIX + bone_name)
		if bone >= 0:
			ends.append(bone)
	if chest < 0 or ends.is_empty():
		return 0.0
	var best := -INF
	var at := 0.0
	var steps := maxi(int(clip.length * SAMPLE_FPS), 1)
	for step in steps + 1:
		var time := clip.length * step / steps
		var poses := pose_at(clip, skeleton, time)
		var middle: Vector3 = poses[chest].origin
		for bone in ends:
			var out_there := ((poses[bone] as Transform3D).origin - middle).dot(front)
			if out_there > best:
				best = out_there
				at = time
	return at


## Rules §8яб.7: the second a cast of `clip` lands - `hands` (the
## names of HANDS: one for a one-hand cast, both for two) furthest out along
## `reach` (the skeleton's frame) from the chest, two hands by the nearer of
## them (both out together).
static func impact_of_hands(clip: Animation, skeleton: Skeleton3D, hands: Array[String], reach: Vector3 = Vector3.BACK) -> float:
	var front := frame_of(skeleton) * reach.normalized()
	var chest := skeleton.find_bone(BONE_PREFIX + CHEST)
	var ends: Array[int] = []
	for hand in hands:
		var bone := skeleton.find_bone(BONE_PREFIX + hand)
		if bone >= 0:
			ends.append(bone)
	if chest < 0 or ends.is_empty():
		return 0.0
	var best := -INF
	var at := 0.0
	var steps := maxi(int(clip.length * SAMPLE_FPS), 1)
	for step in steps + 1:
		var time := clip.length * step / steps
		var poses := pose_at(clip, skeleton, time)
		var middle: Vector3 = poses[chest].origin
		var least := INF
		for bone in ends:
			least = minf(least, ((poses[bone] as Transform3D).origin - middle).dot(front))
		if least > best:
			best = least
			at = time
	return at


## Rules §8яб.7: the second both hands of `clip` are lowest over the floor
## (the higher of the two at its lowest): a blow of the fists into the floor.
static func impact_low(clip: Animation, skeleton: Skeleton3D) -> float:
	var up := frame_of(skeleton).y
	var ends: Array[int] = []
	for hand in HANDS:
		var bone := skeleton.find_bone(BONE_PREFIX + hand)
		if bone >= 0:
			ends.append(bone)
	if ends.is_empty():
		return 0.0
	var best := INF
	var at := 0.0
	var steps := maxi(int(clip.length * SAMPLE_FPS), 1)
	for step in steps + 1:
		var time := clip.length * step / steps
		var poses := pose_at(clip, skeleton, time)
		var highest := -INF
		for bone in ends:
			highest = maxf(highest, (poses[bone] as Transform3D).origin.dot(up))
		if highest < best:
			best = highest
			at = time
	return at


## In every key of `clip` (retarget()'s, on `skeleton`) the bone `bone_name`'s bend off its rest
## past `limit_deg` cut - its swing across the bone; its twist along it (Y) kept. A hand folded past
## what its skin can follow (the brute's bandaged fist in his grab) stops at the limit.
## The keys it changed.
static func clamp_bend(clip: Animation, skeleton: Skeleton3D, bone_name: String, limit_deg: float) -> int:
	var bone := skeleton.find_bone(bone_name) if skeleton != null else -1
	if clip == null or bone < 0:
		return 0
	var rest := skeleton.get_bone_rest(bone).basis.orthonormalized().get_rotation_quaternion()
	var limit := deg_to_rad(limit_deg)
	var count := 0
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		if String(clip.track_get_path(track).get_concatenated_subnames()) != bone_name:
			continue
		for key in clip.track_get_key_count(track):
			var turn := (rest.inverse() * (clip.track_get_key_value(track, key) as Quaternion)).normalized()
			var twist := Quaternion(0.0, turn.y, 0.0, turn.w).normalized()
			var swing := turn * twist.inverse()
			if 2.0 * acos(clampf(absf(swing.w), 0.0, 1.0)) <= limit:
				continue
			var axis := Vector3(swing.x, swing.y, swing.z).normalized() * (1.0 if swing.w >= 0.0 else -1.0)
			clip.track_set_key_value(track, key, rest * Quaternion(axis, limit) * twist)
			count += 1
	return count


## Rules §8яб.7: `clip` (retarget()'s, on `skeleton`) left for right, for a clip that throws with
## the other hand - each bone takes its mirror bone's turn away from that one's rest, reflected over
## the skeleton's middle (frame_of: its left axis), laid on its own rest; so no bone's axes need to
## be mirror images. Rotations only (the hips stay over the spot); a bone of neither side mirrors
## its own turn.
static func mirrored(clip: Animation, skeleton: Skeleton3D) -> Animation:
	if clip == null or skeleton == null:
		return clip
	var left := frame_of(skeleton).x
	if left == Vector3.ZERO:
		left = Vector3.RIGHT
	var flip := Basis(Vector3.RIGHT - left * 2.0 * left.x, Vector3.UP - left * 2.0 * left.y, Vector3.BACK - left * 2.0 * left.z)
	var tracks := {}
	var prefix := ""
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var path := clip.track_get_path(track)
		var bone := skeleton.find_bone(String(path.get_concatenated_subnames()))
		if bone >= 0:
			tracks[bone] = track
			prefix = String(path.get_concatenated_names())
	var count := skeleton.get_bone_count()
	var other: Array[int] = []
	var rests: Array[Quaternion] = []
	for bone in count:
		var bone_name := skeleton.get_bone_name(bone)
		var swapped := bone_name.replace("Left", "\u0001").replace("Right", "Left").replace("\u0001", "Right")
		var found := skeleton.find_bone(swapped)
		other.append(found if found >= 0 else bone)
		rests.append(skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion())
	var out := Animation.new()
	out.length = clip.length
	var outs := {}
	for bone in count:
		if tracks.has(bone) or tracks.has(other[bone]):
			var track := out.add_track(Animation.TYPE_ROTATION_3D)
			out.track_set_path(track, NodePath("%s:%s" % [prefix, skeleton.get_bone_name(bone)]))
			outs[bone] = track
	var steps := maxi(roundi(clip.length * SAMPLE_FPS), 1)
	for step in steps + 1:
		var time := clip.length * step / steps
		var now: Array[Quaternion] = []
		var made: Array[Quaternion] = []
		now.resize(count)
		made.resize(count)
		for bone in count:
			var parent := skeleton.get_bone_parent(bone)
			var local: Quaternion = clip.rotation_track_interpolate(tracks[bone], time) if tracks.has(bone) else skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
			now[bone] = (now[parent] * local if parent >= 0 else local).normalized()
		for bone in count:
			var source := other[bone]
			var away := Basis(now[source] * rests[source].inverse())
			var reflected := (flip * away * flip).get_rotation_quaternion()
			made[bone] = (reflected * rests[bone]).normalized()
			if outs.has(bone):
				var parent := skeleton.get_bone_parent(bone)
				var above := made[parent] if parent >= 0 else Quaternion.IDENTITY
				out.rotation_track_insert_key(outs[bone], time, (above.inverse() * made[bone]).normalized())
	return out


## The axes `skeleton` stands along, in the space `to_model` takes its rests to:
## columns left (right thigh to left), up (hips to head), forward (left x up),
## each the space's axis nearest to it (a skeleton made turned by quarter turns;
## a lean of its rest is no turn). Identity without those bones.
static func frame_of(skeleton: Skeleton3D, to_model: Transform3D = Transform3D.IDENTITY) -> Basis:
	var hips := skeleton.find_bone(HIPS)
	var head := skeleton.find_bone(BONE_PREFIX + "Head")
	var left_leg := skeleton.find_bone(BONE_PREFIX + "LeftUpLeg")
	var right_leg := skeleton.find_bone(BONE_PREFIX + "RightUpLeg")
	if hips < 0 or head < 0 or left_leg < 0 or right_leg < 0:
		return Basis.IDENTITY
	var up := _nearest_axis(to_model * skeleton.get_bone_global_rest(head).origin - to_model * skeleton.get_bone_global_rest(hips).origin)
	var left := to_model * skeleton.get_bone_global_rest(left_leg).origin - to_model * skeleton.get_bone_global_rest(right_leg).origin
	left = _nearest_axis(left - up * left.dot(up))
	if up == Vector3.ZERO or left == Vector3.ZERO:
		return Basis.IDENTITY
	return Basis(left, up, left.cross(up))


## The axis of the space (signed) nearest to `along`; zero for a zero vector.
static func _nearest_axis(along: Vector3) -> Vector3:
	if along.length_squared() < 0.000001:
		return Vector3.ZERO
	var axis := along.abs().max_axis_index()
	var out := Vector3.ZERO
	out[axis] = signf(along[axis])
	return out


## The pace `clip`'s feet go over the floor (an In Place walk or run): the planted (lower) foot's
## mean backward speed along the model's front (+Z), model units a second (times the model's scale:
## metres), for a clip a role's speed must fit (§8яд.6). Only where that foot stands flat - within
## PLANTED_BAND x the hips' rest height of its own lowest: its roll off the toes and the flight read
## slow. No sample in the band: every sample.
static func planted_pace(clip: Animation, skeleton: Skeleton3D, to_model: Transform3D, band: float = PLANTED_BAND) -> float:
	var feet: Array[int] = [skeleton.find_bone(BONE_PREFIX + "LeftFoot"), skeleton.find_bone(BONE_PREFIX + "RightFoot")]
	if feet.has(-1) or clip == null or clip.length <= 0.0:
		return 0.0
	var steps := maxi(int(clip.length * 60.0), 2)
	var samples: Array[Dictionary] = []
	var low := {feet[0]: INF, feet[1]: INF}
	for step in steps + 1:
		var pose := pose_at(clip, skeleton, clip.length * step / steps)
		var places := {}
		for foot in feet:
			places[foot] = to_model.basis * (pose[foot] as Transform3D).origin
			low[foot] = minf(float(low[foot]), (places[foot] as Vector3).y)
		samples.append(places)
	var hips := skeleton.find_bone(BONE_PREFIX + "Hips")
	var within := INF
	if hips >= 0 and band < INF:
		within = band * absf((to_model.basis * skeleton.get_bone_global_rest(hips).origin).y)
	var pace := _planted_back(samples, feet, low, within, steps / clip.length)
	if pace <= 0.0 and within < INF:
		pace = _planted_back(samples, feet, low, INF, steps / clip.length)
	return pace


## The mean backward speed of the lower foot over `samples` (a second's
## `per_second` of them), where it stands within `within` of its own lowest.
static func _planted_back(samples: Array[Dictionary], feet: Array[int], low: Dictionary, within: float, per_second: float) -> float:
	var total := 0.0
	var count := 0
	for step in range(1, samples.size()):
		var now := samples[step]
		var last := samples[step - 1]
		var planted: int = feet[0] if (now[feet[0]] as Vector3).y <= (now[feet[1]] as Vector3).y else feet[1]
		if (now[planted] as Vector3).y > float(low[planted]) + within or (last[planted] as Vector3).y > float(low[planted]) + within:
			continue
		var back := -((now[planted] as Vector3).z - (last[planted] as Vector3).z) * per_second
		if back > 0.0:
			total += back
			count += 1
	return total / count if count > 0 else 0.0


## The skeleton's global poses (its own space) with `clip` at `time` (its turns
## and its places where it has them): bone -> Transform3D.
static func pose_at(clip: Animation, skeleton: Skeleton3D, time: float) -> Dictionary:
	var turns := {}
	var places := {}
	for track in clip.get_track_count():
		var bone := skeleton.find_bone(String(clip.track_get_path(track).get_concatenated_subnames()))
		if bone < 0:
			continue
		match clip.track_get_type(track):
			Animation.TYPE_ROTATION_3D:
				turns[bone] = clip.rotation_track_interpolate(track, time)
			Animation.TYPE_POSITION_3D:
				places[bone] = clip.position_track_interpolate(track, time)
	var out := {}
	for bone in skeleton.get_bone_count():
		var rest := skeleton.get_bone_rest(bone)
		var local := Transform3D(Basis(turns.get(bone, rest.basis.get_rotation_quaternion())).scaled(rest.basis.get_scale()), places.get(bone, rest.origin))
		var parent := skeleton.get_bone_parent(bone)
		out[bone] = (out[parent] as Transform3D) * local if parent >= 0 else local
	return out


## A clip of one still pose, looped: `poses` (pose_at's; empty - the rest) with some bones turned, each with all under
## it. `turns`: a bone (Mixamo's short name) -> degrees ahead about his side to side axis, to his left about the
## upright one, over to his left about the axis ahead (his file's, +X his left, +Z his front).
static func still(skeleton: Skeleton3D, to_model: Transform3D, to_skeleton: NodePath, turns: Dictionary[String, Vector3], poses: Dictionary = {}) -> Animation:
	var frame := to_model.basis.orthonormalized()
	var clip := Animation.new()
	clip.loop_mode = Animation.LOOP_LINEAR
	var placed: Array[Basis] = []
	for bone in skeleton.get_bone_count():
		var parent := skeleton.get_bone_parent(bone)
		var above := placed[parent] if parent >= 0 else Basis.IDENTITY
		var own := skeleton.get_bone_rest(bone).basis.orthonormalized()
		if not poses.is_empty():
			var under := (poses[parent] as Transform3D).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
			own = under.inverse() * (poses[bone] as Transform3D).basis.orthonormalized()
		var degrees: Vector3 = turns.get(skeleton.get_bone_name(bone).trim_prefix(BONE_PREFIX), Vector3.ZERO)
		var turned := Basis(Vector3.UP, deg_to_rad(degrees.y)) * Basis(Vector3.RIGHT, deg_to_rad(degrees.x)) * Basis(Vector3.FORWARD, deg_to_rad(degrees.z))
		placed.append(frame.inverse() * turned * frame * above * own)
		var path := NodePath("%s:%s" % [to_skeleton, skeleton.get_bone_name(bone)])
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, path)
		clip.rotation_track_insert_key(track, 0.0, (above.inverse() * placed[bone]).get_rotation_quaternion())
		if parent < 0 and not poses.is_empty():
			var place := clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(place, path)
			clip.position_track_insert_key(place, 0.0, (poses[bone] as Transform3D).origin)
	return clip


## One loop of `length` seconds through `stills` (still()'s, all of one skeleton) and back to the first.
static func rounds(stills: Array[Animation], length: float) -> Animation:
	var clip := stills[0].duplicate() as Animation
	clip.length = length
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		clip.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC_ANGLE)
		for index in range(1, stills.size() + 1):
			var pose := stills[index % stills.size()]
			clip.rotation_track_insert_key(track, length * index / stills.size(), pose.rotation_track_interpolate(track, 0.0))
	return clip


static func _retarget(source: Skeleton3D, source_to_model: Transform3D, clip: Animation, target: Skeleton3D, target_to_model: Transform3D, to_skeleton: NodePath) -> Animation:
	var s_model := source_to_model.basis.get_rotation_quaternion()
	var t_model := target_to_model.basis.get_rotation_quaternion()
	# Each source bone: its rotation track, its rest's global turn and place (model space).
	var tracks := {}
	for track in clip.get_track_count():
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			var bone := source.find_bone(String(clip.track_get_path(track).get_concatenated_subnames()).replace(":", "_"))
			if bone >= 0:
				tracks[bone] = track
	var s_rest := _global_rests(source, s_model)
	var t_rest := _global_rests(target, t_model)
	var s_place := _rest_places(source, source_to_model)
	var t_place := _rest_places(target, target_to_model)
	# Target bone -> source bone, and the bend of the target's rest onto the source's.
	var pairs := {}
	var bends := {}
	for bone in target.get_bone_count():
		var source_bone := source.find_bone(target.get_bone_name(bone))
		if source_bone < 0 or not tracks.has(source_bone):
			continue
		pairs[bone] = source_bone
		bends[bone] = _bend(target.get_bone_name(bone), source, target, source_bone, bone, s_place, t_place)
	var out := Animation.new()
	out.length = clip.length
	var outs := {}
	for bone: int in pairs:
		var track := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(track, NodePath("%s:%s" % [to_skeleton, target.get_bone_name(bone)]))
		outs[bone] = track
	var steps := maxi(roundi(clip.length * SAMPLE_FPS), 1)
	for step in steps + 1:
		var time := clip.length * step / steps
		var s_now := _global_turns(source, s_model, tracks, clip, time)
		var t_now := {}
		for bone in target.get_bone_count():
			var parent := target.get_bone_parent(bone)
			var above: Quaternion = t_now[parent] if parent >= 0 else t_model
			if pairs.has(bone):
				var source_bone: int = pairs[bone]
				var away: Quaternion = s_now[source_bone] * (s_rest[source_bone] as Quaternion).inverse()
				t_now[bone] = (away * (bends[bone] as Quaternion) * (t_rest[bone] as Quaternion)).normalized()
				out.rotation_track_insert_key(outs[bone], time, (above.inverse() * t_now[bone]).normalized())
			else:
				t_now[bone] = above * target.get_bone_rest(bone).basis.get_rotation_quaternion()
	return out


## The hips' way of the source clip onto the target's hips: the moves away
## from the source's rest, in the model's space, scaled by the two hips'
## heights, laid on the target's rest; HIPS_HEIGHT keeps only the rise and fall.
static func _hips_motion(out: Animation, source: Skeleton3D, source_to_model: Transform3D, clip: Animation, target: Skeleton3D, target_to_model: Transform3D, to_skeleton: NodePath, hips: int) -> void:
	var s_hips := source.find_bone(HIPS)
	var t_hips := target.find_bone(HIPS)
	if s_hips < 0 or t_hips < 0:
		return
	var track := -1
	for index in clip.get_track_count():
		if clip.track_get_type(index) == Animation.TYPE_POSITION_3D and String(clip.track_get_path(index).get_concatenated_subnames()).replace(":", "_") == HIPS:
			track = index
	if track < 0:
		return
	var s_rest := source_to_model * source.get_bone_global_rest(s_hips).origin
	var t_rest := target_to_model * target.get_bone_global_rest(t_hips).origin
	# The hips' heights along the target's up (the source is in its frame already).
	var up := frame_of(target, target_to_model).y
	var s_height := s_rest.dot(up)
	var scale := t_rest.dot(up) / s_height if absf(s_height) > 0.01 else 1.0
	var to_target := target_to_model.affine_inverse()
	var source_parent := source.get_bone_parent(s_hips)
	var out_track := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(out_track, NodePath("%s:%s" % [to_skeleton, HIPS]))
	var steps := maxi(roundi(clip.length * SAMPLE_FPS), 1)
	for step in steps + 1:
		var time := clip.length * step / steps
		var local := clip.position_track_interpolate(track, time)
		var above := source.get_bone_global_rest(source_parent) if source_parent >= 0 else Transform3D.IDENTITY
		var away := (source_to_model * (above * local)) - s_rest
		if hips == HIPS_HEIGHT:
			away = up * away.dot(up)
		var place := to_target * (t_rest + away * scale)
		var t_parent := target.get_bone_parent(t_hips)
		if t_parent >= 0:
			place = target.get_bone_global_rest(t_parent).affine_inverse() * place
		out.position_track_insert_key(out_track, time, place)


## The turn that brings the target bone's rest direction onto the source's
## (the A onto the T); none for a bone with no direction of its own (the hips).
static func _bend(bone_name: String, source: Skeleton3D, target: Skeleton3D, source_bone: int, bone: int, s_place: Dictionary, t_place: Dictionary) -> Quaternion:
	var short := bone_name.trim_prefix(BONE_PREFIX)
	if not POINTS_TO.has(short):
		return Quaternion.IDENTITY
	var s_to := source.find_bone(BONE_PREFIX + POINTS_TO[short])
	var t_to := target.find_bone(BONE_PREFIX + POINTS_TO[short])
	if (s_to < 0 or t_to < 0) and POINTS_TO_ELSE.has(short):
		for other: String in POINTS_TO_ELSE[short]:
			s_to = source.find_bone(BONE_PREFIX + other)
			t_to = target.find_bone(BONE_PREFIX + other)
			if s_to >= 0 and t_to >= 0:
				break
	if s_to < 0 or t_to < 0:
		return Quaternion.IDENTITY
	var s_way: Vector3 = (s_place[s_to] as Vector3) - (s_place[source_bone] as Vector3)
	var t_way: Vector3 = (t_place[t_to] as Vector3) - (t_place[bone] as Vector3)
	if s_way.length() < 0.0001 or t_way.length() < 0.0001:
		return Quaternion.IDENTITY
	return Quaternion(t_way.normalized(), s_way.normalized())


static func _global_rests(skeleton: Skeleton3D, model: Quaternion) -> Dictionary:
	var out := {}
	for bone in skeleton.get_bone_count():
		out[bone] = (model * skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()).normalized()
	return out


static func _rest_places(skeleton: Skeleton3D, to_model: Transform3D) -> Dictionary:
	var out := {}
	for bone in skeleton.get_bone_count():
		out[bone] = to_model * skeleton.get_bone_global_rest(bone).origin
	return out


static func _global_turns(skeleton: Skeleton3D, model: Quaternion, tracks: Dictionary, clip: Animation, time: float) -> Dictionary:
	var out := {}
	for bone in skeleton.get_bone_count():
		var local: Quaternion = clip.rotation_track_interpolate(tracks[bone], time) if tracks.has(bone) else skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		var parent := skeleton.get_bone_parent(bone)
		out[bone] = ((out[parent] as Quaternion) if parent >= 0 else model) * local
	return out


static func _to_root(node: Node, root: Node) -> Transform3D:
	var out := Transform3D.IDENTITY
	var at := node
	while at != null and at != root:
		if at is Node3D:
			out = (at as Node3D).transform * out
		at = at.get_parent()
	return out
