## The drum: six module chambers, the black chamber, the hammer. A model without
## nodes, time or input: it answers questions and changes its own state. The
## cooldown, the spin lock and the black chamber recharge belong to DrumController.
##
## Chambers are indexed 0..6 here; the rules number them 1..7. The black one is 6.
## Rules: docs/features/drum-brawl/design.md, sections 3 and 10.3.
class_name Drum
extends RefCounted

const CHAMBERS := 7
const MODULE_CHAMBERS := 6
const BLACK := 6

## Values of `drum/mode`.
const MODE_ROULETTE := 0
const MODE_REVOLVER := 1

## What a shot did (`outcome` of fire() and dry_click()).
const OUT_MODULE := &"module"
const OUT_MISFIRE := &"misfire"
const OUT_GLITCH := &"glitch"
const OUT_SKIP := &"skip"

## What a chamber holds (`content` of chamber_info()).
const HOLDS_MODULE := &"module"
const HOLDS_EMPTY := &"empty"
const HOLDS_BLACK := &"black"  # the black chamber without a glitch
const HOLDS_GLITCH := &"glitch"  # the black chamber with a glitch

## Defaults of the Tuning keys whose values are passed into this model.
const DEFAULTS: Dictionary[StringName, float] = {
	&"drum/start_modules": 3.0,
	&"drum/misfire_per_strong": 0.1,
}

## Chambers the starting modules go to, in ModuleDb.starter_order() order.
const STARTER_CHAMBERS: Array[int] = [0, 2, 4, 1, 3]

## The chamber under the hammer. Only the revolver mode moves it.
var hammer: int = 0
## A glitch sits in the black chamber. Never more than one.
var glitch_loaded: bool = false
## The peek highlight is off: set by a spin, cleared by the next shot or dry click.
var highlight_hidden: bool = false

var _modules: Array[StringName] = []


func _init() -> void:
	_modules.resize(MODULE_CHAMBERS)
	_modules.fill(ModuleDb.NONE)


## A fresh drum for a new run: `start_modules` starting modules (0..5), the hammer
## on the first chamber, the black chamber empty.
func setup(start_modules: int) -> void:
	_modules.fill(ModuleDb.NONE)
	hammer = 0
	glitch_loaded = false
	highlight_hidden = false
	var order := ModuleDb.starter_order()
	var count := clampi(start_modules, 0, mini(order.size(), STARTER_CHAMBERS.size()))
	for i in count:
		_modules[STARTER_CHAMBERS[i]] = order[i]


## One shot. Roulette picks any of the seven chambers; the revolver fires the
## chamber under the hammer and then turns by one. A loaded chamber misfires
## with the strong-module tax, an empty one always, the black one glitches when
## a glitch is loaded (the glitch is spent) and misfires otherwise.
## Returns {outcome, module, chamber}: `module` is the id in the chamber (also
## when it misfired), ModuleDb.NONE for an empty or the black chamber.
func fire(mode: int, rng: RandomNumberGenerator, misfire_per_strong: float) -> Dictionary:
	var chamber := hammer
	if mode == MODE_REVOLVER:
		_advance()
	else:
		chamber = rng.randi_range(0, CHAMBERS - 1)
	highlight_hidden = false
	var module := module_at(chamber)
	var outcome := OUT_MISFIRE
	if chamber == BLACK:
		if glitch_loaded:
			glitch_loaded = false
			outcome = OUT_GLITCH
	elif module != ModuleDb.NONE:
		# One roll per loaded chamber whatever the tax, so a seed plays the same
		# sequence of chambers under any tax. randf() can return exactly 1.
		var roll := rng.randf()
		var tax := misfire_tax(misfire_per_strong)
		if tax < 1.0 and roll >= tax:
			outcome = OUT_MODULE
	return {"outcome": outcome, "module": module, "chamber": chamber}


## The dry click of the revolver: the chamber under the hammer is skipped and the
## drum turns by one. A glitch in a skipped black chamber stays.
## Returns {outcome = &"skip", module, chamber, content}: what was under the hammer.
func dry_click() -> Dictionary:
	var info := under_hammer()
	_advance()
	highlight_hidden = false
	return {
		"outcome": OUT_SKIP, "module": info["module"], "chamber": info["chamber"],
		"content": info["content"],
	}


## The spin of the revolver: the hammer lands on any of the seven chambers and the
## peek highlight goes off until the next shot or dry click.
## Returns {module, chamber, content} of the chamber the hammer left.
func spin(rng: RandomNumberGenerator) -> Dictionary:
	var info := under_hammer()
	hammer = rng.randi_range(0, CHAMBERS - 1)
	highlight_hidden = true
	return info


## True when `id` may go into `chamber`: a module chamber (0..5), a known module,
## not in the drum yet.
func can_install(chamber: int, id: StringName) -> bool:
	return chamber >= 0 and chamber < MODULE_CHAMBERS and ModuleDb.has(id) and not _modules.has(id)


## Puts `id` into `chamber`. Returns the module it pushed out, ModuleDb.NONE when
## the chamber was empty. A call can_install() rejects is an error and changes nothing.
func install(chamber: int, id: StringName) -> StringName:
	if not can_install(chamber, id):
		push_error("cannot install module `%s` into chamber %d" % [id, chamber])
		return ModuleDb.NONE
	var replaced := _modules[chamber]
	_modules[chamber] = id
	return replaced


## Puts a glitch into the black chamber. False when one is already there.
func load_glitch() -> bool:
	if glitch_loaded:
		return false
	glitch_loaded = true
	return true


## The module in `chamber`; ModuleDb.NONE for an empty chamber, the black one
## and an index outside the drum.
func module_at(chamber: int) -> StringName:
	if chamber < 0 or chamber >= MODULE_CHAMBERS:
		return ModuleDb.NONE
	return _modules[chamber]


## Installed modules in chamber order, empty chambers left out.
func module_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in _modules:
		if id != ModuleDb.NONE:
			out.append(id)
	return out


func strong_count() -> int:
	var count := 0
	for id in _modules:
		if id != ModuleDb.NONE and ModuleDb.get_def(id).strong:
			count += 1
	return count


## {chamber, content, module}: `content` is one of the HOLDS_* names.
func chamber_info(chamber: int) -> Dictionary:
	var module := module_at(chamber)
	var content := HOLDS_EMPTY
	if chamber == BLACK:
		content = HOLDS_GLITCH if glitch_loaded else HOLDS_BLACK
	elif module != ModuleDb.NONE:
		content = HOLDS_MODULE
	return {"chamber": chamber, "content": content, "module": module}


## chamber_info() of the chamber under the hammer.
func under_hammer() -> Dictionary:
	return chamber_info(hammer)


## True when the widget shows the hammer: the revolver with peeking on, and no
## spin since the last shot or dry click.
func hammer_visible(mode: int, peek: bool) -> bool:
	return mode == MODE_REVOLVER and peek and not highlight_hidden


## The chance that a loaded chamber misfires: the tax of the strong modules.
func misfire_tax(misfire_per_strong: float) -> float:
	return clampf(misfire_per_strong * strong_count(), 0.0, 1.0)


## The chance that a shot from `chamber` is a misfire: 1 for an empty chamber and
## for the black one without a glitch, 0 for a loaded glitch, the tax for a module.
func chamber_misfire_chance(chamber: int, misfire_per_strong: float) -> float:
	match chamber_info(chamber)["content"]:
		HOLDS_MODULE:
			return misfire_tax(misfire_per_strong)
		HOLDS_GLITCH:
			return 0.0
	return 1.0


## The misfire share over all seven chambers: what the widget shows when the
## player does not know the chamber (roulette, a hidden hammer).
func misfire_share(misfire_per_strong: float) -> float:
	var total := 0.0
	for chamber in CHAMBERS:
		total += chamber_misfire_chance(chamber, misfire_per_strong)
	return total / CHAMBERS


## The share of a shot that lands in the black chamber with a glitch in it:
## one of seven while a glitch is loaded, 0 otherwise.
func glitch_share() -> float:
	return 1.0 / CHAMBERS if glitch_loaded else 0.0


## The numbers on the widget for the next shot (section 10.3).
## Returns {exact, glitch, chance, glitch_chance, chamber}:
##  - hammer visible: `exact` is true and the answer is about the chamber under
##    the hammer: `glitch` true means "СБОЙ" (and `glitch_chance` is 1),
##    otherwise `chance` is 1 or the tax and `glitch_chance` 0;
##  - otherwise `exact` is false, `chance` is misfire_share(), `glitch_chance`
##    is glitch_share(), `glitch` is false and `chamber` is -1.
func forecast(mode: int, peek: bool, misfire_per_strong: float) -> Dictionary:
	if not hammer_visible(mode, peek):
		return {
			"exact": false, "glitch": false, "chance": misfire_share(misfire_per_strong),
			"glitch_chance": glitch_share(), "chamber": -1,
		}
	var glitch := hammer == BLACK and glitch_loaded
	return {
		"exact": true, "glitch": glitch,
		"chance": chamber_misfire_chance(hammer, misfire_per_strong),
		"glitch_chance": 1.0 if glitch else 0.0, "chamber": hammer,
	}


func _advance() -> void:
	hammer = (hammer + 1) % CHAMBERS
