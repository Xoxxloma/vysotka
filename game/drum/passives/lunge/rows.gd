## The own passives of the chamber `lunge` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: a row without its file is in no choice. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"lunge_wide", "says": [&"chamber_size"],
		"grows": {&"module/lunge/width": &"lunge_wide/more", &"module/lunge/splash_radius": &"lunge_wide/more"},
		"numbers": {"more": [&"lunge_wide/more", ModuleDef.PERCENT]}},
	{"id": &"lunge_bleed", "gives": [BuildWords.WEAK],
		"numbers": {"damage": [&"lunge_bleed/per_sec", ModuleDef.DAMAGE], "sec": [&"lunge_bleed/sec", ModuleDef.DECIMAL]}},
	{"id": &"lunge_ticket", "gives": [BuildWords.DASH],
		"numbers": {"sec": [&"lunge_ticket/sec", ModuleDef.DECIMAL], "share": [&"lunge_ticket/share", ModuleDef.PERCENT]}},
	{"id": &"lunge_guard", "gives": [BuildWords.WALL], "takes": [BuildWords.HURT],
		"numbers": {"sec": [&"lunge_guard/sec", ModuleDef.DECIMAL], "every": [&"lunge_guard/every", ModuleDef.WHOLE], "damage": [&"lunge_guard/damage", ModuleDef.DAMAGE]}},
	{"id": &"lunge_fists",
		"numbers": {"more": [&"lunge_fists/more", ModuleDef.PERCENT], "blows": [&"lunge_fists/blows", ModuleDef.WHOLE], "sec": [&"lunge_fists/sec", ModuleDef.DECIMAL]}},
	{"id": &"lunge_refund", "takes": [BuildWords.KILL],
		"numbers": {"share": [&"lunge_refund/share", ModuleDef.PERCENT]}},
	{"id": &"lunge_after",
		"numbers": {"share": [&"lunge_after/share", ModuleDef.PERCENT]}},
	{"id": &"lunge_plow", "gives": [BuildWords.WALL],
		"numbers": {"slam": [&"lunge_plow/slam", ModuleDef.PERCENT]}},
	{"id": &"lunge_prey", "stronger": &"lunge_prey/all", "says": [&"chamber_damage"], "takes": [BuildWords.WEAK],
		"numbers": {"all": [&"lunge_prey/all", ModuleDef.PERCENT], "weak": [&"lunge_prey/weak", ModuleDef.PERCENT]}},
	{"id": &"lunge_clean", "takes": [BuildWords.HURT],
		"numbers": {"each": [&"lunge_clean/each", ModuleDef.PERCENT], "most": [&"lunge_clean/most", ModuleDef.WHOLE]}},
	{"id": &"lunge_turbine",
		"numbers": {"more": [&"lunge_turbine/more", ModuleDef.PERCENT], "swings": [&"lunge_turbine/swings", ModuleDef.WHOLE]}},
]
