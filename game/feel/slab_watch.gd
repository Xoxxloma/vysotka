## Notices bullets landing on weak slabs. A slab reports only that it broke
## (Events.exit_slab_broken); the cracks before that are found here, by looking
## at how many bullets every slab of the floor has taken since the last look.
##
## The sound and the feel of a crack each keep a watch of their own. A hit is
## applied before Events.player_shot is sent, so that is the moment to look.
class_name SlabWatch
extends RefCounted

const GROUP := &"exits"

## Slab instance id -> bullets it had taken at the last look.
var _seen: Dictionary[int, int] = {}


## How many slabs took a bullet since the last call and are still whole.
func take_cracks(tree: SceneTree) -> int:
	var cracked := 0
	var seen: Dictionary[int, int] = {}
	for node in tree.get_nodes_in_group(GROUP):
		if not node.has_method(&"hits_taken") or not node.has_method(&"is_broken"):
			continue
		var id := node.get_instance_id()
		var hits: int = node.call(&"hits_taken")
		if hits > _seen.get(id, 0) and not node.call(&"is_broken"):
			cracked += 1
		seen[id] = hits
	# Slabs of a floor that is gone are forgotten with it.
	_seen = seen
	return cracked
