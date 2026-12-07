## Rules §8яе.3 (the author's plan 26, step 11): «со сборкой игрока» - a copy's
## drum is the hero's drum as its wave begins: the same chambers in the same
## order, the hammer where his stood (a snapshot - his own drum untouched). It
## fires through the same Drum (fire_chamber): a module, a misfire (an empty or a
## passive chamber - «Перемотка» too, which a copy cannot use), the cursed one.
## Charged as the hero's loop: `drum/cooldown` of fight time, each blow of its
## that lands cuts `drum/charge_per_hit` (who is never touched is shot less).
class_name CopyDrum
extends RefCounted

## What a shot is (CopyCasts' classes): a module that acts; a misfire; the cursed one.
const SHOT := &"shot"
const MISFIRE := &"misfire"
const CURSED := &"cursed"
## Modules a copy cannot use: a misfire for it (§8яе.3).
const NEVER: Array[StringName] = [&"rewind"]

var drum: Drum = Drum.new()
var skip_empty: bool = true
var cooldown_total: float = 10.0
var cooldown_left: float = 10.0
var shots: int = 0
var _rng := RandomNumberGenerator.new()


## The hero's drum now (controller's), copied; an empty one with no controller.
static func of(controller: DrumController) -> CopyDrum:
	var out := CopyDrum.new()
	out.cooldown_total = Tuning.f(&"drum/cooldown", DrumController.TUNING[&"drum/cooldown"])
	out.cooldown_left = out.cooldown_total
	if controller == null or controller.drum == null:
		out.drum.setup_chambers([] as Array[StringName])
		return out
	var hero := controller.drum
	var layout: Array[StringName] = []
	for chamber in hero.chamber_count():
		var info := hero.chamber_info(chamber)
		match info["content"]:
			Drum.HOLDS_MODULE:
				layout.append(info["module"])
			Drum.HOLDS_BLACK, Drum.HOLDS_GLITCH:
				layout.append(DrumPresets.CURSED)
			_:
				layout.append(DrumPresets.EMPTY)
	out.drum.setup_chambers(layout)
	out.drum.hammer = hero.hammer
	out.drum.glitch_loaded = hero.glitch_loaded
	out.drum.sealed = hero.sealed
	out.drum.augments = hero.augments
	out.skip_empty = controller.skip_empty()
	out._rng.seed = hash([hero.hammer, layout])
	return out


## The chambers as copied: a module id, DrumPresets.EMPTY or .CURSED each.
func layout() -> Array[StringName]:
	var out: Array[StringName] = []
	for chamber in drum.chamber_count():
		var info := drum.chamber_info(chamber)
		if chamber == drum.black_chamber():
			out.append(DrumPresets.CURSED)
		elif info["content"] == Drum.HOLDS_MODULE:
			out.append(info["module"])
		else:
			out.append(DrumPresets.EMPTY)
	return out


func advance(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)


func is_charged() -> bool:
	return cooldown_left <= 0.0


## A blow of its landed: the charge closer (the loop's charge_per_hit).
func charge_by_blow() -> void:
	cooldown_left = maxf(cooldown_left - Tuning.f(&"drum/charge_per_hit", DrumController.TUNING[&"drum/charge_per_hit"]), 0.0)


## What the next shot would be: {kind: SHOT / MISFIRE / CURSED, module}.
func next() -> Dictionary:
	var chamber := drum.shot_chamber(skip_empty)
	if chamber == drum.black_chamber():
		if drum.glitch_loaded and not drum.sealed:
			return {"kind": CURSED, "module": ModuleDb.NONE, "chamber": chamber}
		return {"kind": MISFIRE, "module": ModuleDb.NONE, "chamber": chamber}
	var id := drum.module_at(chamber)
	if drum.is_empty_chamber(chamber) or drum.is_passive_chamber(chamber) or id == ModuleDb.NONE or NEVER.has(id):
		return {"kind": MISFIRE, "module": id, "chamber": chamber}
	return {"kind": SHOT, "module": id, "chamber": chamber}


## Fires the chamber under the hammer (the drum turns on), the charge spent:
## next()'s answer as it was fired.
func fire() -> Dictionary:
	var said := next()
	drum.fire_chamber(false, _rng, 0.0, skip_empty)
	# The cursed one comes back loaded (the loop's cursed_always), as the hero's.
	if said["kind"] == CURSED:
		drum.load_glitch()
	cooldown_left = cooldown_total
	shots += 1
	return said


## A shot of `kind` shown as the hero's mark says it: the module's three letters,
## grey and crossed for a misfire, «!!!» for the cursed one.
static func letters(said: Dictionary) -> String:
	if said.get("kind", MISFIRE) == CURSED:
		return ChamberMark.CURSED_TEXT
	return ChamberMark._letters(said.get("module", ModuleDb.NONE))
