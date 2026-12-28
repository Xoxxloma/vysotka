## The own passives of the chamber `arson` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: without the file the passive is in no choice yet. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"arson_wide", "grows": {&"mod/canister_radius": &"arson_wide/more"},
		"numbers": {"radius": [&"mod/canister_radius", ModuleDef.METRES]}},
	{"id": &"arson_follow"},
	{"id": &"arson_blast", "gives": [BuildWords.WALL]},
	{"id": &"arson_fists", "takes": [BuildWords.STRIKE]},
	{"id": &"arson_slow", "gives": [BuildWords.WEAK]},
	{"id": &"arson_two"},
]
