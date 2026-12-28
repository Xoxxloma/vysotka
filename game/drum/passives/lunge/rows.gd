## The own passives of the chamber `lunge` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: without the file the passive is in no choice yet. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"lunge_wide", "numbers": {"wide": [&"lunge_wide/more", ModuleDef.PERCENT]}},
	{"id": &"lunge_bleed",
		"numbers": {"damage": [&"lunge_bleed/per_sec", ModuleDef.WHOLE], "sec": [&"lunge_bleed/sec", ModuleDef.DECIMAL]}},
	{"id": &"lunge_ticket",
		"numbers": {"sec": [&"lunge_ticket/sec", ModuleDef.DECIMAL], "share": [&"lunge_ticket/share", ModuleDef.PERCENT]}},
	{"id": &"lunge_guard", "takes": [BuildWords.HURT]},
	{"id": &"lunge_fists"},
	{"id": &"lunge_refund",
		"numbers": {"share": [&"lunge_refund/share", ModuleDef.PERCENT], "boss": [&"lunge_refund/boss", ModuleDef.PERCENT]}},
]
