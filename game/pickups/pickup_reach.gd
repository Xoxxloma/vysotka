## The one test of the finds on the floor (module, augment, upgrade, reward, note): the hero
## stands near enough to take one. No class_name: `const REACH_OF := preload(...)`.
extends RefCounted


## True when the hero (the group `player`) is alive, his control not taken away (Hero.control_enabled:
## a screen, a talk, the run's end) and stands no farther than `reach` from `from` on the floor. A stun
## stops him only where `stun_counts` (the module find); the other finds he takes stunned.
static func hero_near(from: Node3D, reach: float, stun_counts: bool = false) -> bool:
	var player := from.get_tree().get_first_node_in_group(Groups.PLAYER) as Node3D
	if player == null:
		return false
	var hero := player as Hero
	if hero != null and (not hero.control_enabled or (stun_counts and hero.is_stunned())):
		return false
	var health := player.get_node_or_null(^"Health") as Health
	if health != null and health.is_dead():
		return false
	var offset := player.global_position - from.global_position
	return Vector2(offset.x, offset.z).length() <= reach
