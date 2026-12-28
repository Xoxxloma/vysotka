## The own passives of the chamber `rail` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: without the file the passive is in no choice yet. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"rail_hold", "numbers": {
		"blows": [&"rail_hold/blows", ModuleDef.WHOLE], "damage": [&"rail_hold/damage", ModuleDef.WHOLE],
		"sec": [&"rail_hold/sec", ModuleDef.DECIMAL],
	}},
	{"id": &"rail_fan", "numbers": {"damage": [&"rail_fan/damage", ModuleDef.WHOLE]}},
	{"id": &"rail_push"},
	{"id": &"rail_burn", "numbers": {"damage": [&"rail_burn/per_sec", ModuleDef.WHOLE]}},
	{"id": &"rail_refund", "numbers": {
		"two": [&"rail_refund/two", ModuleDef.DECIMAL], "boss": [&"rail_refund/boss", ModuleDef.DECIMAL],
	}},
	{"id": &"rail_mark", "numbers": {
		"share": [&"rail_mark/share", ModuleDef.PERCENT], "sec": [&"rail_mark/sec", ModuleDef.DECIMAL],
	}},
]
