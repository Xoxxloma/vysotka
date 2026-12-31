## The rules of the run's cards (rules §8б.13-16), no state of their own (engineering §14 П2): the run holds its
## cards and their levels 1-3 (RunState.upgrades, card_levels.gd) and the open choice's (RunState.offered); apply()
## lays them as modifiers of the knobs (Tuning.add_modifier, source SOURCE) anew; the director does the heals. The
## cards themselves are StyleCards' tables (run/cards/). Caps §8б.15 (punch_cap, drum_floor), upgrade/power on each
## gain §8ян.7 (a knob's Knob.CARD_* trait).
class_name Upgrades
extends RefCounted

const DashUps := preload("res://run/dash_upgrades.gd")
const ShoveCards := preload("res://run/shove_cards.gd")
const PSYCH_CARDS := preload("res://run/cards/psych.gd")
## The levels, their caps and the stages of the opening (no class_name).
const LEVELS := preload("res://run/card_levels.gd")
const TOP := 3
const TUNING: Dictionary[StringName, float] = {
	## §8б.13: an upgrade after every this many cleared fighting rooms.
	&"reward/upgrade_every": 2.0,
	## §8яь.3: the cards more in the choice of a risky room and of the stairs after a boss, on every tier.
	&"reward/more_cards": 1.0,
}
## The modifiers of the run's upgrades are this source's.
const SOURCE := &"upgrades"
## The cards of a choice.
const CHOICE := 3
## The most cards the choice's screen has room for.
const CHOICE_MOST := 4
const DRUM_KEY := &"drum/cooldown"
const EPS := 0.0001
## A factor upgrade/power brings under 1 (Knob.CARD_DOWN) never under this.
const DOWN_LEAST := 0.05
## A card taken among the others (list_text): «Карепин» ур. 2.
const LISTED := &"LIST_CARD"
## Caches: a knob's card (its id: «upgrade/<id>…»), a knob at a level - good while StyleCards' registry stays the
## one they were found in.
static var _owner_cache: Dictionary[StringName, StringName] = {}
static var _level_key_cache: Dictionary[String, StringName] = {}
static var _cache_registry: StyleCards.Registry = null


static func tuned(key: StringName) -> float:
	return Tuning.f(key, default_of(key))


## A knob's default: its own (TUNING), the tables', the systems' the cards lay (the shooter's, the dash's, the shoves',
## the drum's).
static func default_of(key: StringName) -> float:
	if TUNING.has(key):
		return TUNING[key]
	if StyleCards.has_knob(key):
		return StyleCards.default_of(key)
	for table: Dictionary[StringName, float] in [ShooterEffects.TUNING, DashUps.TUNING, ShoveCards.TUNING, DrumController.TUNING]:
		if table.has(key):
			return table[key]
	return Tuning.default_of(key)


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	for key in StyleCards.knobs():
		tuned(key)
	ShooterEffects.register()
	LEVELS.register()
	CardMarks.register()


## `key`'s number with the cards read at the levels `at` (id -> level; leveled()) and upgrade/power on its gain
## (its Knob.CARD_* trait); a knob with none as it is.
static func powered(key: StringName, at: Dictionary) -> float:
	var value := leveled(key, at)
	var by := CardMarks.power()
	match StyleCards.trait_of(key):
		Knob.CARD_ADD:
			return value * by
		Knob.CARD_COUNT:
			return float(roundi(value * by))
		Knob.CARD_WHOLE:
			return float(floori(value * by + EPS))
		Knob.CARD_UP:
			return 1.0 + (value - 1.0) * by
		Knob.CARD_DOWN:
			return maxf(1.0 - (1.0 - value) * by, DOWN_LEAST)
		Knob.CARD_RANGE:
			var base := Tuning.base(&"fists/range", Fists.TUNING[&"fists/range"])
			return base + (value - base) * by
	return value


## powered(`key`) at `level` of its card.
static func powered_at(key: StringName, level: int) -> float:
	return powered(key, {owner_of(key): level})


## `key`'s number at the level card `id` is read at in `at` (&"": the knob's own card, owner_of): its `_l3`/`_l2`
## knob at or under the level, else the knob itself. A card's own knob (upgrade/…) as tuned; a system's knob
## (bolt/stacks, comedown/sec: its card lays it - SET - from this) its base, never what the card laid on it.
static func leveled(key: StringName, at: Dictionary, id: StringName = &"") -> float:
	var card := id if id != &"" else owner_of(key)
	var level_knob := level_key(key, level_in(at, card)) if card != &"" else key
	if String(level_knob).begins_with("upgrade/"):
		return tuned(level_knob)
	return Tuning.base(level_knob, default_of(level_knob))


## leveled(`key`, `id`) at `level`.
static func _leveled_at(key: StringName, level: int, id: StringName = &"") -> float:
	var card := id if id != &"" else owner_of(key)
	return leveled(key, {card: level}, card)


## The systems' knobs of the cards of `by_card` (card -> its knobs) laid (SET) by their tables' `add` at the levels of `taken`.
static func lay_leveled(by_card: Dictionary[StringName, Array], taken: Dictionary, add: Callable) -> void:
	for id in by_card:
		if CardTable.holds(taken, id):
			for key: StringName in by_card[id]:
				add.call(key, Tuning.Op.SET, leveled(key, taken, id))


## The level card `id` is read at in `at` (id -> level): 1 for none or one not there, never past TOP.
static func level_in(at: Dictionary, id: StringName) -> int:
	if id == &"":
		return 1
	return clampi(int(at.get(id, 1)), 1, TOP)


static func _fresh_caches() -> void:
	if _cache_registry != StyleCards.registry():
		_cache_registry = StyleCards.registry()
		_owner_cache.clear()
		_level_key_cache.clear()


## The knob of `key` at `level`: its `_l<k>` with the most k ≤ level that is a knob.
static func level_key(key: StringName, level: int) -> StringName:
	if level < 2:
		return key
	_fresh_caches()
	var at := "%s|%d" % [key, level]
	if _level_key_cache.has(at):
		return _level_key_cache[at]
	var found := key
	for k in range(mini(level, TOP), 1, -1):
		var name := StringName("%s_l%d" % [key, k])
		if TUNING.has(name) or StyleCards.has_knob(name):
			found = name
			break
	_level_key_cache[at] = found
	return found


## §8яу.25: the card whose own knob `key` is (upgrade/<id> or upgrade/<id>_…), &"" none.
static func owner_of(key: StringName) -> StringName:
	_fresh_caches()
	if _owner_cache.has(key):
		return _owner_cache[key]
	var found := &""
	var text := String(key)
	if text.begins_with("upgrade/"):
		var rest := text.trim_prefix("upgrade/")
		for id: StringName in StyleCards.all_ids():
			if (rest == String(id) or rest.begins_with(String(id) + "_")) and String(id).length() > String(found).length():
				found = id
	_owner_cache[key] = found
	return found


## The open choice of `run`: the level each of its cards brings (id -> level; the director's as it offers);
## {} none open.
static func offer_levels(run: RunState, levels: Dictionary) -> void:
	if run != null:
		run.offered.assign(levels)


## The level card `id` comes at in `run`'s choice open now (one up of the held one with none given).
static func offered_level(run: RunState, id: StringName) -> int:
	var held := run.card_level(id) if run != null else 0
	if run != null and run.offered.has(id):
		return run.offered[id]
	return LEVELS.offer_level(id, held)


## The line of `id` on its card at `level`, with the numbers of its knobs at that level (the catalog's at their
## defaults and upgrade/power 1, then by the power); `from` - the level held, where the card tells a rise.
static func line(id: StringName, level: int = 1, from: int = 0) -> String:
	return StyleCards.line(id, level, from)


## The card of `id` in `run` for CardChoiceScreen; a perk of the teacher (rules §8л.12)
## is marked "teacher": true. For ui/card_level.gd a card with levels says "level" (the open choice's level while one
## is open and holds it, else the held one), "level_from" (held before it, 0 new), "level_cap"
## (the run's ceiling), "level_top", a rise told in its "line" («было → станет»); one with none (a perk, a rung, a
## crossing) "level" -1. `run` null: none held, no choice open.
static func card(run: RunState, id: StringName) -> Dictionary:
	if TeacherTasks.is_perk(id):
		return {"id": id, "kind": CardKind.UPGRADE, "title": TeacherTasks.perk_title(id), "line": TeacherTasks.perk_line(id), "teacher": true, "level": -1}
	var held := run.card_level(id) if run != null else 0
	if not LEVELS.has_levels(id):
		return {"id": id, "kind": CardKind.UPGRADE, "title": title_of(id), "line": line(id, maxi(held, 1)), "level": -1}
	var offered := run != null and run.offered.has(id)
	var shown: int = run.offered[id] if offered else maxi(held, 1)
	var from := held if offered else shown
	var out := {
		"id": id, "kind": CardKind.UPGRADE, "title": title_of(id), "line": line(id, shown, from),
		"level": shown, "level_from": from, "level_cap": LEVELS.cap(id), "level_top": TOP,
	}
	return out


## Card `id` as held at `level` (the pause's «Прокачка», the run's summary - a run's taken map): its level, its
## line at it; no rise.
static func held_card(id: StringName, level: int) -> Dictionary:
	var out := card(null, id)
	if int(out.get("level", -1)) >= 1 and level >= 1:
		var shown := mini(level, TOP)
		out["level"] = shown
		out["level_from"] = shown
		out["line"] = line(id, shown)
	return out


## The title of `id`, an upgrade's or a teacher's perk's.
static func title_of(id: StringName) -> String:
	if TeacherTasks.is_perk(id):
		return TeacherTasks.perk_title(id)
	return StyleCards.title(id)


## The upgrades a choice may hold at this step: the first step's; at step 2 every card but the rungs and the
## crossings.
static func pool() -> Array[StringName]:
	return StyleCards.offered_ids(CardMarks.step())


## What a choice may offer now (§8б.14): every upgrade under its level's cap
## (CardLevels.cap - the stage of the opening) and not at
## a cap of §8б.15. `taken`: id -> level. `teacher_perks`: the teacher's perks of the
## run's pool (rules §8л.12: fixed at the shelter's door), each once a run.
static func candidates(taken: Dictionary, teacher_perks: Array[StringName] = []) -> Array[StringName]:
	var out: Array[StringName] = []
	for perk in teacher_perks:
		if int(taken.get(perk, 0)) <= 0 and not out.has(perk):
			out.append(perk)
	for id in pool():
		var level: int = taken.get(id, 0)
		if level >= LEVELS.cap(id) or at_cap(id, level):
			continue
		out.append(id)
	return out


## §8б.15: a level more of card `id`, held at `level` (0 not held), gives nothing past its row's "cap": held, it gives
## the fists' cap whole or brings the drum to its floor; it brings a dash charge to a hero with the most of them and at
## that level nothing "beyond" it (CardTable). A card with no cap never.
static func at_cap(id: StringName, level: int) -> bool:
	var row := StyleCards.row(id)
	match row.get("cap", &""):
		&"punch":
			return level > 0 and punch(level) >= minf(TierRewards.punch_cap(), LEVELS.fists_max()) - EPS
		&"drum":
			return level > 0 and drum_factor(level) * drum_base() <= TierRewards.drum_floor() + EPS
		&"dash":
			var beyond: StringName = row.get("beyond", &"")
			return Hero.dashes_full() and (beyond == &"" or is_equal_approx(_leveled_at(beyond, level + 1, id), 1.0))
	return false


## Rules §8у.13: the cards of a choice now - CHOICE, one more with
## the teacher's «Выбор из четырёх» (tier 3) bought.
static func choice_size() -> int:
	return CHOICE + (1 if MetaPerks.steps_acting(&"choice_four") > 0 else 0)


## `count` (0 - choice_size()) different upgrades of candidates(taken, teacher_perks), drawn by
## `rng`; fewer when fewer are left. Those in `exclude` not drawn (the reroll's
## cards before, §8л). Rules §8яс.4: `leading` (Styles.draw_upgrades: &"" off, before the
## first card of a style or by its chance) - one card of it first while the bag holds one, the rest
## as ever, it on a place of its own; &"" draws as before §8яс, roll for roll.
## Step 2: `due` a crossing on a place of its own instead of a random card (once:
## Styles.draw_upgrades). §8яс.25: no card beside one that covers it
## (covers()) - each card drawn takes those out of the bag, another comes in their
## stead; the due crossing goes first, so what it covers never comes.
static func draw(taken: Dictionary, rng: RandomNumberGenerator, teacher_perks: Array[StringName] = [], exclude: Array[StringName] = [], leading: StringName = &"", due: StringName = &"", count: int = 0) -> Array[StringName]:
	var size := count if count > 0 else choice_size()
	var bag := candidates(taken, teacher_perks)
	for id in exclude:
		bag.erase(id)
	var known := {}
	var crossing := due != &"" and bag.has(due)
	if crossing:
		bag.erase(due)
		_part(bag, due, known)
	var placed: Array[StringName] = []
	var lead := Styles.MARKS.draw_one(bag, leading, rng, Styles.style_of)
	if lead != &"":
		_part(bag, lead, known)
		placed.append(lead)
	if crossing:
		placed.append(due)
	var out: Array[StringName] = []
	while out.size() < size - placed.size() and not bag.is_empty():
		var id: StringName = bag.pop_at(rng.randi_range(0, bag.size() - 1))
		_part(bag, id, known)
		out.append(id)
	for id in placed:
		out.insert(rng.randi_range(0, out.size()), id)
	return out


## §8яс.25: card `a` covers card `b` - `b` gives something, and `a` gives
## all of it, no weaker (_no_weaker), as each at level 1 (_effects()): «Вездеход» (+1
## dash charge, +25 health) covers «Синапс» ур. 1 (+1 dash charge).
static func covers(a: StringName, b: StringName) -> bool:
	return a != b and _covers(_effects(a), _effects(b))


## What card `id` alone gives: the modifiers apply() lays for it at level 1 - key ->
## {Tuning.Op: value} (ADD summed, MUL multiplied, SET the last); {} for a card that
## lays none (a teacher's perk).
static func _effects(id: StringName) -> Dictionary:
	var out := {}
	var add := func(key: StringName, op: Tuning.Op, value: float) -> void:
		var ways: Dictionary = out.get_or_add(key, {})
		if not ways.has(op):
			ways[op] = value
		elif op == Tuning.Op.ADD:
			ways[op] += value
		elif op == Tuning.Op.MUL:
			ways[op] *= value
		else:
			ways[op] = value
	StyleCards.apply({id: 1}, add)
	return out


## `by` gives everything `of` gives (_effects()), no weaker; never for an `of` of nothing.
static func _covers(by: Dictionary, of: Dictionary) -> bool:
	if of.is_empty():
		return false
	for key: StringName in of:
		var mine: Dictionary = by.get(key, {})
		for op: int in of[key]:
			if not mine.has(op) or not _no_weaker(op, mine[op], of[key][op]):
				return false
	return true


## A modifier `mine` against `theirs` of the same key and way: an ADD or a MUL (its
## part over or under 1) the same sign and no smaller; a SET the same number.
static func _no_weaker(op: int, mine: float, theirs: float) -> bool:
	if op == Tuning.Op.SET:
		return is_equal_approx(mine, theirs)
	if op == Tuning.Op.MUL:
		mine -= 1.0
		theirs -= 1.0
	return signf(mine) == signf(theirs) and absf(mine) >= absf(theirs) - EPS


## §8яс.25: out of `bag` every card that covers `id` or that `id` covers (`known`:
## the draw's _effects() by id, filled as they are asked).
static func _part(bag: Array[StringName], id: StringName, known: Dictionary) -> void:
	var of := func(card_id: StringName) -> Dictionary:
		if not known.has(card_id):
			known[card_id] = _effects(card_id)
		return known[card_id]
	var mine: Dictionary = of.call(id)
	for other: StringName in bag.duplicate():
		var theirs: Dictionary = of.call(other)
		if _covers(mine, theirs) or _covers(theirs, mine):
			bag.erase(other)


## Lays the modifiers of `taken` (id -> level, RunState.upgrades) on the knobs, the
## ones before gone. The knobs tell only what changed in all (Tuning's hold), so the
## serum's player/max_hp does not drop and come back at each card.
static func apply(taken: Dictionary) -> void:
	Tuning.hold_changes()
	clear()
	StyleCards.apply(taken, func(key: StringName, op: Tuning.Op, value: float) -> void: Tuning.add_modifier(SOURCE, key, op, value))
	Tuning.release_changes()


## Takes the run's upgrades off the knobs (a new run).
static func clear() -> void:
	Tuning.remove_modifiers(SOURCE)


## The fists' damage from «Карепин» at `level` (0 none), a share: never past the cap
## (§8б.15, §8ян.7: TierRewards.punch_cap(); grows with upgrade/power), nor past the
## cards' fists cap (LEVELS.fists_max: `upgrade/fists_max`). «Без тормозов» and
## «Рефлекс Палова» are outside the cap of damage.
static func punch(level: int) -> float:
	if level <= 0:
		return 0.0
	return minf(minf(powered_at(&"upgrade/karepin", level), TierRewards.punch_cap()), LEVELS.fists_max())


## The factor of the drum's recharge from «Циатим-46» at `level` (0 none): never so
## far that the recharge comes under the floor (§8б.15, §8ян.7: TierRewards.drum_floor()).
static func drum_factor(level: int) -> float:
	if level <= 0:
		return 1.0
	var factor := powered_at(&"upgrade/tsiatim", level)
	var base := drum_base()
	if base <= 0.0:
		return factor
	return clampf(maxf(factor, TierRewards.drum_floor() / base), 0.0, 1.0)


## The drum's recharge before the upgrades, s (the loop's drum/cooldown_scale on
## top, outside the cap - as the fists' charge).
static func drum_base() -> float:
	return Tuning.base(DRUM_KEY, DrumController.TUNING[DRUM_KEY])


## «Нанорем» at `level` (rules §8ж.5): the share of the most health it gives back up
## to - upgrade/nanorem_below at the level; 0 not taken.
static func nanorem_threshold(level: int) -> float:
	if level <= 0:
		return 0.0
	return _leveled_at(&"upgrade/nanorem_below", level)


## «Нанорем»'s tick on `health` (rules §8ж.5; RunDirector's past its pause after a
## hit): upgrade/nanorem_rate a second while under its threshold, up to it;
## §8ян.7: upgrade/nanorem_room_cap a room at most, counted from the room's first
## tick (run.nanorem_room, its room run.nanorem_room_at: a new level or room anew).
static func nanorem_heal(run: RunState, health: Health, delta: float) -> void:
	var level := run.card_level(&"nanorem")
	var threshold := nanorem_threshold(level)
	if threshold <= 0.0 or health == null or health.is_dead():
		return
	var here := Vector2i(run.level, run.room)
	if run.nanorem_room_at != here:
		run.nanorem_room_at = here
		run.nanorem_room = 0.0
	var cap := health.max_hp * threshold
	var left := _leveled_at(&"upgrade/nanorem_room_cap", level) - run.nanorem_room
	if health.hp >= cap or left <= 0.0:
		return
	var before := health.hp
	health.heal(minf(minf(powered_at(&"upgrade/nanorem_rate", level) * delta, cap - health.hp), left))
	run.nanorem_room += health.hp - before
	run.nanorem_healed += health.hp - before


## The fists from the upgrades of `taken` (§8б.24, at the door of the boss):
## the damage factor, the tempo factor, and their product.
static func fists_factors(taken: Dictionary) -> Dictionary:
	var damage := 1.0 + punch(int(taken.get(&"karepin", 0)))
	var reflex := int(taken.get(&"reflex", 0))
	var tempo := maxf(powered_at(&"upgrade/reflex", reflex), EPS) if reflex > 0 else 1.0
	return {"damage": damage, "tempo": tempo, "product": damage * tempo}


## The upgrades taken, in the catalog's order: «Карепин» ур. 2 · «Синапс».
static func list_text(taken: Dictionary) -> String:
	var parts := PackedStringArray()
	for id in StyleCards.all_ids():
		var level: int = taken.get(id, 0)
		if level <= 0:
			continue
		parts.append(Strings.fill(LISTED, {"card": title_of(id), "level": level}))
	# The teacher's perks after them (rules §8л.12), once each.
	for perk: StringName in TeacherTasks.PERKS:
		if int(taken.get(perk, 0)) > 0:
			parts.append(Strings.fill(LISTED, {"card": title_of(perk), "level": 1}))
	return " · ".join(parts)
