## Task 71: the shredder (tier 3's close control; design.md §8ям, п. 8: 2 s he
## draws the hero and the papers in, then the «chew») on his own model
## (assets/characters/shredder: the shredder on his chest is a mouth - its top on
## SlotTop gapes, the toothed rollers spin; his face's jaw). His attack is the
## model's Shredder_Draw: the pull 0-2 s (the slot open, the rollers turning), the
## chew's peak at 2.16 s (frame 54 at 25 fps, tools/models/shredder.py), back by
## 3 s. windup() is the pull up to the chew, strike() the chew. He talks and shouts
## (Shredder_Talk, Shredder_Shout: the face's jaw and the slot).
class_name ShredderLook
extends Tier3Look

const DRAW_CLIP := "Shredder_Draw"
const CHEW_SEC := 2.16


func _run_path() -> String:
	return RUN_WARDEN


func _own_attack() -> String:
	return DRAW_CLIP


func _hit_at(clip: Animation) -> float:
	return minf(CHEW_SEC, clip.length) if clip != null else 0.0


func _mouth_prefix() -> String:
	return "Shredder"
