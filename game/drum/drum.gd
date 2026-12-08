## The drum: six module chambers, the black chamber, the hammer. A model without
## nodes, time or input: it answers questions and changes its own state. The
## cooldown, the spin lock and the black chamber recharge belong to DrumController.
##
## Chambers are indexed 0..6 here; the rules number them 1..7. The black one is 6.
## Rules: docs/features/drum-brawl/design.md, sections 3 and 10.3.
##
## A drum of a preset (rules §3а, setup_chambers()): 3 or 7 chambers laid by
## DrumPresets, each a module, DrumPresets.EMPTY or DrumPresets.CURSED (the
## black chamber of the presets: its glitch is `glitch_loaded`). fire_chamber()
## fires in order or at random, step() turns the drum one chamber with no shot.
## The old calls work on it too (dry_click, spin, chamber_info, forecast).
##
## The drum of the rewards (rules §8б, `augments`): its chambers hold augments -
## an active one (a module), a passive one (ModuleDb.is_passive: a misfire), or
## nothing; the empty chambers and the sealed cursed one are skipped; a spin
## lands on any loaded chamber with equal chance; installs go into an empty
## chamber while there is one.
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
## Q of steps 2 and 3: the drum turned one chamber, nothing fired.
const OUT_STEP := &"step"

## Why a shot misfired (`misfire_reason` of fire_chamber()).
const REASON_EMPTY := "empty"
const REASON_BLACK_EMPTY := "black_empty"
const REASON_TAX := "tax"
## A passive augment's chamber (rules §8б.1).
const REASON_PASSIVE := "passive"
## Rules §8т.8: a shot in a fixer's field - a misfire («ОСЕЧКА · помехи»).
const REASON_JAMMED := "jammed"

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
## The drum of the rewards (rules §8б): see the class note.
var augments: bool = false
## Its cursed chamber is sealed (§8б.3): it fires nothing and is skipped.
var sealed: bool = false

var _modules: Array[StringName] = []
## The chambers of a preset drum; empty: the old drum of seven.
var _layout: Array[StringName] = []


func _init() -> void:
	_modules.resize(MODULE_CHAMBERS)
	_modules.fill(ModuleDb.NONE)


## A fresh drum for a new run: `start_modules` starting modules (0..5), the hammer
## on the first chamber, the black chamber empty.
func setup(start_modules: int) -> void:
	_layout.clear()
	_modules.fill(ModuleDb.NONE)
	hammer = 0
	glitch_loaded = false
	highlight_hidden = false
	augments = false
	sealed = false
	var order := ModuleDb.starter_order()
	var count := clampi(start_modules, 0, mini(order.size(), STARTER_CHAMBERS.size()))
	for i in count:
		_modules[STARTER_CHAMBERS[i]] = order[i]


## A drum of a preset: `layout` is its chambers in order (DrumPresets.chambers()),
## the hammer on the first, no glitch loaded.
func setup_chambers(layout: Array[StringName]) -> void:
	_layout = layout.duplicate()
	_modules.fill(ModuleDb.NONE)
	hammer = 0
	glitch_loaded = false
	highlight_hidden = false
	augments = false
	sealed = false


## The drum of the rewards (rules §8б.2-3): `layout`, the cursed chamber sealed.
func setup_augments(layout: Array[StringName]) -> void:
	setup_chambers(layout)
	augments = true
	sealed = black_chamber() >= 0


## True for a drum laid by a preset.
func is_preset_drum() -> bool:
	return not _layout.is_empty()


## How many chambers the drum has: 3 or 7 for a preset, 7 for the old drum.
func chamber_count() -> int:
	return _layout.size() if is_preset_drum() else CHAMBERS


## The cursed (black) chamber: Drum.BLACK on the old drum, the preset's CURSED
## chamber on a preset drum, -1 when it has none.
func black_chamber() -> int:
	return _layout.find(DrumPresets.CURSED) if is_preset_drum() else BLACK


## True when `chamber` of a preset drum is empty.
func is_empty_chamber(chamber: int) -> bool:
	return is_preset_drum() and chamber >= 0 and chamber < _layout.size() and _layout[chamber] == DrumPresets.EMPTY


## A chamber the hammer jumps over when the empty ones are skipped: an empty
## one, and the sealed cursed one (§8б.3).
func is_skipped(chamber: int) -> bool:
	return is_empty_chamber(chamber) or (sealed and chamber == black_chamber())


## The chamber holds a passive augment (rules §8б.1).
func is_passive_chamber(chamber: int) -> bool:
	var id := module_at(chamber)
	return id != ModuleDb.NONE and ModuleDb.is_passive(id)


## The chambers a shot can land on when the empty ones are skipped, in order.
func loaded_chambers() -> Array[int]:
	var out: Array[int] = []
	for chamber in chamber_count():
		if not is_skipped(chamber):
			out.append(chamber)
	return out


## The chamber the next shot in order fires: the one under the hammer, or with
## `skip_empty` the first after it not skipped when it is.
func shot_chamber(skip_empty: bool) -> int:
	if skip_empty and is_skipped(hammer):
		return _next_chamber(hammer, true)
	return hammer


## True while the drum has an empty chamber (§8б.9: installs go there first).
func has_empty() -> bool:
	return is_preset_drum() and _layout.has(DrumPresets.EMPTY)


## One shot of a preset drum: the chamber under the hammer, which then turns by
## one (`random` false), or any chamber (`random`). With `skip_empty` the empty
## chambers are never fired: the hammer jumps over them. A module misfires with
## the strong tax, an empty chamber always, the cursed one glitches when a
## glitch is loaded (spent) and misfires otherwise.
## Returns {outcome, module, chamber, misfire_reason} (the reason only of a misfire).
func fire_chamber(random: bool, rng: RandomNumberGenerator, misfire_per_strong: float, skip_empty: bool) -> Dictionary:
	var count := chamber_count()
	var chamber := hammer
	if random:
		var choices: Array[int] = []
		for i in count:
			if not (skip_empty and is_skipped(i)):
				choices.append(i)
		chamber = choices[rng.randi_range(0, choices.size() - 1)] if not choices.is_empty() else hammer
	else:
		chamber = shot_chamber(skip_empty)
		hammer = _next_chamber(chamber, skip_empty)
	highlight_hidden = false
	var result := {"outcome": OUT_MISFIRE, "module": module_at(chamber), "chamber": chamber}
	if chamber == black_chamber():
		if glitch_loaded and not sealed:
			glitch_loaded = false
			result["outcome"] = OUT_GLITCH
		else:
			result["misfire_reason"] = REASON_BLACK_EMPTY
	elif is_empty_chamber(chamber):
		result["misfire_reason"] = REASON_EMPTY
	elif is_passive_chamber(chamber):
		# A passive augment: its effect is always on, its shot a misfire (§8б.1).
		result["misfire_reason"] = REASON_PASSIVE
	else:
		# One roll per loaded chamber whatever the tax, as fire() does.
		var roll := rng.randf()
		var tax := misfire_tax(misfire_per_strong)
		if tax < 1.0 and roll >= tax:
			result["outcome"] = OUT_MODULE
		else:
			result["misfire_reason"] = REASON_TAX
	return result


## Q of steps 2 and 3: the drum turns one chamber (over the empty ones with
## `skip_empty`), nothing fires. Returns {outcome = OUT_STEP, chamber, module,
## content}: what was under the hammer.
func step(skip_empty: bool) -> Dictionary:
	var info := chamber_info(shot_chamber(skip_empty))
	hammer = _next_chamber(int(info["chamber"]), skip_empty)
	highlight_hidden = false
	return {"outcome": OUT_STEP, "module": info["module"], "chamber": info["chamber"], "content": info["content"]}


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
	if augments:
		# §8б.5 (the lead): with equal chance among the loaded chambers - the
		# empty and the sealed ones are not in the draw, so no chamber after a
		# run of empty ones comes up more often.
		var loaded := loaded_chambers()
		hammer = loaded[rng.randi_range(0, loaded.size() - 1)] if not loaded.is_empty() else hammer
	else:
		hammer = rng.randi_range(0, chamber_count() - 1)
	highlight_hidden = true
	return info


## True when `id` may go into `chamber`: a module chamber (0..5), a known module,
## not in the drum yet.
func can_install(chamber: int, id: StringName) -> bool:
	if is_preset_drum():
		# Task 6 (rules §8а.12-13): a preset's drum takes a module into any chamber
		# but the cursed one, in place of what is there; never one it has.
		if chamber < 0 or chamber >= _layout.size() or _layout[chamber] == DrumPresets.CURSED:
			return false
		# §8б.9: while there is an empty chamber, only into an empty one.
		if augments and has_empty() and not is_empty_chamber(chamber):
			return false
		return ModuleDb.has(id) and not _layout.has(id)
	return chamber >= 0 and chamber < MODULE_CHAMBERS and ModuleDb.has(id) and not _modules.has(id)


## Puts `id` into `chamber`. Returns the module it pushed out, ModuleDb.NONE when
## the chamber was empty. A call can_install() rejects is an error and changes nothing.
func install(chamber: int, id: StringName) -> StringName:
	if not can_install(chamber, id):
		push_error("cannot install module `%s` into chamber %d" % [id, chamber])
		return ModuleDb.NONE
	if is_preset_drum():
		var held := _layout[chamber]
		_layout[chamber] = id
		return ModuleDb.NONE if held == DrumPresets.EMPTY else held
	var replaced := _modules[chamber]
	_modules[chamber] = id
	return replaced


## Rules §8ш.3 (the storekeeper's exchange): `id` may go into `chamber` in place
## of what it holds - a loaded chamber of a preset drum, never an empty one, never
## the cursed one, never an id the drum has. §8б.9's «empty ones first» binds an
## install, not this: the old one is given up (task 30.1 - with an empty chamber
## left the exchange had no chamber at all and the game stood paused).
func can_exchange(chamber: int, id: StringName) -> bool:
	if not is_preset_drum() or chamber < 0 or chamber >= _layout.size():
		return false
	var held := _layout[chamber]
	return held != DrumPresets.EMPTY and held != DrumPresets.CURSED and ModuleDb.has(id) and not _layout.has(id)


## Puts `id` into `chamber` in place of what it holds (can_exchange). Returns the
## one given up; a call can_exchange() rejects is an error and changes nothing.
func exchange(chamber: int, id: StringName) -> StringName:
	if not can_exchange(chamber, id):
		push_error("cannot exchange chamber %d for module `%s`" % [chamber, id])
		return ModuleDb.NONE
	var held := _layout[chamber]
	_layout[chamber] = id
	return held


## Rules §8у.13 (task 21, «Стартовый выбор»): the run's starting module `id` in
## `chamber` in place of what it holds - before the run, so not an install
## (§8б.9's empty chambers first do not bind it); never the cursed chamber, never
## a module the drum has. True when done.
func replace_start(chamber: int, id: StringName) -> bool:
	if not ModuleDb.has(id) or chamber < 0 or chamber >= chamber_count() or chamber == black_chamber():
		return false
	if is_preset_drum():
		if _layout[chamber] == DrumPresets.CURSED or _layout.has(id):
			return false
		_layout[chamber] = id
		return true
	if _modules.has(id):
		return false
	_modules[chamber] = id
	return true


## True when «Перестановка» (rules §8м.3) may move `chamber`: a chamber of the
## drum but the cursed one, which stays where it is.
func can_reorder(chamber: int) -> bool:
	return chamber >= 0 and chamber < chamber_count() and chamber != black_chamber()


## «Перестановка» (rules §8м.3): `a` and `b` trade what they hold - a module, a
## passive augment, nothing. The cursed chamber stays, the hammer stays: what
## came under it fires next. False - nothing changes - for the cursed chamber,
## one outside the drum or `a` == `b`.
func swap_chambers(a: int, b: int) -> bool:
	if a == b or not can_reorder(a) or not can_reorder(b):
		return false
	if is_preset_drum():
		var held := _layout[a]
		_layout[a] = _layout[b]
		_layout[b] = held
	else:
		var held := _modules[a]
		_modules[a] = _modules[b]
		_modules[b] = held
	return true


## Rules §8м.3: the hammer off a skipped chamber (an empty one) onto the next
## one with something to fire, round the circle, free. Returns the chamber it
## left, -1 when it stayed (on a loaded chamber, or nothing loaded to go to).
func settle_hammer() -> int:
	if not is_skipped(hammer):
		return -1
	var next := _next_chamber(hammer, true)
	if next == hammer:
		return -1
	var left := hammer
	hammer = next
	return left


## Puts a glitch into the black chamber. False when one is already there.
func load_glitch() -> bool:
	if glitch_loaded:
		return false
	glitch_loaded = true
	return true


## The module in `chamber`; ModuleDb.NONE for an empty chamber, the black one
## and an index outside the drum.
func module_at(chamber: int) -> StringName:
	if is_preset_drum():
		if chamber < 0 or chamber >= _layout.size():
			return ModuleDb.NONE
		var held := _layout[chamber]
		return ModuleDb.NONE if held == DrumPresets.EMPTY or held == DrumPresets.CURSED else held
	if chamber < 0 or chamber >= MODULE_CHAMBERS:
		return ModuleDb.NONE
	return _modules[chamber]


## Installed modules in chamber order, empty chambers left out.
func module_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	if is_preset_drum():
		for chamber in _layout.size():
			if module_at(chamber) != ModuleDb.NONE:
				out.append(module_at(chamber))
		return out
	for id in _modules:
		if id != ModuleDb.NONE:
			out.append(id)
	return out


func strong_count() -> int:
	var count := 0
	for id in module_ids():
		if ModuleDb.get_def(id).strong:
			count += 1
	return count


## {chamber, content, module}: `content` is one of the HOLDS_* names.
func chamber_info(chamber: int) -> Dictionary:
	var module := module_at(chamber)
	var content := HOLDS_EMPTY
	if chamber == black_chamber():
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
			return 1.0 if is_passive_chamber(chamber) else misfire_tax(misfire_per_strong)
		HOLDS_GLITCH:
			return 0.0
	return 1.0


## The misfire share over all seven chambers: what the widget shows when the
## player does not know the chamber (roulette, a hidden hammer).
func misfire_share(misfire_per_strong: float) -> float:
	var total := 0.0
	for chamber in chamber_count():
		total += chamber_misfire_chance(chamber, misfire_per_strong)
	return total / chamber_count()


## The share of a shot that lands in the black chamber with a glitch in it:
## one of seven while a glitch is loaded, 0 otherwise.
func glitch_share() -> float:
	return 1.0 / chamber_count() if glitch_loaded and black_chamber() >= 0 else 0.0


## The numbers on the widget for the next shot (section 10.3).
## Returns {exact, glitch, chance, glitch_chance, chamber}:
##  - hammer visible: `exact` is true and the answer is about the chamber under
##    the hammer: `glitch` true means "СБОЙ" (and `glitch_chance` is 1),
##    otherwise `chance` is 1 or the tax and `glitch_chance` 0;
##  - otherwise `exact` is false, `chance` is misfire_share(), `glitch_chance`
##    is glitch_share(), `glitch` is false and `chamber` is -1.
func forecast(mode: int, peek: bool, misfire_per_strong: float) -> Dictionary:
	return forecast_shown(hammer_visible(mode, peek), misfire_per_strong)


## forecast() with the hammer `visible` or not, whatever the mode (a preset says it).
func forecast_shown(visible: bool, misfire_per_strong: float) -> Dictionary:
	if not visible:
		return {
			"exact": false, "glitch": false, "chance": misfire_share(misfire_per_strong),
			"glitch_chance": glitch_share(), "chamber": -1,
		}
	var glitch := hammer == black_chamber() and glitch_loaded
	return {
		"exact": true, "glitch": glitch,
		"chance": chamber_misfire_chance(hammer, misfire_per_strong),
		"glitch_chance": 1.0 if glitch else 0.0, "chamber": hammer,
	}


func _advance() -> void:
	hammer = (hammer + 1) % chamber_count()


## The chamber after `chamber`, over the skipped ones (is_skipped) with
## `skip_empty` (a drum of nothing but skipped chambers stays where it is).
func _next_chamber(chamber: int, skip_empty: bool) -> int:
	var count := chamber_count()
	var next := (chamber + 1) % count
	if not skip_empty:
		return next
	for i in count:
		if not is_skipped(next):
			return next
		next = (next + 1) % count
	return chamber
