## What the drum's next shot is (§8яд, §8яд.7, §8ям.10, §8яу.6): the model the hero's mark (ChamberMark), the
## cursor (FightCursor) and the fists' glow (DrumLoop) show, and the families' colours of §8яд.1 the fists glow in.
## No class_name: preload("res://drum/next_shot.gd").
extends RefCounted

## The families' colours (§8яд.1).
const TEAL := Palette.HERO
const AMBER := Palette.ORANGE
## The teal family; every other active one is amber's.
const TEAL_FAMILY: Array[StringName] = [&"wave", &"lunge", &"stun"]


## The family's colour of module `id` (§8яд.1).
static func family_color(id: StringName) -> Color:
	return TEAL if TEAL_FAMILY.has(id) else AMBER


## The next shot: {module, passive, empty, crossed (a misfire ahead), overclocked (§8яу.6), edge (§8яу.6: the
## shot costs psychosis), jammed}; empty out of a fight of the loop. §8яд.7: in a fixer's field
## (controller.is_jammed()) the shot is a misfire whatever is under the hammer (§8т.8): crossed, never
## overclocked. §8ям.10: a roulette's chamber of several is unknown before the shot - {drawn: true}, no module.
static func of(controller: DrumLive) -> Dictionary:
	if not is_instance_valid(controller) or not controller.is_enabled() or not controller.combat_active:
		return {}
	if controller.is_drawn():
		return {"drawn": true, "module": ModuleDb.NONE, "crossed": false, "overclocked": false, "edge": false}
	return of_chamber(controller, controller.drum.shot_chamber())


## A shot of `chamber` (of()'s dictionary).
static func of_chamber(controller: DrumLive, chamber: int) -> Dictionary:
	var drum := controller.drum
	var id := drum.module_at(chamber)
	var passive := drum.is_passive_chamber(chamber)
	var empty := drum.is_empty_chamber(chamber) or id == ModuleDb.NONE
	var shot := {"module": id, "passive": passive, "empty": empty, "crossed": true, "overclocked": false, "edge": false}
	if controller.is_jammed():
		shot["jammed"] = true
		return shot
	var hot := drum.is_overclocked_chamber(chamber)
	shot["edge"] = hot
	if not passive and not drum.is_skipped(chamber) and not empty:
		shot["crossed"] = false
		shot["overclocked"] = hot
	return shot
