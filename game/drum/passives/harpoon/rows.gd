## The own passives of the chamber `harpoon` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: without the file the passive is in no choice yet. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"harpoon_drag"},
	{"id": &"harpoon_barbs"},
	{"id": &"harpoon_current"},
	{"id": &"harpoon_splash"},
	{"id": &"harpoon_weak"},
	{"id": &"harpoon_reload"},
]
