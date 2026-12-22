## The one test of the finds on the floor (module, augment, upgrade, reward, note): the hero
## stands near enough to take one. No class_name: `const REACH_OF := preload(...)`.
extends RefCounted


## True when the hero (the group `player`) is alive, has control (Hero.has_control(): no screen
## took it away, not stunned) and stands no farther than `reach` from `from` on the floor.
static func hero_near(from: Node3D, reach: float) -> bool:
	var player := from.get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	if player is Hero and not (player as Hero).has_control():
		return false
	var health := player.get_node_or_null(^"Health") as Health
	if health != null and health.is_dead():
		return false
	var offset := player.global_position - from.global_position
	return Vector2(offset.x, offset.z).length() <= reach
