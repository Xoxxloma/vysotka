## The one way damage dealt by the player is made: fists, throws and drum modules
## all call PlayerDamage.hit(). It scales the amount by `player/damage_scale`, so
## psychosis changes every source of the player's damage with one Tuning modifier.
class_name PlayerDamage
extends RefCounted

const SCALE_KEY := &"player/damage_scale"
## The only place the default of the key lives.
const SCALE_DEFAULT := 1.0


## Multiplier of everything the player deals. Reading it registers the key.
static func scale() -> float:
	return Tuning.f(SCALE_KEY, SCALE_DEFAULT)


## A HitInfo of `amount` times `player/damage_scale`.
static func hit(
	amount: float,
	kind: StringName,
	source: Node,
	direction: Vector3,
	knockback: float,
	tag: StringName = &""
) -> HitInfo:
	return HitInfo.make(amount * scale(), kind, source, direction, knockback, tag)
