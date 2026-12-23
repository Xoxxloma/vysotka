## Rules §8яб.3, §8яб.8, §8яу.1, §8яу.18-19 («Срыв по заказу», «Белый шум»): a glitch over the whole screen -
## every enemy in the camera's frame (Shot.on_screen) struck by a white discharge from the hero, no push, walls stop
## none of it; the screen torn and flashed (CursedFlash). Its maker sounds it (ModuleEffects.screen_discharged).
## No class_name: preload("res://drum/screen_discharge.gd").
extends RefCounted

## The screen's flash of static of a discharge (CursedFlash joins it).
const SCREEN_FLASH := &"screen_flash"
## Rules §8яб.8: its bolts stay this long.
const BOLT_SEC := 0.3


## Every enemy on screen struck for `damage` by `shot` (tagged by its module), a bolt to each, the screen torn and
## flashed. False when its hero is gone: nothing done.
static func strike(shot: Shot, damage: float) -> bool:
	if not shot.is_live():
		return false
	var from := shot.from()
	for enemy in shot.on_screen():
		shot.strike(enemy, damage, Vector3.ZERO, 0.0)
		# Rules §8яб.8: a white discharge of the glitch from the hero to each.
		ChamberFx.jagged(shot.stage, from, Shot.flat(enemy.global_position), Palette.GLITCH, BOLT_SEC, 2,
				Shot.TRACES.BOLT_HEIGHT, 0, ChamberFx.GLITCH_GROUP)
	var psychosis := PsychosisLoop.of(shot.stage.get_tree())
	if psychosis != null:
		psychosis.tear()
	shot.stage.get_tree().call_group(SCREEN_FLASH, &"flash")
	return true
