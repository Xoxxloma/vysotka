## The «E — ...» hints of the finds on the floor (module, augment, upgrade, reward, note): lit, E is theirs and
## nothing else near answers it. No class_name: `const PICKUP_HINTS := preload(...)`.
extends RefCounted

const GROUPS: Array[StringName] = [Groups.UPGRADE_PICKUPS, Groups.AUGMENT_PICKUPS, Groups.MODULE_PICKUPS, Groups.REWARD_PICKUPS, Groups.NOTE_PICKUPS]


## True while the hint of a find on the floor is lit (the hero in its reach).
static func any_lit(tree: SceneTree) -> bool:
	for group in GROUPS:
		for node in tree.get_nodes_in_group(group):
			if lit(node):
				return true
	return false


## The hint of the find `node` lit; false for anything else.
static func lit(node: Node) -> bool:
	if node is UpgradePickup:
		return (node as UpgradePickup).is_hint_visible()
	if node is AugmentPickup:
		return (node as AugmentPickup).is_hint_visible()
	if node is ModulePickup:
		return (node as ModulePickup).is_hint_visible()
	if node is RewardPickup:
		return (node as RewardPickup).is_hint_visible()
	return node is NotePickup and (node as NotePickup).is_hint_visible()
