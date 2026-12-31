## A blow that bites the hero at most once in t2boss/chain_rehit per its source (§8у.14): the Brigade's whole chain
## and the Kadrovik's resolution line (§8яэ.4); or once in a rest of the caller's own: all the blows of the Orchestra. The hero has no i-frames after a hit, so the pieces of one source in
## turn would bite him several times in a moment. Below the bosses that call it (tools/sublayers.txt).
class_name HeroBite
extends RefCounted

const TUNING: Dictionary[StringName, float] = {&"t2boss/chain_rehit": 0.8}

## The physics frame each source (its id) last bit the hero.
static var _bit_at: Dictionary[int, int] = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## `hit` of `by` on the hero's `found`: dodged in his i-frames (note_dodged), nothing within t2boss/chain_rehit of
## `by`'s last bite (or `rest` seconds, given), else taken. True when it bit.
static func bite(found: Hurtbox, hit: HitInfo, by: Node, rest: float = tuned(&"t2boss/chain_rehit")) -> bool:
	if found.health != null and found.health.invulnerable:
		found.health.note_dodged(hit)
		return false
	var key := by.get_instance_id() if is_instance_valid(by) else 0
	var now := Engine.get_physics_frames()
	if _bit_at.has(key) and float(now - _bit_at[key]) / float(Engine.physics_ticks_per_second) < rest:
		return false
	_bit_at[key] = now
	found.take_hit(hit)
	return true
