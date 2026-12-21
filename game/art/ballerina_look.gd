## Task 105.2: Балерина (tier 4; 84.1: a pirouette along a red path at least 0.6 s, it
## cuts her own too; into a wall - down for 2 s) on her model (assets/characters/
## ballerina, the author's v2: a dancer with the state's leg implants, blade pointes).
## She runs on the loader's sprint (straight runs of 10-14 m); her attack is Mixamo's
## «Spin In Place» - the pirouette, its blow its middle.
extends Tier4Look

const SPIN := "ballerina_spin"
const SPRINT := "res://art/characters/loader/anims/mixamo/sprint_standard.fbx"


func _run_path() -> String:
	return SPRINT


func _attack_path() -> String:
	return _own_anim(SPIN)


func _hit_at(clip: Animation) -> float:
	return clip.length * 0.5 if clip != null else 0.0
