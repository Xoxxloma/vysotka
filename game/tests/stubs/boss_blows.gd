## Blows that fell a boss in a test: none goes past the end of a phase (§7а.5, §8у.6), so one for each.
## No class_name: preload("res://tests/stubs/boss_blows.gd").
extends RefCounted

## The most phases a boss felled by blows has.
const PHASES := 3
## Harder than any boss's health.
const HARD := 100000.0


## Down through `health` (the boss's own, a worker's of the Brigade), by the fists of `by`.
static func fell(health: Health, by: Node = null) -> void:
	for _phase in PHASES:
		health.apply_hit(HitInfo.make(HARD, HitInfo.KIND_MELEE, by))
