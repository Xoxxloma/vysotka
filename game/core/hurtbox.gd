## The area attacks look for. Put it on layer `player_hurtbox` or `enemy_hurtbox`
## (see Layers) and point `health` at the owner's Health node.
class_name Hurtbox
extends Area3D

signal hit_received(hit: HitInfo)

@export var health: Health


## Entry point for every attack. Returns true when damage was applied.
func take_hit(hit: HitInfo) -> bool:
	if health == null:
		push_error("Hurtbox %s has no Health assigned" % get_path())
		return false
	var applied := health.apply_hit(hit)
	if applied:
		hit_received.emit(hit)
	return applied
