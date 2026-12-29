## The lines under a card: each of the hero's numbers it changes, as it is now and as it will be, «Здоровье: 170 → 208».
## What a thing changes its row names (`says`), a number's count and words are the table's of the hero's numbers
## (run/hero_numbers.gd): no card is known here by name. A rise the card's own text writes with these very numbers is not
## said twice. Counted by Tuning.supposing: nothing is laid, nobody is told.
## No class_name: preload("res://run/now_then.gd").
extends RefCounted

const NUMBERS := preload("res://run/hero_numbers.gd")
const LAYS := preload("res://drum/trophies_lays.gd")
const LINES := preload("res://drum/module_lines.gd")
const LEVELS := preload("res://drum/module_levels.gd")
const PASSIVES := preload("res://drum/passive_numbers.gd")
## Where a card keeps them (CardChoiceScreen draws it).
const FIELD := "now_then"
## Round a number the thing does not move, its limit reached.
const CAP_TEXT := &"NUMBER_CAP"
## A card has room for so many.
const MOST := 2


## The lines `said` on `card`, if there are any.
static func put(card: Dictionary, said: String) -> void:
	if not said.is_empty():
		card[FIELD] = said


## Card `id` of an open choice of `run`, taken at the level it is offered at (Upgrades.offered_level).
static func taken(id: StringName, run: RunState, drum: Drum) -> String:
	if run == null:
		return ""
	var with_it := run.upgrades.duplicate()
	var level := Upgrades.offered_level(run, id)
	with_it[id] = level
	var then := _of_cards(with_it, drum)
	then.overclocked = then.overclocked or then.chamber != null and StyleCards.row(id).get("overclocks", false)
	var held := run.card_level(id)
	return _lines(StyleCards.says(id), _of_cards(run.upgrades, drum), then, held >= 1, StyleCards.rises(id, level, held))


## Card `id` of `run` given up whole.
static func given_up(id: StringName, run: RunState, drum: Drum) -> String:
	var without := run.upgrades.duplicate()
	without.erase(id)
	var says := StyleCards.says(id).filter(func(number: StringName) -> bool: return not NUMBERS.row(number).own)
	return _lines(says, _of_cards(run.upgrades, drum), _of_cards(without, drum), true)


## A chamber's own passive or a trophy `id` as `drum` takes it: a new one, or a level up. A new passive for a full drum says
## nothing: the one it goes in place of takes numbers of its own away and gives the level, and it is not chosen yet.
static func module(id: StringName, run: RunState, drum: Drum) -> String:
	var def := ModuleDb.get_def(id)
	if run == null or drum == null or def == null or def.says.is_empty():
		return ""
	var held := drum.module_ids().has(id)
	if def.passive and not held and not drum.has_empty():
		return ""
	var then := _of_cards(run.upgrades, drum)
	if def.chamber != &"":
		then.with = id
		then.level = LEVELS.offered_level(drum, id)
		then.lay(PASSIVES.source_of(id), PASSIVES.lay.bind(id, then.level))
	else:
		then.lay(PASSIVES.source_of(id), LAYS.lay.bind([id] as Array[StringName], Trophies.TUNING))
	return _lines(def.says, _of_cards(run.upgrades, drum), then, held, LINES.rises(id, then.level, drum, drum.level_of(id)))


static func _of_cards(cards: Dictionary, drum: Drum) -> NUMBERS.Build:
	var out := NUMBERS.Build.new(cards, drum)
	out.lay(Upgrades.SOURCE, func(add: Callable) -> void: StyleCards.apply(cards, add))
	return out


## The numbers `says` in the build `now` and in `then`, a line each; `held` - the thing works already, its own blow has a
## number now; `told` - the rises the card's text writes itself.
static func _lines(says: Array[StringName], now: NUMBERS.Build, then: NUMBERS.Build, held: bool, told: Array[Vector2] = []) -> String:
	var out := PackedStringArray()
	for id in says:
		var line := "" if _is_told(id, now, then, told) else _line(id, now, then, held)
		if not line.is_empty() and out.size() < MOST:
			out.append(line)
	return "\n".join(out)


## One of the rises `told` is number `id`'s own, a text's number whole or as it is.
static func _is_told(id: StringName, now: NUMBERS.Build, then: NUMBERS.Build, told: Array[Vector2]) -> bool:
	if told.is_empty():
		return false
	var count: Callable = NUMBERS.row(id).count
	var from := now.counted(count)
	var to := then.counted(count)
	return told.any(func(rise: Vector2) -> bool: return _reads(rise.x, from) and _reads(rise.y, to))


static func _reads(written: float, number: float) -> bool:
	return is_equal_approx(written, number) or is_equal_approx(written, roundf(number))


## Number `id`'s line; "" - the build has no such number, or it stays as it was.
static func _line(id: StringName, now: NUMBERS.Build, then: NUMBERS.Build, held: bool) -> String:
	var number: NUMBERS.Number = NUMBERS.row(id)
	var to := then.counted(number.count)
	if is_nan(to):
		return ""
	if number.own and not held:
		return NUMBERS.line(id, then, Strings.decimal(to, number.step))
	var from := now.counted(number.count)
	if is_equal_approx(from, to):
		var pushed := number.unbound.is_valid() and not is_equal_approx(now.counted(number.unbound), then.counted(number.unbound))
		return Strings.fill(CAP_TEXT, {"line": NUMBERS.line(id, then, Strings.decimal(to, number.step))}) if pushed else ""
	# A small step is told too, finer; one too small to be written says nothing.
	var step := number.step if Strings.decimal(from, number.step) != Strings.decimal(to, number.step) else number.step / 10.0
	var before := Strings.decimal(from, step)
	var after := Strings.decimal(to, step)
	return NUMBERS.line(id, then, before + Strings.ARROW + after) if before != after else ""
