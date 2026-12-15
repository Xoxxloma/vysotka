## QA's helper (task 50, test_qa_colors): §8яу.32 - «Гиперболоид» (rail) and «Гарпун» (harpoon) are amber by the
## rule, their effects' holders (drum/rail_look.gd, harpoon_look.gd, reach_fx.gd's warm-up) not the monochrome of
## §8яд.5в's chambers. No class_name: preload("res://tests/qa/qa_reach.gd").
extends RefCounted

const REACH_AMBER: Array[String] = ["FxRail", "FxRailPierce", "FxHarpoon", "ReachFxWarmup"]


## The colours of `found` (test_qa_colors' samples: {node, color, ...}) under `effects`, the reach chambers' left out.
static func effect_colours(found: Array[Dictionary], effects: Node) -> Array[Color]:
	var out: Array[Color] = []
	for sample in found:
		var node: Node = sample["node"]
		if node == null or not is_instance_valid(effects) or not (node == effects or effects.is_ancestor_of(node)):
			continue
		var walker := node
		var reach := false
		while walker != null and walker != effects:
			reach = reach or REACH_AMBER.has(String(walker.name))
			walker = walker.get_parent()
		if not reach:
			out.append(sample["color"])
	return out
