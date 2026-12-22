## One enemy role of the registry (Roles, docs/engineering.md §2.5): its scene and script by path (loaded when
## the run warms them, not preloaded: an enemy's scene leads back to the run), the tier whose force brings it.
class_name RoleDef
extends RefCounted

var id: StringName
var scene: String
var script_path: String
## The tier whose force gives it out (rules §7-§8: tier 1's tables, §8т tier 2's workers, §8ях, §8яэ).
var tier: int
## A tier's force may give it out as an elite (§8ях.3 on tier 3; tier 4's the palace's three).
var elite: bool
## A room's boss (§8ях.2: the chief): no force gives it out, no tier scales its numbers.
var boss: bool


func _init(role: StringName, scene_path: String, script_file: String, its_tier: int, may_be_elite: bool, is_boss: bool) -> void:
	id = role
	scene = scene_path
	script_path = script_file
	tier = its_tier
	elite = may_be_elite
	boss = is_boss
