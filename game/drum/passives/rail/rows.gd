## The own passives of the chamber `rail` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: without the file the passive is in no choice yet. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"rail_hold"},
	{"id": &"rail_fan"},
	{"id": &"rail_push"},
	{"id": &"rail_burn"},
	{"id": &"rail_refund"},
	{"id": &"rail_mark"},
]
