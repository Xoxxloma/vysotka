## «Панцирь» (rules §3а, §8яб.8): the next `module/casing/hits` blows on the hero do not go through (a second cast tops
## them up). Overclocked (§8яу.3): its charges ×overclock/duration. Its numbers: ModuleDb.PRESET_TUNING. Its look:
## steel plates round him, one shattering with each blow taken (ChamberFx.plates).
extends ModuleEffect

const OVERCLOCK := preload("res://drum/overclock.gd")


func cast(shot: Shot) -> void:
	shot.hero.set_casing(charges(shot))
	# Rules §8яб.8 with §8яд.5в: steel plates round him, one shattering with each blow taken.
	ChamberFx.plates(shot.stage, shot.hero)


## The charges `shot` gives: `module/casing/hits` (its level's, §8яу.56), overclocked ×overclock/duration.
func charges(shot: Shot) -> int:
	var hits := roundi(shot.tune(&"module/casing/hits", ModuleDb.PRESET_TUNING[&"module/casing/hits"]))
	return OVERCLOCK.charges(hits, shot.id) if shot.overclocked else hits


## His charges as many as this shot gives already.
func changes_nothing(shot: Shot) -> bool:
	return shot.hero.get_casing() >= charges(shot)
