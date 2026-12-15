## Rules §8яб.3, §8яб.8 (task 23; the cursed shot's before §8яу.1, task 50 - kept
## for «Срыв по заказу» and «Белый шум», §8яу.18-19): a glitch over the whole
## screen - every enemy in the camera's frame (ModuleEffects.on_screen) struck by
## a white discharge of the glitch from the hero, no push: a discharge, not a blast; walls stop
## none of it. The screen torn (PsychosisLoop.tear), its flash of static (the group
## ModuleEffects.SCREEN_FLASH: CursedFlash), its sound (AudioDirector on
## ModuleEffects.screen_discharged). No class_name: ModuleEffects.discharge_screen.
extends RefCounted


## Every enemy on screen struck for `damage` tagged `tag` by `fx`'s hero.
static func strike(fx: ModuleEffects, damage: float, tag: StringName) -> void:
	if not fx._player_alive():
		return
	var from := ModuleEffects._flat(fx._player.global_position)
	for enemy in fx.on_screen():
		fx._strike(enemy, damage, Vector3.ZERO, 0.0, tag)
		# Rules §8яб.8: a white discharge of the glitch from the hero to each - a glitch's (QA: glitch_fx).
		ChamberFx.jagged(fx, from, ModuleEffects._flat(enemy.global_position), Palette.GLITCH,
				ModuleEffects.DISCHARGE_BOLT_SEC, 2, ModuleEffects.BOLT_HEIGHT, 0, ChamberFx.GLITCH_GROUP)
	var psychosis := PsychosisLoop.of(fx.get_tree())
	if psychosis != null:
		psychosis.tear()
	fx.get_tree().call_group(ModuleEffects.SCREEN_FLASH, &"flash")
	fx.screen_discharged.emit()
