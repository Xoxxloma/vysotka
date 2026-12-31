## The one way damage dealt by the player is made: fists, throws and drum modules
## all call PlayerDamage.hit(). It scales the amount by `player/damage_scale`, so
## psychosis changes every source of the player's damage with one Tuning modifier.
class_name PlayerDamage
extends RefCounted

const SCALE_KEY := &"player/damage_scale"
## The only place the default of the key lives.
const SCALE_DEFAULT := 1.0
## «Гидравлика» (§8б.16): the push of everything the player deals.
const KNOCKBACK_KEY := &"player/knockback_scale"
const KNOCKBACK_DEFAULT := 1.0
## «Гидравлика»: the blow of the wall or of another that a push of the player's ends in (EnemyFlight.slam_amount).
const SLAM_KEY := &"player/slam_scale"
const SLAM_DEFAULT := 1.0


## Multiplier of everything the player deals. Reading it registers the key.
static func scale() -> float:
	return Tuning.f(SCALE_KEY, SCALE_DEFAULT)


## Multiplier of the push of everything the player deals.
static func knockback_scale() -> float:
	return maxf(Tuning.f(KNOCKBACK_KEY, KNOCKBACK_DEFAULT), 0.0)


## Multiplier of the slams the player's pushes end in.
static func slam_scale() -> float:
	return maxf(Tuning.f(SLAM_KEY, SLAM_DEFAULT), 0.0)


## A HitInfo of `amount` times `player/damage_scale`, its push times `player/knockback_scale`.
static func hit(
	amount: float,
	kind: StringName,
	source: Node,
	direction: Vector3,
	knockback: float,
	tag: StringName = &""
) -> HitInfo:
	return HitInfo.make(amount * scale(), kind, source, direction, knockback * knockback_scale(), tag)
