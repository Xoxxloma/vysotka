## The own passives of the chamber `arson` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: a row without its file is in no choice. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"arson_wide", "grows": {&"mod/canister_radius": &"arson_wide/more"},
		"numbers": {"radius": [&"mod/canister_radius", ModuleDef.METRES]}},
	{"id": &"arson_follow", "says": [&"chamber_seconds"],
		"numbers": {"speed": [&"arson_follow/speed", ModuleDef.DECIMAL], "longer": [&"arson_follow/longer", ModuleDef.DECIMAL]}},
	{"id": &"arson_blast", "gives": [BuildWords.WALL],
		"numbers": {"damage": [&"arson_blast/damage", ModuleDef.DAMAGE], "margin": [&"arson_blast/margin", ModuleDef.DECIMAL]}},
	{"id": &"arson_fists", "gives": [BuildWords.WEAK], "takes": [BuildWords.STRIKE], "numbers": {
		"fist": [&"arson_fists/fist", ModuleDef.DAMAGE], "strike": [&"arson_fists/strike", ModuleDef.DAMAGE],
		"sec": [&"arson_fists/sec", ModuleDef.DECIMAL],
	}},
	{"id": &"arson_slow", "says": [&"chamber_fire"], "gives": [BuildWords.WEAK],
		"numbers": {"slow": [&"arson_slow/slow", ModuleDef.PERCENT], "more": [&"arson_slow/more", ModuleDef.PERCENT]}},
	{"id": &"arson_two", "says": [&"chamber_damage", &"chamber_fire"], "numbers": {"more": [&"arson_two/more", ModuleDef.PERCENT]},
		"extras": {2: {"hotter": [&"arson_two/hotter", ModuleDef.PERCENT]}}},
	{"id": &"arson_trail", "gives": [BuildWords.WEAK], "takes": [BuildWords.DASH],
		"numbers": {"damage": [&"arson_trail/damage", ModuleDef.DAMAGE], "sec": [&"arson_trail/sec", ModuleDef.DECIMAL]}},
	{"id": &"arson_poke", "gives": [BuildWords.WEAK], "takes": [BuildWords.STRIKE],
		"numbers": {"damage": [&"arson_poke/damage", ModuleDef.DAMAGE], "reach": [&"arson_poke/reach", ModuleDef.DECIMAL]}},
	{"id": &"arson_ember", "gives": [BuildWords.WEAK], "takes": [BuildWords.WALL],
		"numbers": {"damage": [&"arson_ember/damage", ModuleDef.DAMAGE], "radius": [&"arson_ember/radius", ModuleDef.DECIMAL]}},
	{"id": &"arson_spread", "gives": [BuildWords.WEAK], "takes": [BuildWords.KILL],
		"numbers": {"damage": [&"arson_spread/damage", ModuleDef.DAMAGE], "reach": [&"arson_spread/reach", ModuleDef.DECIMAL]}},
]
