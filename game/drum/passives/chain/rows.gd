## The own passives of the chamber `chain` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: without the file the passive is in no choice yet. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"chain_more",
		"numbers": {"targets": [&"chain_more/targets", ModuleDef.WHOLE], "share": [&"chain_more/share", ModuleDef.PERCENT]}},
	{"id": &"chain_back", "numbers": {"share": [&"chain_back/share", ModuleDef.PERCENT]}},
	{"id": &"chain_hold", "gives": [BuildWords.WEAK],
		"numbers": {"stun": [&"chain_hold/stun", ModuleDef.DECIMAL], "boss": [&"chain_hold/boss", ModuleDef.WHOLE]}},
	{"id": &"chain_burst", "gives": [BuildWords.WALL],
		"numbers": {"damage": [&"chain_burst/damage", ModuleDef.WHOLE], "radius": [&"chain_burst/radius", ModuleDef.DECIMAL]}},
	{"id": &"chain_fists", "numbers": {
		"sec": [&"chain_fists/sec", ModuleDef.DECIMAL], "damage": [&"chain_fists/damage", ModuleDef.WHOLE],
		"alone": [&"chain_fists/alone", ModuleDef.WHOLE],
	}},
	{"id": &"chain_force",
		"numbers": {"share": [&"chain_force/share", ModuleDef.PERCENT], "most": [&"chain_force/most", ModuleDef.PERCENT]}},
]
