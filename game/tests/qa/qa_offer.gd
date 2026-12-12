## QA's helper (task 50): Augments.draw_offer called by its parameters' names, whatever their order - its
## old second parameter (the cursed chamber's unseal count, a shim of e3eb534b) gone or not. No class_name:
## preload("res://tests/qa/qa_offer.gd").
extends RefCounted


## `named`: drum, rng, count, active_pool, leading, slots, overclock_chance, overclocked (all of them, typed as
## the method takes them). A parameter not named is the old unseal count: no seal any more (§8яу.1).
static func draw(named: Dictionary) -> Array[StringName]:
	var script := load("res://drum/augments.gd") as GDScript
	var args: Array = []
	for method: Dictionary in script.get_script_method_list():
		if String(method["name"]) != "draw_offer":
			continue
		for param: Dictionary in method["args"]:
			args.append(named.get(String(param["name"]), 0))
		break
	var out: Array[StringName] = []
	out.assign(script.callv(&"draw_offer", args))
	return out
