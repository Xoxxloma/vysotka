## The own passives of the chamber `wave` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: without the file the passive is in no choice yet. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"wave_pull"},
	{"id": &"wave_wide"},
	{"id": &"wave_ring"},
	{"id": &"wave_core"},
	{"id": &"wave_slow"},
	{"id": &"wave_refund"},
]
