## Rules §8яю.2: how much a tier's base and its alarm grow the enemies' health - the factor a test multiplies a role's
## health by. No class_name: `const TierGrowth := preload("res://tests/stubs/tier_growth.gd")`.
extends RefCounted

const ALARM := preload("res://run/alarm.gd")


## The health factor of tier `tier`'s enemies in `run` (null: a run on the save's alarm), past tier 1's first rooms.
static func enemies_hp(tier: int, run: RunState = null) -> float:
	var def := Tiers.def(tier)
	return ALARM.hp_scale(ALARM.crowd_rungs(def, ALARM.now(run, def.alarm_tier)))
