## The drum: its chambers and the hammer. A model without nodes, time or input:
## it answers questions and changes its own state. The cooldown and the spin
## lock belong to DrumController.
##
## Chambers are indexed 0..n-1 here; the rules number them 1..n.
## Rules: docs/features/drum-brawl/design.md, sections 3 and 10.3; §8яу.1 (task
## 50): no cursed (black) chamber any more - the old drum has six chambers.
##
## A drum of a preset (rules §3а, setup_chambers()): 3 or 6 chambers laid by
## DrumPresets, each a module or DrumPresets.EMPTY. fire_chamber() fires in
## order or at random, step() turns the drum one chamber with no shot. The old
## calls work on it too (dry_click, spin, chamber_info, forecast).
##
## The drum of the rewards (rules §8б, `augments`): its chambers hold augments -
## an active one (a module), a passive one (ModuleDb.is_passive: a misfire), or
## nothing; the empty chambers are skipped; a spin lands on any loaded chamber
## with equal chance; installs go into an empty chamber while there is one.
## Rules §8яу.2-3: an augment is installed plain or overclocked (is_overclocked);
## «Синтез Корчатова» is overclocked always (ModuleDb.always_overclocked).
##
## The bosses' trophies (rules §8яф, task 55): TROPHY_SLOTS slots outside the
## chambers, one a boss of tiers 1-4 (ModuleDb.trophy_slot) - a trophy stands in
## its boss's slot (take_trophy), never in a chamber (can_install), never
## replaced, moved or overclocked; module_ids() does not hold it. A new drum
## (setup, setup_chambers) has them empty.
##
## Task 67.3б (the critic's 67.1, the author: modules grow by levels): an augment's
## level 1..3 is the module's, not its chamber's - a reorder or the wheel moves it with
## the module; it goes with the module out of the drum (install over it, exchange, a
## new run). raise_level(); its numbers drum/module_levels.gd.
class_name Drum
extends RefCounted

const CHAMBERS := 6
const MODULE_CHAMBERS := 6
## Rules §8яф.2-3 (task 55, the author: «можно сделать 4 слота под 4 улучшения в
## целом»): the trophies' slots - one a boss of tiers 1-4.
const TROPHY_SLOTS := 4

## Values of `drum/mode`.
const MODE_ROULETTE := 0
const MODE_REVOLVER := 1

## What a shot did (`outcome` of fire() and dry_click()).
const OUT_MODULE := &"module"
const OUT_MISFIRE := &"misfire"
const OUT_SKIP := &"skip"
## Q of steps 2 and 3: the drum turned one chamber, nothing fired.
const OUT_STEP := &"step"
## The glitch's kind of a caption (the static's cold white) (psychosis' words: the breakdown, the ampoule).
## A shot's outcome before §8яу.1 (the cursed chamber's glitch): the art's
## "hero's glitch" still listens for it on Events.drum_fired, which no shot sends now.
const OUT_GLITCH := &"glitch"

## Why a shot misfired (`misfire_reason` of fire_chamber()).
const REASON_EMPTY := "empty"
const REASON_TAX := "tax"
## A passive augment's chamber (rules §8б.1).
const REASON_PASSIVE := "passive"
## Rules §8т.8: a shot in a fixer's field - a misfire («ОСЕЧКА · помехи»).
const REASON_JAMMED := "jammed"

## What a chamber holds (`content` of chamber_info()).
const HOLDS_MODULE := &"module"
const HOLDS_EMPTY := &"empty"

## Defaults of the Tuning keys whose values are passed into this model.
const DEFAULTS: Dictionary[StringName, float] = {
	&"drum/start_modules": 3.0,
	&"drum/misfire_per_strong": 0.1,
}

## Chambers the starting modules go to, in ModuleDb.starter_order() order.
const STARTER_CHAMBERS: Array[int] = [0, 2, 4, 1, 3]

## The chamber under the hammer. Only the revolver mode moves it.
var hammer: int = 0
## The peek highlight is off: set by a spin, cleared by the next shot or dry click.
var highlight_hidden: bool = false
## The drum of the rewards (rules §8б): see the class note.
var augments: bool = false

var _modules: Array[StringName] = []
## The chambers of a preset drum; empty: the old drum of six.
var _layout: Array[StringName] = []
## Rules §8яу.2: the augments installed overclocked (an id is once in a drum).
var _overclocked: Array[StringName] = []
## Rules §8яф.2: the trophies' slots (TROPHY_SLOTS), ModuleDb.NONE an empty one.
var _trophies: Array[StringName] = []
## Task 67.3б: the levels above 1 of the augments held, by id (no entry: level 1).
var _levels: Dictionary[StringName, int] = {}


func _init() -> void:
	_modules.resize(MODULE_CHAMBERS)
	_modules.fill(ModuleDb.NONE)
	_trophies.resize(TROPHY_SLOTS)
	_trophies.fill(ModuleDb.NONE)


## A fresh drum for a new run: `start_modules` starting modules (0..5), the hammer
## on the first chamber.
func setup(start_modules: int) -> void:
	_layout.clear()
	_modules.fill(ModuleDb.NONE)
	_overclocked.clear()
	_trophies.fill(ModuleDb.NONE)
	_levels.clear()
	hammer = 0
	highlight_hidden = false
	augments = false
	var order := ModuleDb.starter_order()
	var count := clampi(start_modules, 0, mini(order.size(), STARTER_CHAMBERS.size()))
	for i in count:
		_modules[STARTER_CHAMBERS[i]] = order[i]


## A drum of a preset: `layout` is its chambers in order (DrumPresets.chambers()),
## the hammer on the first.
func setup_chambers(layout: Array[StringName]) -> void:
	_layout = layout.duplicate()
	_modules.fill(ModuleDb.NONE)
	_overclocked.clear()
	_trophies.fill(ModuleDb.NONE)
	_levels.clear()
	hammer = 0
	highlight_hidden = false
	augments = false


## The drum of the rewards (rules §8б.2): `layout`.
func setup_augments(layout: Array[StringName]) -> void:
	setup_chambers(layout)
	augments = true


## True for a drum laid by a preset.
func is_preset_drum() -> bool:
	return not _layout.is_empty()


## How many chambers the drum has: 3 or 6 for a preset, 6 for the old drum.
func chamber_count() -> int:
	return _layout.size() if is_preset_drum() else CHAMBERS


## True when `chamber` of a preset drum is empty.
func is_empty_chamber(chamber: int) -> bool:
	return is_preset_drum() and chamber >= 0 and chamber < _layout.size() and _layout[chamber] == DrumPresets.EMPTY


## A chamber the hammer jumps over when the empty ones are skipped: an empty one.
func is_skipped(chamber: int) -> bool:
	return is_empty_chamber(chamber)


## The chamber holds a passive augment (rules §8б.1).
func is_passive_chamber(chamber: int) -> bool:
	var id := module_at(chamber)
	return id != ModuleDb.NONE and ModuleDb.is_passive(id)


## Rules §8яф.2 (task 55): the trophies' slots in order, ModuleDb.NONE an empty
## one (a copy: TROPHY_SLOTS long).
func trophy_slots() -> Array[StringName]:
	return _trophies.duplicate()


## True while a slot holds trophy `id`.
func has_trophy(id: StringName) -> bool:
	return id != ModuleDb.NONE and _trophies.has(id)


## Rules §8яф.2-3: trophy `id` may go into its boss's slot now - a trophy, its
## slot one of the drum's and empty (one trophy a boss, none replaced).
func can_take_trophy(id: StringName) -> bool:
	var slot := ModuleDb.trophy_slot(id)
	return slot >= 0 and slot < TROPHY_SLOTS and _trophies[slot] == ModuleDb.NONE


## Trophy `id` into its boss's slot. The slot; -1, nothing changed, when it may not.
func take_trophy(id: StringName) -> int:
	if not can_take_trophy(id):
		return -1
	var slot := ModuleDb.trophy_slot(id)
	_trophies[slot] = id
	return slot


## Rules §8яу.2-3: augment `id` of this drum is overclocked - installed so, or
## one overclocked always («Синтез Корчатова»). False for one the drum lacks.
func is_overclocked(id: StringName) -> bool:
	if id == ModuleDb.NONE or not module_ids().has(id):
		return false
	return _overclocked.has(id) or ModuleDb.always_overclocked(id)


## is_overclocked() of what `chamber` holds (false for an empty one).
func is_overclocked_chamber(chamber: int) -> bool:
	return is_overclocked(module_at(chamber))


## Rules §8яу.2: augment `id` of the drum overclocked from now (a trophy never,
## §8яу.5: no chamber holds one; §8яу.4а, task 64.5: a passive one never). False when
## the drum lacks it, it is passive or overclocked already.
func overclock(id: StringName) -> bool:
	if is_overclocked(id) or not module_ids().has(id) or ModuleDb.is_passive(id):
		return false
	_overclocked.append(id)
	return true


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
## the strong tax, an empty chamber always.
## Returns {outcome, module, chamber, overclocked, misfire_reason} (the reason
## only of a misfire).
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
	var result := {"outcome": OUT_MISFIRE, "module": module_at(chamber), "chamber": chamber, "overclocked": is_overclocked_chamber(chamber)}
	if is_empty_chamber(chamber):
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


## Rules §8яу.12 (task 50): Q's shot - the hammer put on `chamber` (drawn by the
## controller among the loaded ones) and that chamber fired in order, no tax:
## the hammer stands past it after. fire_chamber()'s answer.
func fire_at(chamber: int, rng: RandomNumberGenerator) -> Dictionary:
	if chamber >= 0 and chamber < chamber_count():
		hammer = chamber
	return fire_chamber(false, rng, 0.0, true)


## Q of steps 2 and 3: the drum turns one chamber (over the empty ones with
## `skip_empty`), nothing fires. Returns {outcome = OUT_STEP, chamber, module,
## content}: what was under the hammer.
func step(skip_empty: bool) -> Dictionary:
	var info := chamber_info(shot_chamber(skip_empty))
	hammer = _next_chamber(int(info["chamber"]), skip_empty)
	highlight_hidden = false
	return {"outcome": OUT_STEP, "module": info["module"], "chamber": info["chamber"], "content": info["content"]}


## One shot. Roulette picks any of the six chambers; the revolver fires the
## chamber under the hammer and then turns by one. A loaded chamber misfires
## with the strong-module tax, an empty one always.
## Returns {outcome, module, chamber, overclocked}: `module` is the id in the
## chamber (also when it misfired), ModuleDb.NONE for an empty chamber.
func fire(mode: int, rng: RandomNumberGenerator, misfire_per_strong: float) -> Dictionary:
	var chamber := hammer
	if mode == MODE_REVOLVER:
		_advance()
	else:
		chamber = rng.randi_range(0, CHAMBERS - 1)
	highlight_hidden = false
	var module := module_at(chamber)
	var outcome := OUT_MISFIRE
	if module != ModuleDb.NONE:
		# One roll per loaded chamber whatever the tax, so a seed plays the same
		# sequence of chambers under any tax. randf() can return exactly 1.
		var roll := rng.randf()
		var tax := misfire_tax(misfire_per_strong)
		if tax < 1.0 and roll >= tax:
			outcome = OUT_MODULE
	return {"outcome": outcome, "module": module, "chamber": chamber, "overclocked": is_overclocked(module)}


## The dry click of the revolver: the chamber under the hammer is skipped and the
## drum turns by one.
## Returns {outcome = &"skip", module, chamber, content}: what was under the hammer.
func dry_click() -> Dictionary:
	var info := under_hammer()
	_advance()
	highlight_hidden = false
	return {
		"outcome": OUT_SKIP, "module": info["module"], "chamber": info["chamber"],
		"content": info["content"],
	}


## The spin of the revolver: the hammer lands on any chamber and the peek
## highlight goes off until the next shot or dry click.
## Returns {module, chamber, content} of the chamber the hammer left.
func spin(rng: RandomNumberGenerator) -> Dictionary:
	var info := under_hammer()
	if augments:
		# §8б.5 (the lead): with equal chance among the loaded chambers - the
		# empty ones are not in the draw, so no chamber after a run of empty ones
		# comes up more often.
		var loaded := loaded_chambers()
		hammer = loaded[rng.randi_range(0, loaded.size() - 1)] if not loaded.is_empty() else hammer
	else:
		hammer = rng.randi_range(0, chamber_count() - 1)
	highlight_hidden = true
	return info


## True when `id` may go into `chamber`: a chamber of the drum, a known module,
## not in the drum yet; never a boss's trophy (§8яф.2: its slot, take_trophy).
func can_install(chamber: int, id: StringName) -> bool:
	if ModuleDb.is_trophy(id):
		return false
	if is_preset_drum():
		# Task 6 (rules §8а.12-13): a preset's drum takes a module into any chamber,
		# in place of what is there; never one it has.
		if chamber < 0 or chamber >= _layout.size():
			return false
		# §8б.9: while there is an empty chamber, only into an empty one.
		if augments and has_empty() and not is_empty_chamber(chamber):
			return false
		return ModuleDb.has(id) and not _layout.has(id)
	return chamber >= 0 and chamber < MODULE_CHAMBERS and ModuleDb.has(id) and not _modules.has(id)


## Puts `id` into `chamber`, overclocked with `overclocked` (§8яу.2). Returns
## the module it pushed out, ModuleDb.NONE when the chamber was empty. A call
## can_install() rejects is an error and changes nothing.
func install(chamber: int, id: StringName, overclocked: bool = false) -> StringName:
	if not can_install(chamber, id):
		push_error("cannot install module `%s` into chamber %d" % [id, chamber])
		return ModuleDb.NONE
	var replaced := module_at(chamber)
	if is_preset_drum():
		_layout[chamber] = id
	else:
		_modules[chamber] = id
	_overclocked.erase(replaced)
	_levels.erase(replaced)
	if overclocked:
		overclock(id)
	return replaced


## Rules §8ш.3 (the storekeeper's exchange): `id` may go into `chamber` in place
## of what it holds - a loaded chamber of a preset drum, never an empty one,
## never an id the drum has. §8б.9's «empty ones first» binds an install, not
## this: the old one is given up (task 30.1 - with an empty chamber left the
## exchange had no chamber at all and the game stood paused).
func can_exchange(chamber: int, id: StringName) -> bool:
	if not is_preset_drum() or chamber < 0 or chamber >= _layout.size() or ModuleDb.is_trophy(id):
		return false
	return _layout[chamber] != DrumPresets.EMPTY and ModuleDb.has(id) and not _layout.has(id)


## Puts `id` into `chamber` in place of what it holds (can_exchange), overclocked
## with `overclocked`. Returns the one given up; a call can_exchange() rejects
## is an error and changes nothing.
func exchange(chamber: int, id: StringName, overclocked: bool = false) -> StringName:
	if not can_exchange(chamber, id):
		push_error("cannot exchange chamber %d for module `%s`" % [chamber, id])
		return ModuleDb.NONE
	var held := _layout[chamber]
	_layout[chamber] = id
	_overclocked.erase(held)
	_levels.erase(held)
	if overclocked:
		overclock(id)
	return held


## Rules §8у.13 (task 21, «Стартовый выбор»): the run's starting module `id` in
## `chamber` in place of what it holds - before the run, so not an install
## (§8б.9's empty chambers first do not bind it); never a module the drum has;
## never overclocked (§8яу.5). True when done.
func replace_start(chamber: int, id: StringName) -> bool:
	if not ModuleDb.has(id) or ModuleDb.is_trophy(id) or chamber < 0 or chamber >= chamber_count():
		return false
	var held := module_at(chamber)
	if is_preset_drum():
		if _layout.has(id):
			return false
		_layout[chamber] = id
	else:
		if _modules.has(id):
			return false
		_modules[chamber] = id
	_overclocked.erase(held)
	_levels.erase(held)
	return true


## Task 67.3б: the level of augment `id` the drum holds (1..3); 0 for one it lacks.
## A boss's trophy has none (1 in its slot): it never grows.
func level_of(id: StringName) -> int:
	if has_trophy(id):
		return 1
	if id == ModuleDb.NONE or not module_ids().has(id):
		return 0
	return maxi(int(_levels.get(id, 1)), 1)


## level_of() of what `chamber` holds (0 for an empty one) - the screens' way.
func level_at(chamber: int) -> int:
	return level_of(module_at(chamber))


## Task 67.3б: the ceiling of `chamber`'s module's level this run (drum/module_levels.gd:
## the opening curve's, 3 till it lands) - the widget's way; 0 for an empty chamber.
func level_cap_at(chamber: int) -> int:
	var id := module_at(chamber)
	return int((load("res://drum/module_levels.gd") as GDScript).call(&"cap", id)) if id != ModuleDb.NONE else 0


## Task 67.3б: augment `id` of the drum one level up, no higher than `cap`; never a
## trophy. False - nothing changes - when the drum lacks it or it is at `cap`.
func raise_level(id: StringName, cap: int) -> bool:
	var level := level_of(id)
	if level <= 0 or ModuleDb.is_trophy(id) or level >= cap:
		return false
	_levels[id] = level + 1
	return true


## True when «Перестановка» (rules §8м.3) may move `chamber`: a chamber of the drum.
func can_reorder(chamber: int) -> bool:
	return chamber >= 0 and chamber < chamber_count()


## «Перестановка» (rules §8м.3): `a` and `b` trade what they hold - a module, a
## passive augment, nothing (an overclocked one stays overclocked). The hammer
## stays: what came under it fires next. False - nothing changes - for one
## outside the drum or `a` == `b`.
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


## The module in `chamber`; ModuleDb.NONE for an empty chamber and an index
## outside the drum.
func module_at(chamber: int) -> StringName:
	if is_preset_drum():
		if chamber < 0 or chamber >= _layout.size():
			return ModuleDb.NONE
		var held := _layout[chamber]
		return ModuleDb.NONE if held == DrumPresets.EMPTY else held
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


## {chamber, content, module, overclocked}: `content` is one of the HOLDS_* names.
func chamber_info(chamber: int) -> Dictionary:
	var module := module_at(chamber)
	var content := HOLDS_MODULE if module != ModuleDb.NONE else HOLDS_EMPTY
	return {"chamber": chamber, "content": content, "module": module, "overclocked": is_overclocked(module)}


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


## The chance that a shot from `chamber` is a misfire: 1 for an empty chamber
## and a passive one, the tax for a module.
func chamber_misfire_chance(chamber: int, misfire_per_strong: float) -> float:
	if chamber_info(chamber)["content"] == HOLDS_MODULE:
		return 1.0 if is_passive_chamber(chamber) else misfire_tax(misfire_per_strong)
	return 1.0


## The misfire share over all the chambers: what the widget shows when the
## player does not know the chamber (roulette, a hidden hammer).
func misfire_share(misfire_per_strong: float) -> float:
	var total := 0.0
	for chamber in chamber_count():
		total += chamber_misfire_chance(chamber, misfire_per_strong)
	return total / chamber_count()


## The numbers on the widget for the next shot (section 10.3).
## Returns {exact, chance, chamber}: with the hammer visible `exact` is true and
## `chance` is about the chamber under the hammer (1 or the tax); otherwise
## `chance` is misfire_share() and `chamber` is -1.
func forecast(mode: int, peek: bool, misfire_per_strong: float) -> Dictionary:
	return forecast_shown(hammer_visible(mode, peek), misfire_per_strong)


## forecast() with the hammer `visible` or not, whatever the mode (a preset says it).
func forecast_shown(visible: bool, misfire_per_strong: float) -> Dictionary:
	if not visible:
		return {"exact": false, "chance": misfire_share(misfire_per_strong), "chamber": -1}
	return {"exact": true, "chance": chamber_misfire_chance(hammer, misfire_per_strong), "chamber": hammer}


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
