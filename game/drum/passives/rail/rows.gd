## The own passives of the chamber `rail` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: a row without its file is in no choice. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"rail_hold", "numbers": {
		"blows": [&"rail_hold/blows", ModuleDef.WHOLE], "damage": [&"rail_hold/damage", ModuleDef.DAMAGE],
		"sec": [&"rail_hold/sec", ModuleDef.DECIMAL],
	}},
	{"id": &"rail_fan", "numbers": {"damage": [&"rail_fan/damage", ModuleDef.DAMAGE]}},
	{"id": &"rail_push", "gives": [BuildWords.WALL],
		"numbers": {"slam": [&"rail_push/slam", ModuleDef.PERCENT], "boss": [&"rail_push/boss", ModuleDef.DAMAGE]}},
	{"id": &"rail_burn", "says": [&"chamber_burn"], "gives": [BuildWords.WEAK], "numbers": {"damage": [&"rail_burn/per_sec", ModuleDef.DAMAGE]}},
	{"id": &"rail_refund",
		"numbers": {"two": [&"rail_refund/two", ModuleDef.DECIMAL], "boss": [&"rail_refund/boss", ModuleDef.DECIMAL]}},
	{"id": &"rail_mark",
		"numbers": {"share": [&"rail_mark/share", ModuleDef.PERCENT], "sec": [&"rail_mark/sec", ModuleDef.DECIMAL]}},
	{"id": &"rail_focus", "lays": {&"crit/chance": &"rail_focus/chance"}, "says": [&"crit_chance"], "takes": [BuildWords.CRIT], "numbers": {
		"share": [&"rail_focus/share", ModuleDef.PERCENT], "chance": [&"rail_focus/chance", ModuleDef.PERCENT],
	}},
	{"id": &"rail_prey", "stronger": &"rail_prey/share", "says": [&"chamber_damage"], "takes": [BuildWords.WEAK],
		"numbers": {"share": [&"rail_prey/share", ModuleDef.PERCENT], "weak": [&"rail_prey/weak", ModuleDef.PERCENT]}},
	{"id": &"rail_strike", "takes": [BuildWords.STRIKE], "numbers": {
		"share": [&"rail_strike/share", ModuleDef.PERCENT], "length": [&"rail_strike/length", ModuleDef.DECIMAL],
	}},
	{"id": &"rail_back", "takes": [BuildWords.DASH],
		"numbers": {"damage": [&"rail_back/damage", ModuleDef.DAMAGE], "ahead": [&"rail_back/ahead", ModuleDef.PERCENT]}},
]
