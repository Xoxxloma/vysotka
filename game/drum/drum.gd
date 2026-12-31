## The drum: the run's own chamber, the places for its passives, the hammer, the trophies' slots and the augments' levels.
## A model without nodes, time or input; cooldown and spin lock belong to DrumController. The chamber stands at OWN, in
## none of the places (rules §8яяг.2); the places are 0..n-1 here, 1..n for the player and the record (Slot.number_of).
## Sections 3, 10.3, §8в; §8б the rewards' drum; §8яф trophies; §8яу.1 no cursed.
class_name Drum
extends RefCounted

## The chamber's mark over the hero (ChamberMark) and over the host's copy: its height over
## him (clear of the enemies' bars, theirs over their heads), its font and outline, the
## alpha of a dimmed one.
const MARK_HEIGHT := 2.55
const MARK_FONT := 44
const MARK_OUTLINE := 12
const MARK_DIM := 0.35
## The places for the chamber's passives (rules §8яяг.2).
const CHAMBERS := 6
const MODULE_CHAMBERS := CHAMBERS
## The place of the run's own chamber, the one chosen before it: the hammer's and a shot's place, none of the six.
const OWN := CHAMBERS
## Rules §8яф.2-3: the trophies' slots - one a boss of tiers 1-4.
const TROPHY_SLOTS := 4

## What a chamber of the layout holds besides a module (§8яу.1: no cursed one).
const EMPTY := &"empty"
## The chamber a run has till the player's choice before it (rules §8яяг.1).
const FIRST_OWN := &"wave"

## What a shot did (`outcome` of fire_chamber()).
const OUT_MODULE := &"module"
const OUT_MISFIRE := &"misfire"
## A shot's outcome from before §8яу.1 (the cursed chamber's glitch): the art's "hero's glitch"
## still listens for it on Events.drum_fired, which no shot sends now.
const OUT_GLITCH := &"glitch"

## Why a shot misfired (`misfire_reason` of fire_chamber()).
const REASON_EMPTY := "empty"
## A passive augment's chamber (rules §8б.1).
const REASON_PASSIVE := "passive"
## Rules §8т.8: a shot in a fixer's field - a misfire («ОСЕЧКА · помехи»).
const REASON_JAMMED := "jammed"
## §8ш.9: the silent chamber (muted), the hammer with nowhere else to go.
const REASON_MUTED := "muted"

## What a chamber holds (`content` of _chamber_info()).
const HOLDS_MODULE := &"module"
const HOLDS_EMPTY := &"empty"

## Defaults of the Tuning keys whose values are passed into this model.
## `drum/misfire_per_strong`: only the install screen's words read it (no shot is taxed in the loop).
const DEFAULTS: Dictionary[StringName, float] = {
	&"drum/misfire_per_strong": 0.1,
}


## A place for one of the chamber's own passives (slots()): what stands in it, ModuleDb.NONE nothing, the level the
## place gives it, how many times it was taken flashed (flash()).
class Slot:
	extends RefCounted
	var place: int
	var module: StringName
	var level: int
	var flashed: int

	func _init(p_place: int, p_module: StringName, p_level: int, p_flashed: int) -> void:
		place = p_place
		module = p_module
		level = p_level
		flashed = p_flashed

	func is_empty() -> bool:
		return module == ModuleDb.NONE

	## `at` as the player and the record count it: the places from 1, 0 for the run's own chamber (and for no place).
	static func number_of(at: int) -> int:
		return at + 1 if at != OWN else 0


## The chamber under the hammer.
var hammer: int = 0
## The drum of the rewards (rules §8б): see the class note.
var augments: bool = false

## The run's own chamber (own_chamber) and its level (own_level).
var _own: StringName = ModuleDb.NONE
var _own_level: int = 1
## The places in order: a module id or EMPTY each.
var _layout: Array[StringName] = []
## Rules §8яу.2: the augments overclocked (an id is once in a drum).
var _overclocked: Array[StringName] = []
## How many times each augment of the drum was taken flashed; one never taken so is not in it.
var _flashed: Dictionary[StringName, int] = {}
## Rules §8яф.2: the trophies' slots (TROPHY_SLOTS), ModuleDb.NONE an empty one.
var _trophies: Array[StringName] = []
## The levels of the places, 1-3 each, an empty one's too (rules §8яяг.5): what is put in stands at its chamber's level;
## «Перестановка» alone moves a level, with the thing that has it.
var _levels: Array[int] = []
## How high the run's tier lets the levels grow (TierDef.drum_level, open_levels).
var level_cap: int = 1
## The module that is silent now, wherever it stands (§8ш.9: the Tuner's felt): the hammer passes its chamber by;
## ModuleDb.NONE none.
var muted: StringName = ModuleDb.NONE


func _init() -> void:
	_trophies.resize(TROPHY_SLOTS)
	_trophies.fill(ModuleDb.NONE)
	setup_chambers([] as Array[StringName])


## A fresh drum with no chamber of its own: `layout` is its places in order (none: CHAMBERS empty ones),
## the hammer on the first.
func setup_chambers(layout: Array[StringName]) -> void:
	_own = ModuleDb.NONE
	_own_level = 1
	_layout = layout.duplicate()
	if _layout.is_empty():
		for i in CHAMBERS:
			_layout.append(EMPTY)
	_overclocked.clear()
	_flashed.clear()
	_trophies.fill(ModuleDb.NONE)
	_levels.resize(_layout.size())
	_levels.fill(1)
	level_cap = 1
	muted = ModuleDb.NONE
	hammer = 0
	augments = false


## The drum of the rewards (rules §8б.2, §8яяг.2): the run's chamber `own` under the hammer, `passives` in its places
## (none: all empty). More of them than places is an error and changes nothing.
func setup_augments(own: StringName = FIRST_OWN, passives: Array[StringName] = []) -> void:
	if passives.size() > CHAMBERS:
		push_error("%d passives for the drum's %d places" % [passives.size(), CHAMBERS])
		return
	setup_chambers(passives)
	while _layout.size() < CHAMBERS:
		_layout.append(EMPTY)
		_levels.append(1)
	_own = own
	hammer = places()[0]
	augments = true


## The chamber the run is played with; ModuleDb.NONE in a drum with none.
func own_chamber() -> StringName:
	return _own


## The level of the run's own chamber.
func own_level() -> int:
	return _own_level if _own != ModuleDb.NONE else 0


## The places for its passives, in order, the empty ones too.
func slots() -> Array[Slot]:
	var out: Array[Slot] = []
	for place in chamber_count():
		out.append(Slot.new(place, module_at(place), level_at(place), flashed_of(module_at(place))))
	return out


## Every place the hammer may stand at: the run's own chamber, then the places for its passives in order; with `after`,
## round the circle from the next one to `after` itself.
func places(after: int = -1) -> Array[int]:
	var circle: Array[int] = []
	if _own != ModuleDb.NONE:
		circle.append(OWN)
	circle.append_array(range(chamber_count()))
	var next := circle.find(after) + 1
	return circle.slice(next) + circle.slice(0, next)


## How many places for the passives the drum has.
func chamber_count() -> int:
	return _layout.size()


## True when `chamber` is an empty place, or the run's own chamber's in a drum with none.
func is_empty_chamber(chamber: int) -> bool:
	return _layout[chamber] == EMPTY if _is_slot(chamber) else chamber == OWN and _own == ModuleDb.NONE


## A chamber the hammer jumps over: an empty one, the silent one (muted).
func is_skipped(chamber: int) -> bool:
	return is_empty_chamber(chamber) or muted != ModuleDb.NONE and module_at(chamber) == muted


## The chamber holds a passive augment (rules §8б.1).
func is_passive_chamber(chamber: int) -> bool:
	var id := module_at(chamber)
	return id != ModuleDb.NONE and ModuleDb.is_passive(id)


## Rules §8яф.2: the trophies' slots in order, ModuleDb.NONE an empty
## one (a copy: TROPHY_SLOTS long).
func trophy_slots() -> Array[StringName]:
	return _trophies.duplicate()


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


## Rules §8яу.2-3: augment `id` of this drum is overclocked - by a card, or
## one overclocked always («Синтез Корчатова»). False for one the drum lacks.
func is_overclocked(id: StringName) -> bool:
	if id == ModuleDb.NONE or not module_ids().has(id):
		return false
	return _overclocked.has(id) or ModuleDb.always_overclocked(id)


## is_overclocked() of what `chamber` holds (false for an empty one).
func is_overclocked_chamber(chamber: int) -> bool:
	return is_overclocked(module_at(chamber))


## Rules §8яу: some chamber of the drum holds an overclocked module.
func has_overclocked() -> bool:
	return module_ids().any(is_overclocked)


## Rules §8яу.2: augment `id` of the drum overclocked from now (a trophy never,
## §8яу.5: no chamber holds one; §8яу.4а: a passive one never). False when
## the drum lacks it, it is passive or overclocked already.
func overclock(id: StringName) -> bool:
	if is_overclocked(id) or not module_ids().has(id) or ModuleDb.is_passive(id):
		return false
	_overclocked.append(id)
	return true


## Augment `id` of the drum, the run's own chamber or one in a place, taken flashed once more: no stronger for
## it, each such taking has its price in psychosis a shot (DrumLive.flash_price). It goes with the augment when that
## leaves the drum. False for one the drum lacks; a trophy stands in no chamber.
func flash(id: StringName) -> bool:
	if not module_ids().has(id):
		return false
	_flashed[id] = flashed_of(id) + 1
	return true


## How many times augment `id` of the drum was taken flashed; 0 for one it lacks.
func flashed_of(id: StringName) -> int:
	return _flashed.get(id, 0)


## flashed_of() the run's own chamber.
func own_flashed() -> int:
	return flashed_of(_own)


## The flashed takings of the whole drum.
func flashed_total() -> int:
	var total := own_flashed()
	for slot in slots():
		total += slot.flashed
	return total


## The chamber the next shot fires: the one under the hammer, or the first
## after it not skipped when it is.
func shot_chamber() -> int:
	if is_skipped(hammer):
		return _next_chamber(hammer)
	return hammer


## True while the drum has an empty place (§8б.9: installs go there first).
func has_empty() -> bool:
	return _layout.has(EMPTY)


## One shot: the chamber under the hammer (shot_chamber(): the empty ones are never
## fired while one is loaded), the hammer turned on past it. A module fires; a
## passive augment's chamber and an empty one misfire.
## Returns its ShotResult: outcome, module, chamber, overclocked, misfire_reason (the reason
## only of a misfire); the key (`via`) its controller's.
func fire_chamber(rng: RandomNumberGenerator) -> ShotResult:
	var chamber := shot_chamber()
	hammer = _next_chamber(chamber)
	var result := ShotResult.new()
	result.outcome = OUT_MISFIRE
	result.module = module_at(chamber)
	result.chamber = chamber
	result.overclocked = is_overclocked_chamber(chamber)
	if is_empty_chamber(chamber):
		result.misfire_reason = REASON_EMPTY
	elif is_skipped(chamber):
		result.misfire_reason = REASON_MUTED
	elif is_passive_chamber(chamber):
		# A passive augment: its effect is always on, its shot a misfire (§8б.1).
		result.misfire_reason = REASON_PASSIVE
	else:
		# A module's shot draws once from `rng`: the run's sequence of draws (the phantoms) stays
		# the seed's.
		rng.randf()
		result.outcome = OUT_MODULE
	return result


## The drum turns one chamber (over the empty ones), nothing fires - a jammed shot
## (§8т.8). Returns its ShotResult of what was under the hammer: chamber, module, content (how it
## ended, why and the key its controller's).
func step() -> ShotResult:
	var info := _chamber_info(shot_chamber())
	hammer = _next_chamber(int(info["chamber"]))
	var result := ShotResult.new()
	result.module = info["module"]
	result.chamber = info["chamber"]
	result.content = info["content"]
	return result


## True when `id` may go into `chamber`: a place for a passive (never the run's own chamber's), a known module,
## not in the drum yet; never a boss's trophy (§8яф.2: its slot, take_trophy).
func can_install(chamber: int, id: StringName) -> bool:
	if ModuleDb.is_trophy(id):
		return false
	# §8а.12-13: the drum takes a module into any chamber, in place of what is there; never one
	# it has.
	if not _is_slot(chamber):
		return false
	# §8б.9: while there is an empty chamber, only into an empty one.
	if augments and has_empty() and not is_empty_chamber(chamber):
		return false
	return ModuleDb.has(id) and not _holds(id)


## Puts `id` into `chamber`, at that chamber's level (§8яяг.5). Returns
## the module it pushed out, ModuleDb.NONE when the chamber was empty. A call
## can_install() rejects is an error and changes nothing.
func install(chamber: int, id: StringName) -> StringName:
	if not can_install(chamber, id):
		push_error("cannot install module `%s` into chamber %d" % [id, chamber])
		return ModuleDb.NONE
	var replaced := module_at(chamber)
	_layout[chamber] = id
	_overclocked.erase(replaced)
	_flashed.erase(replaced)
	return replaced


## Rules §8ш.3 (the storekeeper's exchange): `id` may go into `chamber` in place
## of what it holds - a loaded place, never an empty one nor the run's own chamber's,
## never an id the drum has; EMPTY - nothing for it, the chamber stays empty (§8ш.10, the Accountant's).
## §8б.9's «empty ones first» binds an install, not this: the old one is
## given up (with an empty chamber left the exchange would have no chamber at all).
func can_exchange(chamber: int, id: StringName) -> bool:
	if not _is_slot(chamber) or ModuleDb.is_trophy(id):
		return false
	return _layout[chamber] != EMPTY and (id == EMPTY or ModuleDb.has(id) and not _holds(id))


## Puts `id` into `chamber` in place of what it holds (can_exchange), at that chamber's level; the hammer goes on from
## a chamber left empty. Returns the one given up; a call can_exchange() rejects is an error and changes nothing.
func exchange(chamber: int, id: StringName) -> StringName:
	if not can_exchange(chamber, id):
		push_error("cannot exchange chamber %d for module `%s`" % [chamber, id])
		return ModuleDb.NONE
	var held := _layout[chamber]
	_layout[chamber] = id
	_overclocked.erase(held)
	_flashed.erase(held)
	if id == EMPTY:
		settle_hammer()
	return held


## The run's own chamber or one of the places holds `id`.
func _holds(id: StringName) -> bool:
	return _own == id or _layout.has(id)


## Rules §8у.13, §8яяг.1 (the choice before the run): `id` the run's own chamber in place of the one it had, at level 1,
## never overclocked (§8яу.5). False - nothing changes - for a module the drum has, a passive one, a trophy.
func choose_own(id: StringName) -> bool:
	if not ModuleDb.has(id) or ModuleDb.is_trophy(id) or ModuleDb.is_passive(id) or _holds(id):
		return false
	_overclocked.erase(_own)
	_flashed.erase(_own)
	_own = id
	_own_level = 1
	hammer = OWN
	return true


## The level of augment `id` the drum holds (1..3); 0 for one it lacks.
## A boss's trophy has none (1 in its slot): it never grows.
func level_of(id: StringName) -> int:
	if id == ModuleDb.NONE:
		return 0
	if _trophies.has(id):
		return 1
	return own_level() if id == _own else level_at(_layout.find(id))


## The level of `chamber`, an empty one's too: what stands in it, or would, is at it; 0 for one outside the drum.
func level_at(chamber: int) -> int:
	if chamber == OWN:
		return own_level()
	return _levels[chamber] if chamber >= 0 and chamber < _levels.size() else 0


## Rules §8яяг.10: the tier begun lets the levels grow to `cap`, and the run's own chamber stands at it at once, with no
## choice. True when it has grown.
func open_levels(cap: int) -> bool:
	level_cap = cap
	if _own == ModuleDb.NONE or _own_level >= cap:
		return false
	_own_level = cap
	return true


## Augment `id` of the drum one level up, no higher than `cap`; never a
## trophy. False - nothing changes - when the drum lacks it or it is at `cap`.
func raise_level(id: StringName, cap: int) -> bool:
	var level := level_of(id)
	if level <= 0 or ModuleDb.is_trophy(id) or level >= cap:
		return false
	if id == _own:
		_own_level = level + 1
	else:
		_levels[_layout.find(id)] = level + 1
	return true


## `chamber` is a place for a passive: neither the run's own chamber's nor out of the drum.
func _is_slot(chamber: int) -> bool:
	return chamber >= 0 and chamber < _layout.size()


## «Перестановка» (rules §8м.3): the places `a` and `b` trade what they hold - a module, a
## passive augment, nothing (overclocked and flashed it stays, its level goes with it). The hammer
## stays: what came under it fires next. False - nothing changes - for one
## outside the drum or `a` == `b`.
func swap_chambers(a: int, b: int) -> bool:
	if a == b or not _is_slot(a) or not _is_slot(b):
		return false
	var held := _layout[a]
	_layout[a] = _layout[b]
	_layout[b] = held
	var level := _levels[a]
	_levels[a] = _levels[b]
	_levels[b] = level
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
	if chamber == OWN:
		return _own
	if not _is_slot(chamber):
		return ModuleDb.NONE
	var held := _layout[chamber]
	return ModuleDb.NONE if held == EMPTY else held


## The modules of the drum: the run's own chamber first, then its places' in order, the empty ones left out.
func module_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for chamber in places():
		if module_at(chamber) != ModuleDb.NONE:
			out.append(module_at(chamber))
	return out


## {chamber, content, module, overclocked}: `content` is one of the HOLDS_* names.
func _chamber_info(chamber: int) -> Dictionary:
	var module := module_at(chamber)
	var content := HOLDS_MODULE if module != ModuleDb.NONE else HOLDS_EMPTY
	return {"chamber": chamber, "content": content, "module": module, "overclocked": is_overclocked(module)}


## The chamber after `chamber`, over the skipped ones (is_skipped) (a drum of
## nothing but skipped chambers stays where it is).
func _next_chamber(chamber: int) -> int:
	for next in places(chamber):
		if not is_skipped(next):
			return next
	return chamber
