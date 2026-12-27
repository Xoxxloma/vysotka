## The own passives of the chamber `chain` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: without the file the passive is in no choice yet. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"chain_more"},
	{"id": &"chain_back"},
	{"id": &"chain_hold"},
	{"id": &"chain_burst"},
	{"id": &"chain_fists"},
	{"id": &"chain_force"},
]
