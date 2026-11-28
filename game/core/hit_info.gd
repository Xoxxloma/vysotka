## One instance of damage travelling from an attacker to a Hurtbox.
class_name HitInfo
extends RefCounted

const KIND_MELEE := &"melee"
const KIND_BULLET := &"bullet"
const KIND_CONTACT := &"contact"
## The player's dash passing through an enemy (implant). Refills ammo like a melee hit.
const KIND_DASH := &"dash"
## Damage with no attacker to blame: shockwaves, hazards.
const KIND_AREA := &"area"

var amount: float = 0.0
var kind: StringName = KIND_MELEE
## Node that caused the hit (player, enemy). May be freed by the time the hit is read.
var source: Node = null
## Flat (y = 0) world direction the hit travels in; ZERO when it has none.
var direction: Vector3 = Vector3.ZERO
## Knockback impulse in m/s applied along `direction`.
var knockback: float = 0.0


static func make(
	p_amount: float,
	p_kind: StringName,
	p_source: Node = null,
	p_direction: Vector3 = Vector3.ZERO,
	p_knockback: float = 0.0
) -> HitInfo:
	var hit := HitInfo.new()
	hit.amount = p_amount
	hit.kind = p_kind
	hit.source = p_source
	hit.direction = p_direction
	hit.knockback = p_knockback
	return hit
