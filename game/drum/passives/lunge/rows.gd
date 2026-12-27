## The own passives of the chamber `lunge` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: without the file the passive is in no choice yet. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"lunge_wide"},
	{"id": &"lunge_bleed"},
	{"id": &"lunge_ticket"},
	{"id": &"lunge_guard"},
	{"id": &"lunge_fists"},
	{"id": &"lunge_refund"},
]
