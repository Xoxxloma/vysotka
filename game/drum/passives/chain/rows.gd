## The own passives of the chamber `chain` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: a row without its file is in no choice. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"chain_more", "stronger": &"chain_more/share", "says": [&"chamber_damage", &"chamber_targets"],
		"numbers": {"targets": [&"chain_more/targets", ModuleDef.WHOLE], "share": [&"chain_more/share", ModuleDef.PERCENT]}},
	{"id": &"chain_back", "numbers": {"share": [&"chain_back/share", ModuleDef.PERCENT]}},
	{"id": &"chain_hold", "gives": [BuildWords.WEAK],
		"numbers": {"stun": [&"chain_hold/stun", ModuleDef.DECIMAL], "every": [&"passive/stun_every", ModuleDef.DECIMAL],
			"boss": [&"chain_hold/boss", ModuleDef.DAMAGE]}},
	{"id": &"chain_burst", "gives": [BuildWords.WALL],
		"numbers": {"damage": [&"chain_burst/damage", ModuleDef.DAMAGE], "radius": [&"chain_burst/radius", ModuleDef.DECIMAL]}},
	{"id": &"chain_fists", "numbers": {
		"sec": [&"chain_fists/sec", ModuleDef.DECIMAL], "damage": [&"chain_fists/damage", ModuleDef.DAMAGE],
		"alone": [&"chain_fists/alone", ModuleDef.DAMAGE],
	}},
	{"id": &"chain_force",
		"numbers": {"share": [&"chain_force/share", ModuleDef.PERCENT], "most": [&"chain_force/most", ModuleDef.PERCENT]}},
	{"id": &"chain_rod", "takes": [BuildWords.STRIKE],
		"numbers": {"more": [&"chain_rod/more", ModuleDef.PERCENT], "sec": [&"chain_rod/sec", ModuleDef.DECIMAL]}},
	{"id": &"chain_touch", "takes": [BuildWords.DASH],
		"numbers": {"jumps": [&"chain_touch/jumps", ModuleDef.WHOLE], "share": [&"chain_touch/share", ModuleDef.PERCENT]}},
	{"id": &"chain_ground", "takes": [BuildWords.WALL],
		"numbers": {"damage": [&"chain_ground/damage", ModuleDef.DAMAGE], "radius": [&"chain_ground/radius", ModuleDef.DECIMAL]}},
	{"id": &"chain_heir", "gives": [BuildWords.WEAK], "takes": [BuildWords.KILL, BuildWords.WEAK], "numbers": {
		"damage": [&"chain_heir/damage", ModuleDef.DAMAGE], "stun": [&"chain_heir/stun", ModuleDef.DECIMAL],
		"reach": [&"chain_heir/reach", ModuleDef.DECIMAL],
	}},
]
