## The drum: its chambers and the hammer. A model without nodes, time or input:
## it answers questions and changes its own state. The cooldown and the spin
## lock belong to DrumController.
##
## Chambers are indexed 0..n-1 here; the rules number them 1..n.
## Rules: docs/features/drum-brawl/design.md, sections 3 and 10.3, the loop §8в;
## §8яу.1 (task 50): no cursed (black) chamber.
##
## The chambers (setup_chambers()): CHAMBERS of them, each a module or EMPTY. A shot
## fires the chamber under the hammer and the hammer turns on, over the empty ones
## (fire_chamber(), fire_at()); step() turns it one chamber with no shot.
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
## (setup_chambers) has them empty.
##
## Task 67.3б (the critic's 67.1, the author: modules grow by levels): an augment's
## level 1..3 is the module's, not its chamber's - a reorder or the wheel moves it with
## the module; it goes with the module out of the drum (install over it, exchange, a
## new run). raise_level(); its numbers drum/module_levels.gd.
class_name Drum
extends RefCounted

## The cards' opening curve: a module's level ceiling this run (module_cap).
const CARD_STAGE := preload("res://run/card_stage.gd")

## The chamber's mark over the hero (ChamberMark) and over the host's copy: its height over
## him (clear of the enemies' bars, theirs over their heads), its font and outline, the
## alpha of a dimmed one.
const MARK_HEIGHT := 2.55
const MARK_FONT := 44
const MARK_OUTLINE := 12
const MARK_DIM := 0.35
const CHAMBERS := 6
const MODULE_CHAMBERS := 6
## Rules §8яф.2-3 (task 55, the author: «можно сделать 4 слота под 4 улучшения в
## целом»): the trophies' slots - one a boss of tiers 1-4.
const TROPHY_SLOTS := 4

## What a chamber of the layout holds besides a module (§8яу.1: no cursed one).
const EMPTY := &"empty"
## The drum of the rewards (rules §8б.2, §8яу.1): the wave in chamber 1, five empty.
const REWARDS_CHAMBERS: Array[StringName] = [&"wave", EMPTY, EMPTY, EMPTY, EMPTY, EMPTY]
## The loop with `run/rewards` 0 (rules §8в): six modules from the first run on.
const PLAIN_CHAMBERS: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing"]

## What a shot did (`outcome` of fire_chamber()).
const OUT_MODULE := &"module"
const OUT_MISFIRE := &"misfire"
## The glitch's kind of a caption (the static's cold white) (psychosis' words: the breakdown, the ampoule).
## A shot's outcome before §8яу.1 (the cursed chamber's glitch): the art's
## "hero's glitch" still listens for it on Events.drum_fired, which no shot sends now.
const OUT_GLITCH := &"glitch"

## Why a shot misfired (`misfire_reason` of fire_chamber()).
const REASON_EMPTY := "empty"
## A passive augment's chamber (rules §8б.1).
const REASON_PASSIVE := "passive"
## Rules §8т.8: a shot in a fixer's field - a misfire («ОСЕЧКА · помехи»).
const REASON_JAMMED := "jammed"

## What a chamber holds (`content` of chamber_info()).
const HOLDS_MODULE := &"module"
const HOLDS_EMPTY := &"empty"

## Defaults of the Tuning keys whose values are passed into this model.
## `drum/misfire_per_strong`: only the install screen's words read it (no shot is taxed in the loop).
const DEFAULTS: Dictionary[StringName, float] = {
	&"drum/misfire_per_strong": 0.1,
}

## The chamber under the hammer.
var hammer: int = 0
## The drum of the rewards (rules §8б): see the class note.
var augments: bool = false

## The chambers in order: a module id or EMPTY each.
var _layout: Array[StringName] = []
## Rules §8яу.2: the augments installed overclocked (an id is once in a drum).
var _overclocked: Array[StringName] = []
## Rules §8яф.2: the trophies' slots (TROPHY_SLOTS), ModuleDb.NONE an empty one.
var _trophies: Array[StringName] = []
## Task 67.3б: the levels above 1 of the augments held, by id (no entry: level 1).
var _levels: Dictionary[StringName, int] = {}


func _init() -> void:
	_trophies.resize(TROPHY_SLOTS)
	_trophies.fill(ModuleDb.NONE)
	setup_chambers([] as Array[StringName])


## A fresh drum: `layout` is its chambers in order (none: CHAMBERS empty ones),
## the hammer on the first.
func setup_chambers(layout: Array[StringName]) -> void:
	_layout = layout.duplicate()
	if _layout.is_empty():
		for i in CHAMBERS:
			_layout.append(EMPTY)
	_overclocked.clear()
	_trophies.fill(ModuleDb.NONE)
	_levels.clear()
	hammer = 0
	augments = false


## The drum of the rewards (rules §8б.2): `layout`.
func setup_augments(layout: Array[StringName]) -> void:
	setup_chambers(layout)
	augments = true


## How many chambers the drum has (its layout's).
func chamber_count() -> int:
	return _layout.size()


## True when `chamber` is empty.
func is_empty_chamber(chamber: int) -> bool:
	return chamber >= 0 and chamber < _layout.size() and _layout[chamber] == EMPTY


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


## The chamber the next shot fires: the one under the hammer, or the first
## after it not skipped when it is.
func shot_chamber() -> int:
	if is_skipped(hammer):
		return _next_chamber(hammer)
	return hammer


## True while the drum has an empty chamber (§8б.9: installs go there first).
func has_empty() -> bool:
	return _layout.has(EMPTY)


## One shot: the chamber under the hammer (shot_chamber(): the empty ones are never
## fired while one is loaded), the hammer turned on past it. A module fires; a
## passive augment's chamber and an empty one misfire.
## Returns {outcome, module, chamber, overclocked, misfire_reason} (the reason
## only of a misfire).
func fire_chamber(rng: RandomNumberGenerator) -> Dictionary:
	var chamber := shot_chamber()
	hammer = _next_chamber(chamber)
	var result := {"outcome": OUT_MISFIRE, "module": module_at(chamber), "chamber": chamber, "overclocked": is_overclocked_chamber(chamber)}
	if is_empty_chamber(chamber):
		result["misfire_reason"] = REASON_EMPTY
	elif is_passive_chamber(chamber):
		# A passive augment: its effect is always on, its shot a misfire (§8б.1).
		result["misfire_reason"] = REASON_PASSIVE
	else:
		# A module's shot draws once from `rng` (no shot misfires by a tax any more): the
		# run's sequence of draws - Q's chambers, the phantoms - stays the seed's.
		rng.randf()
		result["outcome"] = OUT_MODULE
	return result


## Rules §8яу.12 (task 50): Q's shot - the hammer put on `chamber` (drawn by the
## controller among the loaded ones) and that chamber fired:
## the hammer stands past it after. fire_chamber()'s answer.
func fire_at(chamber: int, rng: RandomNumberGenerator) -> Dictionary:
	if chamber >= 0 and chamber < chamber_count():
		hammer = chamber
	return fire_chamber(rng)


## The drum turns one chamber (over the empty ones), nothing fires - a jammed shot
## (§8т.8). Returns {chamber, module, content}: what was under the hammer.
func step() -> Dictionary:
	var info := chamber_info(shot_chamber())
	hammer = _next_chamber(int(info["chamber"]))
	return {"module": info["module"], "chamber": info["chamber"], "content": info["content"]}


## True when `id` may go into `chamber`: a chamber of the drum, a known module,
## not in the drum yet; never a boss's trophy (§8яф.2: its slot, take_trophy).
func can_install(chamber: int, id: StringName) -> bool:
	if ModuleDb.is_trophy(id):
		return false
	# Task 6 (rules §8а.12-13): the drum takes a module into any chamber, in place
	# of what is there; never one it has.
	if chamber < 0 or chamber >= _layout.size():
		return false
	# §8б.9: while there is an empty chamber, only into an empty one.
	if augments and has_empty() and not is_empty_chamber(chamber):
		return false
	return ModuleDb.has(id) and not _layout.has(id)


## Puts `id` into `chamber`, overclocked with `overclocked` (§8яу.2). Returns
## the module it pushed out, ModuleDb.NONE when the chamber was empty. A call
## can_install() rejects is an error and changes nothing.
func install(chamber: int, id: StringName, overclocked: bool = false) -> StringName:
	if not can_install(chamber, id):
		push_error("cannot install module `%s` into chamber %d" % [id, chamber])
		return ModuleDb.NONE
	var replaced := module_at(chamber)
	_layout[chamber] = id
	_overclocked.erase(replaced)
	_levels.erase(replaced)
	if overclocked:
		overclock(id)
	return replaced


## Rules §8ш.3 (the storekeeper's exchange): `id` may go into `chamber` in place
## of what it holds - a loaded chamber, never an empty one,
## never an id the drum has. §8б.9's «empty ones first» binds an install, not
## this: the old one is given up (task 30.1 - with an empty chamber left the
## exchange had no chamber at all and the game stood paused).
func can_exchange(chamber: int, id: StringName) -> bool:
	if chamber < 0 or chamber >= _layout.size() or ModuleDb.is_trophy(id):
		return false
	return _layout[chamber] != EMPTY and ModuleDb.has(id) and not _layout.has(id)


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
	if _layout.has(id):
		return false
	_layout[chamber] = id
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


## Task 67.3б: the ceiling of `chamber`'s module's level this run (run/card_stage.gd:
## the opening curve's, 3 till it lands) - the widget's way; 0 for an empty chamber.
func level_cap_at(chamber: int) -> int:
	var id := module_at(chamber)
	return CARD_STAGE.module_cap(id) if id != ModuleDb.NONE else 0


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
	var held := _layout[a]
	_layout[a] = _layout[b]
	_layout[b] = held
	return true


## Rules §8м.3: the hammer off a skipped chamber (an empty one) onto the next
## one with something to fire, round the circle, free. Returns the chamber it
## left, -1 when it stayed (on a loaded chamber, or nothing loaded to go to).
func settle_hammer() -> int:
	if not is_skipped(hammer):
		return -1
	var next := _next_chamber(hammer)
	if next == hammer:
		return -1
	var left := hammer
	hammer = next
	return left


## The module in `chamber`; ModuleDb.NONE for an empty chamber and an index
## outside the drum.
func module_at(chamber: int) -> StringName:
	if chamber < 0 or chamber >= _layout.size():
		return ModuleDb.NONE
	var held := _layout[chamber]
	return ModuleDb.NONE if held == EMPTY else held


## Installed modules in chamber order, empty chambers left out.
func module_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for chamber in _layout.size():
		if module_at(chamber) != ModuleDb.NONE:
			out.append(module_at(chamber))
	return out


## {chamber, content, module, overclocked}: `content` is one of the HOLDS_* names.
func chamber_info(chamber: int) -> Dictionary:
	var module := module_at(chamber)
	var content := HOLDS_MODULE if module != ModuleDb.NONE else HOLDS_EMPTY
	return {"chamber": chamber, "content": content, "module": module, "overclocked": is_overclocked(module)}


## chamber_info() of the chamber under the hammer.
func under_hammer() -> Dictionary:
	return chamber_info(hammer)


## The chance that a shot from `chamber` is a misfire: 1 for an empty chamber
## and a passive one, 0 for a module.
func chamber_misfire_chance(chamber: int) -> float:
	if chamber_info(chamber)["content"] == HOLDS_MODULE:
		return 1.0 if is_passive_chamber(chamber) else 0.0
	return 1.0


## The misfire share over all the chambers: what the widget shows when the
## player does not know the chamber (a roulette's draw).
func misfire_share() -> float:
	var total := 0.0
	for chamber in chamber_count():
		total += chamber_misfire_chance(chamber)
	return total / chamber_count()


## The numbers on the widget for the next shot (section 10.3), the hammer
## `visible` or not. Returns {exact, chance, chamber}: with the hammer visible
## `exact` is true and `chance` is about the chamber under the hammer; otherwise
## `chance` is misfire_share() and `chamber` is -1.
func forecast_shown(visible: bool) -> Dictionary:
	if not visible:
		return {"exact": false, "chance": misfire_share(), "chamber": -1}
	return {"exact": true, "chance": chamber_misfire_chance(hammer), "chamber": hammer}


## The chamber after `chamber`, over the skipped ones (is_skipped) (a drum of
## nothing but skipped chambers stays where it is).
func _next_chamber(chamber: int) -> int:
	var count := chamber_count()
	var next := (chamber + 1) % count
	for i in count:
		if not is_skipped(next):
			return next
		next = (next + 1) % count
	return chamber
