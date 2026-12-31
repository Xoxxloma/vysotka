## The own passives of the chamber `wave` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: a row without its file is in no choice. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"wave_pull", "gives": [BuildWords.WEAK],
		"numbers": {"stun": [&"wave_pull/stun", ModuleDef.DECIMAL]}},
	{"id": &"wave_wide", "says": [&"chamber_size"], "grows": {&"module/wave/radius": &"wave_wide/more"},
		"numbers": {"more": [&"wave_wide/more", ModuleDef.PERCENT]}},
	{"id": &"wave_ring",
		"numbers": {"share": [&"wave_ring/share", ModuleDef.PERCENT]}},
	{"id": &"wave_core",
		"numbers": {"radius": [&"wave_core/radius", ModuleDef.METRES], "more": [&"wave_core/more", ModuleDef.PERCENT]}},
	{"id": &"wave_slow", "gives": [BuildWords.WEAK],
		"numbers": {"sec": [&"wave_slow/sec", ModuleDef.DECIMAL], "slow": [&"wave_slow/slow", ModuleDef.PERCENT]}},
	{"id": &"wave_refund",
		"numbers": {"each": [&"wave_refund/each", ModuleDef.DECIMAL], "most": [&"wave_refund/most", ModuleDef.DECIMAL]}},
	{"id": &"wave_parry", "gives": [BuildWords.WEAK],
		"numbers": {"more": [&"wave_parry/more", ModuleDef.PERCENT]}},
	{"id": &"wave_strike", "gives": [BuildWords.WALL], "takes": [BuildWords.STRIKE],
		"numbers": {"share": [&"wave_strike/share", ModuleDef.PERCENT]}},
	{"id": &"wave_wall", "not_with": [&"wave_pull"], "gives": [BuildWords.WALL],
		"numbers": {"slam": [&"wave_wall/slam", ModuleDef.PERCENT]}},
	{"id": &"wave_hurt", "gives": [BuildWords.WALL], "takes": [BuildWords.HURT],
		"numbers": {"less": [&"wave_hurt/less", ModuleDef.PERCENT], "share": [&"wave_hurt/share", ModuleDef.PERCENT], "every": [&"wave_hurt/every", ModuleDef.WHOLE]}},
	{"id": &"wave_pump",
		"numbers": {"each": [&"wave_pump/each", ModuleDef.PERCENT], "wide": [&"wave_pump/wide", ModuleDef.PERCENT],
			"most": [&"wave_pump/most", ModuleDef.PERCENT], "wide_most": [&"wave_pump/wide_most", ModuleDef.PERCENT]}},
]
