## Трубач (tier 4: a brass wave pushes the hero and his own) on his model, the trumpet grown into his mouth,
## its bell red inside. He runs on the warden's heavy run; his attack is «Long Yell Leaning Forward», the wave
## when his head is furthest forward.
extends Tier4Look

## Its model's name (CharacterVisual.model_name).
const MODEL := &"trumpeter"
const BLOW := "trumpet_blow"


func _attack_path() -> String:
	return _own_anim(BLOW)


func _hit_at(clip: Animation) -> float:
	if clip == null:
		return 0.0
	var head := skeleton.find_bone(MixamoClip.BONE_PREFIX + "Head")
	var hips := skeleton.find_bone(MixamoClip.BONE_PREFIX + "Hips")
	if head < 0 or hips < 0:
		return clip.length * 0.5
	var front := MixamoClip.frame_of(skeleton) * Vector3.BACK
	var best := -INF
	var at := 0.0
	var steps := maxi(int(clip.length * 30.0), 1)
	for step in steps + 1:
		var time := clip.length * step / steps
		var poses := MixamoClip.pose_at(clip, skeleton, time)
		var out_there := ((poses[head] as Transform3D).origin - (poses[hips] as Transform3D).origin).dot(front)
		if out_there > best:
			best = out_there
			at = time
	return at
