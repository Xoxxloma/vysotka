## The own passives of the chamber `harpoon` (ModuleDb.OWN_ROWS gives them their chamber): a row each (ModuleDef.PASSIVE's
## keys). A row's effect is `<its id>.gd` in this folder: a row without its file is in no choice. How to add
## one: docs/ARCHITECTURE.md «Своя пассивная каморы».
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"harpoon_drag", "gives": [BuildWords.WALL],
		"numbers": {"damage": [&"harpoon_drag/damage", ModuleDef.DAMAGE]}},
	{"id": &"harpoon_barbs", "gives": [BuildWords.WEAK], "numbers": {
		"damage": [&"harpoon_barbs/per_sec", ModuleDef.DAMAGE], "sec": [&"harpoon_barbs/sec", ModuleDef.DECIMAL],
	}},
	{"id": &"harpoon_current", "gives": [BuildWords.WEAK], "numbers": {
		"damage": [&"harpoon_current/damage", ModuleDef.DAMAGE], "stun": [&"harpoon_current/stun", ModuleDef.DECIMAL],
	}},
	{"id": &"harpoon_splash", "says": [&"chamber_size"],
		"grows": {&"module/harpoon/splash_radius": &"harpoon_splash/more"}, "numbers": {
		"more": [&"harpoon_splash/more", ModuleDef.PERCENT], "hooked": [&"harpoon_splash/hooked", ModuleDef.DAMAGE],
	}},
	{"id": &"harpoon_weak",
		"numbers": {"share": [&"harpoon_weak/share", ModuleDef.PERCENT], "sec": [&"harpoon_weak/sec", ModuleDef.DECIMAL]}},
	{"id": &"harpoon_reload", "takes": [BuildWords.KILL], "numbers": {
		"share": [&"harpoon_reload/share", ModuleDef.PERCENT], "every": [&"harpoon_reload/every", ModuleDef.DECIMAL],
		"window": [&"harpoon_reload/window", ModuleDef.DECIMAL],
	}},
	{"id": &"harpoon_sling", "gives": [BuildWords.WALL, BuildWords.DASH], "numbers": {
		"sec": [&"harpoon_sling/sec", ModuleDef.DECIMAL], "damage": [&"harpoon_sling/damage", ModuleDef.DAMAGE],
	}},
	{"id": &"harpoon_leash", "gives": [BuildWords.WALL], "numbers": {"damage": [&"harpoon_leash/damage", ModuleDef.DAMAGE]}},
	{"id": &"harpoon_again", "numbers": {"share": [&"harpoon_again/share", ModuleDef.PERCENT]}},
	{"id": &"harpoon_shield", "takes": [BuildWords.HURT], "numbers": {
		"sec": [&"harpoon_shield/sec", ModuleDef.DECIMAL], "every": [&"harpoon_shield/every", ModuleDef.DECIMAL],
	}},
	{"id": &"harpoon_winch", "numbers": {
		"swings": [&"harpoon_winch/swings", ModuleDef.WHOLE], "radius": [&"harpoon_winch/radius", ModuleDef.METRES],
	}},
	{"id": &"harpoon_flesh", "numbers": {
		"more": [&"harpoon_flesh/more", ModuleDef.PERCENT], "killed": [&"harpoon_flesh/killed", ModuleDef.WHOLE],
	}},
]
