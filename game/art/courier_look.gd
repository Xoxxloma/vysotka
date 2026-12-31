## The courier (tier 3's raider, §8ям.9) on his own model: he runs on its Courier_Stride in place; his blow with
## the case is a borrowed Mixamo swing of the right hand (SWING_CLIP), its second where the hand is furthest out
## in front (MixamoClip.impact_of_hands).
class_name CourierLook
extends Tier3Look

const STRIDE_CLIP := "Courier_Stride"
const SWING_CLIP := "hook"
## His stride clip is made for 3.4 m/s and he runs courier/speed: past the base's 2.5x cap it may play up to
## look/courier_stride_max (legs a blur) so his feet never slide; only his look.
const TUNING: Dictionary[StringName, float] = {
	&"look/courier_stride_max": 3.8,
}


func _own_run() -> String:
	return STRIDE_CLIP


func _attack_path() -> String:
	return HERO_DIR % SWING_CLIP


func _clip_speed_max() -> float:
	return Tuning.f(&"look/courier_stride_max", TUNING[&"look/courier_stride_max"])


func _held_from() -> String:
	return RUN


func _hit_at(clip: Animation) -> float:
	if clip == null:
		return 0.0
	var hands: Array[String] = ["RightHand"]
	return MixamoClip.impact_of_hands(clip, skeleton, hands)
