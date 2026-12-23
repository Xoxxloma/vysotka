## «Панцирь» (rules §3а, §8яб.8): the next `module/casing/hits` blows on the hero do not go through (a second cast tops
## them up). Overclocked (§8яу.3): its charges ×overclock/duration. Its numbers: ModuleDb.PRESET_TUNING. Its look:
## steel plates round him, one shattering with each blow taken (ChamberFx.plates).
extends ModuleEffect

const OVERCLOCK := preload("res://drum/overclock.gd")


func cast(shot: Shot) -> void:
	var hits := roundi(shot.tune(&"module/casing/hits", ModuleDb.PRESET_TUNING[&"module/casing/hits"]))
	shot.hero.set_casing(OVERCLOCK.charges(hits, shot.id) if shot.overclocked else hits)
	# Rules §8яб.8 with §8яд.5в: steel plates round him, one shattering with each blow taken.
	ChamberFx.plates(shot.stage, shot.hero)
