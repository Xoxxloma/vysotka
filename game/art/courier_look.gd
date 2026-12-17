## Task 71: the courier (tier 3's raider; design.md §8ям, п. 9: twice the hero's
## speed, circles, runs in, hits with his case from behind, runs off) on his own
## model (assets/characters/courier: lanky, the dispatch case on his right hand,
## the helmet with five red lenses; no mouth - the helmet covers the face). He
## runs on the model's own Courier_Stride (in place); his idle keeps its first
## pose's arms. His blow with the case is a Mixamo swing of the right hand put on
## his skeleton (SWING_CLIP, the hero's folder), the blow's second where the right
## hand is furthest out in front (MixamoClip.impact_of_hands).
##
## His stride is made for 3.4 m/s and he runs 13 (courier/speed, twice the hero's):
## the base's 2.5× cap left his feet sliding. His clip may play up to
## `look/courier_stride_max` 3.8× (the lead, task 71: legs a blur fit «бегает вдвое
## быстрее и не останавливается»); only his look.
class_name CourierLook
extends Tier3Look

const STRIDE_CLIP := "Courier_Stride"
const SWING_CLIP := "hook"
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
